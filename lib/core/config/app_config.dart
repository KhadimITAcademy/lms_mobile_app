/// Where the app finds the Laravel backend.
///
/// ┌──────────────────────────────────────────────────────────────────────┐
/// │  To connect the app to a server, change ONLY [baseUrl] below.        │
/// └──────────────────────────────────────────────────────────────────────┘
///
/// Examples:
///   Live website ............ 'https://lms.itacademypro.com'
///   php artisan serve:
///     – Android emulator .... 'http://10.0.2.2:8000'   (10.0.2.2 = your PC)
///     – Real phone (same Wi-Fi) 'http://192.168.x.x:8000'
///       run: php artisan serve --host=0.0.0.0 --port=8000
///     – Chrome / Windows app  'http://127.0.0.1:8000'
///
/// It can also be set at build time without touching the code:
///   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
///   flutter build apk --dart-define=API_BASE_URL=https://lms.itacademypro.com 
class AppConfig {
  AppConfig._();

  /// The ONE variable: the Laravel site address (no trailing "/", no "/api").
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://lms.itacademypro.com',
  );

  /// Laravel serves routes/api.php under "/api".
  static String get apiUrl => '$baseUrl/api';

  /// How long a request may take before it fails.
  static const Duration timeout = Duration(seconds: 20);

  /// Shown on the splash screen; keep in step with pubspec.yaml "version".
  static const String appVersion = '1.0.16';

  /// The public web pages Google Play also has (Settings screen).
  static const String privacyPolicyUrl = 'https://lms.itacademypro.com/privacy-policy';
  static const String deleteAccountUrl = '$privacyPolicyUrl#delete-account';
}
