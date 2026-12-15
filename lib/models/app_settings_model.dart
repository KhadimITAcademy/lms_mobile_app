import '../core/config/app_config.dart';

/// App start-up settings from GET /api/v1/app/settings.
///
/// Every field has a default, so the app also works before the first
/// successful call (no internet on the very first start).
class AppSettings {
  final String appName;
  final String slogan;
  final String website;
  final String? darkLogo;
  final String? lightLogo;

  final String currencyCode;
  final String currencySymbol;
  final String currencyPosition; // left / right / left-space / right-space

  final String email;
  final String phone;
  final String whatsapp;
  final String address;
  final String officeHours;

  final Map<String, String> social; // facebook, twitter, linkedin, instagram, youtube

  final bool guestCheckout;
  final bool trainingCheckout;
  final bool emailVerification;
  final bool becomeInstructor;
  final bool instructorBlogs;
  final bool googleLogin;
  final bool facebookLogin;
  final bool aiChatbot;

  /// Active payment gateways: (identifier, title), e.g. ('stripe', 'Stripe').
  final List<(String, String)> paymentMethods;
  final List<String> languages;

  const AppSettings({
    this.appName = 'IT Academy Pro',
    this.slogan = '',
    this.website = AppConfig.baseUrl, // the server set in app_config.dart
    this.darkLogo,
    this.lightLogo,
    this.currencyCode = 'USD',
    this.currencySymbol = '\$',
    this.currencyPosition = 'left',
    this.email = 'contact@itacademypro.com',
    this.phone = '',
    this.whatsapp = '',
    this.address = '',
    this.officeHours = '',
    this.social = const {},
    this.guestCheckout = true,
    this.trainingCheckout = true,
    this.emailVerification = false,
    this.becomeInstructor = true,
    this.instructorBlogs = true,
    this.googleLogin = false,
    this.facebookLogin = false,
    this.aiChatbot = true,
    this.paymentMethods = const [],
    this.languages = const ['English'],
  });

  factory AppSettings.fromJson(Map<String, dynamic> j) {
    Map<String, dynamic> m(String k) =>
        j[k] is Map<String, dynamic> ? j[k] as Map<String, dynamic> : {};
    String s(Map<String, dynamic> map, String k, [String d = '']) {
      final v = map[k];
      return v == null || '$v'.isEmpty ? d : '$v';
    }

    final app = m('app'), brand = m('branding'), cur = m('currency');
    final contact = m('contact'), social = m('social'), f = m('features');
    const d = AppSettings();

    return AppSettings(
      appName: s(app, 'name', d.appName),
      slogan: s(app, 'slogan'),
      website: s(app, 'website', d.website),
      darkLogo: brand['dark_logo'] as String?,
      lightLogo: brand['light_logo'] as String?,
      currencyCode: s(cur, 'code', d.currencyCode),
      currencySymbol: s(cur, 'symbol', d.currencySymbol),
      currencyPosition: s(cur, 'position', d.currencyPosition),
      email: s(contact, 'email', d.email),
      phone: s(contact, 'phone'),
      whatsapp: s(contact, 'whatsapp'),
      address: s(contact, 'address'),
      officeHours: s(contact, 'office_hours'),
      social: {
        for (final e in social.entries)
          if ('${e.value ?? ''}'.isNotEmpty) e.key: '${e.value}',
      },
      guestCheckout: f['guest_checkout'] ?? d.guestCheckout,
      trainingCheckout: f['training_checkout'] ?? d.trainingCheckout,
      emailVerification: f['email_verification'] ?? d.emailVerification,
      becomeInstructor: f['become_instructor'] ?? d.becomeInstructor,
      instructorBlogs: f['instructor_blogs'] ?? d.instructorBlogs,
      googleLogin: f['google_login'] ?? d.googleLogin,
      facebookLogin: f['facebook_login'] ?? d.facebookLogin,
      aiChatbot: f['ai_chatbot'] ?? d.aiChatbot,
      paymentMethods: [
        for (final p in (j['payment_methods'] as List? ?? const []))
          if (p is Map) ('${p['identifier']}', '${p['title']}'),
      ],
      languages: [
        for (final l in (j['languages'] as List? ?? const [])) '$l',
      ],
    );
  }

  /// Same rule as the website's currency(): symbol on the left / right,
  /// with or without a space.
  String money(num value) {
    final v = value.toStringAsFixed(2);
    return switch (currencyPosition) {
      'right' => '$v$currencySymbol',
      'right-space' => '$v $currencySymbol',
      'left-space' => '$currencySymbol $v',
      _ => '$currencySymbol$v',
    };
  }
}
