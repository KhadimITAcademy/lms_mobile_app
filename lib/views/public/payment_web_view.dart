import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform;
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../../core/network/api_client.dart';
import '../../core/payments/payment_rules.dart';
import '../../core/theme/app_colors.dart';
import '../../data/repositories/checkout_repository.dart';
import '../../models/checkout_models.dart';
import '../widgets/common_widgets.dart';

/// Online payment: the website's own payment page (same gateways, keys and
/// success pages as on the website) opened with a one-time link.
///
/// Android / iOS: inside the app (WebView). It closes by itself when the
/// website reaches a "finished" page (dashboard, booking page, cart …) or
/// "Back to mobile app" (itacademylms://checkout/…). Windows / Chrome have no
/// WebView: the page opens in the browser and the user comes back.
/// Afterwards the order status is read from the server.
class PaymentFlow {
  PaymentFlow._();

  /// Tests: skip the WebView / browser.
  @visibleForTesting
  static Future<void> Function(PayLink link)? debugOpen;

  static bool get inAppSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Opens the payment page for [order] with [gateway]; returns the order
  /// as the server sees it afterwards (paid / pending / unpaid).
  static Future<OrderData> pay(BuildContext context, OrderData order, String gateway) async {
    // Android: only Google Play Billing, never the website's payment page
    if (PaymentRules.googlePlayOnly) throw const ApiException(PaymentRules.unavailable);
    final repo = CheckoutRepository.instance;
    final link = await repo.payLink(order.ref, gateway);
    if (!context.mounted) return order;

    // Apple Pay (website gateway, via Square) works in Safari, not inside an app's WebView:
    // on iPhone / iPad it opens in the in-app Safari view
    final applePayIos = gateway == 'applepay' && !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    if (debugOpen != null) {
      await debugOpen!(link);
    } else if (inAppSupported && !applePayIos) {
      await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => PaymentWebView(link: link),
        fullscreenDialog: true,
      ));
    } else {
      final opened = await launchUrl(Uri.parse(link.url),
          mode: applePayIos ? LaunchMode.inAppBrowserView : LaunchMode.externalApplication);
      if (!context.mounted) return order;
      if (!opened) {
        showSnack(context, 'The payment page could not be opened.');
        return order;
      }
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (c) => AlertDialog(
          title: const Text('Complete the payment'),
          content: Text(
              applePayIos
                  ? 'Pay with Apple Pay on the page that opened, then close it and tap below.'
                  : 'The payment page opened in your browser. Come back here when you have finished.'),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('I have finished'),
            ),
          ],
        ),
      );
    }
    return repo.order(order.ref);
  }
}

class PaymentWebView extends StatefulWidget {
  final PayLink link;
  const PaymentWebView({super.key, required this.link});

  @override
  State<PaymentWebView> createState() => _PaymentWebViewState();
}

class _PaymentWebViewState extends State<PaymentWebView> {
  late final WebViewController _web;
  int _progress = 0;
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onNavigationRequest: (req) {
          if (widget.link.isDone(req.url)) {
            _finish();
            return NavigationDecision.prevent;
          }
          // only web pages inside the WebView (no intent:// / app links)
          final scheme = Uri.tryParse(req.url)?.scheme ?? '';
          return scheme == 'http' || scheme == 'https' || scheme == 'about' || scheme == 'data'
              ? NavigationDecision.navigate
              : NavigationDecision.prevent;
        },
        onProgress: (p) => mounted ? setState(() => _progress = p) : null,
        onPageFinished: (url) {
          if (widget.link.isDone(url)) _finish();
        },
      ))
      ..loadRequest(Uri.parse(widget.link.url));

    // the website's offline gateway has a receipt <input type=file>
    final platform = _web.platform;
    if (platform is AndroidWebViewController) {
      platform.setOnShowFileSelector(_pickForWeb);
    }
  }

  Future<List<String>> _pickForWeb(FileSelectorParams params) async {
    try {
      final picked = await FilePicker.pickFiles();
      final path = picked.isEmpty ? null : picked.first.path;
      return path == null ? const [] : [Uri.file(path).toString()];
    } catch (_) {
      return const [];
    }
  }

  void _finish() {
    if (_closed || !mounted) return;
    _closed = true;
    Navigator.of(context).pop(true);
  }

  Future<void> _close() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Leave the payment page?'),
        content: const Text('If you have already paid, the app will check it now.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Stay')),
          ElevatedButton(onPressed: () => Navigator.pop(c, true), child: const Text('Leave')),
        ],
      ),
    );
    if (leave == true) _finish();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _web.canGoBack()) {
          await _web.goBack();
        } else {
          await _close();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(icon: const Icon(Icons.close_rounded), onPressed: _close),
          title: const Row(
            children: [
              Icon(Icons.lock_rounded, size: 18, color: AppColors.green),
              SizedBox(width: 6),
              Flexible(child: Text('Secure payment', overflow: TextOverflow.ellipsis)),
            ],
          ),
          bottom: _progress < 100
              ? PreferredSize(
                  preferredSize: const Size.fromHeight(3),
                  child: LinearProgressIndicator(value: _progress / 100, minHeight: 3),
                )
              : null,
        ),
        body: WebViewWidget(controller: _web),
      ),
    );
  }
}
