import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lms_mobile_app/controllers/auth_controller.dart';
import 'package:lms_mobile_app/core/auth/apple_sign_in.dart';
import 'package:lms_mobile_app/core/network/api_client.dart';
import 'package:lms_mobile_app/core/storage/local_store.dart';
import 'package:lms_mobile_app/models/app_settings_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Sign in with Apple: settings from /api/v1/app/settings, the nonce, and
/// POST /api/v1/auth/apple (same JSON as AppleAuthController).
void main() {
  http.Response json(int status, Map<String, dynamic> body) =>
      http.Response(jsonEncode(body), status,
          headers: {'content-type': 'application/json'});

  final sent = <Map<String, dynamic>>[];

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalStore.instance.init();
    sent.clear();
    ApiClient.instance.httpClient = MockClient((req) async {
      if (req.url.path.endsWith('/v1/auth/apple')) {
        final b = jsonDecode(req.body) as Map<String, dynamic>;
        sent.add(b);
        if (b['identity_token'] == 'bad') {
          return json(422, {
            'success': false,
            'message': 'Apple login could not be verified. Please try again.',
            'code': 'apple_token_invalid',
          });
        }
        return json(201, {
          'success': true,
          'message': 'Welcome! Your account has been created successfully.',
          'data': {
            'token': '9|apple',
            'user': {
              'id': 7,
              'name': 'Ali Khan',
              'username': 'ali-khan',
              'email': 'abc@privaterelay.appleid.com',
              'role': 'student',
            },
          },
        });
      }
      if (req.url.path.endsWith('/v1/auth/logout')) {
        return json(200, {'success': true, 'message': 'Logged out.'});
      }
      return json(404, {'success': false, 'message': 'Not found.'});
    });
    await ApiClient.instance.setToken(null);
    AuthController.instance.logout();
  });

  test('settings: apple_login block', () {
    final s = AppSettings.fromJson({
      'features': {'apple_login': true},
      'apple_login': {
        'active': true,
        'service_id': 'com.itacademypro.lms.signin',
        'redirect_url': 'https://lms.itacademypro.com/api/v1/auth/apple/callback',
      },
    });
    expect(s.appleLogin, isTrue);
    expect(s.appleServiceId, 'com.itacademypro.lms.signin');
    expect(s.appleRedirectUrl, endsWith('/api/v1/auth/apple/callback'));

    final off = AppSettings.fromJson({'features': {}});
    expect(off.appleLogin, isFalse);
    expect(off.appleServiceId, '');
    // the test machine is neither iOS nor Android: no button
    expect(AppleSignIn.shownFor(off), isFalse);
  });

  test('nonce: random, and Apple gets its SHA-256', () {
    final a = AppleSignIn.randomNonce(), b = AppleSignIn.randomNonce();
    expect(a.length, 32);
    expect(a, isNot(b));
    expect(
      AppleSignIn.sha256ofString('abc'),
      'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
    );
  });

  test('loginWithApple: token + user saved, name and nonce sent', () async {
    final msg = await AuthController.instance.loginWithApple(
      const AppleSignInResult(
        identityToken: 'jwt',
        nonce: 'n1',
        givenName: 'Ali',
        familyName: 'Khan',
      ),
    );
    expect(msg, startsWith('Welcome'));
    expect(AuthController.instance.isStudent, isTrue);
    expect(ApiClient.instance.token, '9|apple');
    expect(sent.single['identity_token'], 'jwt');
    expect(sent.single['nonce'], 'n1');
    expect(sent.single['given_name'], 'Ali');
    expect(sent.single['family_name'], 'Khan');
    expect(sent.single['device_name'], isNotEmpty);
  });

  test('bad Apple token → ApiException, still logged out', () async {
    await expectLater(
      AuthController.instance.loginWithApple(
        const AppleSignInResult(identityToken: 'bad', nonce: 'n'),
      ),
      throwsA(isA<ApiException>()
          .having((e) => e.code, 'code', 'apple_token_invalid')),
    );
    expect(AuthController.instance.isLoggedIn, isFalse);
    expect(sent.single.containsKey('given_name'), isFalse);
  });
}
