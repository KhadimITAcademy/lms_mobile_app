import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';

/// Result of login / register: the token (null for an instructor
/// application, which waits for admin approval) and the user JSON.
class AuthResult {
  final String? token;
  final Map<String, dynamic> user;
  final String message;
  const AuthResult(this.token, this.user, this.message);
}

/// The website's "Create Account" form (F21): the same fields for a student,
/// plus "About you" and the CV for an instructor application.
class SignupDraft {
  final String name;
  final String username;
  final String email;

  /// Full number as the website sends it, e.g. "+923001234567".
  final String phone;
  final String password;
  final String otp;
  final bool asInstructor;
  final String description;
  final UploadFile? document;

  const SignupDraft({
    this.name = '',
    this.username = '',
    required this.email,
    this.phone = '',
    this.password = '',
    this.otp = '',
    this.asInstructor = false,
    this.description = '',
    this.document,
  });
}

/// Login / sign-up calls (F20, F21) → /api/v1/auth/...
class AuthRepository {
  AuthRepository._();
  static final AuthRepository instance = AuthRepository._();

  final _api = ApiClient.instance;

  /// Device name sent with login so each phone keeps its own token.
  static const deviceName = 'ITACADEMYLMS app';

  AuthResult _result(ApiResponse r) => AuthResult(
        r.map['token'] as String?,
        r.map['user'] is Map<String, dynamic>
            ? r.map['user'] as Map<String, dynamic>
            : const {},
        r.message,
      );

  Future<AuthResult> login(String email, String password) async =>
      _result(await _api.v1Post(ApiEndpoints.login, body: {
        'email': email.trim(),
        'password': password,
        'device_name': deviceName,
      }));

  /// Sign in with Apple: the server checks Apple's identity token and logs
  /// in (or creates) the account with Apple's email.
  Future<AuthResult> appleLogin({
    required String identityToken,
    required String nonce,
    String? givenName,
    String? familyName,
  }) async =>
      _result(await _api.v1Post(ApiEndpoints.appleLogin, body: {
        'identity_token': identityToken,
        'nonce': nonce,
        if ((givenName ?? '').isNotEmpty) 'given_name': givenName,
        if ((familyName ?? '').isNotEmpty) 'family_name': familyName,
        'device_name': deviceName,
      }));

  /// true when [value] is already used by another account.
  Future<bool> isTaken(String type, String value) async =>
      (await _api.v1Post(ApiEndpoints.checkTaken,
              body: {'type': type, 'value': value.trim()}))
          .map['exists'] ==
      true;

  /// Emails the 6-digit code. Returns the server message.
  Future<String> sendOtp(String email) async =>
      (await _api.v1Post(ApiEndpoints.otpSend, body: {'email': email.trim()}))
          .message;

  Future<void> verifyOtp(String email, String code) =>
      _api.v1Post(ApiEndpoints.otpVerify,
          body: {'email': email.trim(), 'otp_code': code.trim()});

  /// Student: account + token. Instructor: account + application (with the
  /// CV, multipart); no token until the admin approves it.
  Future<AuthResult> register(SignupDraft d) async {
    final fields = <String, String>{
      'name': d.name.trim(),
      'username': d.username.trim(),
      'email': d.email.trim(),
      if (d.phone.trim().isNotEmpty) 'phone': d.phone.trim(),
      'password': d.password,
      'otp_code': d.otp.trim(),
      'device_name': deviceName,
    };
    if (d.asInstructor) {
      return _result(await _api.v1Upload(
        ApiEndpoints.register,
        fields: {
          ...fields,
          'instructor': '1',
          'description': d.description.trim(),
        },
        uploads: {'document': ?d.document},
      ));
    }
    return _result(await _api.v1Post(ApiEndpoints.register, body: fields));
  }

  /// Sends the website's password reset link email. Returns the message.
  Future<String> forgotPassword(String email) async =>
      (await _api.v1Post(ApiEndpoints.forgotPassword,
              body: {'email': email.trim()}))
          .message;

  Future<String> resetPassword(
          {required String token,
          required String email,
          required String password,
          required String confirm}) async =>
      (await _api.v1Post(ApiEndpoints.resetPassword, body: {
        'token': token,
        'email': email.trim(),
        'password': password,
        'password_confirmation': confirm,
      }))
          .message;

  Future<Map<String, dynamic>> me() async =>
      (await _api.v1Get(ApiEndpoints.me)).map;

  /// A real `Future<void>` (not the call's `Future<ApiResponse>`), so
  /// `logout().catchError((_) {})` works when the phone is offline.
  Future<void> logout() async {
    await _api.v1Post(ApiEndpoints.logout);
  }

  Future<String> deleteAccount(String password) async =>
      (await _api.v1Post(ApiEndpoints.deleteAccount,
              body: {'password': password}))
          .message;

  /// Token + email from the reset link in the email:
  ///   https://…/reset-password/{token}?email=you%40example.com
  /// Returns null when the text is not such a link.
  static (String token, String? email)? parseResetLink(String text) {
    final m = RegExp(r'reset-password/([A-Za-z0-9]+)').firstMatch(text.trim());
    if (m == null) return null;
    final uri = Uri.tryParse(text.trim());
    final email = uri?.queryParameters['email'];
    return (m.group(1)!, email == null || email.isEmpty ? null : email);
  }
}
