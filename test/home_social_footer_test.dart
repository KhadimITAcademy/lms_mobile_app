import 'package:flutter_test/flutter_test.dart';
import 'package:lms_mobile_app/controllers/app_settings_controller.dart';
import 'package:lms_mobile_app/controllers/auth_controller.dart';
import 'package:lms_mobile_app/core/network/api_client.dart';
import 'package:lms_mobile_app/core/routes/app_routes.dart';
import 'package:lms_mobile_app/core/theme/app_theme.dart';
import 'package:lms_mobile_app/models/app_settings_model.dart';
import 'package:lms_mobile_app/views/public/home_view.dart';
import 'package:lms_mobile_app/views/public/info_views.dart';
import 'package:lms_mobile_app/views/widgets/app_logo.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_public_api.dart';

/// Home footer like the website footer: logo, about line, social icons
/// (links from app/settings), CEO line (from pages/about).
void main() {
  final before = AppSettingsController.instance.settings;
  setUp(() {
    ApiClient.instance.httpClient = fakePublicApi(); // CEO: "Founder Name"
    SocialFooter.reset();
  });
  tearDown(() => AppSettingsController.instance.settings = before);

  Future<void> pumpFooter(WidgetTester t, Map<String, String> social) async {
    AppSettingsController.instance.settings = AppSettings(social: social);
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        onGenerateRoute: AppRoutes.onGenerateRoute,
        home: const Scaffold(
          body: SingleChildScrollView(child: SocialFooter()),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('logo, about line, only the filled social links, CEO line', (
    t,
  ) async {
    await pumpFooter(t, {
      'facebook': 'https://www.facebook.com/ITAcademyPro1',
      'twitter': 'https://x.com/x', // the website footer has no X icon
      'instagram': 'https://www.instagram.com/itacademypro/',
      'youtube': '  ',
      'linkedin': 'https://www.linkedin.com/company/itacademy-pro/',
    });
    expect(find.byType(AppLogo), findsOneWidget);
    expect(
      find.textContaining('Empowering learners worldwide'),
      findsOneWidget,
    );
    expect(find.byTooltip('Facebook'), findsOneWidget);
    expect(find.byTooltip('Instagram'), findsOneWidget);
    expect(find.byTooltip('LinkedIn'), findsOneWidget);
    expect(find.byTooltip('YouTube'), findsNothing); // empty link
    expect(find.byTooltip('Twitter'), findsNothing);

    final xs = [
      'facebook',
      'instagram',
      'linkedin',
    ].map((k) => t.getCenter(find.byKey(ValueKey('social-$k'))).dx).toList();
    expect(xs[0] < xs[1] && xs[1] < xs[2], isTrue);

    // "CEO: Founder Name" (designation + name from pages/about)
    expect(find.textContaining('CEO: ', findRichText: true), findsOneWidget);
    expect(find.text('Founder Name'), findsOneWidget);
    await t.tap(find.text('Founder Name'));
    await t.pumpAndSettle();
    expect(find.byType(AboutView), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('no links → no icons; logo and CEO stay', (t) async {
    await pumpFooter(t, const {});
    expect(find.byType(IconButton), findsNothing);
    expect(find.byType(AppLogo), findsOneWidget);
    expect(find.text('Founder Name'), findsOneWidget);
  });

  testWidgets('home page ends with the footer', (t) async {
    AuthController.instance.logout();
    AppSettingsController.instance.settings = const AppSettings(
      social: {'youtube': 'https://youtube.com/@itacademypro1'},
    );
    t.view.physicalSize = const Size(360, 6000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        onGenerateRoute: (_) => AppRoutes.onGenerateRoute(
          const RouteSettings(name: AppRoutes.shell),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byType(SocialFooter), findsOneWidget);
    expect(find.byTooltip('YouTube'), findsOneWidget);
    // below the instructor banner (no student quotes in this release), CEO last
    expect(find.text('What Our Students Say'), findsNothing);
    final links = t.getTopLeft(find.text('Blog').first).dy;
    final icon = t.getTopLeft(find.byTooltip('YouTube')).dy;
    final ceo = t.getTopLeft(find.text('Founder Name')).dy;
    expect(links < icon && icon < ceo, isTrue);
    expect(t.takeException(), isNull);
  });
}
