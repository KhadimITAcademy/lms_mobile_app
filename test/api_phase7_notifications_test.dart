import 'package:flutter_test/flutter_test.dart';
import 'package:lms_mobile_app/controllers/auth_controller.dart';
import 'package:lms_mobile_app/controllers/notification_controller.dart';
import 'package:lms_mobile_app/core/network/api_client.dart';
import 'package:lms_mobile_app/core/routes/app_routes.dart';
import 'package:lms_mobile_app/core/storage/local_store.dart';
import 'package:lms_mobile_app/core/theme/app_theme.dart';
import 'package:lms_mobile_app/data/repositories/notification_repository.dart';
import 'package:lms_mobile_app/models/notification_models.dart';
import 'package:lms_mobile_app/models/user_model.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_public_api.dart';

/// API Phase 7 – in-app notifications on a fake /api/v1/notifications server
/// (like Api/V1/NotificationController). The server keeps no "read" mark, so
/// the phone keeps the last seen id.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final calls = <String>[];
  NotificationRepository repo() => NotificationRepository.instance;
  NotificationController c() => NotificationController.instance;

  setUp(() async {
    calls.clear();
    SharedPreferences.setMockInitialValues({});
    await LocalStore.instance.init();
    ApiClient.instance.httpClient = fakePublicApi(calls: calls);
    AuthController.instance.loginAs(UserRole.student);
  });

  test('list: 20 a page, newest first, latest id', () async {
    final p1 = await repo().list();
    expect(p1.page.items, hasLength(20));
    expect(p1.page.hasMore, isTrue);
    expect(p1.latestId, 125);
    expect((p1.page.items.first.kind, p1.page.items.first.title), ('course', 'Course approved'));
    expect(p1.page.items[1].kind, 'certificate');
    final p2 = await repo().list(page: 2);
    expect(p2.page.items, hasLength(5));
    expect(p2.page.hasMore, isFalse);
  });

  test('summary: new phone counts the recent ones, else newer than the last seen', () async {
    expect((await repo().summary()).unread, 3);
    expect(calls.last, isNot(contains('after=')));
    expect((await repo().summary(after: 120)).unread, 5);
    expect(calls.last, contains('after=120'));
  });

  test('controller: badge → open list → all seen, kept on the phone', () async {
    await c().refresh();
    expect(c().unreadCount, 3);
    await c().load(1);
    expect(c().latestId, 125);
    await c().markAllSeen();
    expect(c().unreadCount, 0);
    expect(LocalStore.instance.notificationsSeen(AuthController.instance.user!.id), 125);
    await c().refresh();
    expect(calls.last, contains('after=125'));
    expect(c().unreadCount, 0);
  });

  test('what counts as new', () {
    const recent = AppNotification(id: 124, title: 'a', recent: true);
    const old = AppNotification(id: 110, title: 'b');
    expect(NotificationController.isNew(recent, null), isTrue);
    expect(NotificationController.isNew(old, null), isFalse);
    expect(NotificationController.isNew(recent, 123), isTrue);
    expect(NotificationController.isNew(recent, 124), isFalse);
  });

  testWidgets('screen shows the server list and clears the badge', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      onGenerateRoute: (s) => AppRoutes.onGenerateRoute(const RouteSettings(name: AppRoutes.notifications)),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Course approved'), findsOneWidget);
    expect(find.text('Certificate ready'), findsOneWidget);
    expect(find.text('Notification 125'), findsOneWidget);
    expect(c().unreadCount, 0);
    expect(tester.takeException(), isNull);
  });
}
