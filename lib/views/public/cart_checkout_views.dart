import 'package:material_ui/material_ui.dart';

import '../../controllers/app_settings_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/cart_controller.dart';
import '../../core/network/api_client.dart';
import '../../core/payments/app_store_billing.dart';
import '../../core/payments/google_play_billing.dart';
import '../../core/payments/payment_rules.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../data/repositories/checkout_repository.dart';
import '../../models/checkout_models.dart';
import '../../models/course_model.dart';
import '../widgets/async_views.dart';
import '../widgets/common_widgets.dart';
import '../widgets/terms_check.dart';
import '../widgets/upload_picker.dart';
import 'payment_web_view.dart';

// API Phase 4: F17 Cart, F18 Checkout (+ gift, guest checkout), F19 Payment
// result. Every amount comes from the server; payment = the website's own
// payment page (payment_web_view.dart) or an offline receipt sent from here.

/// A course of the cart / suggestions as a CourseModel (opens Course Details).
CourseModel _course(CartLine l) => CourseModel.fromJson({
      'id': l.id,
      'slug': l.slug,
      'title': l.title,
      'thumbnail': l.thumbnail,
      'is_free': l.isFree,
      'price': l.price,
      'price_text': l.priceText,
      'old_price_text': l.oldPriceText,
      'instructor': {'name': l.instructor},
    });

/// F17 – Cart.
class CartView extends StatefulWidget {
  final bool asTab;
  const CartView({super.key, this.asTab = false});

  @override
  State<CartView> createState() => _CartViewState();
}

class _CartViewState extends State<CartView> {
  final _coupon = TextEditingController();
  final cart = CartController.instance;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    cart.load();
  }

  @override
  void dispose() {
    _coupon.dispose();
    super.dispose();
  }

  Future<void> _run(Future<String?> Function() job) async {
    setState(() => _busy = true);
    try {
      final msg = await job();
      if (mounted && msg != null) showSnack(context, msg);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([cart, AuthController.instance]),
      builder: (context, _) {
        final d = cart.data;
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: !widget.asTab,
            title: Text('My Cart (${cart.count})'),
          ),
          body: _body(d),
          bottomNavigationBar: d == null || d.isEmpty || !cart.canBuy
              ? null
              : BottomActionBar(
                  child: Row(
                    children: [
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Total', style: TextStyle(fontSize: 12, color: AppColors.text)),
                          Text(
                            d.payableText,
                            style: const TextStyle(
                                fontSize: 19, fontWeight: FontWeight.w700, color: AppColors.primary),
                          ),
                        ],
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _busy || cart.loading
                              ? null
                              : () => context.go(AppRoutes.checkout, cart.checkoutRequest()),
                          child: const Text('Checkout'),
                        ),
                      ),
                    ],
                  ),
                ),
        );
      },
    );
  }

  Widget _body(CartData? d) {
    final auth = AuthController.instance;
    if (auth.isInstructor) {
      return const EmptyState(
        icon: Icons.school_outlined,
        title: 'Student account needed',
        message: 'Courses are bought with a student account.',
      );
    }
    if (!cart.canBuy) {
      return EmptyState(
        icon: Icons.lock_outline_rounded,
        title: 'Log in to buy courses',
        message: 'Your cart is kept in your account.',
        action: 'Log In',
        onAction: () => context.go(AppRoutes.login),
      );
    }
    if (d == null) {
      if (cart.error != null) return ErrorView.of(cart.error!, onRetry: cart.load);
      return const LoadingView();
    }
    if (d.isEmpty) {
      return EmptyState(
        icon: Icons.shopping_cart_outlined,
        title: 'Your cart is empty',
        message: 'Browse our courses and add the ones you like.',
        action: 'Explore Courses',
        onAction: () => context.go(AppRoutes.courseList),
      );
    }
    return RefreshIndicator(
      onRefresh: cart.load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (cart.loading || _busy) const LinearProgressIndicator(minHeight: 2),
          for (final item in d.items) _CartLineTile(item, onRemove: () => _run(() => cart.remove(item.id))),
          const SizedBox(height: 4),
          if (d.coupon == null)
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _coupon,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      hintText: 'Coupon code',
                      prefixIcon: Icon(Icons.local_offer_outlined),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: _busy
                      ? null
                      : () => _run(() async {
                            final err = await cart.applyCoupon(_coupon.text);
                            return err ?? 'Coupon applied!';
                          }),
                  child: const Text('Apply'),
                ),
              ],
            )
          else
            AppCard(
              color: AppColors.mint,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_rounded, color: AppColors.green),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                        '${d.coupon} applied (${d.couponPercent.toStringAsFixed(d.couponPercent % 1 == 0 ? 0 : 1)}% off courses)'),
                  ),
                  TextButton(
                    onPressed: _busy ? null : () => _run(() async {
                      await cart.removeCoupon();
                      return null;
                    }),
                    child: const Text('Remove'),
                  ),
                ],
              ),
            ),
          if (d.offeredTrainings.isNotEmpty) ...[
            const SectionHeader('Add live training', padding: EdgeInsets.fromLTRB(0, 16, 0, 8)),
            for (final t in d.offeredTrainings)
              TrainingTick(
                t,
                value: cart.trainingIds.contains(t.id),
                onChanged: _busy ? null : (_) => _run(() async {
                  await cart.toggleTraining(t.id);
                  return null;
                }),
              ),
          ],
          const SizedBox(height: 16),
          CartTotals(d),
          if (d.giftAllowed) ...[
            const SizedBox(height: 8),
            Center(
              child: TextButton.icon(
                onPressed: () => context.go(AppRoutes.checkout, cart.checkoutRequest(gift: true)),
                icon: const Icon(Icons.card_giftcard_rounded),
                label: const Text('Gift these courses'),
              ),
            ),
          ],
          if (d.suggestions.isNotEmpty) ...[
            const SectionHeader('You may also like', padding: EdgeInsets.fromLTRB(0, 10, 0, 10)),
            for (final s in d.suggestions)
              _CartLineTile(s, onTap: () => context.go(AppRoutes.courseDetails, _course(s))),
          ],
        ],
      ),
    );
  }
}

class _CartLineTile extends StatelessWidget {
  final CartLine line;
  final VoidCallback? onRemove;
  final VoidCallback? onTap;
  const _CartLineTile(this.line, {this.onRemove, this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(10),
      margin: const EdgeInsets.only(bottom: 12),
      onTap: onTap ?? () => context.go(AppRoutes.courseDetails, _course(line)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: NetImage(line.thumbnail, width: 88, height: 60),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(line.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                if (line.instructor.isNotEmpty)
                  Text(line.instructor,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  children: [
                    Text(line.priceText,
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: line.isFree ? AppColors.green : AppColors.primary)),
                    if (line.oldPriceText != null)
                      Text(line.oldPriceText!,
                          style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.muted,
                              decoration: TextDecoration.lineThrough)),
                  ],
                ),
              ],
            ),
          ),
          if (onRemove != null)
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: 'Remove',
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.red),
              onPressed: onRemove,
            ),
        ],
      ),
    );
  }
}

/// A checkout training with a tick (cart, voucher checkout).
class TrainingTick extends StatelessWidget {
  final CheckoutTraining training;
  final bool value;
  final ValueChanged<bool?>? onChanged;
  const TrainingTick(this.training, {super.key, required this.value, this.onChanged});

  @override
  Widget build(BuildContext context) {
    final t = training;
    return AppCard(
      margin: const EdgeInsets.only(bottom: 8),
      color: value ? AppColors.lavender : null,
      padding: EdgeInsets.zero,
      child: CheckboxListTile(
        value: value,
        onChanged: onChanged,
        controlAffinity: ListTileControlAffinity.leading,
        title: Text(t.title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
        subtitle: Text(
          [
            if (t.info.isNotEmpty) t.info,
            t.oldPriceText == null ? t.priceText : '${t.priceText} (was ${t.oldPriceText})',
          ].join('\n'),
          style: const TextStyle(fontSize: 12),
        ),
      ),
    );
  }
}

/// Subtotal, coupon, tax, total of a cart (from the server).
class CartTotals extends StatelessWidget {
  final CartData d;
  const CartTotals(this.d, {super.key});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        children: [
          InfoRow('Subtotal', d.subtotalText),
          if (d.couponDiscount > 0)
            InfoRow('Coupon discount', '- ${d.couponDiscountText}', valueColor: AppColors.green),
          if (d.tax > 0)
            InfoRow('Tax (${d.taxRate.toStringAsFixed(d.taxRate % 1 == 0 ? 0 : 1)}%)', d.taxText),
          const Divider(),
          InfoRow('Total', d.payableText, bold: true, valueColor: AppColors.primary),
        ],
      ),
    );
  }
}

/// F18 – Checkout. Argument: a [CheckoutRequest] (cart, gift, voucher,
/// training, booking payment, voucher offer) or an [OrderData] already made
/// (exam / NCTA booking). A visitor fills the guest form (admin: Guest checkout).
class CheckoutView extends StatefulWidget {
  final Object? args;
  const CheckoutView({super.key, this.args});

  @override
  State<CheckoutView> createState() => _CheckoutViewState();
}

class _CheckoutViewState extends State<CheckoutView> {
  final _repo = CheckoutRepository.instance;
  late final CheckoutRequest? _request;
  OrderData? _order;
  bool _loading = false;
  ApiException? _error;
  Map<String, List<String>> _fieldErrors = const {};

  // forms
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _giftEmail = TextEditingController();
  final _giftName = TextEditingController();
  final _giftMessage = TextEditingController();
  String? _gateway;

  // a guest gets an account: the terms come first
  bool _terms = false;
  bool _termsError = false;

  // voucher checkout: trainings that can be added
  VoucherCheckout? _voucher;
  final Set<int> _voucherTrainings = {};

  bool get _guest => !AuthController.instance.isLoggedIn;

  @override
  void initState() {
    super.initState();
    final a = widget.args;
    _request = a is CheckoutRequest ? a : (a is OrderData ? null : CheckoutRequest.cart());
    if (a is OrderData) {
      _order = a;
      _gateway = a.gateway ?? PaymentRules.methods(a.methods).firstOrNull?.identifier;
    } else {
      final methods = PaymentRules.named(AppSettingsController.instance.settings.paymentMethods);
      _gateway = methods.firstOrNull?.$1;
      if (!_needsForm) _start();
      if (_request?.type == 'voucher') _loadVoucher();
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _address, _giftEmail, _giftName, _giftMessage]) {
      c.dispose();
    }
    super.dispose();
  }

  /// A form comes first: guest details, gift details, voucher trainings.
  bool get _needsForm {
    final r = _request;
    if (r == null) return false;
    if (_guest && (r.type == 'cart' || r.type == 'training')) return true;
    if (r.gift) return true;
    if (r.type == 'voucher') return true; // trainings / review first
    return false;
  }

  Future<void> _loadVoucher() async {
    try {
      final v = await _repo.voucherOptions(_request!.fields['voucher_id'] as int);
      if (mounted) setState(() => _voucher = v);
    } on ApiException catch (_) {
      if (mounted) setState(() => _voucher = VoucherCheckout(voucherId: _request!.fields['voucher_id'] as int));
    }
  }

  Future<void> _start() async {
    final r = _request!;
    if (_guest && _needsForm && !_terms) {
      setState(() => _termsError = true);
      showSnack(context, TermsCheck.required);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _fieldErrors = const {};
    });
    try {
      if (_guest) {
        await _guestCheckout(r);
        return;
      }
      final order = await _repo.start(r, extra: {
        if (_gateway != null) 'gateway': _gateway,
        if (r.gift) ...{
          'gift_email': _giftEmail.text.trim(),
          'gift_name': _giftName.text.trim(),
          'gift_message': _giftMessage.text.trim(),
        },
        if (r.type == 'voucher' && _voucherTrainings.isNotEmpty) 'training_ids': _voucherTrainings.toList(),
      });
      if (!mounted) return;
      if (order == null) {
        // 100 % voucher offer: given at once
        _showResult(const PaymentResult('paid', message: 'Your voucher has been added to My Vouchers.'));
        return;
      }
      setState(() {
        _order = order;
        _gateway = order.gateway ?? _gateway ?? PaymentRules.methods(order.methods).firstOrNull?.identifier;
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _fieldErrors = e.errors;
        });
        if (_needsForm) showSnack(context, e.message);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _guestCheckout(CheckoutRequest r) async {
    final cart = CartController.instance;
    final res = await _repo.guestCheckout(
      {
        'name': _name.text.trim(),
        'email': _email.text.trim(),
        'phone': _phone.text.trim(),
        'address': _address.text.trim(),
        'gateway': _gateway,
        if (r.type == 'training') ...r.fields,
      },
      r.type == 'cart' ? cart.guestIds : const [],
      coupon: r.type == 'cart' ? cart.coupon : null,
    );
    // the new account is logged in (the website logs it in too)
    if (res.token != null && res.user != null) {
      await AuthController.instance.useToken(res.token!, res.user!);
    }
    if (r.type == 'cart') await cart.afterOrder(clearGuest: true);
    if (!mounted) return;
    if (res.completed || res.order == null) {
      _showResult(PaymentResult('paid', message: res.message));
      return;
    }
    showSnack(context, res.message);
    setState(() {
      _order = res.order;
      _gateway = res.order!.gateway ?? _gateway;
    });
  }

  void _showResult(PaymentResult r) {
    CartController.instance.afterOrder();
    Navigator.of(context).pushReplacementNamed(AppRoutes.paymentResult, arguments: r);
  }

  @override
  Widget build(BuildContext context) {
    final title = _request?.title ?? 'Checkout';
    final Widget body;
    if (_order != null) {
      body = OrderPayPanel(
        order: _order!,
        initialGateway: _gateway,
        onDone: _showResult,
      );
    } else if (_needsForm && !_loading) {
      body = _form();
    } else if (_loading) {
      body = const LoadingView(message: 'Preparing your order…');
    } else if (_error != null) {
      body = ErrorView.of(_error!, onRetry: _start);
    } else {
      body = const LoadingView();
    }
    return Scaffold(appBar: AppBar(title: Text(title)), body: body);
  }

  String? _err(String field) {
    final l = _fieldErrors[field];
    return l == null || l.isEmpty ? null : l.first;
  }

  Widget _form() {
    final r = _request!;
    final cart = CartController.instance;
    final methods = PaymentRules.named(AppSettingsController.instance.settings.paymentMethods);
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (r.type == 'cart' && cart.data != null && !cart.data!.isEmpty) ...[
                const _Heading('Order items'),
                for (final i in cart.data!.items)
                  InfoRow(i.title, i.priceText),
                const SizedBox(height: 8),
                CartTotals(cart.data!),
              ],
              if (r.type == 'voucher') ..._voucherForm(),
              if (r.gift) ...[
                const SizedBox(height: 14),
                const AppCard(
                  color: AppColors.lavender,
                  child: Row(
                    children: [
                      Icon(Icons.card_giftcard_rounded, color: AppColors.purple, size: 32),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                            'The courses go to the recipient\'s account. The recipient must already have an account; courses they own are skipped.',
                            style: TextStyle(fontSize: 13)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                LabeledField('Recipient email',
                    controller: _giftEmail,
                    hint: 'friend@example.com',
                    keyboard: TextInputType.emailAddress,
                    errorText: _err('gift_email') ?? _err('gifted_user_email')),
                LabeledField('Recipient name (optional)', controller: _giftName, hint: 'Friend\'s name'),
                LabeledField('Message (optional)', controller: _giftMessage, hint: 'Happy learning!', maxLines: 3),
              ],
              if (_guest) ...[
                const SizedBox(height: 14),
                const _Heading('Your details'),
                const Text('We will create your account and email the login details with the order.',
                    style: TextStyle(fontSize: 12.5, color: AppColors.text)),
                const SizedBox(height: 10),
                LabeledField('Full name', controller: _name, hint: 'Your name', errorText: _err('name')),
                LabeledField('Email',
                    controller: _email,
                    hint: 'you@example.com',
                    keyboard: TextInputType.emailAddress,
                    errorText: _err('email')),
                LabeledField('Phone',
                    controller: _phone,
                    hint: '+92 300 1234567',
                    keyboard: TextInputType.phone,
                    errorText: _err('phone')),
                LabeledField('Address', controller: _address, hint: 'Street, city, country', errorText: _err('address')),
                TermsCheck(
                  value: _terms,
                  error: _termsError ? TermsCheck.required : null,
                  onChanged: (v) => setState(() {
                    _terms = v;
                    if (v) _termsError = false;
                  }),
                ),
                TextButton(
                  onPressed: () => context.go(AppRoutes.login),
                  child: const Text('Already have an account? Log in'),
                ),
                const _Heading('Payment method'),
                if (methods.isEmpty)
                  const Text(PaymentRules.unavailable,
                      style: TextStyle(color: AppColors.red))
                else
                  RadioGroup<String>(
                    groupValue: _gateway,
                    onChanged: (v) => setState(() => _gateway = v),
                    child: Column(
                      children: [
                        for (final m in methods)
                          RadioListTile<String>(
                            contentPadding: EdgeInsets.zero,
                            value: m.$1,
                            title: Text(m.$2),
                            secondary: Icon(_methodIcon(m.$1), color: AppColors.primary),
                          ),
                      ],
                    ),
                  ),
                if (_err('gateway') != null)
                  Text(_err('gateway')!, style: const TextStyle(color: AppColors.red, fontSize: 12)),
              ],
            ],
          ),
        ),
        BottomActionBar(
          child: ElevatedButton(
            onPressed: _loading || (_guest && methods.isEmpty) ? null : _start,
            child: Text(_guest ? 'Create account & continue' : 'Continue to payment'),
          ),
        ),
      ],
    );
  }

  List<Widget> _voucherForm() {
    final v = _voucher;
    final qty = _request!.fields['quantity'] ?? 1;
    return [
      const _Heading('Exam voucher'),
      AppCard(
        child: Column(
          children: [
            InfoRow(v?.title.isNotEmpty == true ? v!.title : _request.title, v?.priceText ?? ''),
            InfoRow('Quantity', '$qty'),
          ],
        ),
      ),
      if (v == null)
        const Padding(padding: EdgeInsets.all(12), child: LinearProgressIndicator(minHeight: 2))
      else if (v.trainings.isNotEmpty) ...[
        const SizedBox(height: 14),
        const _Heading('Add live training (optional)'),
        for (final t in v.trainings)
          TrainingTick(t,
              value: _voucherTrainings.contains(t.id),
              onChanged: (_) => setState(() => _voucherTrainings.contains(t.id)
                  ? _voucherTrainings.remove(t.id)
                  : _voucherTrainings.add(t.id))),
      ],
      const SizedBox(height: 8),
      const Text('The total is worked out on the next step.',
          style: TextStyle(fontSize: 12, color: AppColors.muted)),
    ];
  }
}

IconData _methodIcon(String identifier) => switch (identifier) {
      'offline' => Icons.account_balance_rounded,
      'paypal' => Icons.account_balance_wallet_rounded,
      'applepay' => Icons.apple_rounded,
      'googleplay' => Icons.shop_rounded,
      'appstore' => Icons.apple_rounded,
      _ => Icons.credit_card_rounded,
    };

class _Heading extends StatelessWidget {
  final String text;
  const _Heading(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      );
}

/// The order made on the server: items, totals, payment method, then the
/// website's payment page (online) or the receipt upload (offline).
class OrderPayPanel extends StatefulWidget {
  final OrderData order;
  final String? initialGateway;
  final ValueChanged<PaymentResult> onDone;
  const OrderPayPanel({super.key, required this.order, required this.onDone, this.initialGateway});

  @override
  State<OrderPayPanel> createState() => _OrderPayPanelState();
}

class _OrderPayPanelState extends State<OrderPayPanel> {
  late OrderData _order = widget.order;
  late String? _gateway = _pickInitial();
  UploadFile? _receipt;
  String? _receiptError;
  bool _busy = false;

  String? _pickInitial() {
    final g = widget.initialGateway;
    if (g != null && _methods.any((m) => m.identifier == g)) return g;
    return _methods.firstOrNull?.identifier;
  }

  List<PayMethod> get _methods => PaymentRules.methods(_order.methods);

  PayMethod? get _method => _methods.where((m) => m.identifier == _gateway).firstOrNull;

  Future<void> _pickReceipt() async {
    final m = _method;
    if (m == null) return;
    final f = await UploadPicker.pick(context,
        types: m.receiptTypes.isEmpty ? const ['jpg', 'jpeg', 'png', 'pdf'] : m.receiptTypes,
        maxKb: m.receiptMaxKb > 0 ? m.receiptMaxKb : 3072);
    if (f != null && mounted) {
      setState(() {
        _receipt = f;
        _receiptError = null;
      });
    }
  }

  Future<void> _pay() async {
    final m = _method;
    if (m == null) {
      showSnack(context, 'Please choose a payment method.');
      return;
    }
    if (m.isOffline && _receipt == null) {
      setState(() => _receiptError = 'Please upload your payment receipt.');
      return;
    }
    setState(() => _busy = true);
    try {
      if (m.isGooglePlay) {
        await _payWithGooglePlay(m);
        return;
      }
      if (m.isAppStore) {
        await _payWithAppStore(m);
        return;
      }
      if (m.isOffline) {
        final (msg, order) = await CheckoutRepository.instance.sendReceipt(_order.ref, _receipt!);
        widget.onDone(PaymentResult('pending', order: order, message: msg, method: m.title));
        return;
      }
      final after = await PaymentFlow.pay(context, _order, m.identifier);
      if (!mounted) return;
      setState(() => _order = after);
      if (after.isPaid || after.isPending) {
        widget.onDone(PaymentResult(after.status, order: after, method: m.title));
      } else {
        showSnack(context, 'The payment was not completed. You can try again.');
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == 'order_expired') {
        showSnack(context, e.message);
        Navigator.of(context).pop();
        return;
      }
      setState(() => _receiptError = e.field('receipt'));
      showSnack(context, e.message);
      // already paid / sent: show where it stands
      if (e.code == 'order_paid' || e.code == 'order_pending' || e.code == 'order_sent') {
        final o = await CheckoutRepository.instance.order(_order.ref);
        widget.onDone(PaymentResult(o.status, order: o));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Google Play Billing: buy the order's Play product, the server verifies it.
  Future<void> _payWithGooglePlay(PayMethod m) async {
    final r = await GooglePlayCheckout.instance.pay(_order);
    if (!mounted) return;
    if (r.order != null) setState(() => _order = r.order!);
    if (r.paid) {
      widget.onDone(PaymentResult('paid', order: r.order, method: m.title));
      return;
    }
    setState(() => _busy = false); // no spinner behind the message
    if (r.pending) {
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Payment pending'),
          content: Text(r.message),
          actions: [ElevatedButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
        ),
      );
      return;
    }
    if (r.code == 'canceled') {
      showSnack(context, r.message);
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Google Play payment'),
        content: Text(r.message),
        actions: [ElevatedButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
      ),
    );
  }

  /// Apple In-App Purchase: buy the order's Apple product, the server verifies it.
  Future<void> _payWithAppStore(PayMethod m) async {
    final r = await AppStoreCheckout.instance.pay(_order);
    if (!mounted) return;
    if (r.order != null) setState(() => _order = r.order!);
    if (r.paid) {
      widget.onDone(PaymentResult('paid', order: r.order, method: m.title));
      return;
    }
    setState(() => _busy = false); // no spinner behind the message
    if (r.code == 'canceled') {
      showSnack(context, r.message);
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(r.pending ? 'Payment pending' : 'App Store payment'),
        content: Text(r.message),
        actions: [ElevatedButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
      ),
    );
  }

  Future<void> _check() async {
    setState(() => _busy = true);
    try {
      // Google Play: a purchase of this order that was paid but not verified yet
      if (_method?.isGooglePlay == true) {
        final r = await GooglePlayCheckout.instance.recover(_order);
        if (!mounted) return;
        if (r != null && r.paid) {
          setState(() => _order = r.order!);
          widget.onDone(PaymentResult('paid', order: r.order, method: _method?.title));
          return;
        }
        if (r != null && r.pending) {
          showSnack(context, r.message);
          return;
        }
      }
      // App Store: an unfinished transaction of this order (paid, not verified yet)
      if (_method?.isAppStore == true) {
        final r = await AppStoreCheckout.instance.recover(_order);
        if (!mounted) return;
        if (r != null && r.paid) {
          setState(() => _order = r.order!);
          widget.onDone(PaymentResult('paid', order: r.order, method: _method?.title));
          return;
        }
        if (r != null && r.message.isNotEmpty) {
          showSnack(context, r.message);
          return;
        }
      }
      final o = await CheckoutRepository.instance.order(_order.ref);
      if (!mounted) return;
      setState(() => _order = o);
      if (o.isPaid || o.isPending) {
        widget.onDone(PaymentResult(o.status, order: o));
      } else {
        showSnack(context, 'Not paid yet.');
      }
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = _order;
    final m = _method;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const _Heading('Order items'),
              for (final i in o.items) _OrderItemTile(i),
              if (o.giftTo != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.card_giftcard_rounded, color: AppColors.purple, size: 18),
                      const SizedBox(width: 6),
                      Expanded(child: Text('Gift to ${o.giftTo}', style: const TextStyle(fontSize: 13))),
                    ],
                  ),
                ),
              AppCard(
                child: Column(
                  children: [
                    if (o.coupon != null && o.couponDiscountText != null)
                      InfoRow('Coupon ${o.coupon}', '- ${o.couponDiscountText}', valueColor: AppColors.green),
                    if (o.tax > 0) InfoRow('Tax', o.taxText),
                    InfoRow('Total', o.payableText, bold: true, valueColor: AppColors.primary),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const _Heading('Payment method'),
              if (_methods.isEmpty)
                const Text(PaymentRules.unavailable,
                    style: TextStyle(color: AppColors.red))
              else
                RadioGroup<String>(
                  groupValue: _gateway,
                  onChanged: (v) => setState(() {
                    _gateway = v;
                    _receiptError = null;
                  }),
                  child: Column(
                    children: [
                      for (final pm in _methods)
                        AppCard(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: EdgeInsets.zero,
                          onTap: () => setState(() => _gateway = pm.identifier),
                          child: RadioListTile<String>(
                            value: pm.identifier,
                            title: Text(pm.isOffline ? '${pm.title} (bank transfer)' : pm.title),
                            secondary: Icon(_methodIcon(pm.identifier), color: AppColors.primary),
                          ),
                        ),
                    ],
                  ),
                ),
              if (m != null && m.isOffline) ...[
                if (m.bankInformation.isNotEmpty)
                  AppCard(
                    color: AppColors.lightBlue,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Bank details', style: TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        SelectableText(m.bankInformation, style: const TextStyle(height: 1.5)),
                      ],
                    ),
                  ),
                const SizedBox(height: 12),
                UploadBox(
                  title: 'Upload payment receipt',
                  hint: '${m.receiptTypes.map((e) => e.toUpperCase()).join(', ')} · max ${(m.receiptMaxKb / 1024).toStringAsFixed(0)} MB',
                  fileName: _receipt == null ? null : UploadPicker.label(_receipt!),
                  onTap: _pickReceipt,
                ),
                if (_receiptError != null)
                  Text(_receiptError!, style: const TextStyle(color: AppColors.red, fontSize: 12)),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.lock_rounded, size: 16, color: AppColors.green),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                        PaymentRules.googlePlayOnly || (m != null && m.isGooglePlay)
                            ? 'Secure payment with Google Play.'
                            : m != null && m.isAppStore
                                ? 'Secure payment with your Apple ID (App Store).'
                                : 'Secure payment on the website\'s own payment page.',
                        style: const TextStyle(fontSize: 12, color: AppColors.text)),
                  ),
                ],
              ),
              Center(
                child: TextButton(
                  onPressed: _busy ? null : _check,
                  child: const Text('Already paid? Check status'),
                ),
              ),
            ],
          ),
        ),
        BottomActionBar(
          child: ElevatedButton(
            onPressed: _busy || _methods.isEmpty ? null : _pay,
            child: _busy
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4))
                : Text(m != null && m.isOffline
                    ? 'Submit Receipt'
                    : m != null && m.isGooglePlay
                        ? 'Pay ${o.payableText} with Google Play'
                        : m != null && m.isAppStore
                            ? 'Pay ${o.payableText} with App Store'
                            : 'Pay ${o.payableText}'),
          ),
        ),
      ],
    );
  }
}

class _OrderItemTile extends StatelessWidget {
  final OrderItem item;
  const _OrderItemTile(this.item);

  @override
  Widget build(BuildContext context) {
    final icon = switch (item.type) {
      'training' => Icons.co_present_rounded,
      'voucher' => Icons.confirmation_number_rounded,
      'exam_booking' || 'ncta_booking' => Icons.event_available_rounded,
      _ => Icons.play_lesson_rounded,
    };
    return AppCard(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (item.image != null && NetImage.isUrl(item.image))
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: NetImage(item.image, width: 64, height: 44),
            )
          else
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: AppColors.lightBlue, borderRadius: BorderRadius.circular(8)),
              child: Icon(icon, color: AppColors.primary),
            ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.quantity > 1 ? '${item.title} × ${item.quantity}' : item.title,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                if (item.subtitle.isNotEmpty)
                  Text(item.subtitle, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(item.priceText, style: const TextStyle(fontWeight: FontWeight.w700)),
              if (item.oldPriceText != null)
                Text(item.oldPriceText!,
                    style: const TextStyle(
                        fontSize: 11.5, color: AppColors.muted, decoration: TextDecoration.lineThrough)),
            ],
          ),
        ],
      ),
    );
  }
}

/// After an exam / NCTA booking was sent: a guest is logged in with the new
/// account, then the payment (checkout) or, without a fee, the result page.
Future<void> openBookingResult(BuildContext context, CheckoutResult res) async {
  if (res.token != null && res.user != null) {
    await AuthController.instance.useToken(res.token!, res.user!);
  }
  if (!context.mounted) return;
  final nav = Navigator.of(context);
  if (res.order == null) {
    nav.pushReplacementNamed(AppRoutes.paymentResult,
        arguments: PaymentResult('paid', message: res.message));
    return;
  }
  showSnack(context, res.message);
  nav.pushReplacementNamed(AppRoutes.checkout, arguments: res.order);
}

/// Argument of F19: paid / pending (offline receipt sent) / failed.
class PaymentResult {
  final String status;
  final OrderData? order;
  final String? message;
  final String? method;
  const PaymentResult(this.status, {this.order, this.message, this.method});
}

/// F19 – Payment result.
class PaymentResultView extends StatelessWidget {
  final PaymentResult result;
  const PaymentResultView({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final o = result.order;
    final (icon, color, title, msg) = switch (result.status) {
      'pending' => (
          Icons.hourglass_top_rounded,
          AppColors.orange,
          'Receipt received',
          'We will confirm your payment after we check it. You will get an email when it is approved.',
        ),
      'failed' || 'unpaid' || 'cancelled' => (
          Icons.cancel_rounded,
          AppColors.red,
          'Payment not completed',
          'Your payment was cancelled or failed. Please try again or contact support.',
        ),
      _ => (
          Icons.check_circle_rounded,
          AppColors.green,
          'Payment successful!',
          'Thank you for your order. A confirmation email has been sent to you.',
        ),
    };
    final ok = result.status == 'paid' || result.status == 'pending';
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: _FillOrScroll(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
                child: Icon(icon, color: color, size: 72),
              ),
              const SizedBox(height: 20),
              Text(title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(
                (result.message?.isNotEmpty ?? false) ? result.message! : msg,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.text, height: 1.5),
              ),
              const SizedBox(height: 20),
              if (o != null && ok)
                AppCard(
                  child: Column(
                    children: [
                      for (final i in o.items.take(4)) InfoRow(i.title, i.priceText),
                      if (o.items.length > 4) InfoRow('+ ${o.items.length - 4} more', ''),
                      const Divider(),
                      InfoRow('Total', o.payableText, bold: true),
                      if (result.method != null) InfoRow('Payment', result.method!),
                    ],
                  ),
                ),
              const Spacer(),
              if (ok && o != null) ...[
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      context.goShell();
                      context.go(o.isVoucher
                          ? AppRoutes.myVouchers
                          : o.isBooking
                              ? AppRoutes.examBookings
                              : AppRoutes.myCourses);
                    },
                    child: Text(o.isVoucher
                        ? 'My Vouchers'
                        : o.isBooking
                            ? 'My Bookings'
                            : 'Go to My Learning'),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              if (!ok)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Try Again'),
                  ),
                ),
              TextButton(
                onPressed: () => context.goShell(),
                child: const Text('Back to Home'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A Column with Spacers that fills the screen when there is room and
/// scrolls when there is not (small phones, landscape, large font).
class _FillOrScroll extends StatelessWidget {
  final EdgeInsetsGeometry padding;
  final Widget child;
  const _FillOrScroll({required this.padding, required this.child});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        padding: padding,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight - padding.vertical),
          child: IntrinsicHeight(child: child),
        ),
      ),
    );
  }
}
