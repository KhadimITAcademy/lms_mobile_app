import 'package:flutter_test/flutter_test.dart';
import 'package:lms_mobile_app/core/config/feature_flags.dart';
import 'package:lms_mobile_app/core/network/api_client.dart';
import 'package:lms_mobile_app/core/routes/app_routes.dart';
import 'package:lms_mobile_app/core/theme/app_theme.dart';
import 'package:lms_mobile_app/data/repositories/public_repository.dart';
import 'package:lms_mobile_app/data/static_data.dart';
import 'package:lms_mobile_app/models/commerce_models.dart';
import 'package:lms_mobile_app/models/content_models.dart';
import 'package:lms_mobile_app/models/info_models.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_public_api.dart';

/// API Phase 3 (part 2) – instructors, blog, vouchers, exam booking, info
/// pages, careers, help center, certificates, contact / newsletter, on a fake
/// /api/v1 server.
void main() {
  final calls = <String>[];
  setUp(() {
    calls.clear();
    ApiClient.instance.httpClient = fakePublicApi(calls: calls);
    // off in the Play release
    FeatureFlags.debugExamSales = FeatureFlags.debugReviews = true;
  });
  tearDown(() => FeatureFlags.debugExamSales = FeatureFlags.debugReviews = null);

  final repo = PublicRepository.instance;

  group('JSON', () {
    test('instructor card + profile', () async {
      final list = await repo.instructors();
      expect(list.items.length, StaticData.instructors.length);
      final p = await repo.instructor(StaticData.instructors.first.id);
      expect(p.card.name, StaticData.instructors.first.name);
      expect(p.social.keys, ['linkedin']); // empty ones dropped
      expect(p.educations.single.institute, 'FAST, Lahore, Pakistan');
      expect(p.educations.single.years, '2010 – 2014');
      expect(p.courseLastPage, 2);
      expect(p.reviews.single.course, 'CompTIA A+');
    });

    test('education "ongoing" ends with Present', () {
      final e = EducationModel.fromJson(
          {'degree': 'MS', 'institute': 'NUST', 'start': '2024', 'status': 'ongoing'});
      expect(e.years, '2024 – Present');
    });

    test('blog card + details with replies', () async {
      final page = await repo.blogs();
      expect(page.items.first.slug, isNotEmpty);
      final d = await repo.blog('blog-1');
      expect(d.comments.single.replies.single.text, 'Thank you!');
      expect(d.related.length, 2);
      expect(d.keywords, ['comptia', 'study']);
    });

    test('blog query sends only set filters', () async {
      await repo.blogs(page: 2, search: ' aws ', category: 'news');
      expect(calls.single, contains('search=aws'));
      expect(calls.single, contains('category=news'));
      calls.clear();
      await repo.blogs();
      expect(calls.single, isNot(contains('category')));
    });

    test('vendor details: groups, exam details, stock', () async {
      final d = await repo.vendor(StaticData.vendors.first.id);
      expect(d.exam.length, 2);
      expect(d.learning.single.soldOut, isTrue);
      expect(d.learning.single.canBuy, isFalse);
      expect(d.exam.first.maxQuantity, 5);
      expect(d.vendor.voucherCount, 3);
      expect(d.examDetails.first, ('Questions', '90'));
      expect(d.resources.single.url, contains('youtube'));
    });

    test('voucher JSON: missing fields do not crash', () {
      final v = VoucherModel.fromJson({'id': '4', 'price': '19.5'});
      expect(v.id, 4);
      expect(v.price, 19.5);
      expect(v.priceText, r'$19.50');
      expect(v.canBuy, isTrue);
      expect(v.stockLeft, isNull);
    });

    test('exam booking info: open days, labels, centers', () async {
      final i = await repo.examBooking();
      expect(i.centers.single.examTypes, contains('NCTA'));
      expect(i.openDates.length, 3);
      expect(i.firstOpenDate, isNotNull);
      expect(i.isOpen(i.firstOpenDate!), isTrue);
      expect(i.isOpen(DateTime(2000)), isFalse);
      expect(i.label('label_course', 'x'), 'Course / exam');
      expect(i.label('missing', 'Fallback'), 'Fallback');
      expect(i.universities['Pakistan'], ['FAST', 'NUST']);
      expect(i.showExamCode, isTrue);
      expect(i.fee, 50);
      final slots = await repo.examSlots(0, i.firstOpenDate!);
      expect(slots.last.left, 0);
      final (amount, text, _) = await repo.examPrice(1);
      expect(amount, 246);
      expect(text, r'$ 246');
    });

    test('policy page names', () {
      expect(PolicyPage.slugFor('Privacy Policy'), 'privacy');
      expect(PolicyPage.slugFor('Terms & Conditions'), 'terms');
      expect(PolicyPage.slugFor('Refund Policy'), 'refund');
      expect(PolicyPage.slugFor('Cookie Policy'), 'cookie');
    });

    test('help center + article, careers, contact page, about', () async {
      final (groups, faqs) = await repo.helpCenter();
      expect(groups.items.first.articles.first.$2, 'How to pay offline');
      expect(faqs.length, 2);
      final a = await repo.helpArticle(11);
      expect(a.group, 'Payments');
      expect(a.related.single.$1, 12);
      final jobs = await repo.careers();
      expect(jobs.first.id, 1);
      final job = await repo.career(1);
      expect(job.job.salary, 'PKR 150k');
      final c = await repo.contactPage();
      expect(c.subjects, ['Course enquiry', 'Exam voucher']);
      expect(c.locations.single.mapUrl, isNotNull);
      final about = await repo.about();
      expect(about.stats.students, 1270);
      expect(about.leadership?.name, 'Founder Name');
    });

    test('certificate: valid / not found', () async {
      final ok = await repo.verifyCertificate(' GOOD-123 ');
      expect(ok.student, 'Ali Raza');
      expect(ok.course, 'CompTIA A+');
      await expectLater(repo.verifyCertificate('NOPE'),
          throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 404)));
    });
  });

  Future<void> open(WidgetTester t, String route, [Object? args]) async {
    t.view.physicalSize = const Size(400, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    // a new key: a second open() in one test starts a fresh app
    await t.pumpWidget(MaterialApp(
      key: UniqueKey(),
      theme: AppTheme.light,
      onGenerateRoute: (_) =>
          AppRoutes.onGenerateRoute(RouteSettings(name: route, arguments: args)),
    ));
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('Instructors list + search', (t) async {
    await open(t, AppRoutes.instructors);
    expect(find.text(StaticData.instructors.first.name), findsOneWidget);
    await t.enterText(find.byType(TextField), 'zzz');
    await t.testTextInput.receiveAction(TextInputAction.search);
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('No instructors found'), findsOneWidget);
    expect(calls.last, contains('search=zzz'));
    expect(t.takeException(), isNull);
  });

  testWidgets('Instructor profile from the server', (t) async {
    await open(t, AppRoutes.instructorProfile, StaticData.instructors.first);
    expect(find.text('Courses (3)'), findsOneWidget);
    expect(find.text('BS Computer Science'), findsOneWidget);
    expect(find.text('Show more courses'), findsOneWidget);
    expect(find.text('Great teacher'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('Blog list → details with comments', (t) async {
    await open(t, AppRoutes.blogs);
    expect(find.text(StaticData.blogs.first.title), findsOneWidget);
    expect(find.text('All'), findsOneWidget);
    await open(t, AppRoutes.blogDetails, StaticData.blogs.first);
    expect(find.textContaining('Read the objectives'), findsOneWidget);
    expect(find.text('Very helpful post'), findsOneWidget);
    expect(find.text('Thank you!'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('Vendors → vendor vouchers: sold out cannot be bought', (t) async {
    await open(t, AppRoutes.vendors);
    expect(find.text(StaticData.vendors.first.name), findsWidgets);
    await open(t, AppRoutes.vendorVouchers, StaticData.vendors.first);
    expect(find.text('Exam Vouchers'), findsOneWidget);
    expect(find.text('Sold out'), findsOneWidget);
    expect(find.text('Questions'), findsOneWidget);
    await t.tap(find.text(StaticData.vouchers.first.examName));
    await t.pumpAndSettle();
    expect(find.text('Buy Now'), findsOneWidget);
    // the list tiles show an "Only 5 left" tag too; the details sheet has its own line
    expect(
        find.descendant(
            of: find.byType(BottomSheet),
            matching: find.textContaining('Only 5 left')),
        findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('Exam booking: center, types and course from the server', (t) async {
    await open(t, AppRoutes.examBooking);
    expect(find.text('IT Academy PRO – Karachi'), findsOneWidget); // only center: picked
    expect(calls.any((c) => c.contains('/v1/exam-booking/slots')), isTrue);
    expect(find.text('Exam code'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('Certificate verify: valid and not found', (t) async {
    await open(t, AppRoutes.certificateVerify);
    await t.enterText(find.byType(TextField), 'NOPE');
    await t.tap(find.text('Verify'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Not found.'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'GOOD-123');
    await t.tap(find.text('Verify'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Valid certificate'), findsOneWidget);
    expect(find.text('Ali Raza'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('Info pages: about, FAQ, legal, help center, NCTA, careers, contact',
      (t) async {
    await open(t, AppRoutes.about);
    expect(find.text('Founder Name'), findsOneWidget);
    expect(find.text('1.3k+'), findsOneWidget);

    await open(t, AppRoutes.faq);
    expect(find.text(StaticData.generalFaqs.first.question), findsOneWidget);

    await open(t, AppRoutes.legal, 'Terms & Conditions');
    expect(calls.any((c) => c.contains('/v1/pages/policy/terms')), isTrue);
    expect(find.text('1. Data we collect'), findsOneWidget);

    await open(t, AppRoutes.helpCenter);
    expect(find.text('Payments'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'refund');
    await t.pump();
    expect(find.text('Refunds'), findsOneWidget);
    expect(find.text('Courses'), findsNothing);

    await open(t, AppRoutes.ncta);
    expect(find.text('NCTA Certified Test Center'), findsOneWidget);
    expect(find.text(r'Fee: $ 30'), findsOneWidget);

    await open(t, AppRoutes.careers);
    expect(find.text(StaticData.jobs.first.title), findsOneWidget);

    await open(t, AppRoutes.contact);
    expect(find.text('Our offices'), findsOneWidget);
    expect(find.text('DHA Phase 6'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('Contact form: server errors show under the fields', (t) async {
    ApiClient.instance.httpClient = fakeValidation();
    await open(t, AppRoutes.contact);
    await t.scrollUntilVisible(find.text('Send Message'), 300,
        scrollable: find.byType(Scrollable).first);
    await t.tap(find.text('Send Message'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('The message field is required.'), findsWidgets);
    expect(t.takeException(), isNull);
  });

  testWidgets('Training formats from the course', (t) async {
    await open(t, AppRoutes.training, StaticData.courses.first);
    expect(find.text('Public Batch'), findsOneWidget);
    expect(find.text('Enroll Now'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
