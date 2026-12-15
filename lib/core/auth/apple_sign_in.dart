import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../models/app_settings_model.dart';

/// What Apple gave back: sent to POST /api/v1/auth/apple.
class AppleSignInResult {
  final String identityToken;

  /// The random text whose SHA-256 went to Apple (the server compares them).
  final String nonce;

  /// Apple sends the name only the first time a user signs in to the app.
  final String? givenName;
  final String? familyName;

  const AppleSignInResult({
    required this.identityToken,
    required this.nonce,
    this.givenName,
    this.familyName,
  });
}

/// The user closed Apple's sheet / page: no message needed.
class AppleSignInCanceled implements Exception {
  const AppleSignInCanceled();
}

/// Sign in with Apple (admin > Settings > Social login > Apple login).
///
///   iOS:         Apple's own sheet (App ID with "Sign in with Apple").
///   Android:     Apple's web page with the admin's Services ID; Apple posts
///                the answer to the server's /api/v1/auth/apple/callback,
///                which opens the app again (intent:// link).
class AppleSignIn {
  AppleSignIn._();

  /// iOS only (the macOS app has no "Sign in with Apple" entitlement yet).
  static bool get _apple => !kIsWeb && Platform.isIOS;
  static bool get _android => !kIsWeb && Platform.isAndroid;

  /// Show the "Continue with Apple" button on this phone?
  static bool shownFor(AppSettings s) {
    if (!s.appleLogin) return false;
    if (_apple) return true;
    if (_android) {
      return s.appleServiceId.isNotEmpty && s.appleRedirectUrl.isNotEmpty;
    }
    return false;
  }

  /// Throws [AppleSignInCanceled] when the user closes Apple's sheet, or a
  /// message (String) when Apple login cannot be used.
  static Future<AppleSignInResult> signIn(AppSettings s) async {
    final nonce = randomNonce();
    try {
      final c = await SignInWithApple.getAppleIDCredential(
        scopes: const [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: sha256ofString(nonce),
        webAuthenticationOptions: _android
            ? WebAuthenticationOptions(
                clientId: s.appleServiceId,
                redirectUri: Uri.parse(s.appleRedirectUrl),
              )
            : null,
      );
      final token = c.identityToken ?? '';
      if (token.isEmpty) {
        throw 'Apple did not send a sign-in token. Please try again.';
      }
      return AppleSignInResult(
        identityToken: token,
        nonce: nonce,
        givenName: c.givenName,
        familyName: c.familyName,
      );
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) {
        throw const AppleSignInCanceled();
      }
      throw 'Apple sign-in failed. Please try again.';
    } on SignInWithAppleNotSupportedException {
      throw 'Apple sign-in is not supported on this device.';
    } on SignInWithAppleException {
      throw 'Apple sign-in failed. Please try again.';
    }
  }

  /// 32 random characters (Apple gets only their SHA-256).
  static String randomNonce([int length = 32]) {
    const chars =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final r = Random.secure();
    return List.generate(length, (_) => chars[r.nextInt(chars.length)]).join();
  }

  static String sha256ofString(String input) =>
      sha256.convert(utf8.encode(input)).toString();
}
