import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lms_mobile_app/core/network/api_client.dart';
import 'package:lms_mobile_app/data/repositories/checkout_repository.dart';
import 'package:lms_mobile_app/models/checkout_models.dart';
import 'package:lms_mobile_app/models/info_models.dart';

/// API Phase 4 – cart / checkout / payment / bookings, on a fake /api/v1
/// server that answers like the Laravel controllers (CartController,
/// CheckoutController, BookingController).
void main() {
  final calls = <String>[];
  final bodies = <String>[];

  http.Response json(Object? data, {int status = 200, String message = 'OK', Map? errors, String? code}) =>
      http.Response(
        jsonEncode({
          'success': status < 300,
          'message': message,
          'data': data,
          'errors': ?errors,
          'code': ?code,
        }),
        status,
        headers: {'content-type': 'application/json'},
      );

  final order = {
    'order_ref': 'ABC123',
    'type': 'cart',
    'items': [
      {'id': 5, 'type': 'course', 'title': 'CompTIA A+', 'price_text': '\$100'},
      {'id': 2, 'type': 'training', 'title': 'Live training', 'price_text': '\$240'},
    ],
    'tax': 0,
    'tax_text': '\$0',
    'payable': 340,
    'payable_text': '\$340',
    'currency': 'USD',
    'methods': [
      {'identifier': 'stripe', 'title': 'Stripe'},
      {
        'identifier': 'offline',
        'title': 'Offline',
        'is_offline': true,
        'bank_information': 'Bank: HBL',
        'receipt_types': ['jpg', 'png', 'pdf'],
        'receipt_max_kb': 3072,
      },
    ],
    'status': 'unpaid',
  };

  setUp(() {
    calls.clear();
    bodies.clear();
    ApiClient.instance.httpClient = MockClient((req) async {
      calls.add('${req.method} ${req.url.path}?${req.url.query}');
      bodies.add(req.body);
      final p = req.url.path;
      if (p.endsWith('/v1/cart') && req.method == 'GET') {
        if (req.url.queryParameters['coupon'] == 'OLD') {
          return json(null, status: 422, message: 'This coupon has expired.', code: 'coupon_invalid');
        }
        return json({
          'items': [
            {'id': 5, 'title': 'CompTIA A+', 'price': 100, 'price_text': '\$100'}
          ],
          'offered_trainings': [
            {'id': 2, 'title': 'Live training', 'price': 240, 'price_text': '\$240'}
          ],
          'payable': 100,
          'payable_text': '\$100',
          'cart_course_ids': [5],
          'gift_allowed': true,
        });
      }
      if (p.endsWith('/v1/cart/5') && req.method == 'POST') {
        return json(null, message: 'Course added to your cart.');
      }
      if (p.endsWith('/v1/checkout/start')) return json(order);
      if (p.endsWith('/v1/checkout/orders/ABC123/pay')) {
        return json({
          'payment_url': 'https://lms.test/api/v1/checkout/web/tok',
          'return_url': 'itacademylms://checkout/ABC123',
          'done_paths': ['/student/dashboard', '/my-courses'],
          'expires_in': 900,
        });
      }
      if (p.endsWith('/v1/ncta')) {
        return json({
          'booking_no': 'NCTA-1',
          'token': '1|abc',
          'user': {'id': 9, 'name': 'Guest', 'role': 'student'},
          'order': {...order, 'type': 'ncta_booking'},
        }, message: 'Booking saved.');
      }
      if (p.endsWith('/v1/exam-booking')) {
        return json(null,
            status: 422,
            message: 'You already have an account with this email. Please log in first.',
            errors: {
              'email': ['You already have an account with this email. Please log in first.']
            },
            code: 'email_exists');
      }
      return json(null, status: 404, message: 'Not found.', code: 'not_found');
    });
  });

  final repo = CheckoutRepository.instance;

  group('cart', () {
    test('cart totals + offered trainings', () async {
      final c = await repo.cart(trainingIds: [2]);
      expect(c.items.single.title, 'CompTIA A+');
      expect(c.offeredTrainings.single.id, 2);
      expect(c.payableText, '\$100');
      expect(calls.single, contains('training_ids'));
    });

    test('an expired coupon comes back as coupon_invalid', () async {
      await expectLater(
        repo.cart(coupon: 'OLD'),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', 'coupon_invalid')),
      );
    });

    test('add returns the server message', () async {
      expect(await repo.add(5), 'Course added to your cart.');
      expect(calls.single, startsWith('POST'));
    });
  });

  group('checkout', () {
    test('cart request body sends only the chosen items', () {
      final body = CheckoutRequest.cart(courseIds: [5], trainingIds: [2], coupon: 'NEW').body();
      expect(body, {
        'type': 'cart',
        'course_ids': [5],
        'training_ids': [2],
        'coupon': 'NEW'
      });
      expect(CheckoutRequest.voucher(3, quantity: 2).body(), {'type': 'voucher', 'voucher_id': 3, 'quantity': 2});
      expect(CheckoutRequest.booking('ncta_booking', 'N-1').body()['booking_no'], 'N-1');
    });

    test('start → order with methods', () async {
      final o = (await repo.start(CheckoutRequest.cart()))!;
      expect(o.ref, 'ABC123');
      expect(o.items.length, 2);
      expect(o.isUnpaid, isTrue);
      final offline = o.methods.firstWhere((m) => m.isOffline);
      expect(offline.bankInformation, 'Bank: HBL');
      expect(offline.receiptMaxKb, 3072);
    });

    test('pay link: done / cancel / gateway pages', () async {
      final link = await repo.payLink('ABC123', 'stripe');
      expect(jsonDecode(bodies.single), {'gateway': 'stripe'});
      expect(link.isDone('itacademylms://checkout/ABC123'), isTrue);
      expect(link.isDone('https://lms.test/my-courses'), isTrue);
      expect(link.isDone('https://lms.test/cart'), isTrue); // cancelled → back to the app
      expect(link.isDone('https://lms.test/payment'), isFalse);
      expect(link.isDone('https://checkout.stripe.com/c/pay/x'), isFalse);
    });
  });

  group('bookings', () {
    test('NCTA booking: guest token + order', () async {
      final res = await repo.ncta(
        {'name': 'Guest', 'email': 'g@x.com', 'ncta': 'Pearson VUE'},
        UploadFile('cnic.jpg', [1, 2, 3]),
        UploadFile('approval.pdf', [4, 5]),
      );
      expect(res.bookingNo, 'NCTA-1');
      expect(res.token, '1|abc');
      expect(res.order!.isBooking, isTrue);
      expect(calls.single, startsWith('POST'));
    });

    test('exam booking with a known email → email_exists + field error', () async {
      try {
        await repo.examBooking({'email': 'old@x.com'}, {0: UploadFile('a.pdf', [1])});
        fail('should throw');
      } on ApiException catch (e) {
        expect(e.code, 'email_exists');
        expect(e.errors['email'], isNotEmpty);
      }
    });

    test('NCTA page lists the NCTAs', () {
      final n = NctaPageData.fromJson({
        'title': 'NCTA',
        'options': ['Pearson VUE', 'Certiport'],
      });
      expect(n.options, ['Pearson VUE', 'Certiport']);
    });
  });
}
