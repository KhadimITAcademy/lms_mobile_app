import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lms_mobile_app/core/network/api_client.dart';
import 'package:lms_mobile_app/core/payments/google_play_billing.dart';
import 'package:lms_mobile_app/core/theme/app_theme.dart';
import 'package:lms_mobile_app/models/checkout_models.dart';
import 'package:lms_mobile_app/views/public/cart_checkout_views.dart';
import 'package:material_ui/material_ui.dart';

/// Google Play Billing on a fake /api/v1 server (same JSON as
/// Api/V1/GooglePlayController) and a fake Google Play.
class FakePlayStore implements PlayStore {
  bool available = true;
  Set<String> products = {'lms_34000'};
  List<PlayBuyResult> answers = [const PlayBuyResult(PlayBuyStatus.purchased, token: 'tok-1')];
  List<PlayOwnedPurchase> ownedList = [];
  final bought = <String>[]; // "product/account"

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<bool> hasProduct(String productId) async => products.contains(productId);

  @override
  Future<PlayBuyResult> buy(String productId, String accountId) async {
    bought.add('$productId/$accountId');
    return answers.length > 1 ? answers.removeAt(0) : answers.first;
  }

  @override
  Future<List<PlayOwnedPurchase>> owned() async => ownedList;
}

void main() {
  final calls = <String>[];
  final bodies = <Map<String, dynamic>>[];
  late FakePlayStore store;
  var verifyAnswer = 'paid'; // paid | pending | invalid | unreachable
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
          {'identifier': 'googleplay', 'title': 'Google Play Billing', 'is_google_play': true},
        ],
        'status': status,
      };

  setUp(() {
    calls.clear();
    bodies.clear();
    verifyAnswer = 'paid';
    productAnswer = 'ok';
    store = FakePlayStore();
    GooglePlayCheckout.debugStore = store;
    ApiClient.instance.httpClient = MockClient((req) async {
      final p = req.url.path;
      calls.add('${req.method} $p');
      if (req.body.isNotEmpty) bodies.add(jsonDecode(req.body) as Map<String, dynamic>);
      final ref = RegExp(r'/orders/([^/]+)').firstMatch(p)?.group(1) ?? '';
      if (p.endsWith('/google-play') && req.method == 'GET') {
        if (productAnswer == 'off') {
          return json(null, status: 422, message: 'Google Play Billing is not available.', code: 'google_play_off');
        }
        return json({'product_id': 'lms_34000', 'account_id': ref, 'amount': 340, 'amount_text': '\$340', 'currency': 'USD'});
      }
      if (p.endsWith('/google-play/verify')) {
        return switch (verifyAnswer) {
          'pending' => json(null, status: 422, message: 'Pending.', code: 'purchase_pending'),
          'invalid' => json(null, status: 422, message: 'This purchase could not be confirmed.', code: 'purchase_invalid'),
          'unreachable' => json(null, status: 503, message: 'Google Play could not be reached.', code: 'google_unreachable'),
          _ => json(order(ref, status: 'paid'), message: 'Payment completed.'),
        };
      }
      if (p.contains('/checkout/orders/')) return json(order(ref));
      return json(null, status: 404, message: 'Not found.');
    });
  });

  tearDown(() => GooglePlayCheckout.debugStore = null);

  final o = OrderData.fromJson(order('ABC123'));

  test('JSON: Google Play method + product', () {
    expect(o.methods.single.isGooglePlay, isTrue);
    expect(PayMethod.fromJson({'identifier': 'stripe'}).isGooglePlay, isFalse);
    final g = GooglePlayProduct.fromJson({'product_id': 'lms_12000', 'account_id': 'R1', 'amount': 120, 'amount_text': '\$120'});
    expect((g.productId, g.accountId, g.amount, g.amountText), ('lms_12000', 'R1', 120.0, '\$120'));
  });

  test('pay: product → Google Play (order ref as account) → verify → paid', () async {
    final r = await GooglePlayCheckout.instance.pay(o);
    expect(r.paid, isTrue);
    expect(store.bought, ['lms_34000/ABC123']);
    expect(calls, ['GET /api/v1/checkout/orders/ABC123/google-play', 'POST /api/v1/checkout/orders/ABC123/google-play/verify']);
    expect(bodies.single, {'product_id': 'lms_34000', 'purchase_token': 'tok-1'});
  });

  test('price not set up in Play Console → message, nothing bought', () async {
    store.products = {};
    final r = await GooglePlayCheckout.instance.pay(o);
    expect(r.code, 'product_not_found');
    expect(r.message, contains('lms_34000'));
    expect(store.bought, isEmpty);
  });

  test('cancelled / pending / Play missing / Google error', () async {
    store.answers = [const PlayBuyResult(PlayBuyStatus.canceled)];
    expect((await GooglePlayCheckout.instance.pay(o)).code, 'canceled');

    store.answers = [const PlayBuyResult(PlayBuyStatus.pending, token: 'tok-p')];
    final pending = await GooglePlayCheckout.instance.pay(o);
    expect(pending.pending, isTrue);
    expect(pending.paid, isFalse);

    store.answers = [const PlayBuyResult(PlayBuyStatus.error)];
    expect((await GooglePlayCheckout.instance.pay(o)).code, 'play_error');

    store.available = false;
    expect((await GooglePlayCheckout.instance.pay(o)).code, 'play_unavailable');
    expect(calls.where((c) => c.endsWith('/verify')), isEmpty);
  });

  test('server answers: pending, not confirmed, Google unreachable, Google Play off', () async {
    verifyAnswer = 'pending';
    expect((await GooglePlayCheckout.instance.pay(o)).pending, isTrue);
    verifyAnswer = 'invalid';
    final bad = await GooglePlayCheckout.instance.pay(o);
    expect((bad.paid, bad.code, bad.message), (false, 'purchase_invalid', 'This purchase could not be confirmed.'));
    verifyAnswer = 'unreachable';
    expect((await GooglePlayCheckout.instance.pay(o)).message, contains('Check status'));
    productAnswer = 'off';
    await expectLater(GooglePlayCheckout.instance.pay(o),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', 'google_play_off')));
  });

  test('paid earlier but not verified (no internet): finished without buying again', () async {
    store.ownedList = [const PlayOwnedPurchase(productId: 'lms_34000', token: 'tok-old', accountId: 'ABC123')];
    final r = await GooglePlayCheckout.instance.pay(o);
    expect(r.paid, isTrue);
    expect(store.bought, isEmpty);
    expect(bodies.single['purchase_token'], 'tok-old');

    // "Already paid? Check status"
    bodies.clear();
    expect((await GooglePlayCheckout.instance.recover(o))!.paid, isTrue);
    expect(bodies.single['purchase_token'], 'tok-old');
    // nothing open for another order
    expect(await GooglePlayCheckout.instance.recover(OrderData.fromJson(order('OTHER'))), isNull);
  });

  test('"already owned" by an older order: that one is finished first, then bought', () async {
    store.ownedList = [const PlayOwnedPurchase(productId: 'lms_34000', token: 'tok-older', accountId: 'OLD999')];
    store.answers = [
      const PlayBuyResult(PlayBuyStatus.alreadyOwned),
      const PlayBuyResult(PlayBuyStatus.purchased, token: 'tok-new'),
    ];
    final r = await GooglePlayCheckout.instance.pay(o);
    expect(r.paid, isTrue);
    expect(calls, contains('POST /api/v1/checkout/orders/OLD999/google-play/verify'));
    expect(bodies.last['purchase_token'], 'tok-new');
    expect(store.bought, ['lms_34000/ABC123', 'lms_34000/ABC123']);
  });

  testWidgets('checkout: Google Play button → paid result', (t) async {
    PaymentResult? done;
    await t.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: OrderPayPanel(order: o, onDone: (r) => done = r)),
    ));
    expect(find.text('Google Play Billing'), findsOneWidget);
    expect(find.text('Secure payment with Google Play.'), findsOneWidget);
    await t.tap(find.text('Pay \$340 with Google Play'));
    await t.pumpAndSettle();
    expect(done?.status, 'paid');
    expect(store.bought, ['lms_34000/ABC123']);
  });

  testWidgets('checkout with Google Play fits small phones and a large font', (t) async {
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
      expect(find.text('Pay \$340 with Google Play'), findsOneWidget);
    }
    t.view.reset();
  });

  testWidgets('checkout: product missing → dialog, stays on the page', (t) async {
    store.products = {};
    PaymentResult? done;
    await t.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: OrderPayPanel(order: o, onDone: (r) => done = r)),
    ));
    await t.tap(find.text('Pay \$340 with Google Play'));
    await t.pumpAndSettle();
    expect(find.text('Google Play payment'), findsOneWidget);
    expect(find.textContaining('cannot be paid with Google Play yet'), findsOneWidget);
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();
    expect(done, isNull);
  });
}
