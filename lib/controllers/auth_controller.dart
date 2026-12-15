import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/network/api_client.dart';
import 'catalog_controller.dart';
import '../core/storage/local_store.dart';
import '../core/auth/apple_sign_in.dart';
import '../data/repositories/auth_repository.dart';
import '../models/user_model.dart';

/// Holds the logged-in user and decides which shell (Guest / Student /
/// Instructor) is shown. Login / sign-up go to /api/v1/auth (Sanctum token).
/// The token and the user are kept on the phone, so the app opens logged in.
class AuthController extends ChangeNotifier {
  AuthController._() {
    // the server said the token is no longer valid → log out on the phone
    ApiClient.instance.onUnauthorized = () => _clear();
  }
  static final AuthController instance = AuthController._();

  final _repo = AuthRepository.instance;

  UserModel? _user;
  bool onboardingSeen = false;
  bool instructorApplicationPending = false;
  bool busy = false;

  UserModel? get user => _user;
  UserRole get role => _user?.role ?? UserRole.guest;
  bool get isLoggedIn => _user != null;
  bool get isStudent => role == UserRole.student;
  bool get isInstructor => role == UserRole.instructor;

  // ---------------- start-up ----------------

  /// Splash: put back the saved user at once (also offline), then refresh it
  /// from the server. A token the server no longer accepts logs out.
  Future<void> restore() async {
    if (!ApiClient.instance.hasToken) return;
    final saved = LocalStore.instance.userJson;
    if (saved != null) {
      _user = UserModel.fromJson(saved);
      instructorApplicationPending = _user!.applicationStatus == 'pending';
      notifyListeners();
    }
    try {
      await _setUser(await _repo.me());
    } on ApiException catch (e) {
      if (e.isUnauthorized) await _clear();
      // offline / server error: keep the saved user
    }
  }

  // ---------------- login / sign-up ----------------

  /// Throws [ApiException] (wrong password, admin account, application
  /// pending …: see [ApiException.code]).
  Future<void> login(String email, String password) async {
    await _run(() async {
      final r = await _repo.login(email, password);
      await ApiClient.instance.setToken(r.token);
      await _setUser(r.user);
    });
  }

  /// Sign in with Apple: Apple's identity token → server token. Returns
  /// the server message ("Login successful" / "Welcome! …").
  Future<String> loginWithApple(AppleSignInResult apple) async {
    var message = '';
    await _run(() async {
      final r = await _repo.appleLogin(
        identityToken: apple.identityToken,
        nonce: apple.nonce,
        givenName: apple.givenName,
        familyName: apple.familyName,
      );
      await ApiClient.instance.setToken(r.token);
      await _setUser(r.user);
      message = r.message;
    });
    return message;
  }

  /// Creates the account. Returns the server message. A student is logged
  /// in at once.
  /// A student is logged in at once; an instructor application gets no
  /// token (the admin approves it first) and stays logged out.
  Future<String> register(SignupDraft draft) async {
    late String message;
    await _run(() async {
      final r = await _repo.register(draft);
      message = r.message;
      if (r.token != null) {
        await ApiClient.instance.setToken(r.token);
        await _setUser(r.user);
      }
    });
    return message;
  }

  /// Guest checkout / exam or NCTA booking made an account on the server and
  /// sent its token: the app is logged in with it (as the website logs in the
  /// new account). The login details are emailed with the order.
  Future<void> useToken(String token, Map<String, dynamic> userJson) async {
    await ApiClient.instance.setToken(token);
    await _setUser(userJson);
  }

  /// Reloads the user from the server (after a profile change).
  Future<void> refresh() async => _setUser(await _repo.me());

  /// The user JSON a profile / photo / instructor-application call sent back.
  Future<void> updateUser(Map<String, dynamic> json) async {
    if (json.isEmpty || !isLoggedIn) return;
    await _setUser(json);
  }

  /// Logs out on this phone at once; the server token is removed in the
  /// background (an offline phone still logs out).
  void logout() {
    if (ApiClient.instance.hasToken) {
      unawaited(_repo.logout().catchError((_) {}));
    }
    unawaited(_clear());
  }

  /// Throws [ApiException] (wrong password).
  Future<String> deleteAccount(String password) async {
    late String message;
    await _run(() async {
      message = await _repo.deleteAccount(password);
      await _clear();
    });
    return message;
  }

  void applyForInstructor() {
    instructorApplicationPending = true;
    notifyListeners();
  }

  // ---------------- demo users (tests only) ----------------

  static const _student = UserModel(
    id: 101,
    name: 'Muhammad Ali',
    email: 'student@itacademypro.com',
    role: UserRole.student,
    phone: '+92 300 1234567',
    biography: 'IT support engineer preparing for Security+ and CCNA.',
    skills: ['Networking', 'Windows Server', 'Linux'],
    balance: '\$25.00',
  );

  static const _instructor = UserModel(
    id: 1,
    name: 'Ahmed Raza',
    email: 'instructor@itacademypro.com',
    role: UserRole.instructor,
    phone: '+92 321 7654321',
    biography: 'Cybersecurity trainer with 12+ years of experience. CISSP, CEH, Security+.',
    skills: ['Security+', 'CySA+', 'Ethical Hacking', 'Forensics'],
    balance: '\$1,284.50',
  );

  /// Opens a panel with a demo user, without the server. Only for tests
  /// (the app itself logs in through [login]).
  @visibleForTesting
  void loginAs(UserRole role) {
    _user = role == UserRole.instructor ? _instructor : _student;
    notifyListeners();
  }

  // ---------------- helpers ----------------

  Future<void> _run(Future<void> Function() job) async {
    busy = true;
    notifyListeners();
    try {
      await job();
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> _setUser(Map<String, dynamic> json) async {
    _user = UserModel.fromJson(json);
    instructorApplicationPending = _user!.applicationStatus == 'pending';
    await LocalStore.instance.saveUserJson(json);
    notifyListeners();
  }

  Future<void> _clear() async {
    CatalogController.instance.clearWishlist();
    _user = null;
    instructorApplicationPending = false;
    notifyListeners();
    await ApiClient.instance.setToken(null);
    await LocalStore.instance.saveUserJson(null);
  }
}
