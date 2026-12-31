import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lms_mobile_app/controllers/app_settings_controller.dart';
import 'package:lms_mobile_app/controllers/auth_controller.dart';
import 'package:lms_mobile_app/core/config/feature_flags.dart';
import 'package:lms_mobile_app/core/network/api_client.dart';
import 'package:lms_mobile_app/core/routes/app_routes.dart';
import 'package:lms_mobile_app/core/theme/app_theme.dart';
import 'package:lms_mobile_app/data/static_data.dart';
import 'package:lms_mobile_app/models/app_settings_model.dart';
import 'package:lms_mobile_app/models/checkout_models.dart';
import 'package:lms_mobile_app/models/purchase_models.dart';
import 'package:lms_mobile_app/models/user_model.dart';
import 'package:lms_mobile_app/views/public/info_views.dart';
import 'package:lms_mobile_app/views/shell/main_shell.dart';
import 'package:lms_mobile_app/views/student/account_views.dart';
import 'package:lms_mobile_app/views/student/communication_views.dart';
import 'package:lms_mobile_app/views/widgets/common_widgets.dart';
import 'package:lms_mobile_app/views/widgets/report_button.dart';
import 'package:lms_mobile_app/views/widgets/terms_check.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_public_api.dart';

/// Google Play build 18: no exam / voucher sales, no reviews and comments,
/// "Report", terms before every new account.
void main() {
  final calls = <String>[];
  final bodies = <String>[];
  final settings = AppSettingsController.instance.settings;

  setUp(() {
    calls.clear();
    bodies.clear();
    ApiClient.instance.httpClient = fakePublicApi(calls: calls, bodies: bodies);
    AuthController.instance.logout();
  });
  tearDown(() {
    AuthController.instance.logout();
    AppSettingsController.instance.settings = settings;
  });

  Future<void> open(WidgetTester t, String route, [Object? args]) async {
    t.view.physicalSize = const Size(420, 9000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      key: UniqueKey(),
      theme: AppTheme.light,
      onGenerateRoute: AppRoutes.onGenerateRoute,
      onGenerateInitialRoutes: (_) => [AppRoutes.onGenerateRoute(RouteSettings(name: route, arguments: args))],
    ));
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 150));
    }
  }

  void noSales() {
    for (final w in ['voucher', 'Voucher', 'Book Exam', 'Book exam', 'NCTA', 'Buy Vouchers', 'Exams']) {
      expect(find.textContaining(w, findRichText: true), findsNothing, reason: w);
    }
  }

  void noReviews() {
    expect(find.byType(RatingStars), findsNothing);
    for (final w in ['Reviews', 'reviews', 'Comments', 'What Our Students Say']) {
      expect(find.textContaining(w), findsNothing, reason: w);
    }
  }

  test('switches are off', () {
    expect((FeatureFlags.examSales, FeatureFlags.reviews, FeatureFlags.chat), (false, false, false));
    expect(FeatureFlags.hidesText('NCTA Certified Test Center'), isTrue);
    expect(FeatureFlags.hidesText('New CCNA course is live'), isFalse);
  });

  testWidgets('closed routes and voucher / booking checkouts open the home screen', (t) async {
    late BuildContext context;
    await t.pumpWidget(MaterialApp(
        home: Builder(builder: (c) {
      context = c;
      return const SizedBox();
    })));
    AuthController.instance.loginAs(UserRole.student);
    Widget page(String name, [Object? a]) =>
        (AppRoutes.onGenerateRoute(RouteSettings(name: name, arguments: a)) as MaterialPageRoute).builder(context);
    for (final r in {...AppRoutes.examSalesRoutes, AppRoutes.reviews, ...AppRoutes.chatRoutes}) {
      expect(page(r), isA<MainShell>(), reason: r);
    }
    for (final a in [
      CheckoutRequest.voucher(1),
      CheckoutRequest.voucherOffer(1),
      CheckoutRequest.booking('exam_booking', 'X'),
      CheckoutRequest.booking('ncta_booking', 'X'),
      const OrderData(ref: 'R', type: 'voucher'),
      const OrderData(ref: 'R', type: 'exam_booking'),
    ]) {
      expect(page(AppRoutes.checkout, a), isA<MainShell>(), reason: '$a');
    }
    expect(page(AppRoutes.checkout, CheckoutRequest.cart()), isNot(isA<MainShell>()));
  });

  testWidgets('visitor: tabs and home have no exams, vouchers or reviews', (t) async {
    await open(t, AppRoutes.shell);
    expect([for (final d in t.widgetList<NavigationDestination>(find.byType(NavigationDestination))) d.label],
        ['Home', 'Courses', 'Blog', 'Account']);
    expect(find.text('Featured Courses'), findsOneWidget);
    noSales();
    noReviews();
    for (final tab in ['Courses', 'Account']) {
      await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(tab)));
      await t.pump(const Duration(milliseconds: 300));
      await t.pump(const Duration(milliseconds: 300));
      noSales();
      noReviews();
    }
  });

  testWidgets('student menu: own vouchers and bookings stay, My Reviews is gone', (t) async {
    AuthController.instance.loginAs(UserRole.student);
    t.view.physicalSize = const Size(420, 5000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(theme: AppTheme.light, home: const StudentProfileView()));
    await t.pump();
    expect(find.text('My Vouchers'), findsOneWidget);
    expect(find.text('My Exam Bookings'), findsOneWidget);
    expect(find.text('My Reviews'), findsNothing);
    expect(find.text('NCTA'), findsNothing);
  });

  testWidgets('my vouchers: the owned code, no offer, request or pay button', (t) async {
    AuthController.instance.loginAs(UserRole.student);
    await open(t, AppRoutes.myVouchers);
    expect(find.text('SY7-XK2P-91QD-44LM'), findsOneWidget);
    expect(find.textContaining('Request'), findsNothing);
    expect(find.textContaining('Pay'), findsNothing);
    expect(find.text('Course Voucher Offers'), findsNothing);
  });

  testWidgets('my bookings: list and details, nothing to book or pay', (t) async {
    AuthController.instance.loginAs(UserRole.student);
    await open(t, AppRoutes.examBookings);
    expect(find.text(fakeBookingNo), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.textContaining('complete the payment'), findsNothing);
    await open(t, AppRoutes.bookingDetails, const BookingRef('exam', fakeBookingNo));
    expect(find.text('Need help?'), findsOneWidget);
    expect(find.textContaining('Complete Payment'), findsNothing);
    expect(find.textContaining('not paid yet'), findsNothing);
  });

  testWidgets('course, blog and instructor pages: no reviews or comments, Report is there', (t) async {
    for (final (route, args, kind) in [
      (AppRoutes.courseDetails, StaticData.courses.first as Object, 'course'),
      (AppRoutes.blogDetails, StaticData.blogs.first, 'blog post'),
      (AppRoutes.instructorProfile, StaticData.instructors.first, 'instructor'),
    ]) {
      await open(t, route, args);
      noReviews();
      expect(find.textContaining('voucher'), findsNothing);
      expect(find.byKey(const ValueKey('commentBox')), findsNothing);
      final item = t.widget<ReportButton>(find.byType(ReportButton)).item;
      expect(item.kind, kind);
      expect(item.name, isNotEmpty);
    }
  });

  const item = ReportItem(kind: 'course', name: 'CompTIA A+', link: 'https://lms.itacademypro.com/course/a-1');

  testWidgets('Report: a visitor gets the contact form, a student the ticket form, both filled in', (t) async {
    Future<void> press() async {
      await t.pumpWidget(MaterialApp(
        key: UniqueKey(),
        theme: AppTheme.light,
        onGenerateRoute: AppRoutes.onGenerateRoute,
        home: Scaffold(appBar: AppBar(actions: const [ReportButton(item)])),
      ));
      await t.tap(find.text('Report'));
      await t.pumpAndSettle();
      expect(find.text('Report course: CompTIA A+'), findsOneWidget);
      expect(find.textContaining('Link: https://lms.itacademypro.com/course/a-1'), findsOneWidget);
    }

    t.view.physicalSize = const Size(420, 2000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await press();
    expect(find.byType(ContactView), findsOneWidget);

    AuthController.instance.loginAs(UserRole.student);
    await press();
    expect(find.byType(NewTicketView), findsOneWidget);
    await t.tap(find.byType(DropdownButtonFormField<int>));
    await t.pumpAndSettle();
    await t.tap(find.text('Technical').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Send Report'));
    await t.pumpAndSettle();
    final sent = jsonDecode(bodies.last) as Map;
    expect(sent['subject'], 'Report course: CompTIA A+');
    expect(sent['message'], contains('https://lms.itacademypro.com/course/a-1'));
    expect(find.byType(NewTicketView), findsNothing); // closed, no ticket chat
  });

  testWidgets('guest checkout makes an account: nothing is sent before the terms are accepted', (t) async {
    AppSettingsController.instance.settings = const AppSettings(
        guestCheckout: true, paymentMethods: [('googleplay', 'Google Play Billing'), ('offline', 'Bank transfer')]);
    await open(t, AppRoutes.checkout, CheckoutRequest.cart());
    expect(find.text('Bank transfer'), findsNothing);
    expect(find.text('Terms & Conditions'), findsOneWidget);
    expect(find.text('Privacy Policy'), findsOneWidget);
    await t.tap(find.text('Create account & continue'));
    await t.pump();
    expect(find.text(TermsCheck.required), findsWidgets);
    expect(calls.where((c) => c.contains('checkout')), isEmpty);
    await t.tap(find.byKey(const ValueKey('terms-check')));
    await t.pump();
    await t.tap(find.text('Create account & continue'));
    await t.pumpAndSettle();
    expect(calls.where((c) => c.contains('/checkout/guest')), hasLength(1));
  });
}
