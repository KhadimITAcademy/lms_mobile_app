import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lms_mobile_app/controllers/auth_controller.dart';
import 'package:lms_mobile_app/core/network/api_client.dart';
import 'package:lms_mobile_app/core/routes/app_routes.dart';
import 'package:lms_mobile_app/core/storage/local_store.dart';
import 'package:lms_mobile_app/core/storage/saved_login.dart';
import 'package:lms_mobile_app/core/theme/app_theme.dart';
import 'package:lms_mobile_app/views/public/auth_views.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Log In → "Remember me": email + password saved (secure storage) and filled
/// in next time; unticked = removed.
void main() {
  http.Response json(int status, Map<String, dynamic> body) =>
      http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    await LocalStore.instance.init();
    await ApiClient.instance.setToken(null);
    AuthController.instance.logout();
    ApiClient.instance.httpClient = MockClient((req) async {
      if (req.url.path.endsWith('/v1/auth/login')) {
        return json(200, {
          'success': true,
          'message': 'Login successful',
          'data': {
            'token': '5|abc',
            'user': {'id': 96, 'name': 'App Test', 'email': 'apptest@example.com', 'role': 'student'},
          },
        });
      }
      return json(404, {'success': false, 'message': 'Not found.'});
    });
  });

  Future<void> pumpLogin(WidgetTester t) async {
    t.view.physicalSize = const Size(360, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      onGenerateRoute: AppRoutes.onGenerateRoute,
      home: const LoginView(),
    ));
    await t.pumpAndSettle();
  }

  Future<void> logIn(WidgetTester t, {required bool remember}) async {
    await t.enterText(find.byType(TextField).at(0), 'apptest@example.com');
    await t.enterText(find.byType(TextField).at(1), 'secret123');
    if (remember) await t.tap(find.text('Remember me'));
    await t.pump();
    await t.tap(find.text('Log In'));
    await t.pump(const Duration(milliseconds: 300));
  }

  testWidgets('ticked: saved, then filled in on the next Log In screen', (t) async {
    await pumpLogin(t);
    expect(find.text('Remember me'), findsOneWidget);
    expect(t.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
    await logIn(t, remember: true);
    expect(await SavedLogin.instance.load(), ('apptest@example.com', 'secret123'));

    await t.pumpWidget(const SizedBox()); // leave the app
    await t.pumpAndSettle();
    AuthController.instance.logout();
    await pumpLogin(t);
    expect(t.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
    expect(find.text('apptest@example.com'), findsOneWidget);
    expect(t.widget<TextField>(find.byType(TextField).at(1)).controller!.text, 'secret123');
  });

  testWidgets('not ticked: nothing kept (an earlier saved login is removed)', (t) async {
    await SavedLogin.instance.save('old@example.com', 'oldpass');
    await pumpLogin(t);
    expect(t.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
    await t.tap(find.byType(Checkbox)); // untick
    await t.pump();
    await t.tap(find.text('Log In'));
    await t.pump(const Duration(milliseconds: 300));
    expect(await SavedLogin.instance.load(), isNull);
  });
}
