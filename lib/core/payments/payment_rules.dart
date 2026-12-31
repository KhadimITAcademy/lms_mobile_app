import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;

import '../../models/checkout_models.dart';

/// Which payment methods the app may offer.
///
/// Android (Google Play policy): only Google Play Billing, whatever the server
/// sends. Card, bank transfer and the website's payment page never show, also
/// when Google Play Billing is off on the server: then nothing can be bought.
/// Other platforms: the methods the server sends.
class PaymentRules {
  PaymentRules._();

  static const googlePlay = 'googleplay';

  static bool get googlePlayOnly => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static const unavailable = 'Purchases are not available in the app yet. Please check again later.';

  /// The payment methods of an order.
  static List<PayMethod> methods(List<PayMethod> all) =>
      googlePlayOnly ? all.where((m) => m.isGooglePlay).toList() : all;

  /// The payment methods of the app settings: (identifier, title).
  static List<(String, String)> named(List<(String, String)> all) =>
      googlePlayOnly ? all.where((m) => m.$1 == googlePlay).toList() : all;
}
