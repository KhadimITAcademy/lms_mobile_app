import 'package:flutter_test/flutter_test.dart';
import 'package:lms_mobile_app/core/config/app_config.dart';
import 'package:lms_mobile_app/core/network/api_endpoints.dart';

void main() {
  test('base URL has no trailing slash and api URL ends with /api', () {
    expect(AppConfig.baseUrl.endsWith('/'), isFalse);
    expect(AppConfig.apiUrl, '${AppConfig.baseUrl}/api');
  });

  test('endpoint paths start with / and build full URLs', () {
    expect(ApiEndpoints.login, '/v1/auth/login');
    expect(ApiEndpoints.me, '/v1/auth/me');
    expect('${AppConfig.apiUrl}${ApiEndpoints.appSettings}',
        '${AppConfig.baseUrl}/api/v1/app/settings');
  });
}
