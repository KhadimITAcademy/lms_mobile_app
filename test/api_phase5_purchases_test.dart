import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lms_mobile_app/controllers/auth_controller.dart';
import 'package:lms_mobile_app/core/config/feature_flags.dart';
import 'package:lms_mobile_app/core/network/api_client.dart';
import 'package:lms_mobile_app/core/routes/app_routes.dart';
import 'package:lms_mobile_app/core/theme/app_theme.dart';
import 'package:lms_mobile_app/core/utils/invoice_pdf.dart';
import 'package:lms_mobile_app/data/repositories/purchase_repository.dart';
import 'package:lms_mobile_app/data/static_data.dart';
import 'package:lms_mobile_app/models/purchase_models.dart';
import 'package:lms_mobile_app/models/user_model.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_public_api.dart';

/// API Phase 5.2 – student purchases (purchase history, invoice + PDF, my
/// vouchers + voucher offers, exam / NCTA bookings, my trainings) on a fake
/// /api/v1 server that answers like the Laravel PurchaseController.
void main() {
  final calls = <String>[];
  final bodies = <String>[];
  final repo = PurchaseRepository.instance;

  setUp(() {
    calls.clear();
    bodies.clear();
    ApiClient.instance.httpClient = fakePublicApi(calls: calls, bodies: bodies);
    AuthController.instance.loginAs(UserRole.student);
    InvoicePdf.debugOutput = null;
    FeatureFlags.debugExamSales = true; // off in the Play release
  });
  tearDown(() => FeatureFlags.debugExamSales = null);

  group('repository + JSON', () {
    test('purchases: offline pending / rejected + paid rows with invoices', () async {
      final page = await repo.purchases();
      expect(page.items, hasLength(4));
      final pending = page.items.first;
      expect((pending.kind, pending.status, pending.hasInvoice), ('offline', 'pending', false));
      expect(pending.title, contains(fakeNctaNo));
      expect(page.items[1].status, 'rejected');
      final paid = page.items[2];
      expect((paid.status, paid.invoiceId, paid.hasInvoice), ('paid', fakeInvoiceId, true));
      expect(paid.dateText, '07 Dec 2026');
      expect(calls.last, contains('page=1'));
    });

    test('invoice: company, customer, items, coupon, totals, file name', () async {
      final d = await repo.invoice(fakeInvoiceId);
      expect(d.invoiceNo, 'INV-2026-000012');
      expect(d.items, hasLength(2));
      expect((d.items.last.quantity, d.items.last.unitText), (2, '\$ 150'));
      expect((d.coupon, d.discount, d.totalText), ('ITA20', 80, '\$ 320'));
      expect(d.customerEmail, 'apptest.buyer@example.com');
      expect(d.fileName, 'Invoice-INV-2026-000012.pdf');
    });

    test('invoice of someone else: 404 not_found', () async {
      expect(
        () => repo.invoice(999),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', 'not_found')),
      );
    });

    test('vouchers: my vouchers + offer states', () async {
      final d = await repo.vouchers();
      expect(d.vouchers, hasLength(2));
      expect(d.vouchers.first.code, 'SY7-XK2P-91QD-44LM');
      expect(d.vouchers.last.used, isTrue);
      final offers = d.offers;
      expect(offers.map((o) => o.status), ['none', 'approved', 'rejected']);
      expect((offers[0].canRequest, offers[0].canPay), (true, false));
      expect((offers[1].canPay, offers[1].requestId), (true, 9));
      expect(offers[2].adminNote, contains('50%'));
    });

    test('bookings: exam + NCTA, texts, pay flag', () async {
      final d = await repo.bookings();
      expect(d.exams, hasLength(2));
      expect(d.ncta.single.type, 'ncta');
      expect(d.exams.first.canPay, isTrue);
      expect(d.exams.first.ref.checkoutType, 'exam_booking');
      expect(d.ncta.single.ref.checkoutType, 'ncta_booking');
      expect(d.subtitle, isNotEmpty);
    });

    test('booking details: rows + status box; NCTA address', () async {
      final e = await repo.booking(const BookingRef('exam', fakeBookingNo));
      expect(e.rows.first, ('Booking no', fakeBookingNo));
      expect(e.box!.kind, 'warn');
      expect(e.row.canPay, isTrue);
      final n = await repo.booking(const BookingRef('ncta', fakeNctaNo));
      expect(calls.last, contains('/v1/student/ncta-bookings/$fakeNctaNo'));
      expect(n.row.canPay, isFalse);
      expect(n.payLabel, 'Pay now');
    });

    test('trainings: schedule, steps, teacher, cancelled', () async {
      final l = await repo.trainings();
      expect(l, hasLength(3));
      expect(l.first.teacher!.name, 'Sara Khan');
      expect((l.first.step, l.first.steps.length), (1, 4));
      expect(l[1].teacherNote, isNotNull);
      expect((l[2].cancelled, l[2].step), (true, null));
    });

    test('bad JSON gives safe defaults', () {
      final r = PurchaseRow.fromJson({'invoice_id': 'x', 'status': 3});
      expect((r.invoiceId, r.hasInvoice, r.status), (null, false, '3'));
      final i = InvoiceData.fromJson({'items': 'no'});
      expect(i.items, isEmpty);
      expect((i.method, i.fileName), ('-', 'Invoice-0.pdf'));
      final o = VoucherOfferCard.fromJson({'can_pay': true});
      expect(o.canPay, isFalse); // no request id, nothing to pay
      final t = MyTraining.fromJson({});
      expect(t.steps, hasLength(4));
    });
  });

  group('invoice PDF', () {
    testWidgets('build: a real PDF file', (tester) async {
      final bytes = (await tester.runAsync(() => InvoicePdf.build(InvoiceData.fromJson(fakeInvoiceJson()))))!;
      expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
      expect(bytes.length, greaterThan(2000));
    });
  });

  group('screens', () {
    Future<void> open(WidgetTester tester, String route, [Object? args]) async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        onGenerateRoute: (s) => AppRoutes.onGenerateRoute(
            RouteSettings(name: s.name == '/' ? route : s.name, arguments: s.name == '/' ? args : s.arguments)),
      ));
      await settle(tester);
    }

    testWidgets('purchase history → invoice', (tester) async {
      await open(tester, AppRoutes.purchases);
      expect(find.text('Pending'), findsOneWidget);
      expect(find.text('Rejected'), findsOneWidget);
      expect(find.textContaining('Waiting for admin approval'), findsOneWidget);
      await tester.tap(find.text(StaticData.courses.first.title).first);
      await settle(tester);
      expect(find.text('INVOICE'), findsOneWidget);
      expect(find.text('\$ 320'), findsOneWidget);
      expect(find.text('Discount (ITA20)'), findsOneWidget);
      expect(find.text('Download PDF'), findsOneWidget);
    });

    testWidgets('invoice: Download PDF, Share and Print get the PDF', (tester) async {
      final out = <(String, String)>[];
      InvoicePdf.debugOutput = (action, InvoiceData d) async {
        out.add((action, d.fileName));
        return true;
      };
      await open(tester, AppRoutes.invoice, fakeInvoiceId);
      await tester.tap(find.text('Download PDF'));
      await settle(tester);
      expect(out.single, ('download', 'Invoice-INV-2026-000012.pdf'));
      expect(find.text('Invoice PDF saved'), findsOneWidget);

      for (final tip in ['Share PDF', 'Print']) {
        await tester.tap(find.byTooltip(tip));
        await settle(tester);
      }
      expect(out.map((o) => o.$1), ['download', 'share', 'print']);
      await tester.pump(const Duration(seconds: 5)); // snack bars go away
    });

    testWidgets('my vouchers: request an offer, pay an approved one', (tester) async {
      await open(tester, AppRoutes.myVouchers);
      expect(find.textContaining('Finish 50%'), findsOneWidget);
      expect(find.text('Request again'), findsOneWidget);
      final list = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(find.text('SY7-XK2P-91QD-44LM'), 200, scrollable: list);
      await tester.scrollUntilVisible(find.text('NET-0001'), 200, scrollable: list);
      expect(find.text('Used'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Request Voucher'), -200, scrollable: list);

      await tester.tap(find.text('Request Voucher'));
      await settle(tester);
      expect(calls.any((c) => c.startsWith('POST') && c.contains('/v1/courses/1/voucher-request')), isTrue);
      expect(find.textContaining('Voucher request sent'), findsOneWidget);
      await tester.pump(const Duration(seconds: 6)); // the snack bar goes away
      await settle(tester);

      await tester.ensureVisible(find.text('Pay \$ 75'));
      await tester.tap(find.text('Pay \$ 75'));
      await settle(tester);
      final start = bodies.lastWhere((b) => b.contains('"type"'));
      expect(jsonDecode(start)['type'], 'voucher_offer');
      expect(jsonDecode(start)['request_id'], 9);
    });

    testWidgets('exam bookings → details → Complete Payment', (tester) async {
      await open(tester, AppRoutes.examBookings);
      expect(find.text('NCTA bookings'), findsOneWidget);
      expect(find.text('Confirmed'), findsOneWidget);
      await tester.tap(find.text(fakeBookingNo));
      await settle(tester);
      expect(find.textContaining('not paid yet'), findsOneWidget);
      await tester.tap(find.text('Complete Payment · \$ 150'));
      await settle(tester);
      final start = jsonDecode(bodies.lastWhere((b) => b.contains('"type"')));
      expect((start['type'], start['booking_no']), ('exam_booking', fakeBookingNo));
    });

    testWidgets('NCTA booking in review: no Pay button', (tester) async {
      await open(tester, AppRoutes.bookingDetails, const BookingRef('ncta', fakeNctaNo));
      expect(find.text('Payment review'), findsOneWidget);
      expect(find.textContaining('checking your payment receipt'), findsOneWidget);
      expect(find.text('Pay now · \$ 50'), findsNothing);
    });

    testWidgets('unknown booking: the server message', (tester) async {
      await open(tester, AppRoutes.bookingDetails, const BookingRef('exam', 'EB-000000-XXXX'));
      expect(find.textContaining('Booking not found'), findsOneWidget);
    });

    testWidgets('my trainings: teacher, waiting, cancelled', (tester) async {
      await open(tester, AppRoutes.myTrainings);
      expect(find.text('Sara Khan'), findsOneWidget);
      expect(find.text('Not assigned yet'), findsOneWidget);
      await tester.scrollUntilVisible(find.textContaining('could not be verified'), 200,
          scrollable: find.byType(Scrollable).first);
      expect(find.textContaining('could not be verified'), findsOneWidget);
    });
  });
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
