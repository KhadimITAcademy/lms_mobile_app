import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lms_mobile_app/controllers/auth_controller.dart';
import 'package:lms_mobile_app/core/network/api_client.dart';
import 'package:lms_mobile_app/core/routes/app_routes.dart';
import 'package:lms_mobile_app/core/theme/app_theme.dart';
import 'package:lms_mobile_app/data/repositories/learning_repository.dart';
import 'package:lms_mobile_app/data/static_data.dart';
import 'package:lms_mobile_app/models/learning_models.dart';
import 'package:lms_mobile_app/models/user_model.dart';
import 'package:lms_mobile_app/views/student/lesson_video.dart';
import 'package:lms_mobile_app/views/student/player_quiz_views.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_public_api.dart';

/// API Phase 5.1 – student learning (dashboard, my courses, player, progress,
/// quiz, certificates) on a fake /api/v1 server that answers like the
/// Laravel LearningController.
void main() {
  final calls = <String>[];
  final bodies = <String>[];
  final repo = LearningRepository.instance;

  setUp(() {
    calls.clear();
    bodies.clear();
    ApiClient.instance.httpClient = fakePublicApi(calls: calls, bodies: bodies);
    LessonVideo.debugCanPlay = false;
    AuthController.instance.loginAs(UserRole.student);
  });

  group('repository + JSON', () {
    test('dashboard: stats, continue learning, counts, categories', () async {
      final d = await repo.dashboard();
      expect(d.name, 'App Buyer');
      expect((d.enrolled, d.active, d.completed, d.instructors), (3, 2, 1, 2));
      expect(d.continueLearning, hasLength(2));
      expect(d.continueLearning.last.certificateUrl, contains('GOOD-123'));
      expect(d.upcomingLive, 1);
      expect(d.categories.first.$1, 1);
    });

    test('my courses: paged rows with progress, expiry, certificate', () async {
      final page = await repo.myCourses(search: ' net ', category: 2, oldest: true);
      expect(page.items, hasLength(3));
      final first = page.items.first;
      expect(first.course.id, StaticData.courses.first.id);
      expect(first.fraction, 0.4);
      expect(page.items[2].expired, isTrue);
      expect(page.items[1].certificateUrl, isNotNull);
      expect(calls.last, contains('search=net'));
      expect(calls.last, contains('category=2'));
      expect(calls.last, contains('sort=oldest'));
    });

    test('player: curriculum with the drip lock, current lesson, files', () async {
      final p = await repo.player(1);
      expect(p.modules, hasLength(2));
      expect(p.lessons.map((l) => l.id), [101, 102, 103, fakeLockedLesson]);
      expect(p.lessons.last.locked, isTrue);
      final l = p.lesson!;
      expect(l.id, 103);
      expect(l.quizId, fakeQuizId);
      expect((l.prevId, l.nextId, l.nextLocked), (102, fakeLockedLesson, true));
      expect(l.streamUrl, contains('/lessons/103/stream'));
      expect(l.resumeAt, 120);
      expect(l.points, hasLength(3));
      expect(p.otherFiles.single.$2, hasLength(2));
      expect(p.dumpsUrl, isNotNull);
      expect(p.watermark.enabled, isTrue);
      expect(p.certificate.eligible, isFalse);
    });

    test('player: lesson_id is sent; a locked lesson has no stream', () async {
      final p = await repo.player(1, lessonId: fakeLockedLesson);
      expect(calls.last, contains('lesson_id=$fakeLockedLesson'));
      expect(p.lesson!.locked, isTrue);
      expect(p.lesson!.lockedMessage, isNotEmpty);
      expect(p.lesson!.streamUrl, isNull);
    });

    test('player: not enrolled = 403 not_enrolled', () async {
      await expectLater(
        repo.player(999),
        throwsA(isA<ApiException>()
            .having((e) => e.statusCode, 'status', 403)
            .having((e) => e.code, 'code', 'not_enrolled')),
      );
    });

    test('progress every 5 s sends current + total', () async {
      final p = await repo.progress(103, 300, 750);
      expect(p.lessonId, 103);
      expect(p.justCompleted, isFalse);
      expect(calls.last, startsWith('POST /api/v1/student/lessons/103/progress'));
      expect(jsonDecode(bodies.last), {'current': 300, 'total': 750});
    });

    test('mark as complete: message from the server; locked = 403', () async {
      final p = await repo.toggleComplete(103);
      expect(p.done, isTrue);
      expect(p.message, 'Lesson completed.');
      await expectLater(
        repo.toggleComplete(fakeLockedLesson),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', 'locked')),
      );
    });

    test('quiz: questions of every type and the attempts', () async {
      final q = await repo.quiz(fakeQuizId);
      expect(q.questions.map((x) => x.type),
          ['mcq', 'mcq', 'fill_blanks', 'true_false']);
      expect(q.questions[1].answerCount, 2);
      expect(q.durationSeconds, 600);
      expect(q.attempts.single.passed, isFalse);
      expect(q.attemptsLeft, 2);
    });

    test('quiz submit: answers keyed by question id', () async {
      final r = await repo.submitQuiz(fakeQuizId, {
        1: ['Network'],
        2: ['HTTP', 'SSH'],
        3: ['443', '22'],
        4: 'false',
      });
      expect(r.attempt.passed, isTrue);
      expect(r.message, 'Your answers have been submitted.');
      expect(r.questions, hasLength(4));
      expect(jsonDecode(bodies.last), {
        'answers': {
          '1': ['Network'],
          '2': ['HTTP', 'SSH'],
          '3': ['443', '22'],
          '4': 'false',
        }
      });
    });

    test('quiz result: an old attempt with right and given answers', () async {
      final r = await repo.quizResult(fakeQuizId, 31);
      expect(r.attempt.passed, isFalse);
      expect(r.canRetake, isTrue);
      expect(r.questions[2].isRight, isFalse);
      expect(r.questions[2].yourAnswer, ['80', '22']);
      expect(r.questions[2].rightAnswer, ['443', '22']);
    });

    test('certificates + request', () async {
      final c = await repo.certificates();
      expect(c.certificates.single.identifier, 'GOOD-123');
      expect(c.certificates.single.issuedAt, isNotNull);
      expect(c.requests.single.status, 'pending');
      expect(await repo.requestCertificate(1, note: '  please '),
          'Certificate request sent successfully.');
      expect(jsonDecode(bodies.last), {'note': 'please'});
    });

    test('bad JSON values fall back to defaults', () {
      final p = PlayerData.fromJson({'modules': 'x', 'lesson': 5});
      expect(p.modules, isEmpty);
      expect(p.lesson, isNull);
      final q = QuizData.fromJson({'retake': null, 'questions': [1, 'a']});
      expect(q.retake, 1);
      expect(q.questions, isEmpty);
    });
  });

  group('screens', () {
    Future<void> open(WidgetTester tester, String route, [Object? args]) async {
      tester.view.physicalSize = const Size(400, 860);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        onGenerateRoute: (s) => AppRoutes.onGenerateRoute(
            RouteSettings(name: route, arguments: args)),
      ));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    testWidgets('dashboard shows server data', (tester) async {
      await open(tester, AppRoutes.studentDashboard);
      expect(find.textContaining(StaticData.courses.first.title), findsWidgets);
    });

    testWidgets('my courses lists the enrolled courses', (tester) async {
      await open(tester, AppRoutes.myCourses);
      expect(find.text(StaticData.courses.first.title), findsOneWidget);
      expect(calls.any((c) => c.contains('/v1/student/courses?')), isTrue);
    });

    testWidgets('certificates: certificate + pending request', (tester) async {
      await open(tester, AppRoutes.certificates);
      expect(find.textContaining('GOOD-123'), findsWidgets);
    });

    testWidgets('player: lesson, locked Next, mark as complete', (tester) async {
      await open(tester, AppRoutes.player, const PlayerArgs(1));
      expect(find.textContaining('Networking basics: OSI'), findsWidgets);
      expect(find.text('2 of 4 lessons completed'), findsOneWidget);
      // the next lesson is locked by the drip rule
      final next = tester.widget<ButtonStyleButton>(
          find.ancestor(of: find.text('Next'), matching: find.byWidgetPredicate((w) => w is ButtonStyleButton)));
      expect(next.onPressed, isNull);
      // no video plugin here: the "open video" box
      expect(find.text('Open video'), findsOneWidget);

      await tester.tap(find.text('Mark as complete'));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(calls.any((c) => c.startsWith('POST /api/v1/student/lessons/103/complete')), isTrue);
      expect(find.text('Lesson completed.'), findsOneWidget);
    });

    testWidgets('player: not enrolled shows the server message', (tester) async {
      await open(tester, AppRoutes.player, const PlayerArgs(999));
      expect(find.text('Not registered for this course.'), findsOneWidget);
    });

    testWidgets('quiz: answer every type, submit, see the result', (tester) async {
      await open(tester, AppRoutes.quiz, fakeQuizId);
      expect(find.text('2 of 3'), findsOneWidget); // attempts left
      await tester.tap(find.text('Retake quiz'));
      await tester.pump();

      // submitting with an empty answer is stopped on the phone
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.text('Next'));
        await tester.pump();
      }
      await tester.tap(find.text('Submit'));
      await tester.pump();
      expect(find.text('Please answer every question.'), findsOneWidget);
      expect(find.text('Question 1 of 4'), findsOneWidget);

      await tester.tap(find.text('Network'));
      await tester.tap(find.text('Next'));
      await tester.pump();
      await tester.tap(find.text('HTTP'));
      await tester.tap(find.text('SSH'));
      await tester.tap(find.text('Next'));
      await tester.pump();
      await tester.enterText(find.byType(TextField).at(0), '443');
      await tester.enterText(find.byType(TextField).at(1), '22');
      await tester.tap(find.text('Next'));
      await tester.pump();
      await tester.tap(find.text('False'));
      await tester.pump();
      await tester.tap(find.text('Submit'));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(find.text('Passed'), findsOneWidget);
      final sent = jsonDecode(bodies.lastWhere((b) => b.contains('answers')));
      expect(sent['answers'], {
        '1': ['Network'],
        '2': ['HTTP', 'SSH'],
        '3': ['443', '22'],
        '4': 'false',
      });
      // leave the page so the quiz timer stops
      await tester.pumpWidget(const SizedBox());
    });
  });
}
