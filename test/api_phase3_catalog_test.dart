import 'package:flutter_test/flutter_test.dart';
import 'package:lms_mobile_app/controllers/auth_controller.dart';
import 'package:lms_mobile_app/controllers/catalog_controller.dart';
import 'package:lms_mobile_app/core/config/feature_flags.dart';
import 'package:lms_mobile_app/core/network/api_client.dart';
import 'package:lms_mobile_app/core/routes/app_routes.dart';
import 'package:lms_mobile_app/core/theme/app_theme.dart';
import 'package:lms_mobile_app/core/utils/html_text.dart';
import 'package:lms_mobile_app/data/repositories/catalog_repository.dart';
import 'package:lms_mobile_app/data/static_data.dart';
import 'package:lms_mobile_app/models/catalog_models.dart';
import 'package:lms_mobile_app/models/course_model.dart';
import 'package:lms_mobile_app/views/widgets/async_views.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_public_api.dart';

/// API Phase 3 – public data: JSON parsing, the catalog controller and the
/// Home / Course list / Course details screens on a fake /api/v1 server.
void main() {
  final calls = <String>[];
  setUp(() {
    FeatureFlags.debugExamSales = FeatureFlags.debugReviews = true; // off in the Play release
    calls.clear();
    ApiClient.instance.httpClient = fakePublicApi(calls: calls);
  });

  group('JSON', () {
    test('course card', () {
      final c = CourseModel.fromJson(courseJson(StaticData.courses.first));
      expect(c.slug, StaticData.courses.first.slug);
      expect(c.categorySlug, StaticData.courses.first.category.toLowerCase());
      expect(c.voucherOfferPercent, 20);
      expect(c.level, StaticData.courses.first.level); // 'intermediate' → 'Intermediate'
      expect(c.lastUpdated, 'Nov 2026');
      expect(c.url, contains('/course/'));
    });

    test('free course shows "Free" and no old price', () {
      final c = CourseModel.fromJson({
        'id': 9,
        'title': 'Free one',
        'is_free': true,
        'price': 0,
        'price_text': 'Free',
      });
      expect(c.isFree, isTrue);
      expect(c.price, 'Free');
      expect(c.oldPrice, isNull);
      expect(CatalogController.priceOf(c), 0);
    });

    test('missing / wrong fields do not crash', () {
      final c = CourseModel.fromJson({'id': '7', 'rating': '4.5', 'lessons': null});
      expect(c.id, 7);
      expect(c.rating, 4.5);
      expect(c.lessons, 0);
      expect(c.title, '');
    });

    test('home', () {
      final h = HomeData.fromJson(homeJson());
      expect(h.stats.students, 1270);
      expect(SiteStats.label(h.stats.students), '1.3k+');
      expect(SiteStats.label(16), '16+');
      expect(h.categories, isNotEmpty);
      expect(h.featured.length, 7);
      expect(h.testimonials.length, 3);
      expect(h.news?.title, 'New CompTIA batch starts on Monday');
    });

    test('course details', () {
      final d = CourseDetails.fromJson(courseDetailsJson(StaticData.courses.first));
      expect(d.sections, isNotEmpty);
      expect(d.lessonCount, greaterThan(0));
      expect(d.sections.first.lessons.first.duration, '12:30');
      expect(d.stars[5], 2);
      expect(d.trainingFormats.length, 2);
      expect(d.trainingFormats.first.scheduleChoices.first.daysLabel, 'Mon – Fri');
      expect(d.trainingFormats.last.batches.first.seatsLeft, 4);
      expect(d.voucherOffer?.discountLabel, '90%');
      expect(d.related.length, 3);
      expect(d.instructor?.skills, ['Security', 'Networking']);
    });

    test('lesson length', () {
      expect(CourseDetails.lessonLength(0), '');
      expect(CourseDetails.lessonLength(754), '12:34');
      expect(CourseDetails.lessonLength(3725), '1:02:05');
    });

    test('paged meta', () {
      final p = Paged.from(
        [courseJson(StaticData.courses.first)],
        {'current_page': 1, 'last_page': 3, 'total': 30},
        CourseModel.fromJson,
      );
      expect(p.hasMore, isTrue);
      expect(p.total, 30);
    });
  });

  test('html to text', () {
    expect(htmlToText('<p>One &amp; two</p><ul><li>A</li><li>B</li></ul>'),
        'One & two\n\n• A\n• B');
    expect(htmlToText('Line<br>next&nbsp;word'), 'Line\nnext word');
    expect(htmlToText('<script>x()</script><b>Hi</b>'), 'Hi');
  });

  test('course query → URL query (several categories, only set filters)', () {
    const q = CourseQuery(
        search: ' aws ', categories: ['aws', 'cisco'], price: 'paid', sort: 'trending');
    final m = q.toQuery(2, 12);
    expect(m['search'], 'aws');
    expect(m['categories[0]'], 'aws');
    expect(m['categories[1]'], 'cisco');
    expect(m['price'], 'paid');
    expect(m['sort'], 'trending');
    expect(m['page'], 2);
    expect(const CourseQuery().toQuery(1, 12).containsKey('sort'), isFalse);
  });

  test('catalog controller loads, filters and remembers cards', () async {
    final c = CatalogController.instance;
    c.resetFilters(load: false);
    await c.reload();
    expect(c.status, LoadStatus.done);
    expect(c.results.length, StaticData.courses.length);
    expect(c.total, StaticData.courses.length);
    expect(c.hasMore, isFalse);

    calls.clear();
    c.setCategory('aws', 'AWS');
    await Future<void>.delayed(Duration.zero);
    expect(calls.single, contains('categories%5B0%5D=aws'));
    expect(c.singleCategoryName, 'AWS');
    expect(c.activeFilterCount, 1);

    // wishlist shows courses seen from the server
    final id = c.results.first.id;
    c.toggleWishlist(id);
    expect(c.wishlist.map((x) => x.id), contains(id));
    c.toggleWishlist(id);
    c.resetFilters(load: false);
  });

  test('repository: suggestions need 2 letters', () async {
    expect(await CatalogRepository.instance.suggestions('a'), isEmpty);
    expect(calls, isEmpty);
    final s = await CatalogRepository.instance.suggestions('sec');
    expect(s, isNotEmpty);
  });

  Future<void> open(WidgetTester t, String route, [Object? args]) async {
    t.view.physicalSize = const Size(400, 3000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      onGenerateRoute: (_) => AppRoutes.onGenerateRoute(
          RouteSettings(name: route, arguments: args)),
    ));
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('Home shows server data', (t) async {
    AuthController.instance.logout();
    await open(t, AppRoutes.shell);
    expect(find.text('New CompTIA batch starts on Monday'), findsOneWidget);
    expect(find.text('1.3k+'), findsOneWidget); // students counter
    expect(find.text(StaticData.categories.first.name), findsWidgets);
    expect(calls.any((c) => c.contains('/v1/home')), isTrue);
    expect(t.takeException(), isNull);
  });

  testWidgets('Course list opened for a category', (t) async {
    await open(t, AppRoutes.courseList, const CategoryArg('aws', 'AWS'));
    expect(find.text('AWS Courses'), findsOneWidget);
    expect(find.text('${StaticData.courses.length} results'), findsOneWidget);
    expect(calls.any((c) => c.contains('categories%5B0%5D=aws')), isTrue);
    expect(t.takeException(), isNull);
  });

  testWidgets('Course details from the server', (t) async {
    final course = StaticData.courses.first;
    await open(t, AppRoutes.courseDetails, course);
    expect(calls.any((c) => c.contains('/v1/courses/${course.slug}')), isTrue);
    expect(find.text('Training Formats & Pricing'), findsOneWidget);
    expect(find.text('Public Batch'), findsOneWidget);
    expect(find.textContaining('90% off the Cisco CCNA'), findsOneWidget);
    expect(find.textContaining('This course prepares you'), findsOneWidget);
    // the last sliver is built only once it is scrolled near
    await t.scrollUntilVisible(find.text('Related Courses'), 600,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Related Courses'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('Course details: server error shows "Try again"', (t) async {
    final missing = CourseModel(
      id: 999,
      slug: 'x',
      title: 'Gone course',
      subtitle: '',
      thumbnail: '',
      category: '',
      instructorId: 0,
      instructor: '',
      rating: 0,
      reviewCount: 0,
      lessons: 0,
      hours: '',
      price: '',
    );
    // the fake server knows every slug: use one that always answers 500
    ApiClient.instance.httpClient = fakeFailing();
    await open(t, AppRoutes.courseDetails, missing);
    expect(find.text('Gone course'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
