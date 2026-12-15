import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lms_mobile_app/controllers/auth_controller.dart';
import 'package:lms_mobile_app/core/network/api_client.dart';
import 'package:lms_mobile_app/core/routes/app_routes.dart';
import 'package:lms_mobile_app/core/storage/local_store.dart';
import 'package:lms_mobile_app/core/theme/app_theme.dart';
import 'package:lms_mobile_app/views/public/auth_views.dart';
import 'package:lms_mobile_app/views/widgets/upload_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Sign up like the website's "Create Account" form: first "student or
/// instructor?", then one form (name, username, email + OTP, password,
/// phone +92, instructor: about + CV, terms, picture code).
void main() {
  final calls = <String>[];
  final bodies = <String>[];
  var registerBody = "";
  var usernameTaken = false;

  http.Response json(int status, Map<String, dynamic> body) => http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json'},
  );

  setUp(() async {
    calls.clear();
    bodies.clear();
    usernameTaken = false;
    SharedPreferences.setMockInitialValues({});
    await LocalStore.instance.init();
    AuthController.instance.logout();
    ApiClient.instance.httpClient = MockClient((req) async {
      calls.add('${req.method} ${req.url.path}');
      bodies.add(req.body);
      if (req.url.path.endsWith("/v1/auth/register")) registerBody = req.body;
      final p = req.url.path;
      if (p.endsWith('/v1/auth/otp/send')) {
        return json(200, {
          'success': true,
          'message': 'A 6-digit code was sent to your email.',
          'data': null,
        });
      }
      if (p.endsWith('/v1/auth/otp/verify')) {
        return json(200, {
          'success': true,
          'message': 'Code verified.',
          'data': null,
        });
      }
      if (p.endsWith('/v1/auth/register')) {
        if (usernameTaken) {
          return json(422, {
            'success': false,
            'message': 'The username has already been taken.',
            'errors': {
              'username': ['The username has already been taken.'],
            },
          });
        }
        final instructor = req.body.contains('name="instructor"');
        return json(201, {
          'success': true,
          'message': instructor
              ? 'Your instructor application has been sent. You can log in after the admin approves it.'
              : 'Welcome to IT Academy LMS!',
          'data': {
            'token': instructor ? null : '9|tok',
            'user': {
              'id': 120,
              'name': 'Sara Khan',
              'username': 'sara.khan',
              'email': 'sara@example.com',
              'role': instructor ? 'instructor' : 'student',
              'application_status': instructor ? 'pending' : 'none',
            },
          },
        });
      }
      return json(404, {
        'success': false,
        'message': 'Not found.',
        'code': 'not_found',
      });
    });
  });

  tearDown(() => UploadPicker.debugPick = null);

  group('website rules', () {
    test('name, username, email, password, phone, code', () {
      expect(SignupRules.name(''), 'Please enter your full name.');
      expect(SignupRules.name('A1'), contains('letters only'));
      expect(SignupRules.name('Al'), contains('at least 3'));
      expect(SignupRules.name("Sara O'Neil"), isNull);
      expect(SignupRules.username('sa'), contains('at least 4'));
      expect(SignupRules.username('sara@x'), contains('special characters'));
      expect(SignupRules.username('sara.khan_1'), isNull);
      expect(SignupRules.email('a@b'), contains('valid email'));
      expect(SignupRules.email('sara@example.com'), isNull);
      expect(SignupRules.otp('', sent: false), contains('Send OTP'));
      expect(SignupRules.otp('12345', sent: true), contains('6-digit'));
      expect(SignupRules.password('abcdefgh'), 'Use both letters and numbers.');
      expect(SignupRules.password('abc12'), contains('at least 8'));
      expect(SignupRules.password('abcd1234'), isNull);
      expect(
        SignupRules.phone('0300 1234567'),
        'Please enter a valid phone number.',
      );
      expect(SignupRules.phone('300 123-4567'), isNull);
      expect(SignupRules.fullPhone('300 123-4567'), '+923001234567');
      expect(SignupRules.code('abcd5', 'ABCD5'), isNull);
      expect(SignupRules.code('ABCD6', 'ABCD5'), contains('does not match'));
      expect(
        SignupRules.document(const UploadFile('cv.png', [1])),
        contains('PDF'),
      );
      expect(SignupRules.document(const UploadFile('cv.pdf', [1])), isNull);
    });
  });

  group('screens', () {
    Future<void> open(WidgetTester tester, [Object? role]) async {
      tester.view.physicalSize = const Size(420, 2800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          onGenerateRoute: (s) => AppRoutes.onGenerateRoute(
            RouteSettings(
              name: s.name == '/' ? AppRoutes.signup : s.name,
              arguments: s.name == '/' ? role : s.arguments,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Finder field(String hint) => find.widgetWithText(TextField, hint);

    Future<void> tapText(WidgetTester tester, String text) async {
      await tester.ensureVisible(find.text(text).first);
      await tester.tap(find.text(text).first);
      await tester.pump();
    }

    Future<void> fill(WidgetTester tester, {bool instructor = false}) async {
      await tester.enterText(
        field('Enter your name (last name optional)'),
        'Sara Khan',
      );
      await tester.enterText(field('Choose a username'), 'sara.khan');
      await tester.enterText(
        field('Enter your email address'),
        'sara@example.com',
      );
      await tapText(tester, 'Send OTP');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.enterText(
        field('Enter the 6-digit code sent to your email'),
        '123456',
      );
      await tester.enterText(field('Create a password'), 'secret123');
      await tester.enterText(field('3XX XXXXXXX'), '300 1234567');
      if (instructor) {
        await tester.enterText(
          field('Write a short description about yourself'),
          'CCNA trainer, 8 years.',
        );
        UploadPicker.debugPick = (_) async =>
            const UploadFile('sara-cv.pdf', [37, 80, 68, 70]);
        await tapText(tester, 'CV / Document *');
        await tester.pump();
      }
      await tester.ensureVisible(find.byType(Checkbox));
      await tester.tap(find.byType(Checkbox));
      final code = tester
          .state<SignupCaptchaState>(find.byType(SignupCaptcha))
          .code;
      await tester.enterText(field('Enter code'), code.toLowerCase());
      await tester.pump();
    }

    testWidgets('asks "student or instructor?" first', (tester) async {
      await open(tester);
      expect(find.text('Register as a Student'), findsOneWidget);
      expect(find.text('Register as an Instructor'), findsOneWidget);
      await tapText(tester, 'I want to teach');
      await tester.pumpAndSettle();
      expect(find.text('Apply as an instructor'), findsOneWidget);
      expect(find.text('About you *'), findsOneWidget);
      // switch to student without going back
      await tapText(tester, 'Student');
      await tester.pumpAndSettle();
      expect(find.text('Create account'), findsOneWidget);
      expect(find.text('About you *'), findsNothing);
    });

    testWidgets('empty form shows the website messages', (tester) async {
      await open(tester, 'student');
      await tapText(tester, 'Create Account');
      expect(find.text('Please enter your full name.'), findsOneWidget);
      expect(find.text('Please choose a username.'), findsOneWidget);
      expect(find.text('Please enter your email address.'), findsOneWidget);
      expect(
        find.text('Please tap "Send OTP" to get a code on your email.'),
        findsOneWidget,
      );
      expect(find.text('Please create a password.'), findsOneWidget);
      expect(find.text('Please enter your phone number.'), findsOneWidget);
      expect(
        find.text('Please agree to the Terms & Conditions and Privacy Policy.'),
        findsOneWidget,
      );
      expect(
        find.text('Please enter the code shown in the picture.'),
        findsOneWidget,
      );
      expect(calls.where((c) => c.contains('/register')), isEmpty);
    });

    testWidgets('student: OTP, verify, account, logged in', (tester) async {
      await open(tester, 'student');
      await fill(tester);
      expect(calls, contains('POST /api/v1/auth/otp/send'));
      await tapText(tester, 'Create Account');
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        calls,
        containsAllInOrder([
          'POST /api/v1/auth/otp/verify',
          'POST /api/v1/auth/register',
        ]),
      );
      final body = jsonDecode(registerBody) as Map;
      expect(body['phone'], '+923001234567');
      expect(body['otp_code'], '123456');
      expect(body['username'], 'sara.khan');
      expect(body.containsKey('instructor'), isFalse);
      expect(AuthController.instance.isLoggedIn, isTrue);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('instructor: about + CV sent, no login, application dialog', (
      tester,
    ) async {
      await open(tester, 'instructor');
      await fill(tester, instructor: true);
      expect(find.textContaining('sara-cv.pdf'), findsOneWidget);
      await tapText(tester, 'Create Account & Apply');
      await tester.pump(const Duration(milliseconds: 300));

      final body = registerBody;
      expect(body, contains('name="instructor"'));
      expect(body, contains('CCNA trainer, 8 years.'));
      expect(body, contains('filename="sara-cv.pdf"'));
      expect(AuthController.instance.isLoggedIn, isFalse);
      expect(find.text('Application sent'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome back 👋'), findsOneWidget); // login screen
    });

    testWidgets('instructor without CV is stopped on the phone', (
      tester,
    ) async {
      await open(tester, 'instructor');
      await tapText(tester, 'Create Account & Apply');
      expect(find.text('Please upload your CV / document.'), findsOneWidget);
      expect(
        find.text('Please write a short description about yourself.'),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('server 422 shows under its field; picture code changes', (
      tester,
    ) async {
      usernameTaken = true;
      await open(tester, 'student');
      await fill(tester);
      final before = tester
          .state<SignupCaptchaState>(find.byType(SignupCaptcha))
          .code;
      await tapText(tester, 'Create Account');
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('The username has already been taken.'), findsOneWidget);
      // a new picture is drawn for the next try (one in 32^5 chance of the same)
      final after = tester
          .state<SignupCaptchaState>(find.byType(SignupCaptcha))
          .code;
      expect(after == before, isFalse);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 61));
    });
  });
}
