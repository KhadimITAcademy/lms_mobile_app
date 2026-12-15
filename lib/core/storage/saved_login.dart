import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// "Remember me" on the Log In screen: the email + password are kept
/// encrypted on the phone (Android Keystore / iOS Keychain), never in plain
/// shared preferences, and filled in the next time. Unticking it (or a
/// successful login without it) removes them.
class SavedLogin {
  SavedLogin._();
  static final SavedLogin instance = SavedLogin._();

  static const _storage = FlutterSecureStorage();
  static const _kEmail = 'saved_login_email';
  static const _kPassword = 'saved_login_password';

  /// (email, password) or null when nothing is saved.
  Future<(String, String)?> load() async {
    try {
      final email = await _storage.read(key: _kEmail);
      final password = await _storage.read(key: _kPassword);
      if (email == null || email.isEmpty || password == null) return null;
      return (email, password);
    } catch (_) {
      return null; // a broken keystore must never block the login screen
    }
  }

  Future<void> save(String email, String password) async {
    try {
      await _storage.write(key: _kEmail, value: email);
      await _storage.write(key: _kPassword, value: password);
    } catch (_) {}
  }

  Future<void> clear() async {
    try {
      await _storage.delete(key: _kEmail);
      await _storage.delete(key: _kPassword);
    } catch (_) {}
  }
}
