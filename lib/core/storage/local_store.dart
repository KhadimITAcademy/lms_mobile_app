import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Small key–value store on the phone (shared_preferences).
///
/// Keeps what must survive an app restart:
///   - the Sanctum login token (user stays logged in)
///   - "onboarding seen" (F02 is shown only once)
///   - the last app settings from the server (app starts offline too)
///
/// [init] is called once on the splash screen before anything else reads it.
class LocalStore {
  LocalStore._();
  static final LocalStore instance = LocalStore._();

  static const _kToken = 'auth_token';
  static const _kOnboarding = 'onboarding_seen';
  static const _kSettings = 'app_settings_json';
  static const _kUser = 'auth_user_json';

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  // ---------- login token ----------
  String? get token => _prefs?.getString(_kToken);

  Future<void> saveToken(String? token) async {
    if (token == null || token.isEmpty) {
      await _prefs?.remove(_kToken);
    } else {
      await _prefs?.setString(_kToken, token);
    }
  }

  // ---------- onboarding ----------
  bool get onboardingSeen => _prefs?.getBool(_kOnboarding) ?? false;

  Future<void> setOnboardingSeen() async =>
      _prefs?.setBool(_kOnboarding, true);

  // ---------- cached JSON ----------
  Map<String, dynamic>? get settingsJson => _readJson(_kSettings);

  Future<void> saveSettingsJson(Map<String, dynamic> json) async =>
      _prefs?.setString(_kSettings, jsonEncode(json));

  /// The logged-in user as the server sent it (app opens logged in, also offline).
  Map<String, dynamic>? get userJson => _readJson(_kUser);

  Future<void> saveUserJson(Map<String, dynamic>? json) async => json == null
      ? _prefs?.remove(_kUser)
      : _prefs?.setString(_kUser, jsonEncode(json));

  // ---------- a visitor's cart (guest checkout; website: session "guest_cart") ----------
  static const _kGuestCart = 'guest_cart_ids';

  List<int> get guestCart => [
        for (final s in _prefs?.getStringList(_kGuestCart) ?? const <String>[])
          if (int.tryParse(s) != null) int.parse(s),
      ];

  Future<void> saveGuestCart(List<int> ids) async => ids.isEmpty
      ? _prefs?.remove(_kGuestCart)
      : _prefs?.setStringList(_kGuestCart, [for (final i in ids) '$i']);

  // ---------- notifications: the last one seen, per user (the server keeps no "read") ----------
  int? notificationsSeen(int userId) => _prefs?.getInt('notif_seen_$userId');

  Future<void> saveNotificationsSeen(int userId, int id) async =>
      _prefs?.setInt('notif_seen_$userId', id);

  Map<String, dynamic>? _readJson(String key) {
    final raw = _prefs?.getString(key);
    if (raw == null) return null;
    try {
      final v = jsonDecode(raw);
      return v is Map<String, dynamic> ? v : null;
    } on FormatException {
      return null;
    }
  }
}
