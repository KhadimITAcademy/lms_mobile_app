import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../controllers/app_settings_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../core/auth/apple_sign_in.dart';
import '../../core/network/api_client.dart';
import '../../core/routes/app_routes.dart';
import '../../core/storage/saved_login.dart';
import '../../core/theme/app_colors.dart';
import '../../data/repositories/auth_repository.dart';
import '../widgets/app_logo.dart';
import '../widgets/common_widgets.dart';
import '../widgets/upload_picker.dart';

// F20 / F21 – log in, sign up (email code), forgot / reset password.
// Everything goes to /api/v1/auth (AuthRepository). Server errors are shown
// under the field they belong to (422) or in a snackbar.

class _AuthScaffold extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Widget> children;
  const _AuthScaffold({
    required this.title,
    required this.subtitle,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: AppLogo(height: 40),
          ),
          const SizedBox(height: 24),
          Text(
            title,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: const TextStyle(color: AppColors.text, height: 1.4),
          ),
          const SizedBox(height: 26),
          ...children,
        ],
      ),
    );
  }
}

/// Main button that shows a spinner while [busy].
class _SubmitButton extends StatelessWidget {
  final String label;
  final bool busy;
  final VoidCallback? onPressed;
  const _SubmitButton(this.label, {required this.busy, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: busy ? null : onPressed,
      child: busy
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: Colors.white,
              ),
            )
          : Text(label),
    );
  }
}

/// Google / Facebook / Apple buttons – only when the admin turned that login
/// on. (Google / Facebook inside the app need the SDK keys of the store app;
/// until then those buttons explain it.) Apple works: [_appleLogin].
Widget _socialButtons(BuildContext context) {
  final s = AppSettingsController.instance.settings;
  final items = [
    if (s.googleLogin)
      ('Google', Icons.g_mobiledata_rounded, const Color(0xFFDB4437)),
    if (s.facebookLogin)
      ('Facebook', Icons.facebook_rounded, const Color(0xFF1877F2)),
  ];
  final apple = AppleSignIn.shownFor(s);
  if (items.isEmpty && !apple) return const SizedBox.shrink();
  return Column(
    children: [
      const SizedBox(height: 22),
      const Row(
        children: [
          Expanded(child: Divider()),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              'or continue with',
              style: TextStyle(color: AppColors.muted, fontSize: 12.5),
            ),
          ),
          Expanded(child: Divider()),
        ],
      ),
      const SizedBox(height: 16),
      if (apple) const _AppleButton(),
      if (apple && items.isNotEmpty) const SizedBox(height: 10),
      if (items.isNotEmpty)
        Row(
          children: [
            for (final i in items)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.border),
                      foregroundColor: AppColors.dark,
                      minimumSize: const Size(0, 48),
                    ),
                    onPressed: () => showSnack(
                      context,
                      '${i.$1} login is coming to the app soon. Please use your email for now.',
                    ),
                    child: Icon(i.$2, color: i.$3, size: 28),
                  ),
                ),
              ),
          ],
        ),
    ],
  );
}

/// "Continue with Apple" (black, Apple's style). Logs in or creates the
/// student account with Apple's email, then opens the app like the email login.
class _AppleButton extends StatefulWidget {
  const _AppleButton();

  @override
  State<_AppleButton> createState() => _AppleButtonState();
}

class _AppleButtonState extends State<_AppleButton> {
  bool _busy = false;

  Future<void> _go() async {
    setState(() => _busy = true);
    try {
      final apple = await AppleSignIn.signIn(
        AppSettingsController.instance.settings,
      );
      final msg = await AuthController.instance.loginWithApple(apple);
      if (!mounted) return;
      final name = AuthController.instance.user?.name ?? '';
      showSnack(
        context,
        msg.startsWith('Welcome') ? msg : 'Welcome back, $name!',
      );
      context.goShell();
    } on AppleSignInCanceled {
      // closed Apple's sheet: nothing to say
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    } on String catch (e) {
      if (mounted) showSnack(context, e);
    } catch (_) {
      if (mounted) {
        showSnack(context, 'Apple sign-in failed. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 48,
    child: FilledButton.icon(
      key: const Key('apple-login'),
      style: FilledButton.styleFrom(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      onPressed: _busy ? null : _go,
      icon: _busy
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : const Icon(Icons.apple, size: 24),
      label: const Text(
        'Continue with Apple',
        style: TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
  );
}

final _emailRx = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// F20 – Log in. Common login: the role decides which panel opens.
class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _show = false;
  bool _remember = false;
  String? _emailError;
  String? _passwordError;

  @override
  void initState() {
    super.initState();
    _fillSaved();
  }

  /// "Remember me": the saved email + password are filled in.
  Future<void> _fillSaved() async {
    final saved = await SavedLogin.instance.load();
    if (saved == null || !mounted) return;
    setState(() {
      _remember = true;
      if (_email.text.isEmpty) _email.text = saved.$1;
      if (_password.text.isEmpty) _password.text = saved.$2;
    });
  }

  Future<void> _login() async {
    final email = _email.text.trim();
    setState(() {
      _emailError = email.isEmpty
          ? 'Please enter your email.'
          : (_emailRx.hasMatch(email) ? null : 'Please enter a valid email.');
      _passwordError = _password.text.isEmpty
          ? 'Please enter your password.'
          : null;
    });
    if (_emailError != null || _passwordError != null) return;

    try {
      await AuthController.instance.login(email, _password.text);
      _remember
          ? await SavedLogin.instance.save(email, _password.text)
          : await SavedLogin.instance.clear();
      if (!mounted) return;
      showSnack(
        context,
        'Welcome back, ${AuthController.instance.user!.name}!',
      );
      context.goShell();
    } on ApiException catch (e) {
      if (!mounted) return;
      switch (e.code) {
        case 'admin_account':
          _adminDialog(e.message);
        case 'application_pending' || 'application_rejected':
          _infoDialog(
            e.code == 'application_pending'
                ? 'Application under review'
                : 'Application not approved',
            e.message,
            e.code == 'application_pending'
                ? Icons.hourglass_top_rounded
                : Icons.cancel_outlined,
          );
        default:
          setState(() {
            _emailError = e.field('email');
            _passwordError = e.field('password');
          });
          if (_emailError == null && _passwordError == null) {
            showSnack(context, e.message);
          }
      }
    }
  }

  void _adminDialog(String message) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(
          Icons.admin_panel_settings_rounded,
          color: AppColors.primary,
          size: 40,
        ),
        title: const Text('Admin accounts use the website'),
        content: Text(message),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _infoDialog(String title, String message, IconData icon) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        icon: Icon(icon, color: AppColors.primary, size: 40),
        title: Text(title),
        content: Text(message),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AuthController.instance,
      builder: (context, _) => _AuthScaffold(
        title: 'Welcome back 👋',
        subtitle: 'Log in to continue learning with IT Academy Pro.',
        children: [
          LabeledField(
            'Email',
            controller: _email,
            hint: 'you@example.com',
            keyboard: TextInputType.emailAddress,
            prefix: const Icon(Icons.email_outlined),
            errorText: _emailError,
          ),
          LabeledField(
            'Password',
            controller: _password,
            hint: '••••••••',
            obscure: !_show,
            prefix: const Icon(Icons.lock_outline_rounded),
            errorText: _passwordError,
            suffix: IconButton(
              icon: Icon(
                _show
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
              ),
              onPressed: () => setState(() => _show = !_show),
            ),
          ),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => setState(() => _remember = !_remember),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Checkbox(
                      value: _remember,
                      onChanged: (v) => setState(() => _remember = v ?? false),
                    ),
                    const Text(
                      'Remember me',
                      style: TextStyle(color: AppColors.text),
                    ),
                    const SizedBox(width: 8),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => context.go(AppRoutes.forgotPassword),
                child: const Text('Forgot password?'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _SubmitButton(
            'Log In',
            busy: AuthController.instance.busy,
            onPressed: _login,
          ),
          _socialButtons(context),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                "Don't have an account?",
                style: TextStyle(color: AppColors.text),
              ),
              TextButton(
                onPressed: () =>
                    Navigator.of(context)
                        .pushReplacementNamed(AppRoutes.signup),
                child: const Text('Sign up'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// F21 – Sign up, step 1: "Student or instructor?". Then [SignupView] shows
/// the website's form for that choice. When the admin does not take
/// instructor applications, the student form opens at once.
class SignupView extends StatelessWidget {
  /// 'student' / 'instructor' (route argument); null = ask first.
  final String? role;
  const SignupView({super.key, this.role});

  @override
  Widget build(BuildContext context) {
    final instructorOpen =
        AppSettingsController.instance.settings.becomeInstructor;
    final chosen = role ?? (instructorOpen ? null : 'student');
    if (chosen != null) {
      return _SignupForm(
        asInstructor: chosen == 'instructor' && instructorOpen,
      );
    }
    return _AuthScaffold(
      title: 'Join IT Academy LMS',
      subtitle: 'How do you want to use IT Academy LMS?',
      children: [
        _RoleCard(
          icon: Icons.school_rounded,
          color: AppColors.primary,
          title: 'I want to learn',
          subtitle: 'Register as a Student',
          points: const [
            'Buy and watch courses',
            'Exam vouchers and exam booking',
            'Quizzes and certificates',
          ],
          onTap: () =>
              Navigator.of(context)
                  .pushReplacementNamed(AppRoutes.signup, arguments: 'student'),
        ),
        const SizedBox(height: 14),
        _RoleCard(
          icon: Icons.co_present_rounded,
          color: AppColors.purple,
          title: 'I want to teach',
          subtitle: 'Register as an Instructor',
          points: const [
            'Create and sell your courses',
            'Live classes, students and earnings',
            'The admin reviews your application first',
          ],
          onTap: () => Navigator.of(context)
              .pushReplacementNamed(AppRoutes.signup, arguments: 'instructor'),
        ),
        const SizedBox(height: 16),
        _loginLink(context),
      ],
    );
  }
}

Widget _loginLink(BuildContext context) => Wrap(
  alignment: WrapAlignment.center,
  crossAxisAlignment: WrapCrossAlignment.center,
  children: [
    const Text(
      'Already have an account?',
      style: TextStyle(color: AppColors.text),
    ),
    TextButton(
      onPressed: () =>
          Navigator.of(context).pushReplacementNamed(AppRoutes.login),
      child: const Text('Log in'),
    ),
  ],
);

class _RoleCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final List<String> points;
  final VoidCallback onTap;
  const _RoleCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.points,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 8),
                for (final p in points)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.check_rounded, size: 16, color: color),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            p,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
        ],
      ),
    );
  }
}

/// The website's register form rules (common.js), so the app says the same
/// thing before the server is asked. Each returns an error or null.
class SignupRules {
  SignupRules._();

  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  static String? name(String v) {
    v = v.trim();
    if (v.isEmpty) return 'Please enter your full name.';
    if (!RegExp(r"^[A-Za-z][A-Za-z .'-]*$").hasMatch(v)) {
      return 'Please enter a valid name (letters only).';
    }
    if (v.length < 3) return 'Name must be at least 3 characters.';
    return null;
  }

  static String? username(String v) {
    v = v.trim();
    if (v.isEmpty) return 'Please choose a username.';
    if (!RegExp(r'^[A-Za-z0-9._]+$').hasMatch(v)) {
      return 'Username cannot contain special characters like @,#,\$,%.';
    }
    if (v.length < 4) return 'Username must be at least 4 characters.';
    return null;
  }

  static String? email(String v) {
    v = v.trim();
    if (v.isEmpty) return 'Please enter your email address.';
    if (!_email.hasMatch(v)) {
      return 'Please enter a valid email address (e.g. name@domain.com)';
    }
    return null;
  }

  static String? otp(String v, {required bool sent}) {
    if (!sent) return 'Please tap "Send OTP" to get a code on your email.';
    if (!RegExp(r'^\d{6}$').hasMatch(v.trim())) {
      return 'Please enter the 6-digit code sent to your email.';
    }
    return null;
  }

  static String? password(String v) {
    if (v.isEmpty) return 'Please create a password.';
    if (v.length < 8) return 'Password must be at least 8 characters long.';
    if (!RegExp(r'[A-Za-z]').hasMatch(v) || !RegExp(r'\d').hasMatch(v)) {
      return 'Use both letters and numbers.';
    }
    return null;
  }

  /// Pakistani mobile number after "+92": 3XX XXXXXXX.
  static String? phone(String v) {
    final digits = v.replaceAll(RegExp(r'[\s-]'), '');
    if (digits.isEmpty) return 'Please enter your phone number.';
    if (!RegExp(r'^3\d{9}$').hasMatch(digits)) {
      return 'Please enter a valid phone number.';
    }
    return null;
  }

  static String fullPhone(String v) =>
      '+92${v.replaceAll(RegExp(r'[\s-]'), '')}';

  static String? about(String v) => v.trim().isEmpty
      ? 'Please write a short description about yourself.'
      : null;

  static String? document(UploadFile? f) {
    if (f == null) return 'Please upload your CV / document.';
    if (!const ['pdf', 'doc', 'docx'].contains(f.extension)) {
      return 'The document must be a PDF, DOC or DOCX file.';
    }
    if (f.size > 5 * 1024 * 1024) {
      return 'The document must not be larger than 5 MB.';
    }
    return null;
  }

  static String? code(String v, String shown) {
    if (v.trim().isEmpty) return 'Please enter the code shown in the picture.';
    if (v.trim().toUpperCase() != shown) {
      return 'The code does not match. Please try again.';
    }
    return null;
  }
}

/// F21 – the website's "Create Account" form on one screen: name, username,
/// email + Send OTP → code, password, phone (+92), (instructor: about you +
/// CV), terms, picture code → account.
class _SignupForm extends StatefulWidget {
  final bool asInstructor;
  const _SignupForm({required this.asInstructor});

  @override
  State<_SignupForm> createState() => _SignupFormState();
}

class _SignupFormState extends State<_SignupForm> {
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _otp = TextEditingController();
  final _password = TextEditingController();
  final _phone = TextEditingController();
  final _about = TextEditingController();
  final _code = TextEditingController();
  final Map<String, String?> _errors = {};
  final _captcha = GlobalKey<SignupCaptchaState>();
  UploadFile? _document;
  bool _terms = false;
  bool _show = false;
  bool _busy = false;
  bool _sending = false;
  bool _otpSent = false;
  String? _otpNote;
  int _wait = 0;
  Timer? _timer;

  bool get _instructor => widget.asInstructor;

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in [
      _name,
      _username,
      _email,
      _otp,
      _password,
      _phone,
      _about,
      _code,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _countdown(int seconds) {
    _timer?.cancel();
    setState(() => _wait = seconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _wait--);
      if (_wait <= 0) t.cancel();
    });
  }

  Future<void> _sendOtp() async {
    final err = SignupRules.email(_email.text);
    setState(() => _errors['email'] = err);
    if (err != null) return;
    setState(() => _sending = true);
    try {
      final msg = await AuthRepository.instance.sendOtp(_email.text);
      if (!mounted) return;
      setState(() {
        _otpSent = true;
        _otpNote = msg;
        _errors['otp'] = null;
      });
      _countdown(60);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == 'otp_cooldown') {
        // a code was emailed less than a minute ago: that one still works
        setState(() {
          _otpSent = true;
          _otpNote = e.message;
        });
        _countdown(60);
        return;
      }
      setState(() => _errors['email'] = e.field('email') ?? e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _pickDocument() async {
    final f = await UploadPicker.pick(
      context,
      types: const ['pdf', 'doc', 'docx'],
      maxKb: 5 * 1024,
    );
    if (f == null || !mounted) return;
    setState(() {
      _document = f;
      _errors['document'] = SignupRules.document(f);
    });
  }

  bool _validate() {
    final shown = _captcha.currentState?.code ?? '';
    _errors
      ..clear()
      ..addAll({
        'name': SignupRules.name(_name.text),
        'username': SignupRules.username(_username.text),
        'email': SignupRules.email(_email.text),
        'otp': SignupRules.otp(_otp.text, sent: _otpSent),
        'password': SignupRules.password(_password.text),
        'phone': SignupRules.phone(_phone.text),
        if (_instructor) 'about': SignupRules.about(_about.text),
        if (_instructor) 'document': SignupRules.document(_document),
        'terms': _terms
            ? null
            : 'Please agree to the Terms & Conditions and Privacy Policy.',
        'code': SignupRules.code(_code.text, shown),
      });
    // a wrong picture code gets a new picture (like the website)
    if (_errors['code'] != null && _code.text.isNotEmpty) {
      _captcha.currentState?.refresh();
      _code.clear();
    }
    setState(() {});
    return _errors.values.every((e) => e == null);
  }

  Future<void> _create() async {
    if (!_validate()) {
      showSnack(context, 'Please check the highlighted fields.');
      return;
    }
    setState(() => _busy = true);
    final email = _email.text.trim();
    try {
      // the code is checked first (it stays valid until the account is made)
      await AuthRepository.instance.verifyOtp(email, _otp.text);
      final msg = await AuthController.instance.register(
        SignupDraft(
          name: _name.text,
          username: _username.text,
          email: email,
          phone: SignupRules.fullPhone(_phone.text),
          password: _password.text,
          otp: _otp.text,
          asInstructor: _instructor,
          description: _about.text,
          document: _document,
        ),
      );
      if (!mounted) return;
      if (_instructor) {
        await _applicationSent(msg);
      } else {
        showSnack(context, msg);
        context.goShell();
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      _captcha.currentState?.refresh();
      _code.clear();
      setState(() {
        for (final f in const [
          'name',
          'username',
          'email',
          'password',
          'phone',
          'document',
        ]) {
          _errors[f] = e.field(f);
        }
        _errors['otp'] =
            e.field('otp_code') ?? (e.code == 'otp_invalid' ? e.message : null);
        _errors['about'] = e.field('description');
      });
      if (_errors.values.every((x) => x == null)) showSnack(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _applicationSent(String message) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        icon: const Icon(
          Icons.hourglass_top_rounded,
          color: AppColors.primary,
          size: 40,
        ),
        title: const Text('Application sent'),
        content: Text(
          message.isNotEmpty ? message : 'Your instructor application is under review. You can log in after the admin approves it.',
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    if (mounted) Navigator.of(context).pushReplacementNamed(AppRoutes.login);
  }

  Widget _error(String key) {
    final e = _errors[key];
    if (e == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        e,
        style: const TextStyle(color: AppColors.red, fontSize: 12),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      title: _instructor ? 'Apply as an instructor' : 'Create account',
      subtitle: _instructor
          ? 'Create your account and send your application. The admin reviews it before you can teach.'
          : 'Start your IT certification journey today.',
      children: [
        _RoleSwitch(asInstructor: _instructor),
        const SizedBox(height: 16),
        LabeledField(
          'Full name *',
          controller: _name,
          hint: 'Enter your name (last name optional)',
          prefix: const Icon(Icons.person_outline_rounded),
          errorText: _errors['name'],
        ),
        LabeledField(
          'Username *',
          controller: _username,
          hint: 'Choose a username',
          prefix: const Icon(Icons.badge_outlined),
          errorText: _errors['username'],
        ),
        LabeledField(
          'Email address *',
          controller: _email,
          hint: 'Enter your email address',
          keyboard: TextInputType.emailAddress,
          prefix: const Icon(Icons.email_outlined),
          errorText: _errors['email'],
          suffix: Padding(
            padding: const EdgeInsets.only(right: 6),
            child: TextButton(
              onPressed: _sending || _wait > 0 ? null : _sendOtp,
              child: _sending
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      _wait > 0
                          ? '${_wait}s'
                          : (_otpSent ? 'Resend' : 'Send OTP'),
                    ),
            ),
          ),
        ),
        if (_otpNote != null && _errors['email'] == null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              _otpNote!,
              style: const TextStyle(color: AppColors.green, fontSize: 12),
            ),
          ),
        if (_otpSent)
          LabeledField(
            'Verification code *',
            controller: _otp,
            hint: 'Enter the 6-digit code sent to your email',
            keyboard: TextInputType.number,
            prefix: const Icon(Icons.shield_outlined),
            errorText: _errors['otp'],
          )
        else
          _error('otp'),
        LabeledField(
          'Password *',
          controller: _password,
          hint: 'Create a password',
          obscure: !_show,
          prefix: const Icon(Icons.lock_outline_rounded),
          errorText: _errors['password'],
          suffix: IconButton(
            tooltip: _show ? 'Hide password' : 'Show password',
            icon: Icon(
              _show ? Icons.visibility_outlined : Icons.visibility_off_outlined,
            ),
            onPressed: () => setState(() => _show = !_show),
          ),
        ),
        LabeledField(
          'Phone number *',
          controller: _phone,
          hint: '3XX XXXXXXX',
          keyboard: TextInputType.phone,
          errorText: _errors['phone'],
          prefix: const Padding(
            padding: EdgeInsets.only(left: 12, right: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.phone_outlined, size: 20),
                SizedBox(width: 6),
                Text('+92', style: TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
        if (_instructor) ...[
          LabeledField(
            'About you *',
            controller: _about,
            hint: 'Write a short description about yourself',
            maxLines: 4,
            errorText: _errors['about'],
          ),
          UploadBox(
            title: 'CV / Document *',
            hint: 'PDF, DOC, DOCX · max 5 MB',
            fileName: _document == null ? null : UploadPicker.label(_document!),
            onTap: _pickDocument,
          ),
          const SizedBox(height: 4),
          _error('document'),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(
              value: _terms,
              onChanged: (v) => setState(() {
                _terms = v ?? false;
                if (_terms) _errors['terms'] = null;
              }),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      'I agree to the ',
                      style: TextStyle(fontSize: 13),
                    ),
                    _link(context, 'Terms & Conditions'),
                    const Text(' and ', style: TextStyle(fontSize: 13)),
                    _link(context, 'Privacy Policy'),
                  ],
                ),
              ),
            ),
          ],
        ),
        _error('terms'),
        const SizedBox(height: 6),
        const Text(
          'Enter the code shown below *',
          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            SignupCaptcha(key: _captcha),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _code,
                maxLength: 5,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  hintText: 'Enter code',
                  counterText: '',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        _error('code'),
        const SizedBox(height: 10),
        ListenableBuilder(
          listenable: AuthController.instance,
          builder: (context, _) => _SubmitButton(
            _instructor ? 'Create Account & Apply' : 'Create Account',
            busy: _busy || AuthController.instance.busy,
            onPressed: _create,
          ),
        ),
        _socialButtons(context),
        const SizedBox(height: 16),
        _loginLink(context),
      ],
    );
  }

  Widget _link(BuildContext context, String title) => InkWell(
    onTap: () => context.go(AppRoutes.legal, title),
    child: Text(
      title,
      style: const TextStyle(
        fontSize: 13,
        color: AppColors.primary,
        fontWeight: FontWeight.w600,
        decoration: TextDecoration.underline,
      ),
    ),
  );
}

/// "Student / Instructor" switch at the top of the form (the choice can be
/// changed without going back). Hidden when instructors are not taken.
class _RoleSwitch extends StatelessWidget {
  final bool asInstructor;
  const _RoleSwitch({required this.asInstructor});

  @override
  Widget build(BuildContext context) {
    if (!AppSettingsController.instance.settings.becomeInstructor) {
      return const SizedBox.shrink();
    }
    return SegmentedButton<bool>(
      showSelectedIcon: false,
      segments: const [
        ButtonSegment(
          value: false,
          icon: Icon(Icons.school_outlined),
          label: Text('Student'),
        ),
        ButtonSegment(
          value: true,
          icon: Icon(Icons.co_present_outlined),
          label: Text('Instructor'),
        ),
      ],
      selected: {asInstructor},
      onSelectionChanged: (s) => Navigator.of(context).pushReplacementNamed(
        AppRoutes.signup,
        arguments: s.first ? 'instructor' : 'student',
      ),
    );
  }
}

/// The website's picture code: 5 letters / digits on a noisy background.
/// Tap it for a new one.
class SignupCaptcha extends StatefulWidget {
  const SignupCaptcha({super.key});

  @override
  State<SignupCaptcha> createState() => SignupCaptchaState();
}

class SignupCaptchaState extends State<SignupCaptcha> {
  static const _chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // no 0/O/1/I
  final _random = Random();
  late String code;
  late int _seed;

  @override
  void initState() {
    super.initState();
    _make();
  }

  void _make() {
    code = List.generate(
      5,
      (_) => _chars[_random.nextInt(_chars.length)],
    ).join();
    _seed = _random.nextInt(1 << 30);
  }

  void refresh() => setState(_make);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Picture code. Tap for a new code.',
      button: true,
      child: InkWell(
        onTap: refresh,
        borderRadius: BorderRadius.circular(8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: CustomPaint(
            size: const Size(132, 48),
            painter: _CaptchaPainter(code, _seed),
          ),
        ),
      ),
    );
  }
}

class _CaptchaPainter extends CustomPainter {
  final String code;
  final int seed;
  _CaptchaPainter(this.code, this.seed);

  static const _colors = [
    Color(0xFF1E3A8A),
    Color(0xFF2563EB),
    Color(0xFF16A34A),
    Color(0xFF9F1239),
    Color(0xFF6D28D9),
    Color(0xFFB45309),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final r = Random(seed);
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFE3E6EC),
    );
    final dot = Paint();
    for (var i = 0; i < 260; i++) {
      dot.color = Color.fromARGB(
        90,
        90 + r.nextInt(120),
        90 + r.nextInt(120),
        110 + r.nextInt(120),
      );
      canvas.drawRect(
        Rect.fromLTWH(
          r.nextDouble() * size.width,
          r.nextDouble() * size.height,
          2,
          2,
        ),
        dot,
      );
    }
    final step = size.width / code.length;
    for (var i = 0; i < code.length; i++) {
      final tp = TextPainter(
        text: TextSpan(
          text: code[i],
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: _colors[(i + r.nextInt(_colors.length)) % _colors.length],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(step * i + step / 2, size.height / 2);
      canvas.rotate((r.nextDouble() - .5) * .4);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_CaptchaPainter old) =>
      old.code != code || old.seed != seed;
}

/// F21b – Forgot password: the website emails a reset link.
class ForgotPasswordView extends StatefulWidget {
  const ForgotPasswordView({super.key});

  @override
  State<ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<ForgotPasswordView> {
  final _email = TextEditingController();
  String? _error;
  bool _busy = false;

  Future<void> _send() async {
    final email = _email.text.trim();
    if (!_emailRx.hasMatch(email)) {
      setState(() => _error = 'Please enter a valid email.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final msg = await AuthRepository.instance.forgotPassword(email);
      if (!mounted) return;
      showSnack(context, msg);
      Navigator.of(context)
          .pushReplacementNamed(AppRoutes.resetPassword, arguments: email);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.field('email'));
      if (_error == null) showSnack(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      title: 'Forgot password?',
      subtitle:
          'Enter your email and we will send you a link to set a new password.',
      children: [
        LabeledField(
          'Email',
          controller: _email,
          hint: 'you@example.com',
          keyboard: TextInputType.emailAddress,
          prefix: const Icon(Icons.email_outlined),
          errorText: _error,
        ),
        const SizedBox(height: 6),
        _SubmitButton('Send Reset Link', busy: _busy, onPressed: _send),
        const SizedBox(height: 10),
        TextButton(
          onPressed: () =>
              Navigator.of(context)
                  .pushReplacementNamed(AppRoutes.resetPassword),
          child: const Text('I already have the link'),
        ),
      ],
    );
  }
}

/// F21b – Reset password: paste the link from the email (or open it on the
/// website), choose a new password.
class ResetPasswordView extends StatefulWidget {
  final String? email;
  const ResetPasswordView({super.key, this.email});

  @override
  State<ResetPasswordView> createState() => _ResetPasswordViewState();
}

class _ResetPasswordViewState extends State<ResetPasswordView> {
  final _link = TextEditingController();
  late final _email = TextEditingController(text: widget.email ?? '');
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final Map<String, String?> _errors = {};
  bool _busy = false;

  /// Pasting the link also fills the email from it.
  void _onLink(String v) {
    final parsed = AuthRepository.parseResetLink(v);
    if (parsed?.$2 != null && _email.text.trim().isEmpty) {
      _email.text = parsed!.$2!;
    }
  }

  Future<void> _reset() async {
    final parsed = AuthRepository.parseResetLink(_link.text);
    final email = _email.text.trim();
    _errors
      ..clear()
      ..addAll({
        'link': parsed == null
            ? 'Paste the whole link from the email (…/reset-password/…).'
            : null,
        'email': _emailRx.hasMatch(email)
            ? null
            : 'Please enter a valid email.',
        'password': _password.text.length < 8
            ? 'The password must be at least 8 characters.'
            : null,
        'confirm': _confirm.text != _password.text
            ? 'The passwords do not match.'
            : null,
      });
    setState(() {});
    if (_errors.values.any((e) => e != null)) return;

    setState(() => _busy = true);
    try {
      final msg = await AuthRepository.instance.resetPassword(
        token: parsed!.$1,
        email: email,
        password: _password.text,
        confirm: _confirm.text,
      );
      if (!mounted) return;
      showSnack(context, '$msg Please log in.');
      Navigator.of(context).pushReplacementNamed(AppRoutes.login);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errors['email'] = e.field('email');
        _errors['password'] = e.field('password');
      });
      if (e.field('email') == null && e.field('password') == null) {
        showSnack(context, e.message);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _link.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      title: 'Reset password',
      subtitle:
          'Open the email we sent you, copy the "Reset Password" link and paste it here. '
          'You can also open the link on the website.',
      children: [
        LabeledField(
          'Reset link',
          controller: _link,
          hint: 'https://…/reset-password/…',
          keyboard: TextInputType.url,
          prefix: const Icon(Icons.link_rounded),
          onChanged: _onLink,
          errorText: _errors['link'],
        ),
        LabeledField(
          'Email',
          controller: _email,
          hint: 'you@example.com',
          keyboard: TextInputType.emailAddress,
          prefix: const Icon(Icons.email_outlined),
          errorText: _errors['email'],
        ),
        LabeledField(
          'New password',
          controller: _password,
          hint: 'At least 8 characters',
          obscure: true,
          errorText: _errors['password'],
        ),
        LabeledField(
          'Confirm password',
          controller: _confirm,
          hint: 'Repeat password',
          obscure: true,
          errorText: _errors['confirm'],
        ),
        const SizedBox(height: 6),
        _SubmitButton('Reset Password', busy: _busy, onPressed: _reset),
      ],
    );
  }
}
