import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lms_mobile_app/controllers/auth_controller.dart';
import 'package:lms_mobile_app/core/config/feature_flags.dart';
import 'package:lms_mobile_app/core/network/api_client.dart';
import 'package:lms_mobile_app/core/payments/payment_rules.dart';
import 'package:lms_mobile_app/core/routes/app_routes.dart';
import 'package:lms_mobile_app/core/theme/app_theme.dart';
import 'package:lms_mobile_app/models/checkout_models.dart';
import 'package:lms_mobile_app/views/instructor/instructor_other_views.dart';
import 'package:lms_mobile_app/views/public/cart_checkout_views.dart';
import 'package:lms_mobile_app/views/public/notifications_settings_views.dart';
import 'package:lms_mobile_app/views/public/payment_web_view.dart';
import 'package:lms_mobile_app/views/shell/main_shell.dart';
import 'package:lms_mobile_app/views/student/account_views.dart';
import 'package:lms_mobile_app/views/widgets/help_fab.dart';
import 'package:lms_mobile_app/models/user_model.dart';
import 'package:material_ui/material_ui.dart';

/// Rules of the Google Play release: chat off, only Google Play Billing on
/// Android, the privacy / delete account links.
void main() {
  final requests = <String>[];

  setUp(() {
    requests.clear();
    ApiClient.instance.httpClient = MockClient((r) async {
      requests.add('${r.method} ${r.url.path}');
      return http.Response('{"success":false,"message":"Not found."}', 404,
          headers: {'content-type': 'application/json'});
    });
  });

  Widget app(Widget home) =>
      MaterialApp(theme: AppTheme.light, home: home, onGenerateRoute: AppRoutes.onGenerateRoute);

  void tall(WidgetTester t) {
    t.view.physicalSize = const Size(420, 5000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
  }

  group('chat is off', () {
    test('flag', () => expect(FeatureFlags.chat, isFalse));

    testWidgets('every chat route opens the home screen', (t) async {
      late BuildContext context;
      await t.pumpWidget(app(Builder(builder: (c) {
        context = c;
        return const SizedBox();
      })));
      for (final r in AppRoutes.chatRoutes) {
        final route = AppRoutes.onGenerateRoute(RouteSettings(name: r)) as MaterialPageRoute;
        expect(route.builder(context), isA<MainShell>(), reason: r);
      }
    });

    testWidgets('student and instructor menus have no chat entries', (t) async {
      tall(t);
      addTearDown(AuthController.instance.logout);
      for (final (role, view) in [
        (UserRole.student, const StudentProfileView() as Widget),
        (UserRole.instructor, const InstructorMoreView() as Widget),
      ]) {
        AuthController.instance.loginAs(role);
        await t.pumpWidget(app(view));
        await t.pump();
        expect(find.text('App Settings'), findsOneWidget);
        expect(find.text('Messages'), findsNothing);
        expect(find.text('Support Tickets'), findsNothing);
      }
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('help button: no WhatsApp and no AI chat', (t) async {
      await t.pumpWidget(app(const Scaffold(floatingActionButton: HelpFab())));
      await t.tap(find.byType(FloatingActionButton));
      await t.pumpAndSettle();
      expect(find.text('Email us'), findsOneWidget);
      expect(find.text('Chat on WhatsApp'), findsNothing);
      expect(find.text('Ask our AI assistant'), findsNothing);
    });
  });

  group('payments on Android', () {
    const website = [
      PayMethod(identifier: 'authorizenet', title: 'Authorize.Net'),
      PayMethod(identifier: 'offline', title: 'Offline', isOffline: true, bankInformation: 'Bank: HBL'),
    ];
    const play = PayMethod(identifier: 'googleplay', title: 'Google Play Billing', isGooglePlay: true);

    test('only Google Play stays; other platforms keep their methods', () {
      expect(PaymentRules.methods([...website, play]), [play]);
      expect(PaymentRules.methods(website), isEmpty);
      expect(PaymentRules.named([('square', 'Square'), ('googleplay', 'Google Play')]), [('googleplay', 'Google Play')]);
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      expect(PaymentRules.methods(website), website);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('Google Play off on the server: nothing can be paid', (t) async {
      const order = OrderData(ref: 'R1', payable: 10, payableText: '\$10', gateway: 'authorizenet', methods: website);
      await t.pumpWidget(app(Scaffold(body: OrderPayPanel(order: order, onDone: (_) {}))));
      expect(find.text(PaymentRules.unavailable), findsOneWidget);
      expect(find.text('Authorize.Net'), findsNothing);
      expect(find.textContaining('HBL'), findsNothing);
      expect(find.textContaining('website'), findsNothing);
      expect(t.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed, isNull);

      await expectLater(PaymentFlow.pay(t.element(find.byType(OrderPayPanel)), order, 'authorizenet'),
          throwsA(isA<ApiException>()));
      expect(requests, isEmpty);
    });
  });

  testWidgets('Settings: Privacy Policy and Delete Account open the web pages', (t) async {
    tall(t);
    final opened = <String>[];
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (c) async {
      if (c.method == 'launch') opened.add((c.arguments as Map)['url'] as String);
      return true;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
    await t.pumpWidget(app(const AppSettingsView()));
    await t.tap(find.text('Privacy Policy'));
    await t.pump();
    await t.tap(find.text('Delete Account'));
    await t.pump();
    expect(opened, [
      'https://lms.itacademypro.com/privacy-policy',
      'https://lms.itacademypro.com/privacy-policy#delete-account',
    ]);
  });
}
