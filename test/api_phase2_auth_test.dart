import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lms_mobile_app/controllers/auth_controller.dart';
import 'package:lms_mobile_app/core/network/api_client.dart';
import 'package:lms_mobile_app/core/storage/local_store.dart';
import 'package:lms_mobile_app/data/repositories/auth_repository.dart';
import 'package:lms_mobile_app/models/user_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Phase 2 (auth): user JSON, reset link, and the AuthController against
/// fake server answers (same JSON as the real /api/v1/auth endpoints).
void main() {
  const userJson = <String, dynamic>{
    'id': 96,
    'name': 'App Test',
    'username': 'apptest',
    'email': 'apptest@example.com',
    'phone': '+92 300 1112223',
    'role': 'student',
    'photo': 'https://lms.itacademypro.com/uploads/users/x.png',
    'has_photo': false,
    'biography': '',
    'skills': ['Networking', 'Linux'],
    'application_status': 'none',
  };

  http.Response json(int status, Map<String, dynamic> body) =>
      http.Response(jsonEncode(body), status,
          headers: {'content-type': 'application/json'});

  final calls = <String>[];

  /// Fake server: login ok for "good", admin for "admin@…", 401 on /me with "old".
  MockClient fakeServer() => MockClient((req) async {
        calls.add('${req.method} ${req.url.path}');
        final path = req.url.path;
        if (path.endsWith('/v1/auth/login')) {
          final b = jsonDecode(req.body) as Map;
          if (b['email'] == 'admin@example.com') {
            return json(403, {
              'success': false,
              'message': 'Admin accounts use the website.',
              'code': 'admin_account'
            });
          }
          if (b['password'] != 'good') {
            return json(422, {
              'success': false,
              'message': 'These credentials do not match our records.',
              'code': 'wrong_credentials',
              'errors': {
                'email': ['These credentials do not match our records.']
              }
            });
          }
          return json(200, {
            'success': true,
            'message': 'Login successful',
            'data': {'token': '5|abc', 'user': userJson}
          });
        }
        if (path.endsWith('/v1/auth/me')) {
          if (req.headers['Authorization'] == 'Bearer old') {
            return json(401, {'success': false, 'message': 'Please log in again.'});
          }
          return json(200, {'success': true, 'message': 'OK', 'data': userJson});
        }
        if (path.endsWith('/v1/auth/logout')) {
          return json(200, {'success': true, 'message': 'Logged out.', 'data': null});
        }
        return json(404, {'success': false, 'message': 'Not found.'});
      });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalStore.instance.init();
    ApiClient.instance.httpClient = fakeServer();
    await ApiClient.instance.setToken(null);
    calls.clear();
    AuthController.instance.logout();
  });

  test('UserModel.fromJson', () {
    final u = UserModel.fromJson(userJson);
    expect(u.role, UserRole.student);
    expect(u.username, 'apptest');
    expect(u.skills, ['Networking', 'Linux']);
    expect(u.initials, 'AT');
    expect(UserModel.roleFrom('instructor'), UserRole.instructor);
    expect(UserModel.roleFrom('???'), UserRole.guest);
  });

  test('reset link → token + email', () {
    final p = AuthRepository.parseResetLink(
        'https://lms.itacademypro.com/reset-password/ab12cd34?email=me%40x.com');
    expect(p?.$1, 'ab12cd34');
    expect(p?.$2, 'me@x.com');
    expect(AuthRepository.parseResetLink('hello'), isNull);
  });

  test('login saves token + user; logout clears them', () async {
    final auth = AuthController.instance;
    await auth.login('apptest@example.com', 'good');

    expect(auth.isStudent, isTrue);
    expect(auth.user!.name, 'App Test');
    expect(ApiClient.instance.token, '5|abc');
    expect(LocalStore.instance.token, '5|abc');
    expect(LocalStore.instance.userJson?['email'], 'apptest@example.com');

    auth.logout();
    await Future<void>.delayed(Duration.zero);
    expect(auth.isLoggedIn, isFalse);
    expect(LocalStore.instance.token, isNull);
    expect(LocalStore.instance.userJson, isNull);
    expect(calls, contains('POST /api/v1/auth/logout'));
  });

  test('wrong password → 422 field error, still logged out', () async {
    try {
      await AuthController.instance.login('apptest@example.com', 'bad');
      fail('should throw');
    } on ApiException catch (e) {
      expect(e.statusCode, 422);
      expect(e.code, 'wrong_credentials');
      expect(e.field('email'), contains('do not match'));
    }
    expect(AuthController.instance.isLoggedIn, isFalse);
    expect(AuthController.instance.busy, isFalse);
  });

  test('admin account → code admin_account', () async {
    await expectLater(
      AuthController.instance.login('admin@example.com', 'good'),
      throwsA(isA<ApiException>()
          .having((e) => e.code, 'code', 'admin_account')),
    );
  });

  test('restore: saved user at once, refreshed from /auth/me', () async {
    await ApiClient.instance.setToken('5|abc');
    await LocalStore.instance.saveUserJson({...userJson, 'name': 'Old Name'});
    await AuthController.instance.restore();
    expect(AuthController.instance.user!.name, 'App Test');
  });

  test('restore with an expired token logs out', () async {
    await ApiClient.instance.setToken('old');
    await LocalStore.instance.saveUserJson(userJson);
    await AuthController.instance.restore();
    expect(AuthController.instance.isLoggedIn, isFalse);
    expect(LocalStore.instance.token, isNull);
  });
}
