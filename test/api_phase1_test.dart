import 'package:flutter_test/flutter_test.dart';
import 'package:lms_mobile_app/core/network/api_client.dart';
import 'package:lms_mobile_app/core/storage/local_store.dart';
import 'package:lms_mobile_app/models/app_settings_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Phase 1 (API foundation): settings JSON, money format, API answers,
/// local store. Uses a copy of the real GET /api/v1/app/settings answer.
void main() {
  const json = <String, dynamic>{
    'app': {
      'name': 'IT Academy Pro',
      'slogan': 'A course based video CMS',
      'website': 'https://lms.itacademypro.com'
    },
    'branding': {
      'dark_logo': 'https://lms.itacademypro.com/uploads/dark_logo/x.png',
      'light_logo': null
    },
    'currency': {'code': 'USD', 'symbol': '\$', 'position': 'left-space'},
    'contact': {
      'email': 'contact@itacademypro.com',
      'phone': '+92 309 1331518',
      'whatsapp': '02137122247',
      'address': 'DHA, Karachi',
      'office_hours': ''
    },
    'social': {'facebook': 'https://facebook.com/x', 'twitter': ''},
    'features': {
      'guest_checkout': true,
      'training_checkout': false,
      'ai_chatbot': false
    },
    'payment_methods': [
      {'identifier': 'stripe', 'title': 'Stripe'},
      {'identifier': 'offline', 'title': 'Offline Payment'}
    ],
    'languages': ['English', 'Urdu'],
  };

  group('AppSettings.fromJson', () {
    final s = AppSettings.fromJson(json);

    test('reads app, contact and currency', () {
      expect(s.appName, 'IT Academy Pro');
      expect(s.phone, '+92 309 1331518');
      expect(s.whatsapp, '02137122247');
      expect(s.officeHours, '');
      expect(s.currencyPosition, 'left-space');
      expect(s.darkLogo, contains('dark_logo'));
      expect(s.lightLogo, isNull);
    });

    test('features, payment methods, languages, empty social links dropped', () {
      expect(s.guestCheckout, isTrue);
      expect(s.trainingCheckout, isFalse);
      expect(s.aiChatbot, isFalse);
      expect(s.becomeInstructor, isTrue); // missing → default
      expect(s.paymentMethods, [('stripe', 'Stripe'), ('offline', 'Offline Payment')]);
      expect(s.languages, ['English', 'Urdu']);
      expect(s.social.keys, ['facebook']);
    });

    test('empty JSON gives the defaults', () {
      final d = AppSettings.fromJson({});
      expect(d.appName, 'IT Academy Pro');
      expect(d.currencySymbol, '\$');
      expect(d.paymentMethods, isEmpty);
    });
  });

  test('money() follows the currency position like the website', () {
    String m(String pos) =>
        AppSettings(currencyPosition: pos, currencySymbol: '\$').money(149.5);
    expect(m('left'), '\$149.50');
    expect(m('left-space'), '\$ 149.50');
    expect(m('right'), '149.50\$');
    expect(m('right-space'), '149.50 \$');
  });

  group('ApiResponse', () {
    test('data, message and pagination meta', () {
      final r = ApiResponse.from({
        'success': true,
        'message': 'OK',
        'data': [1, 2],
        'meta': {'current_page': 1, 'last_page': 3, 'per_page': 2, 'total': 6}
      });
      expect(r.message, 'OK');
      expect(r.list, [1, 2]);
      expect(r.hasMore, isTrue);
      expect(r.map, isEmpty);
    });

    test('map data, no meta', () {
      final r = ApiResponse.from({'success': true, 'data': {'a': 1}});
      expect(r.map['a'], 1);
      expect(r.hasMore, isFalse);
    });
  });

  test('ApiException keeps 422 field errors', () {
    const e = ApiException('The email field is required.', 422, {
      'email': ['The email field is required.']
    });
    expect(e.field('email'), 'The email field is required.');
    expect(e.field('password'), isNull);
    expect(e.isNetwork, isFalse);
    expect(const ApiException('offline').isNetwork, isTrue);
  });

  test('LocalStore keeps token, onboarding flag and settings', () async {
    SharedPreferences.setMockInitialValues({});
    final store = LocalStore.instance;
    await store.init();

    expect(store.token, isNull);
    await store.saveToken('1|abc');
    expect(store.token, '1|abc');
    await store.saveToken(null);
    expect(store.token, isNull);

    expect(store.onboardingSeen, isFalse);
    await store.setOnboardingSeen();
    expect(store.onboardingSeen, isTrue);

    await store.saveSettingsJson(json);
    expect(AppSettings.fromJson(store.settingsJson!).phone, '+92 309 1331518');
  });
}
