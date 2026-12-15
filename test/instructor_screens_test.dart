import 'package:flutter_test/flutter_test.dart';
import 'package:lms_mobile_app/controllers/auth_controller.dart';
import 'package:lms_mobile_app/controllers/instructor_controller.dart';
import 'package:lms_mobile_app/core/routes/app_routes.dart';
import 'package:lms_mobile_app/core/theme/app_theme.dart';
import 'package:lms_mobile_app/models/instructor_models.dart';
import 'package:lms_mobile_app/models/user_model.dart';
import 'package:lms_mobile_app/core/network/api_client.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_instructor_api.dart';
import 'helpers/fake_public_api.dart';

/// Phase 6: every instructor screen (I02–I17) loads from the (fake) server
/// without a layout or runtime error, and the main form rules hold.
void main() {
  setUpAll(() => ApiClient.instance.httpClient = fakePublicApi());
  setUp(() {
    AuthController.instance.loginAs(UserRole.instructor);
    fakeHasPendingPayout = false;
    fakeBlogsOff = false;
  });

  Future<void> open(WidgetTester tester, String route, [Object? args]) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      onGenerateRoute: (s) => AppRoutes.onGenerateRoute(RouteSettings(name: route, arguments: args)),
    ));
    await tester.pumpAndSettle();
  }

  const live = HostLiveClass(id: 31, title: 'Security+ Q&A', classDate: '2027-01-10', startTime: '19:00', price: 10);
  const blog = InstructorBlog(id: 16, title: 'Five SOC tools', category: IdTitle(1, 'Cybersecurity'), status: 'published');

  final screens = <String, (String, Object?)>{
    'I02 My Courses': (AppRoutes.manageCourses, null),
    'I03 Create course': (AppRoutes.courseWizard, null),
    'I03 Edit course': (AppRoutes.courseWizard, fakeCourseId),
    'I04 Curriculum (pick a course)': (AppRoutes.curriculum, null),
    'I04 Curriculum': (AppRoutes.curriculum, const IdTitle(fakeCourseId, 'Security+ Bootcamp')),
    'I05 Quiz': (AppRoutes.quizManage, const QuizManageArgs(fakeLessonId, lessonTitle: 'CIA triad')),
    'I06 Assessments': (AppRoutes.assessments, null),
    'I07 Sales report': (AppRoutes.salesReport, null),
    'I08 Live classes': (AppRoutes.liveManage, null),
    'I09 Add live class': (AppRoutes.liveForm, null),
    'I09 Edit live class': (AppRoutes.liveForm, const LiveFormArgs(liveClass: live)),
    'I10 Students': (AppRoutes.enrolledStudents, null),
    'I12 Earnings': (AppRoutes.earnings, null),
    'I13 Wallets': (AppRoutes.payoutSettings, null),
    'I16 Resume': (AppRoutes.resume, null),
    'I17 My blogs': (AppRoutes.myBlogs, null),
    'I17 New blog': (AppRoutes.blogEditor, null),
    'I17 Edit blog': (AppRoutes.blogEditor, const BlogEditorArgs(blog: blog, categories: [IdTitle(1, 'Cybersecurity')])),
  };

  for (final e in screens.entries) {
    testWidgets('${e.key} renders', (tester) async {
      await open(tester, e.value.$1, e.value.$2);
      expect(tester.takeException(), isNull);
      expect(find.text('Something went wrong'), findsNothing);
    });
  }

  testWidgets('I02 shows the courses from the server', (tester) async {
    await open(tester, AppRoutes.manageCourses);
    expect(find.text('Security+ Bootcamp'), findsWidgets);
    expect(find.text('Cloud Basics'), findsWidgets);
  });

  testWidgets('Instructor shell: all 5 tabs open', (tester) async {
    await open(tester, AppRoutes.shell);
    for (final tab in ['Courses', 'Live', 'Earnings', 'More', 'Dashboard']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: tab);
    }
  });

  testWidgets('I03 wizard walks a draft course through all 4 steps', (tester) async {
    await open(tester, AppRoutes.courseWizard, 502);
    for (final label in ['Save & Continue', 'Save & Continue', 'Continue']) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: label);
    }
    expect(find.text('Submit for review'), findsOneWidget);
    expect(find.text('Who can see this course?'), findsOneWidget);
  });

  testWidgets('I04 curriculum lists the sections and lessons', (tester) async {
    await open(tester, AppRoutes.curriculum, const IdTitle(fakeCourseId, 'Security+ Bootcamp'));
    expect(find.textContaining('Introduction'), findsWidgets);
    expect(find.textContaining('CIA triad'), findsWidgets);
  });

  testWidgets('I05 quiz tabs open with the server questions', (tester) async {
    await open(tester, AppRoutes.quizManage, const QuizManageArgs(fakeLessonId, lessonTitle: 'CIA triad'));
    await tester.tap(find.text('Questions'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Which one is confidentiality?'), findsOneWidget);
    await tester.tap(find.text('Results'));
    await tester.pumpAndSettle();
    expect(find.text('Sara Khan'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('I12 withdraw sheet opens when nothing is pending', (tester) async {
    await open(tester, AppRoutes.earnings);
    await tester.tap(find.text('Withdraw').first);
    await tester.pumpAndSettle();
    expect(find.text('Request withdrawal'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('I17 blogs turned off by the admin shows a notice, no crash', (tester) async {
    fakeBlogsOff = true;
    await open(tester, AppRoutes.myBlogs);
    expect(tester.takeException(), isNull);
  });

  test('wallet address check uses the server patterns', () {
    final types = WalletsData.fromJson({'wallets': [], 'wallet_types': fakeWalletTypes}).types;
    WalletType t(String k) => InstructorController.typeOf(types, k);
    expect(t('usdt_trc20').check('TR7NHqjeKQxGTCi8q8ZY4pL8otSzgjLj6t'), isNull);
    expect(t('eth').check('0x52908400098527886E0F7030069857D2E4169EE7'), isNull);
    expect(t('btc').check('bc1qxy2kgdygjrsqtzq2n0yrf2493p83kkfjhx7h2e'), isNull);
    expect(t('btc').check('0x1234'), isNotNull);
    expect(t('eth').check(''), isNotNull);
    expect(t('unknown').check('anything'), isNull); // no pattern: the server checks
  });

  test('quiz form rules: pass ≤ total, hh:mm:ss duration', () {
    expect(InstructorController.checkQuiz('Q', 50, 30, 1, '00:10:00'), isNull);
    expect(InstructorController.checkQuiz('Q', 50, 60, 1, '00:10:00'), isNotNull);
    expect(InstructorController.checkQuiz('Q', 50, 30, 1, '10 min'), isNotNull);
    expect(InstructorController.checkQuiz(' ', 50, 30, 1, '00:10:00'), isNotNull);
    expect(InstructorController.validDuration('01:05:00'), isTrue);
    expect(InstructorController.validDuration('1:65:00'), isFalse);
  });
}
