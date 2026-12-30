import 'package:flutter/foundation.dart' show visibleForTesting;

/// Features that can be switched off for a release without deleting their code.
class FeatureFlags {
  FeatureFlags._();

  /// The ONE chat switch. Off in the first Google Play release.
  ///
  /// Off hides every button and blocks every route of: student / instructor
  /// messages, the AI chatbot, WhatsApp chat and support ticket conversations.
  ///
  /// To turn chat on again change `defaultValue` to true (or build with
  /// `--dart-define=ENABLE_CHAT=true`).
  static const bool _chat = bool.fromEnvironment('ENABLE_CHAT', defaultValue: false);

  /// Tests of the chat screens turn it on.
  @visibleForTesting
  static bool? debugChat;

  static bool get chat => debugChat ?? _chat;
}
