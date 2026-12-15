import 'package:flutter_test/flutter_test.dart';
import 'package:lms_mobile_app/controllers/auth_controller.dart';
import 'package:lms_mobile_app/core/routes/app_routes.dart';
import 'package:lms_mobile_app/core/theme/app_theme.dart';
import 'package:lms_mobile_app/views/widgets/course_card.dart';
import 'package:lms_mobile_app/core/network/api_client.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_public_api.dart';

/// Home → Featured Courses carousel: 2 cards per phone screen, ‹ › arrows.
void main() {
  // Home data (GET /v1/home) from the fake server
  setUpAll(() => ApiClient.instance.httpClient = fakePublicApi());

  testWidgets('Featured carousel: arrows move one card, hide at the ends', (
    t,
  ) async {
    AuthController.instance.logout();
    t.view.physicalSize = const Size(360, 2400);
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

    final cards = find.descendant(
      of: find.byType(CourseCarousel),
      matching: find.byType(CourseCard),
    );
    final cardWidth = t.getSize(cards.first).width;
    expect(cardWidth, closeTo((360 - 32 - 12) / 2, 0.5)); // 2 per screen

    expect(find.byTooltip('Previous'), findsNothing);
    final x0 = t.getTopLeft(cards.at(1)).dx;
    await t.tap(find.byTooltip('Next'));
    await t.pumpAndSettle();
    expect(t.getTopLeft(cards.at(1)).dx, closeTo(x0 - cardWidth - 12, 0.5));
    expect(find.byTooltip('Previous'), findsOneWidget);

    for (
      var i = 0;
      i < 10 && find.byTooltip('Next').evaluate().isNotEmpty;
      i++
    ) {
      await t.tap(find.byTooltip('Next'));
      await t.pumpAndSettle();
    }
    expect(find.byTooltip('Next'), findsNothing);
    expect(t.takeException(), isNull);
  });
}
