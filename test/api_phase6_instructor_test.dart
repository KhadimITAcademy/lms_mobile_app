import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lms_mobile_app/controllers/auth_controller.dart';
import 'package:lms_mobile_app/controllers/instructor_controller.dart';
import 'package:lms_mobile_app/core/network/api_client.dart';
import 'package:lms_mobile_app/data/repositories/account_repository.dart';
import 'package:lms_mobile_app/data/repositories/instructor_repository.dart';
import 'package:lms_mobile_app/models/user_model.dart';

import 'helpers/fake_instructor_api.dart';
import 'helpers/fake_public_api.dart';

/// API Phase 6 – the instructor panel (dashboard, courses, curriculum,
/// lessons with a streamed video, quiz, sales, payouts, wallets, students,
/// live classes, resume, blogs) on a fake /api/v1/instructor server that
/// answers like Api/V1/InstructorCourseController + InstructorPanelController.
void main() {
  final calls = <String>[];
  final bodies = <String>[];
  final repo = InstructorRepository.instance;

  setUp(() {
    calls.clear();
    bodies.clear();
    fakeHasPendingPayout = false;
    fakeBlogsOff = false;
    ApiClient.instance.httpClient = fakePublicApi(calls: calls, bodies: bodies);
    AuthController.instance.loginAs(UserRole.instructor);
  });

  Map<String, dynamic> lastBody() => jsonDecode(bodies.last) as Map<String, dynamic>;

  group('6.1 courses + curriculum', () {
    test('dashboard: stats, charts and rating', () async {
      final d = await repo.dashboard();
      expect((d.courses, d.students, d.balanceText), (2, 12, '\$250.50'));
      expect(d.thisYear, hasLength(12));
      expect(d.viewsWeek, 35);
      expect(d.breakdown.first, (5, 70));
      expect(d.activities.single.title, 'New enrolment');
    });

    test('courses: list, counts and filters in the query', () async {
      final p = await repo.courses(status: 'draft', search: 'cloud');
      expect(p.page.items.map((c) => c.title), ['Security+ Bootcamp', 'Cloud Basics']);
      expect((p.counts['all'], p.counts['draft'], p.counts['missing']), (2, 1, 0));
      expect(calls.last, contains('status=draft'));
      expect(calls.last, contains('search=cloud'));
    });

    test('course form + detail', () async {
      final f = await repo.courseForm();
      expect(f.flatCategories.map((c) => c.title), ['Cybersecurity', 'Cybersecurity › CompTIA', 'Cloud']);
      expect(f.videoMaxMb, 1024);
      final c = await repo.course(fakeCourseId);
      expect((c.id, c.categoryId, c.level, c.discount), (fakeCourseId, 3, 'beginner', true));
      expect(c.requirements, ['A PC']);
      expect(c.dripRule, 'percentage');
    });

    test('status, duplicate and delete send the right calls', () async {
      expect(await repo.setStatus(502, 'pending'), contains('review'));
      expect(lastBody()['status'], 'pending');
      expect(await repo.duplicate(fakeCourseId), 'Course duplicated.');
      expect(await repo.deleteCourse(502), 'Course deleted successfully');
      expect(calls.last, startsWith('DELETE /api/v1/instructor/courses/502'));
    });

    test('curriculum, sections and a duplicate section title', () async {
      final c = await repo.curriculum(fakeCourseId);
      expect(c.sections.map((s) => s.title), ['Introduction', 'Network security']);
      expect(c.lessonCount, 3);
      expect(c.sections.first.lessons.first.quiz!.questions, 3);
      expect(await repo.addSection(fakeCourseId, 'Labs'), 'Section added successfully');
      await expectLater(
          repo.addSection(fakeCourseId, 'Introduction'),
          throwsA(isA<ApiException>().having((e) => e.code, 'code', 'duplicate')));
      await repo.sortSections(fakeCourseId, [62, 61]);
      expect(lastBody()['ids'], [62, 61]);
    });

    test('a lesson with its video goes up as one multipart stream', () async {
      final bytes = utf8.encode('fake-mp4-bytes');
      final sent = <int>[];
      final l = await repo.addLesson(
        fakeSectionId,
        const LessonDraft(title: 'New lesson', duration: '00:05:00'),
        video: UploadStream('intro.mp4', bytes.length, () => Stream.value(bytes)),
        onProgress: (s, _) => sent.add(s),
      );
      expect(l.id, 74);
      expect(calls.last, startsWith('POST /api/v1/instructor/sections/$fakeSectionId/lessons'));
      expect(bodies.last, contains('name="video"; filename="intro.mp4"'));
      expect(bodies.last, contains('fake-mp4-bytes'));
      expect(bodies.last, contains('name="title"'));
      expect(sent, isNotEmpty);
    });

    test('quiz: settings, questions and results', () async {
      final q = await repo.quiz(fakeLessonId);
      expect(q.quiz!.passMark, 5);
      expect(q.questions.map((x) => x.type), ['mcq', 'true_false', 'fill_blanks']);
      expect(q.questions[1].answers, ['true']);
      expect(q.results.single.best, 10);
      final added = await repo.addQuestion(fakeInsQuizId, title: 'Is MFA good?', type: 'true_false', answers: ['true']);
      expect(lastBody()['answer'], 'true');
      expect(lastBody().containsKey('options'), isFalse);
      expect(added.title, 'Is MFA good?');
      await repo.addQuestion(fakeInsQuizId, title: 'Pick', type: 'mcq', options: ['a', 'b'], answers: ['a']);
      expect(lastBody()['options'], ['a', 'b']);
      final (_, msg) = await repo.saveQuiz(fakeLessonId,
          title: 'Quiz 1', totalMark: 10, passMark: 5, retake: 2, duration: '00:10:00');
      expect(msg, 'Quiz updated.');
    });

    test('assessments list the quizzes per course', () async {
      final list = await repo.assessments();
      expect(list.single.quizzes.single.lessonId, fakeLessonId);
    });
  });

  group('6.2 money + students', () {
    test('sales with totals', () async {
      final s = await repo.sales();
      expect(s.page.items.single.revenueText, '\$28');
      expect(s.totals.sales, 1);
    });

    test('payouts: balance, pending and wallets', () async {
      var p = await repo.payouts();
      expect((p.canRequest, p.pending, p.balanceText), (true, null, '\$250.50'));
      expect(p.walletTypes.map((t) => t.key), contains('usdt_trc20'));
      fakeHasPendingPayout = true;
      p = await repo.payouts();
      expect(p.canRequest, isFalse);
      expect(p.pending!.canCancel, isTrue);
    });

    test('withdraw to a saved wallet or a new address', () async {
      await repo.requestPayout(100, walletId: 4);
      expect(lastBody(), {'amount': 100.0, 'wallet_id': 4});
      await repo.requestPayout(50, walletType: 'eth', address: ' 0xabc ', saveWallet: true);
      expect(lastBody()['wallet_address'], '0xabc');
      expect(lastBody()['save_wallet'], true);
      expect(await repo.cancelPayout(8), 'Your request has been deleted.');
    });

    test('wallets and students', () async {
      final w = await repo.wallets();
      expect(w.wallets.single.shortAddress, 'TR7N…Lj6t');
      final s = await repo.students(course: fakeCourseId);
      expect(s.page.items.single.courses.single.title, 'Security+ Bootcamp');
      expect(s.courses.single.id, fakeCourseId);
      expect(calls.last, contains('course=$fakeCourseId'));
    });

    test('chat with a student starts an instructor thread', () async {
      final t = await AccountRepository.instance.startThread(7, asInstructor: true);
      expect(calls.last, startsWith('POST /api/v1/instructor/messages/start'));
      expect(t.userId, 7);
    });
  });

  group('6.3 live, resume, blogs', () {
    test('live classes: tabs, choices and start', () async {
      final up = await repo.liveClasses();
      expect(up.page.items.single.state, 'upcoming');
      expect(up.categories, hasLength(2));
      final old = await repo.liveClasses(archive: true);
      expect(old.page.items.single.state, 'ended');
      expect(await repo.startLive(31), 'https://zoom.us/s/1');
    });

    test('resume', () async {
      final r = await repo.resume();
      expect(r.educations.single.years, '2015 – 2019');
      expect(r.about, 'I teach security.');
      expect(await repo.deleteEducation(0), 'Education deleted successfully.');
    });

    test('blogs: list, categories and turned off by the admin', () async {
      final b = await repo.blogs();
      expect(b.page.items.map((x) => x.status), ['published', 'pending']);
      expect(b.categories, hasLength(2));
      fakeBlogsOff = true;
      await expectLater(repo.blogs(), throwsA(isA<ApiException>().having((e) => e.code, 'code', 'blogs_off')));
    });
  });

  group('controller', () {
    test('version bumps tell open screens to reload', () {
      final c = InstructorController.instance;
      final v = c.version;
      c.changed();
      expect(c.version, v + 1);
    });
  });
}
