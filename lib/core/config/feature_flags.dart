import 'package:flutter/foundation.dart' show visibleForTesting;

import '../../models/course_model.dart' show FaqModel;

/// Features that can be switched off for a release without deleting their code.
class FeatureFlags {
  FeatureFlags._();

  /// The ONE chat switch. Off in the first Google Play release.
  ///
  /// Off hides every button and blocks every route of: student / instructor
  /// messages, the AI chatbot, WhatsApp chat and support ticket conversations
  /// (the form for a new ticket stays: "Report" uses it).
  ///
  /// To turn chat on again change `defaultValue` to true (or build with
  /// `--dart-define=ENABLE_CHAT=true`).
  static const bool _chat = bool.fromEnvironment('ENABLE_CHAT', defaultValue: false);

  /// Tests of the chat screens turn it on.
  @visibleForTesting
  static bool? debugChat;

  static bool get chat => debugChat ?? _chat;

  /// Selling exam vouchers and booking exams (also NCTA). Off in the Google
  /// Play release: no tab, banner, button, request or checkout; the student's
  /// own vouchers and bookings can still be opened.
  /// On again: `--dart-define=ENABLE_EXAM_SALES=true`.
  static const bool _examSales = bool.fromEnvironment('ENABLE_EXAM_SALES', defaultValue: false);

  @visibleForTesting
  static bool? debugExamSales;

  static bool get examSales => debugExamSales ?? _examSales;

  /// Course reviews, ratings, student quotes and blog comments: reading and
  /// writing. Off in the Google Play release.
  /// On again: `--dart-define=ENABLE_REVIEWS=true`.
  static const bool _reviews = bool.fromEnvironment('ENABLE_REVIEWS', defaultValue: false);

  @visibleForTesting
  static bool? debugReviews;

  static bool get reviews => debugReviews ?? _reviews;

  static final _examWords =
      RegExp(r'voucher|\bncta\b|exam booking|book(ing)? (your |an |the )?exam|test cent(er|re)', caseSensitive: false);

  /// A short text from the server (news strip, course list) that sells vouchers
  /// or exams: not shown while [examSales] is off.
  static bool hidesText(String text) => !examSales && _examWords.hasMatch(text);

  /// Questions of the course page, FAQ and Help Center without the ones about buying vouchers / exams.
  static List<FaqModel> faqs(List<FaqModel> all) => [
        for (final f in all)
          if (!hidesText('${f.question} ${f.answer}')) f,
      ];
}
