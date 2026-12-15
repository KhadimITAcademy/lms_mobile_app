import '../controllers/app_settings_controller.dart';
import '../controllers/auth_controller.dart';
import 'network/api_client.dart';
import 'storage/local_store.dart';

/// Everything the app does once at start-up (called by the splash screen).
///
///   1. open the local store (token, onboarding flag, cached settings)
///   2. put the saved login token back into the API client
///   3. load the app settings from the server (cached copy when offline)
///   4. log the saved user back in (saved copy at once, then fresh from /auth/me)
///
/// Never throws: the app always opens, with defaults if needed.
class AppBootstrap {
  AppBootstrap._();

  /// Tests turn this off so no real network call is made.
  static bool useNetwork = true;

  static Future<void> run() async {
    try {
      await LocalStore.instance.init();
      ApiClient.instance.restoreToken();
      AuthController.instance.onboardingSeen =
          LocalStore.instance.onboardingSeen;
    } catch (_) {
      // no local store (e.g. unsupported platform): run without it
    }
    if (useNetwork) {
      await Future.wait([
        AppSettingsController.instance.load(),
        AuthController.instance.restore(),
      ]);
    }
  }
}
