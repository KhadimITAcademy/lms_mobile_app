import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lms_mobile_app/controllers/auth_controller.dart';
import 'package:lms_mobile_app/core/config/feature_flags.dart';
import 'package:lms_mobile_app/core/routes/app_routes.dart';
import 'package:lms_mobile_app/core/theme/app_theme.dart';
import 'package:lms_mobile_app/data/static_data.dart';
import 'package:lms_mobile_app/models/account_models.dart';
import 'package:lms_mobile_app/models/instructor_models.dart';
import 'package:lms_mobile_app/models/purchase_models.dart';
import 'package:lms_mobile_app/models/user_model.dart';
import 'package:lms_mobile_app/core/network/api_client.dart';
import 'package:lms_mobile_app/views/student/lesson_video.dart';
import 'package:lms_mobile_app/views/student/player_quiz_views.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_public_api.dart';

/// Responsive check: opens every screen on several phone sizes (small phone,
/// large system font, landscape, tablet) and fails on any layout error
/// (overflow etc.). Errors with their source line are also written to
/// build/responsive_report.txt.
void main() {
  final sizes = <String, (Size, double)>{
    '320x568': (const Size(320, 568), 1.0),
    '393x851': (const Size(393, 851), 1.0),
    '360x640': (const Size(360, 640), 1.0),
    '360x740 font1.3': (const Size(360, 740), 1.3),
    '320 tall': (const Size(320, 6000), 1.0),
    'landscape 740x360': (const Size(740, 360), 1.0),
    'tablet 800x1280': (const Size(800, 1280), 1.0),
  };

  final routes = <String, (String, Object?, UserRole?)>{
    'F01 Splash': (AppRoutes.splash, null, null),
    'F02 Onboarding': (AppRoutes.onboarding, null, null),
    'Shell guest': (AppRoutes.shell, null, null),
    'Shell student': (AppRoutes.shell, null, UserRole.student),
    'Shell instructor': (AppRoutes.shell, null, UserRole.instructor),
    'Search': (AppRoutes.search, null, null),
    'Categories': (AppRoutes.categories, null, null),
    'Course list': (AppRoutes.courseList, null, null),
    'Course details': (AppRoutes.courseDetails, StaticData.courses[0], null),
    'Course details (student)': (
      AppRoutes.courseDetails,
      StaticData.courses[1],
      UserRole.student,
    ),
    'Training': (AppRoutes.training, StaticData.courses[0], null),
    'Become instructor info': (AppRoutes.becomeInstructorInfo, null, null),
    'Instructors': (AppRoutes.instructors, null, null),
    'Instructor profile': (
      AppRoutes.instructorProfile,
      StaticData.instructors[0],
      null,
    ),
    'Vendors': (AppRoutes.vendors, null, null),
    'Vendor vouchers': (AppRoutes.vendorVouchers, StaticData.vendors[0], null),
    'Blogs': (AppRoutes.blogs, null, null),
    'Blog details': (AppRoutes.blogDetails, StaticData.blogs[0], null),
    'Blog details (student)': (AppRoutes.blogDetails, StaticData.blogs[0], UserRole.student),
    'Exam booking': (AppRoutes.examBooking, null, null),
    'Certificate verify': (AppRoutes.certificateVerify, null, null),
    'About': (AppRoutes.about, null, null),
    'Contact': (AppRoutes.contact, null, null),
    'Careers': (AppRoutes.careers, null, null),
    'FAQ': (AppRoutes.faq, null, null),
    'Help center': (AppRoutes.helpCenter, null, null),
    'NCTA': (AppRoutes.ncta, null, null),
    'Legal': (AppRoutes.legal, null, null),
    'Cart': (AppRoutes.cart, null, null),
    'Cart (student)': (AppRoutes.cart, null, UserRole.student),
    'Checkout': (AppRoutes.checkout, null, UserRole.student),
    'Checkout gift': (AppRoutes.checkout, true, UserRole.student),
    'Payment pending': (AppRoutes.paymentResult, 'pending', null),
    'Payment success': (AppRoutes.paymentResult, 'success', null),
    'Payment failed': (AppRoutes.paymentResult, 'failed', null),
    'Login': (AppRoutes.login, null, null),
    'Signup': (AppRoutes.signup, null, null),
    'Signup student': (AppRoutes.signup, 'student', null),
    'Signup instructor': (AppRoutes.signup, 'instructor', null),
    'Forgot password': (AppRoutes.forgotPassword, null, null),
    'Reset password': (AppRoutes.resetPassword, null, null),
    'Notifications': (AppRoutes.notifications, null, UserRole.student),
    'Settings': (AppRoutes.settings, null, null),
    'Chatbot': (AppRoutes.chatbot, null, null),
    'S Dashboard': (AppRoutes.studentDashboard, null, UserRole.student),
    'S My courses': (AppRoutes.myCourses, null, UserRole.student),
    'S Player': (AppRoutes.player, null, UserRole.student),
    'S Player (server)': (
      AppRoutes.player,
      const PlayerArgs(1),
      UserRole.student,
    ),
    'S Player text lesson': (
      AppRoutes.player,
      const PlayerArgs(1, lessonId: 102),
      UserRole.student,
    ),
    'S Player locked lesson': (
      AppRoutes.player,
      const PlayerArgs(1, lessonId: fakeLockedLesson),
      UserRole.student,
    ),
    'S Player not enrolled': (
      AppRoutes.player,
      const PlayerArgs(999),
      UserRole.student,
    ),
    'S Quiz': (AppRoutes.quiz, null, UserRole.student),
    'S Quiz (server)': (AppRoutes.quiz, fakeQuizId, UserRole.student),
    'S Certificates': (AppRoutes.certificates, null, UserRole.student),
    'S Trainings': (AppRoutes.myTrainings, null, UserRole.student),
    'S Live classes': (AppRoutes.liveClasses, null, UserRole.student),
    'S Teachers': (AppRoutes.teachers, null, UserRole.student),
    'S Messages': (AppRoutes.messages, null, UserRole.student),
    'S Chat': (AppRoutes.chat, null, UserRole.student),
    'S Chat (server)': (AppRoutes.chat, const ChatTarget(threadId: fakeThreadId, userId: 5, name: 'Sara Khan'), UserRole.student),
    'S Chat (new)': (AppRoutes.chat, const ChatTarget(userId: 6, name: 'Ali Raza'), UserRole.student),
    'S Wishlist': (AppRoutes.wishlist, null, UserRole.student),
    'S Purchases': (AppRoutes.purchases, null, UserRole.student),
    'S Invoice': (AppRoutes.invoice, fakeInvoiceId, UserRole.student),
    'S My vouchers': (AppRoutes.myVouchers, null, UserRole.student),
    'S Exam bookings': (AppRoutes.examBookings, null, UserRole.student),
    'S Booking details': (
      AppRoutes.bookingDetails,
      const BookingRef('exam', fakeBookingNo),
      UserRole.student,
    ),
    'S NCTA booking details': (
      AppRoutes.bookingDetails,
      const BookingRef('ncta', fakeNctaNo),
      UserRole.student,
    ),
    'S Support': (AppRoutes.support, null, UserRole.student),
    'S New ticket': (AppRoutes.newTicket, null, UserRole.student),
    'S Ticket chat': (
      AppRoutes.ticketChat,
      fakeTicketId,
      UserRole.student,
    ),
    'S Profile settings': (AppRoutes.profileSettings, null, UserRole.student),
    'S Apply instructor': (
      AppRoutes.becomeInstructorApply,
      null,
      UserRole.student,
    ),
    'S Gift course': (AppRoutes.giftCourse, null, UserRole.student),
    'S Reviews': (AppRoutes.reviews, null, UserRole.student),
    'I Manage courses': (AppRoutes.manageCourses, null, UserRole.instructor),
    'I Wizard new': (AppRoutes.courseWizard, null, UserRole.instructor),
    'I Wizard edit': (AppRoutes.courseWizard, 501, UserRole.instructor),
    'I Curriculum': (AppRoutes.curriculum, null, UserRole.instructor),
    'I Curriculum course': (AppRoutes.curriculum, const IdTitle(501, 'Security+ Bootcamp'), UserRole.instructor),
    'I Quiz': (AppRoutes.quizManage, const QuizManageArgs(71, lessonTitle: 'CIA triad'), UserRole.instructor),
    'I Assessments': (AppRoutes.assessments, null, UserRole.instructor),
    'I Sales': (AppRoutes.salesReport, null, UserRole.instructor),
    'I Live': (AppRoutes.liveManage, null, UserRole.instructor),
    'I Live form': (AppRoutes.liveForm, null, UserRole.instructor),
    'I Live form edit': (
      AppRoutes.liveForm,
      const LiveFormArgs(
          liveClass: HostLiveClass(id: 31, title: 'Security+ Q&A', classDate: '2027-01-10', startTime: '19:00')),
      UserRole.instructor,
    ),
    'I Students': (AppRoutes.enrolledStudents, null, UserRole.instructor),
    'I Earnings': (AppRoutes.earnings, null, UserRole.instructor),
    'I Wallets': (AppRoutes.payoutSettings, null, UserRole.instructor),
    'I Resume': (AppRoutes.resume, null, UserRole.instructor),
    'I My blogs': (AppRoutes.myBlogs, null, UserRole.instructor),
    'I Blog editor': (
      AppRoutes.blogEditor,
      const BlogEditorArgs(blog: InstructorBlog(id: 16, title: 'Five SOC tools')),
      UserRole.instructor,
    ),
  };

  // After the first frame: walk through the parts that only show after a tap.
  final flows =
      <
        String,
        Future<void> Function(
          WidgetTester,
          Future<void> Function(),
          List<String>,
        )
      >{
        'S Player (server)': (tester, settle, errors) async {
          for (final t in [
            'Resources',
            'Assessment',
            'Certificate',
            'Overview',
          ]) {
            final tab = find.text(t);
            if (tab.evaluate().isEmpty) continue;
            await tester.tap(tab.first, warnIfMissed: false);
            await settle();
          }
          final menu = find.byTooltip('Curriculum');
          if (menu.evaluate().isNotEmpty) {
            await tester.tap(menu.first, warnIfMissed: false);
            await settle();
          }
          if (find.text('Course content').evaluate().length != 1) {
            errors.add('the curriculum drawer did not open');
          }
        },
        'S Quiz (server)': (tester, settle, errors) async {
          // the lists are lazy: scroll until [f] is built, then tap it
          Future<bool> tapOn(Finder f) async {
            try {
              await tester.scrollUntilVisible(
                f,
                120,
                scrollable: find.byType(Scrollable).first,
              );
              // the whole widget on screen, so the tap lands on it
              await tester.ensureVisible(f.first);
              await tester.pump();
              await tester.tap(f.first, warnIfMissed: false);
              await settle();
              return true;
            } catch (_) {
              return false;
            }
          }

          // the earlier attempt's result page, and back
          if (!await tapOn(find.textContaining('Attempt 1'))) {
            errors.add('the old attempt is not listed');
            return;
          }
          if (find.text('Not passed').evaluate().length != 1) {
            errors.add('the old attempt result did not open');
          }
          String texts() => find
              .byType(Text)
              .evaluate()
              .map((e) => (e.widget as Text).data)
              .join(' | ');
          if (!await tapOn(find.text('Back to quiz'))) {
            errors.add('no Back to quiz: ${texts()}');
            return;
          }
          if (!await tapOn(find.text('Retake quiz'))) {
            errors.add('no Retake quiz: ${texts()}');
            return;
          }
          // every question type: mcq, mcq (2 answers), blanks, true / false
          for (var i = 0; i < 3; i++) {
            final next = find.text('Next');
            if (next.evaluate().isEmpty) break;
            await tester.tap(next.first, warnIfMissed: false);
            await settle();
          }
          if (find.text('Question 4 of 4').evaluate().length != 1) {
            errors.add('quiz did not reach its last question: ${texts()}');
          }
        },
      };

  final report = <String>[];
  final loc = RegExp(r'(lib/[\w/]+\.dart:\d+:\d+)');

  // Load the real Poppins font so text widths match a real phone
  // (the default test font draws every glyph as a wide square).
  setUpAll(() async {
    // screens on the /api/v1 backend get the fake server's data
    ApiClient.instance.httpClient = fakePublicApi();
    // no video plugin in tests: the player shows its "open video" box
    LessonVideo.debugCanPlay = false;
    final loader = FontLoader('Poppins');
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      final bytes = File('assets/fonts/Poppins-$w.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  });

  tearDownAll(() {
    File('build/responsive_report.txt').writeAsStringSync(report.join('\n'));
  });

  for (final r in routes.entries) {
    for (final s in sizes.entries) {
      testWidgets('${r.key} @ ${s.key}', (tester) async {
        // chat is off in the Play release: only its own screens turn it on
        FeatureFlags.debugChat = AppRoutes.chatRoutes.contains(r.value.$1) ? true : null;
        FeatureFlags.debugExamSales = AppRoutes.examSalesRoutes.contains(r.value.$1) ? true : null;
        FeatureFlags.debugReviews = r.value.$1 == AppRoutes.reviews ? true : null;
        addTearDown(() => FeatureFlags.debugChat = FeatureFlags.debugExamSales = FeatureFlags.debugReviews = null);
        final role = r.value.$3;
        if (role == null) {
          AuthController.instance.logout();
        } else {
          AuthController.instance.loginAs(role);
        }
        tester.view.physicalSize = s.value.$1;
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = s.value.$2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        final errors = <String>[];
        final old = FlutterError.onError;
        FlutterError.onError = (d) {
          final text = d.toString();
          final first = d.exceptionAsString().split('\n').first;
          final where = loc.allMatches(text).map((m) => m.group(1)).toSet();
          errors.add('$first  @ ${where.take(2).join(', ')}');
        };

        Future<void> settle() async {
          for (var i = 0; i < 10; i++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
        }

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            onGenerateRoute: (st) => AppRoutes.onGenerateRoute(
              RouteSettings(name: r.value.$1, arguments: r.value.$2),
            ),
          ),
        );
        await settle();

        // Shell: walk through all bottom tabs.
        if (r.value.$1 == AppRoutes.shell) {
          final nav = find.byType(NavigationDestination);
          final n = nav.evaluate().length;
          for (var i = 0; i < n; i++) {
            await tester.tap(nav.at(i), warnIfMissed: false);
            await settle();
          }
        }

        final flow = flows[r.key];
        if (flow != null) await flow(tester, settle, errors);

        // Let pending timers (splash, typing, etc.) finish, then unmount.
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 3));
        FlutterError.onError = old;

        for (final e in errors.toSet()) {
          report.add('${r.key} | ${s.key} | $e');
        }
        expect(
          errors.toSet(),
          isEmpty,
          reason: 'Layout error on ${r.key} @ ${s.key}',
        );
      });
    }
  }
}
