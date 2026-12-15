import 'package:material_ui/material_ui.dart';

import '../core/network/api_client.dart';
import '../core/storage/local_store.dart';
import '../data/repositories/app_repository.dart';
import '../models/app_settings_model.dart';

/// App settings from the server (name, logo, currency, contact, features,
/// payment methods). Loaded on the splash screen:
///   1. the last saved copy is shown at once (works offline),
///   2. the fresh copy from the server replaces it and is saved.
class AppSettingsController extends ChangeNotifier {
  AppSettingsController._();
  static final AppSettingsController instance = AppSettingsController._();

  AppSettings settings = const AppSettings();

  /// true once the server answered at least once in this app run.
  bool online = false;
  String? error;

  /// Called by the splash screen. Never throws.
  Future<void> load() async {
    final cached = LocalStore.instance.settingsJson;
    if (cached != null) settings = AppSettings.fromJson(cached);

    try {
      final json = await AppRepository.instance.settingsJson();
      settings = AppSettings.fromJson(json);
      await LocalStore.instance.saveSettingsJson(json);
      online = true;
      error = null;
    } on ApiException catch (e) {
      online = false;
      error = e.message;
    }
    notifyListeners();
  }
}
