import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lms_mobile_app/core/network/api_client.dart';
import 'package:lms_mobile_app/core/payments/app_store_billing.dart';
import 'package:lms_mobile_app/core/theme/app_theme.dart';
import 'package:lms_mobile_app/models/checkout_models.dart';
import 'package:lms_mobile_app/views/public/cart_checkout_views.dart';
import 'package:material_ui/material_ui.dart';

/// Apple In-App Purchase on a fake /api/v1 server (same JSON as
/// Api/V1/AppStoreController) and a fake App Store.
const token = '3f2c1a9e-4b7d-5c11-9a0e-112233445566';

class FakeAppleStore implements AppleStore {
  bool available = true;
  Set<String> products = {'lms_34000'};
  AppleBuyResult answer = const AppleBuyResult(AppleBuyStatus.purchased, transactionId: '2000000001');
  List<AppleOpenPurchase> open = [];
  final bought = <String>[]; // "product/token"
  final finished = <String>[];

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<bool> hasProduct(String productId) async => products.contains(productId);

  @override
  Future<AppleBuyResult> buy(String productId, String accountToken) async {
    bought.add('$productId/$accountToken');
    return answer;
  }

  @override
  Future<List<AppleOpenPurchase>> unfinished() async => open;

  @override
  Future<void> finish(String transactionId) async => finished.add(transactionId);
}

void main() {
  final calls = <String>[];
  final bodies = <Map<String, dynamic>>[];
  final headers = <String>[];
  late FakeAppleStore store;
  var verifyAnswer = 'paid'; // paid | invalid | unreachable | already
  var productAnswer = 'ok'; // ok | off

  http.Response json(Object? data, {int status = 200, String message = 'OK', String? code}) => http.Response(
        jsonEncode({'success': status < 300, 'message': message, 'data': data, 'code': ?code}),
        status,
        headers: {'content-type': 'application/json'},
      );

  Map<String, dynamic> order(String ref, {String status = 'unpaid'}) => {
        'order_ref': ref,
        'type': 'cart',
        'items': [
          {'id': 5, 'type': 'course', 'title': 'CompTIA A+', 'price_text': '\$340'},
        ],
        'payable': 340,
        'payable_text': '\$340',
        'currency': 'USD',
        'methods': [
          {'identifier': 'appstore', 'title': 'Apple In-App Purchase', 'is_app_store': true},
        ],
        'status': status,
      };

  setUp(() {
    calls.clear();
    bodies.clear();
    headers.clear();
    verifyAnswer = 'paid';
    productAnswer = 'ok';
    store = FakeAppleStore();
    AppStoreCheckout.debugStore = store;
    ApiClient.instance.httpClient = MockClient((req) async {
      final p = req.url.path;
      calls.add('${req.method} $p');
      headers.add(req.headers['X-App-Platform'] ?? '');
      if (req.body.isNotEmpty) bodies.add(jsonDecode(req.body) as Map<String, dynamic>);
      final ref = RegExp(r'/orders/([^/]+)').firstMatch(p)?.group(1) ?? '';
      if (p.endsWith('/app-store') && req.method == 'GET') {
        if (productAnswer == 'off') {
          return json(null, status: 422, message: 'Apple In-App Purchase is not available.', code: 'app_store_off');
        }
        return json({'product_id': 'lms_34000', 'account_token': token, 'amount': 340, 'amount_text': '\$340', 'currency': 'USD'});
      }
      if (p.endsWith('/app-store/verify')) {
        return switch (verifyAnswer) {
          'invalid' => json(null, status: 422, message: 'This purchase belongs to another order.', code: 'purchase_invalid'),
          'unreachable' => json(null, status: 503, message: 'The App Store could not be reached.', code: 'store_unreachable'),
          'already' => json(null, status: 422, message: 'This order is already paid.', code: 'order_paid'),
          _ => json(order(ref, status: 'paid'), message: 'Payment completed.'),
        };
      }
      if (p.contains('/checkout/orders/')) return json(order(ref, status: verifyAnswer == 'already' ? 'paid' : 'unpaid'));
      return json(null, status: 404, message: 'Not found.');
    });
  });

  tearDown(() {
    AppStoreCheckout.debugStore = null;
    debugDefaultTargetPlatformOverride = null;
  });

  final o = OrderData.fromJson(order('ABC123'));

  test('JSON: App Store method + product', () {
    expect(o.methods.single.isAppStore, isTrue);
    expect(o.methods.single.isGooglePlay, isFalse);
    expect(PayMethod.fromJson({'identifier': 'appstore'}).isAppStore, isTrue);
    expect(PayMethod.fromJson({'identifier': 'applepay'}).isAppStore, isFalse); // Apple Pay = website gateway
    final a = AppStoreProduct.fromJson({'product_id': 'lms_12000', 'account_token': token, 'amount': 120, 'amount_text': '\$120'});
    expect((a.productId, a.accountToken, a.amount, a.amountText), ('lms_12000', token, 120.0, '\$120'));
  });

  test('X-App-Platform header tells the server which phone this is', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(ApiClient.platform, 'ios');
    await AppStoreCheckout.instance.pay(o);
    expect(headers.toSet(), {'ios'});
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(ApiClient.platform, 'android');
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    expect(ApiClient.platform, 'macos');
  });

  test('pay: product → App Store (order token) → verify → paid → transaction finished', () async {
    final r = await AppStoreCheckout.instance.pay(o);
    expect(r.paid, isTrue);
    expect(store.bought, ['lms_34000/$token']);
    expect(calls, ['GET /api/v1/checkout/orders/ABC123/app-store', 'POST /api/v1/checkout/orders/ABC123/app-store/verify']);
    expect(bodies.single, {'product_id': 'lms_34000', 'transaction_id': '2000000001'});
    expect(store.finished, ['2000000001']);
  });

  test('price not set up in App Store Connect → message, nothing bought', () async {
    store.products = {};
    final r = await AppStoreCheckout.instance.pay(o);
    expect(r.code, 'product_not_found');
    expect(r.message, contains('lms_34000'));
    expect(store.bought, isEmpty);
  });

  test('cancelled / pending (Ask to Buy) / purchases not allowed / store error: never finished', () async {
    store.answer = const AppleBuyResult(AppleBuyStatus.canceled);
    expect((await AppStoreCheckout.instance.pay(o)).code, 'canceled');

    store.answer = const AppleBuyResult(AppleBuyStatus.pending);
    final pending = await AppStoreCheckout.instance.pay(o);
    expect((pending.pending, pending.paid), (true, false));

    store.answer = const AppleBuyResult(AppleBuyStatus.error);
    expect((await AppStoreCheckout.instance.pay(o)).code, 'store_error');

    store.available = false;
    expect((await AppStoreCheckout.instance.pay(o)).code, 'store_unavailable');
    expect(calls.where((c) => c.endsWith('/verify')), isEmpty);
    expect(store.finished, isEmpty);
  });

  test('server answers: not this order, App Store unreachable, already paid, off', () async {
    verifyAnswer = 'invalid';
    final bad = await AppStoreCheckout.instance.pay(o);
    expect((bad.paid, bad.code), (false, 'purchase_invalid'));
    verifyAnswer = 'unreachable';
    expect((await AppStoreCheckout.instance.pay(o)).message, contains('Check status'));
    expect(store.finished, isEmpty); // not verified = stays open for "Check status"

    verifyAnswer = 'already';
    final already = await AppStoreCheckout.instance.pay(o);
    expect(already.paid, isTrue);
    expect(store.finished, ['2000000001']);

    productAnswer = 'off';
    await expectLater(AppStoreCheckout.instance.pay(o),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', 'app_store_off')));
  });

  test('paid earlier but not verified (no internet): finished without buying again', () async {
    store.open = [
      const AppleOpenPurchase(productId: 'lms_34000', transactionId: '2000000099', accountToken: '00000000-0000-5000-8000-000000000000'),
      const AppleOpenPurchase(productId: 'lms_34000', transactionId: '2000000042', accountToken: token),
    ];
    final r = await AppStoreCheckout.instance.pay(o);
    expect(r.paid, isTrue);
    expect(store.bought, isEmpty);
    expect(bodies.single['transaction_id'], '2000000042');
    expect(store.finished, ['2000000042']);

    // "Already paid? Check status" (asks the server for the token first)
    bodies.clear();
    expect((await AppStoreCheckout.instance.recover(o))!.paid, isTrue);
    expect(bodies.single['transaction_id'], '2000000042');
    // nothing open → null
    store.open = [];
    expect(await AppStoreCheckout.instance.recover(o), isNull);
  });

  testWidgets('checkout: App Store button → paid result', (t) async {
    PaymentResult? done;
    await t.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: OrderPayPanel(order: o, onDone: (r) => done = r)),
    ));
    expect(find.text('Apple In-App Purchase'), findsOneWidget);
    expect(find.text('Secure payment with your Apple ID (App Store).'), findsOneWidget);
    await t.tap(find.text('Pay \$340 with App Store'));
    await t.pumpAndSettle();
    expect(done?.status, 'paid');
    expect(store.bought, ['lms_34000/$token']);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('checkout with App Store fits small phones and a large font', (t) async {
    for (final (size, scale) in [(const Size(320, 568), 1.0), (const Size(360, 740), 1.3), (const Size(740, 360), 1.0)]) {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      await t.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        home: MediaQuery(
          data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
          child: Scaffold(body: OrderPayPanel(order: o, onDone: (_) {})),
        ),
      ));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull, reason: '$size × $scale');
      expect(find.text('Pay \$340 with App Store'), findsOneWidget);
    }
    t.view.reset();
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('checkout: product missing → dialog, stays on the page', (t) async {
    store.products = {};
    PaymentResult? done;
    await t.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: OrderPayPanel(order: o, onDone: (r) => done = r)),
    ));
    await t.tap(find.text('Pay \$340 with App Store'));
    await t.pumpAndSettle();
    expect(find.text('App Store payment'), findsOneWidget);
    expect(find.textContaining('cannot be paid with the App Store yet'), findsOneWidget);
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();
    expect(done, isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
