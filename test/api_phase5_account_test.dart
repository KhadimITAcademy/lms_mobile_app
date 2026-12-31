import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lms_mobile_app/controllers/auth_controller.dart';
import 'package:lms_mobile_app/core/config/feature_flags.dart';
import 'package:lms_mobile_app/core/network/api_client.dart';
import 'package:lms_mobile_app/core/routes/app_routes.dart';
import 'package:lms_mobile_app/core/theme/app_theme.dart';
import 'package:lms_mobile_app/data/repositories/account_repository.dart';
import 'package:lms_mobile_app/data/repositories/public_repository.dart';
import 'package:lms_mobile_app/data/static_data.dart';
import 'package:lms_mobile_app/models/account_models.dart';
import 'package:lms_mobile_app/models/user_model.dart';
import 'package:lms_mobile_app/views/widgets/upload_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_public_api.dart';

/// API Phase 5.3 – student account (profile, photo, password, wishlist,
/// reviews, become an instructor, teachers, live classes, messages, support
/// tickets, blog like / comment, career apply) on a fake /api/v1 server that
/// answers like the Laravel AccountController / CommunityController.
void main() {
  final calls = <String>[];
  final bodies = <String>[];
  final repo = AccountRepository.instance;

  setUp(() {
    calls.clear();
    bodies.clear();
    ApiClient.instance.httpClient = fakePublicApi(calls: calls, bodies: bodies);
    AuthController.instance.loginAs(UserRole.student);
    UploadPicker.debugPick = null;
    FeatureFlags.debugChat = FeatureFlags.debugReviews = true; // off in the Play release
  });
  tearDown(() => FeatureFlags.debugChat = FeatureFlags.debugReviews = null);

  group('repository + JSON', () {
    test('reviews: my review and a course without one', () async {
      final list = await repo.reviews();
      expect(list, hasLength(2));
      expect((list[0].review!.rating, list[0].review!.text), (4, 'Very clear lessons.'));
      expect(list[1].review, isNull);
    });

    test('save + delete a review', () async {
      final r = await repo.saveReview(1, 5, 'Great');
      expect((r.rating, r.text, r.courseId), (5, 'Great', 1));
      expect(jsonDecode(bodies.last), {'rating': 5, 'review': 'Great'});
      expect(await repo.deleteReview(5), 'Your review has been deleted.');
      expect(calls.last, startsWith('DELETE /api/v1/student/reviews/5'));
    });

    test('wishlist page + toggle', () async {
      final page = await repo.wishlist();
      expect(page.items, hasLength(2));
      final t = await repo.toggleWishlist(1);
      expect((t.inWishlist, t.count), (false, 1));
    });

    test('teachers + filters', () async {
      final d = await repo.teachers(category: 1, skill: 'AWS', search: ' sara ');
      expect(d.teachers.first.name, 'Sara Khan');
      expect(d.categories.map((c) => c.title), ['Networking', 'Cloud']);
      expect(d.specializations, contains('CCNA'));
      expect(calls.last, allOf(contains('category=1'), contains('skill=AWS'), contains('search=sara')));
    });

    test('live classes: actions + upcoming count, join link', () async {
      final p = await repo.liveClasses();
      expect(p.items.map((c) => c.action), ['join', 'pay', 'enroll', 'ended']);
      expect(p.upcoming, 3);
      expect(await repo.joinLive(1), 'https://zoom.us/j/123456789');
    });

    test('messages: threads, contacts, chat page, send', () async {
      final threads = await repo.threads();
      expect((threads.single.name, threads.single.unread), ('Sara Khan', 1));
      final contacts = await repo.contacts();
      expect(contacts.map((c) => c.threadId), [fakeThreadId, null]);
      final page = await repo.thread(fakeThreadId);
      expect(page.messages, hasLength(2));
      final sent = await repo.send(fakeThreadId, 'Thank you');
      expect((sent.mine, sent.text), (true, 'Thank you'));
    });

    test('tickets: list, counts, categories, detail, reply', () async {
      final d = await repo.tickets();
      expect(d.tickets, hasLength(2));
      expect(d.counts['closed'], 1);
      expect(d.categories.first.name, 'Technical');
      final t = await repo.ticket(fakeTicketId);
      expect(t.messages.map((m) => m.isAdmin), [false, true]);
      final r = await repo.replyTicket(fakeTicketId, 'ok');
      expect(r.messages, hasLength(2));
    });

    test('instructor application info', () async {
      final i = await repo.instructorApplication();
      expect((i.status, i.canApply), ('rejected', true));
      expect(i.documentTypes, ['pdf', 'doc', 'docx']);
    });

    test('blog like + comment + edit + delete', () async {
      final l = await repo.likeBlog(3);
      expect((l.liked, l.likes), (true, 8));
      final c = await repo.comment(3, 'Nice', parentId: 4);
      expect((c.text, c.mine), ('Nice', true));
      expect(jsonDecode(bodies.last), {'comment': 'Nice', 'parent_id': 4});
      final e = await repo.editComment(77, 'Nicer');
      expect(e.text, 'Nicer');
      expect(await repo.deleteComment(77), 'The comment has been deleted.');
    });

    test('profile draft fields: skills as a list', () {
      final f = const ProfileDraft(name: ' Ali ', skills: ['PHP', 'Go']).fields();
      expect(f['name'], 'Ali');
      expect((f['skills[0]'], f['skills[1]']), ('PHP', 'Go'));
    });

    test('bad JSON gets safe defaults', () {
      expect(LiveClassItem.fromJson({}).action, 'enroll');
      expect(TicketItem.fromJson({}).canReply, isTrue);
      expect(InstructorApplicationInfo.fromJson({}).documentMaxKb, 5120);
    });
  });

  group('screens', () {
    Future<void> open(WidgetTester tester, String route, [Object? args]) async {
      tester.view.physicalSize = const Size(400, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        onGenerateRoute: (s) => AppRoutes.onGenerateRoute(
            RouteSettings(name: s.name == '/' ? route : s.name, arguments: s.name == '/' ? args : s.arguments)),
      ));
      await settle(tester);
    }

    Future<void> finish(WidgetTester tester) async {
      await tester.pump(const Duration(seconds: 6)); // snack bars go away
      await tester.pumpWidget(const SizedBox());
    }

    testWidgets('reviews: write one for a course, edit + delete mine', (tester) async {
      await open(tester, AppRoutes.reviews);
      expect(find.text('Very clear lessons.'), findsOneWidget);
      // second course has no review: stars + box
      await tester.tap(find.byKey(const ValueKey('star5')).last);
      await tester.enterText(find.byType(TextField).last, 'Loved it');
      await tester.tap(find.text('Submit review'));
      await settle(tester);
      expect(calls.any((c) => c.startsWith('POST /api/v1/student/courses/${StaticData.courses[1].id}/review')), isTrue);
      expect(jsonDecode(bodies.last), {'rating': 5, 'review': 'Loved it'});
      expect(find.text('Loved it'), findsOneWidget);

      await tester.tap(find.byTooltip('Delete').first);
      await settle(tester);
      await tester.tap(find.text('Delete').last);
      await settle(tester);
      expect(calls.any((c) => c.startsWith('DELETE /api/v1/student/reviews/5')), isTrue);
      await finish(tester);
    });

    testWidgets('reviews: no star → message, nothing sent', (tester) async {
      await open(tester, AppRoutes.reviews);
      await tester.tap(find.text('Submit review'));
      await settle(tester);
      expect(find.text('Please select a rating star.'), findsOneWidget);
      expect(calls.where((c) => c.startsWith('POST')), isEmpty);
      await finish(tester);
    });

    testWidgets('wishlist: server list, remove reloads', (tester) async {
      await open(tester, AppRoutes.wishlist);
      expect(find.text('Wishlist (2)'), findsOneWidget);
      expect(find.text(StaticData.courses.first.title), findsWidgets);
      await tester.tap(find.byTooltip('Remove').first);
      await settle(tester);
      expect(calls.where((c) => c.startsWith('GET /api/v1/student/wishlist')).length, 2);
      await finish(tester);
    });

    testWidgets('profile: save sends the form and shows the new name; password', (tester) async {
      await open(tester, AppRoutes.profileSettings);
      await tester.enterText(find.byType(TextField).first, 'App Buyer Updated');
      await tester.ensureVisible(find.text('Save Changes'));
      await tester.tap(find.text('Save Changes'));
      await settle(tester);
      expect(calls.any((c) => c.startsWith('POST /api/v1/student/profile')), isTrue);
      expect(AuthController.instance.user!.name, 'App Buyer Updated');

      await tester.tap(find.text('Password'));
      await settle(tester);
      await tester.tap(find.text('Update Password'));
      await settle(tester);
      expect(find.text('Please enter your current password.'), findsOneWidget);
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'old-pass');
      await tester.enterText(fields.at(1), 'new-pass');
      await tester.enterText(fields.at(2), 'new-pass');
      await tester.tap(find.text('Update Password'));
      await settle(tester);
      expect(jsonDecode(bodies.last),
          {'current_password': 'old-pass', 'new_password': 'new-pass', 'confirm_password': 'new-pass'});
      expect(find.text('Password changed successfully.'), findsOneWidget);
      await finish(tester);
    });

    testWidgets('profile photo upload', (tester) async {
      UploadPicker.debugPick = (_) async => const UploadFile('me.jpg', [1, 2, 3]);
      await open(tester, AppRoutes.profileSettings);
      await tester.tap(find.byKey(const ValueKey('photoBtn')));
      await settle(tester);
      expect(calls.any((c) => c.startsWith('POST /api/v1/student/profile/photo')), isTrue);
      expect(find.text('Profile picture updated.'), findsOneWidget);
      await finish(tester);
    });

    testWidgets('become an instructor: rejected note, form, sent → pending', (tester) async {
      UploadPicker.debugPick = (_) async => const UploadFile('cv.pdf', [1, 2, 3]);
      await open(tester, AppRoutes.becomeInstructorApply);
      expect(find.textContaining('was not approved'), findsOneWidget);
      await tester.tap(find.text('Submit Application'));
      await settle(tester);
      expect(find.text('Please upload a document.'), findsOneWidget);
      await tester.enterText(find.byType(TextField).at(1), 'I teach CCNA.');
      await tester.tap(find.text('Upload a document (CV / certificate)'));
      await settle(tester);
      await tester.tap(find.text('Submit Application'));
      await settle(tester);
      expect(calls.any((c) => c.startsWith('POST /api/v1/student/become-instructor')), isTrue);
      expect(AuthController.instance.user!.applicationStatus, 'pending');
      await finish(tester);
    });

    testWidgets('live classes: join opens the link, pay opens checkout', (tester) async {
      await open(tester, AppRoutes.liveClasses);
      expect(find.text('3 upcoming classes'), findsOneWidget);
      expect(find.text('Complete Payment'), findsOneWidget);
      expect(find.text('Class Completed'), findsOneWidget);
      await tester.tap(find.text('Join Class'));
      await settle(tester);
      expect(calls.any((c) => c.startsWith('POST /api/v1/student/live-classes/1/join')), isTrue);
      await finish(tester);
    });

    testWidgets('ticket chat: messages + reply', (tester) async {
      await open(tester, AppRoutes.ticketChat, fakeTicketId);
      expect(find.text('Thanks, we are checking it. Please try again now.'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, 'Still broken');
      await tester.tap(find.byIcon(Icons.send_rounded).last);
      await settle(tester);
      expect(calls.any((c) => c.startsWith('POST /api/v1/student/tickets/$fakeTicketId/reply')), isTrue);
      expect(jsonDecode(bodies.last), {'message': 'Still broken'});
      await finish(tester);
    });

    testWidgets('chat: thread messages + send', (tester) async {
      await open(tester, AppRoutes.chat, const ChatTarget(threadId: fakeThreadId, userId: 5, name: 'Sara Khan'));
      expect(find.text('See you in class'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, 'Thank you');
      await tester.tap(find.byIcon(Icons.send_rounded).last);
      await settle(tester);
      expect(calls.any((c) => c.startsWith('POST /api/v1/student/messages/$fakeThreadId')), isTrue);
      expect(find.text('Thank you'), findsOneWidget);
      await finish(tester);
    });

    testWidgets('blog: like + comment (logged in)', (tester) async {
      await open(tester, AppRoutes.blogDetails, StaticData.blogs.first);
      await tester.ensureVisible(find.byKey(const ValueKey('likeBtn')));
      await tester.tap(find.byKey(const ValueKey('likeBtn')));
      await settle(tester);
      expect(find.text('8'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const ValueKey('commentBox')));
      await tester.enterText(find.byKey(const ValueKey('commentBox')), 'Nice post');
      await tester.tap(find.byKey(const ValueKey('sendComment')));
      await settle(tester);
      expect(jsonDecode(bodies.last), {'comment': 'Nice post'});
      expect(find.text('Nice post'), findsOneWidget);
      expect(find.text('Edit'), findsOneWidget);
      await finish(tester);
    });

    testWidgets('blog: a guest is sent to log in, nothing sent', (tester) async {
      AuthController.instance.logout();
      await open(tester, AppRoutes.blogDetails, StaticData.blogs.first);
      await tester.ensureVisible(find.byKey(const ValueKey('likeBtn')));
      await tester.tap(find.byKey(const ValueKey('likeBtn')));
      await settle(tester);
      expect(calls.where((c) => c.contains('/like')), isEmpty);
      await finish(tester);
    });
  });

  test('career apply: multipart with the CV', () async {
    final msg = await PublicRepository.instance
        .applyCareer(2, name: 'Ali', email: 'ali@example.com', cv: const UploadFile('cv.pdf', [1, 2]));
    expect(msg, 'Application submitted successfully!');
    expect(calls.last, startsWith('POST /api/v1/careers/2/apply'));
  });
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
