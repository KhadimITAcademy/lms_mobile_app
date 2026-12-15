import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';
import '../../models/app_settings_model.dart';

/// Repositories are the only classes that call the API. Controllers use
/// them and never build URLs or read JSON themselves.
///
/// App start-up data (F01, F23, F24).
class AppRepository {
  AppRepository._();
  static final AppRepository instance = AppRepository._();

  final _api = ApiClient.instance;

  /// true when the server answers.
  Future<bool> ping() async {
    try {
      await _api.v1Get(ApiEndpoints.ping);
      return true;
    } on ApiException {
      return false;
    }
  }

  /// Settings JSON as the server sent it (kept on the phone as a cache).
  Future<Map<String, dynamic>> settingsJson() async =>
      (await _api.v1Get(ApiEndpoints.appSettings)).map;

  Future<AppSettings> settings() async =>
      AppSettings.fromJson(await settingsJson());
}
