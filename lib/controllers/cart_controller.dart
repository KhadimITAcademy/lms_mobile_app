import 'package:flutter/scheduler.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/network/api_client.dart';
import '../core/storage/local_store.dart';
import '../data/repositories/checkout_repository.dart';
import '../models/checkout_models.dart';
import 'app_settings_controller.dart';
import 'auth_controller.dart';

/// Cart (F17) – on the server (website: cart_items + CartSummary).
///
///  - Student: the cart is the website's cart (same courses on the website and
///    in the app). Totals, coupon, tax and the checkout trainings come from
///    GET /v1/cart.
///  - Visitor (admin: Guest checkout on): the course ids stay on the phone
///    (website: session "guest_cart"); totals from GET /v1/cart/guest. After
///    a login the courses move into the account's cart (website: moveCartTo).
///  - Instructors cannot buy (website: student routes only).
class CartController extends ChangeNotifier {
  CartController._() {
    _lastUserId = AuthController.instance.user?.id;
    AuthController.instance.addListener(_onAuth);
    // the cart badge needs the count once the app is open
    if (AuthController.instance.isStudent) scheduleMicrotask(load);
  }
  static final CartController instance = CartController._();

  /// notifyListeners, but never inside a build (the cart is often first
  /// touched while a screen is building): then it waits for the frame end.
  void _notify() {
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.persistentCallbacks ||
        phase == SchedulerPhase.midFrameMicrotasks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => notifyListeners());
    } else {
      notifyListeners();
    }
  }

  final _repo = CheckoutRepository.instance;

  CartData? data;
  bool loading = false;
  ApiException? error;
  String? coupon;
  final Set<int> trainingIds = {};
  int? _lastUserId;
  List<int>? _guestIds;

  // ---------------- state ----------------

  bool get isGuest => !AuthController.instance.isLoggedIn;
  bool get guestCheckoutOn =>
      AppSettingsController.instance.settings.guestCheckout;

  /// May this person put courses in a cart?
  bool get canBuy =>
      isGuest ? guestCheckoutOn : AuthController.instance.isStudent;

  List<int> get guestIds => _guestIds ??= LocalStore.instance.guestCart;

  int get count => isGuest ? guestIds.length : (data?.count ?? 0);

  bool contains(int courseId) => isGuest
      ? guestIds.contains(courseId)
      : (data?.cartCourseIds.contains(courseId) ?? false);

  /// The request for the checkout screen (what is ticked now).
  CheckoutRequest checkoutRequest({bool gift = false}) => CheckoutRequest.cart(
    trainingIds: gift ? const [] : trainingIds.toList(),
    coupon: coupon,
    gift: gift,
  );

  // ---------------- server ----------------

  /// Loads the cart and its totals. A coupon that is no longer valid is
  /// dropped and its message returned.
  Future<String?> load() async {
    if (!canBuy) {
      data = null;
      _notify();
      return null;
    }
    if (isGuest && guestIds.isEmpty) {
      data = const CartData();
      error = null;
      _notify();
      return null;
    }
    loading = true;
    error = null;
    _notify();
    String? couponMessage;
    try {
      data = await _fetch();
    } on ApiException catch (e) {
      if (e.code == 'coupon_invalid') {
        couponMessage = e.message;
        coupon = null;
        try {
          data = await _fetch();
        } on ApiException catch (e2) {
          error = e2;
        }
      } else {
        error = e;
      }
    } finally {
      loading = false;
      _notify();
    }
    return couponMessage;
  }

  Future<CartData> _fetch() async {
    if (isGuest) {
      final d = await _repo.guestCart(guestIds, coupon: coupon);
      // courses no longer on sale drop out of the phone's cart
      if (d.cartCourseIds.length != guestIds.length) {
        await _saveGuest(d.cartCourseIds);
      }
      return d;
    }
    final d = await _repo.cart(
      coupon: coupon,
      trainingIds: trainingIds.toList(),
    );
    // trainings the server does not offer any more are unticked
    trainingIds.retainAll(d.offeredTrainings.map((t) => t.id));
    return d;
  }

  /// Adds a paid course. Returns the message for the snackbar; throws
  /// [ApiException] (already bought, offline payment pending, own course …).
  Future<String> add(int courseId) async {
    if (isGuest) {
      if (!guestIds.contains(courseId)) {
        await _saveGuest([...guestIds, courseId]);
      }
      unawaited(load());
      return 'Course added to your cart.';
    }
    final msg = await _repo.add(courseId);
    await load();
    return msg;
  }

  Future<String> remove(int courseId) async {
    if (isGuest) {
      await _saveGuest(guestIds.where((id) => id != courseId).toList());
      await load();
      return 'Item removed from cart.';
    }
    final msg = await _repo.remove(courseId);
    await load();
    return msg;
  }

  /// Returns an error message, or null when the coupon was applied.
  Future<String?> applyCoupon(String code) async {
    final c = code.trim();
    if (c.isEmpty) return 'Please enter a coupon code.';
    coupon = c;
    final msg = await load();
    if (msg != null) return msg;
    if (error != null) return error!.message;
    return null;
  }

  Future<void> removeCoupon() async {
    coupon = null;
    await load();
  }

  Future<void> toggleTraining(int id) async {
    trainingIds.contains(id) ? trainingIds.remove(id) : trainingIds.add(id);
    await load();
  }

  /// After an order was placed (paid courses leave the cart on the server).
  Future<void> afterOrder({bool clearGuest = false}) async {
    if (clearGuest) await _saveGuest(const []);
    coupon = null;
    trainingIds.clear();
    await load();
  }

  Future<void> _saveGuest(List<int> ids) async {
    _guestIds = List.of(ids);
    await LocalStore.instance.saveGuestCart(_guestIds!);
  }

  // ---------------- login / logout ----------------

  Future<void> _onAuth() async {
    final id = AuthController.instance.user?.id;
    if (id == _lastUserId) return;
    _lastUserId = id;
    data = null;
    error = null;
    trainingIds.clear();
    coupon = null;
    _notify();
    if (id == null || !AuthController.instance.isStudent) return;

    // the visitor's cart moves into the account (courses already owned are refused)
    final moving = List.of(guestIds);
    if (moving.isNotEmpty) {
      await _saveGuest(const []);
      for (final courseId in moving) {
        try {
          await _repo.add(courseId);
        } on ApiException {
          // owned / pending: the website skips them too
        }
      }
    }
    await load();
  }
}
