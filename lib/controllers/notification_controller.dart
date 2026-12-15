import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/storage/local_store.dart';
import '../data/repositories/notification_repository.dart';
import '../models/notification_models.dart';
import '../models/user_model.dart';
import 'auth_controller.dart';

/// In-app notifications (F22 / I11) and app settings (F23).
///
/// Notifications come from the server (API Phase 7). The server keeps no
/// "read" mark (no database change), so the phone keeps the last id the user
/// has seen: newer ones are unread. On a new phone the website's rule counts
/// (a dot for anything less than 7 days old). Opening the list marks all seen.
class NotificationController extends ChangeNotifier with WidgetsBindingObserver {
  NotificationController._() {
    AuthController.instance.addListener(_onAuth);
    WidgetsBinding.instance.addObserver(this);
    _onAuth(); // already logged in when first used
  }
  static final NotificationController instance = NotificationController._();

  final _repo = NotificationRepository.instance;

  int unreadCount = 0;
  int latestId = 0;
  int? _userId;
  int? _seen; // last id seen on this phone; null = never opened the list here
  Future<void>? _running;

  /// The last id seen (null = new phone). The list screen keeps a copy to show what was new.
  int? get seenId => _seen;

  /// Is this row new for the user? ([since] = [seenId] when the screen opened.)
  static bool isNew(AppNotification n, int? since) => since == null ? n.recent : n.id > since;

  void _onAuth() {
    final u = AuthController.instance.user;
    final id = u == null || u.role == UserRole.guest ? null : u.id;
    if (id == _userId) return;
    _userId = id;
    _seen = id == null ? null : LocalStore.instance.notificationsSeen(id);
    unreadCount = 0;
    latestId = 0;
    notifyListeners();
    if (id != null) refresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  /// Reloads the badge (after login, when the app comes back, pull to refresh).
  /// A call while one runs waits for that one.
  Future<void> refresh() {
    if (_userId == null) return Future.value();
    return _running ??= _refresh().whenComplete(() => _running = null);
  }

  Future<void> _refresh() async {
    final user = _userId;
    final seen = _seen;
    try {
      final s = await _repo.summary(after: seen);
      // logged out / another user / list opened meanwhile: this answer is old
      if (user != _userId || seen != _seen) return;
      unreadCount = s.unread;
      latestId = s.latestId;
      notifyListeners();
    } catch (_) {
      // offline / server error: keep the last badge
    }
  }

  /// One page of the list (also learns the newest id).
  Future<NotificationsPage> load(int page) async {
    final p = await _repo.list(page: page);
    latestId = math.max(latestId, p.latestId);
    return p;
  }

  /// Everything up to the newest is seen (the badge goes to 0).
  Future<void> markAllSeen() async {
    final user = _userId;
    if (user == null) return;
    final top = math.max(latestId, _seen ?? 0);
    _seen = top;
    unreadCount = 0;
    notifyListeners();
    await LocalStore.instance.saveNotificationsSeen(user, top);
  }

  // ---------- App settings (F23) ----------
  String language = 'English';
  String currency = 'USD';
  bool darkMode = false;
  bool emailOrders = true;
  bool emailLive = true;
  bool emailNews = false;

  void update(VoidCallback fn) {
    fn();
    notifyListeners();
  }
}
