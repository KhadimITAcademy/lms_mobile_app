import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform, visibleForTesting;
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

import '../../data/repositories/checkout_repository.dart';
import '../../models/checkout_models.dart';
import '../network/api_client.dart';

/// Google Play Billing (Android app from the Play Store only; never the website).
///
/// How a payment works (Laravel: Api/V1/GooglePlayController):
///   1. the order is made as usual (checkout/start, guest checkout, booking …);
///   2. `GET checkout/orders/{ref}/google-play` → the Play product for the
///      amount (`lms_12000` = 120.00) and the account id (= the order ref);
///   3. Google Play sells that consumable product; the order ref goes with the
///      purchase as the obfuscated account id;
///   4. `POST …/google-play/verify` with the purchase token: the server asks
///      Google, gives the order (the website's own success code) and consumes
///      the purchase. The app never consumes / acknowledges it itself: when the
///      server cannot give the order, Google refunds it by itself after 3 days.
///
/// A purchase that was paid but not verified (no internet, app closed) stays
/// "owned" in Google Play with its order ref, so [GooglePlayCheckout.recover]
/// can finish it later ("Already paid? Check status", or the next Pay tap).

enum PlayBuyStatus { purchased, pending, canceled, alreadyOwned, error }

class PlayBuyResult {
  final PlayBuyStatus status;
  final String? token;
  final String? message;
  const PlayBuyResult(this.status, {this.token, this.message});
}

/// A purchase Google Play still holds (not consumed yet).
class PlayOwnedPurchase {
  final String productId;
  final String token;
  final String? accountId; // the order ref sent with the purchase
  final bool pending;
  const PlayOwnedPurchase({required this.productId, required this.token, this.accountId, this.pending = false});
}

/// The phone's Google Play. [InAppPlayStore] in the app, a fake in tests.
abstract class PlayStore {
  Future<bool> isAvailable();
  Future<bool> hasProduct(String productId);
  Future<PlayBuyResult> buy(String productId, String accountId);
  Future<List<PlayOwnedPurchase>> owned();
}

/// Google Play through the `in_app_purchase` plugin (Android only: on iOS the
/// plugin would use the App Store, which this server does not check).
class InAppPlayStore implements PlayStore {
  InAppPlayStore() {
    // one listener for the whole app run (the plugin's advice: never miss an update)
    _iap.purchaseStream.listen(_updates.add, onError: (_) {});
  }

  final InAppPurchase _iap = InAppPurchase.instance;
  final _updates = StreamController<List<PurchaseDetails>>.broadcast();
  final Map<String, ProductDetails> _products = {};

  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<bool> isAvailable() async {
    if (!supported) return false;
    try {
      return await _iap.isAvailable();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> hasProduct(String productId) async {
    if (_products.containsKey(productId)) return true;
    final res = await _iap.queryProductDetails({productId});
    for (final p in res.productDetails) {
      _products[p.id] = p;
    }
    return _products.containsKey(productId);
  }

  static String? _accountOf(PurchaseDetails p) =>
      p is GooglePlayPurchaseDetails ? p.billingClientPurchase.obfuscatedAccountId : null;

  @override
  Future<PlayBuyResult> buy(String productId, String accountId) async {
    final product = _products[productId];
    if (product == null && !await hasProduct(productId)) {
      return const PlayBuyResult(PlayBuyStatus.error, message: 'This product is not available in Google Play.');
    }
    final done = Completer<PlayBuyResult>();
    final sub = _updates.stream.listen((list) {
      for (final p in list) {
        if (p.productID != productId || done.isCompleted) continue;
        final account = _accountOf(p);
        if (account != null && account.isNotEmpty && account != accountId) continue; // an older purchase
        final token = p.verificationData.serverVerificationData;
        switch (p.status) {
          case PurchaseStatus.purchased:
          case PurchaseStatus.restored:
            done.complete(PlayBuyResult(PlayBuyStatus.purchased, token: token));
          case PurchaseStatus.pending:
            done.complete(PlayBuyResult(PlayBuyStatus.pending, token: token));
          case PurchaseStatus.canceled:
            done.complete(const PlayBuyResult(PlayBuyStatus.canceled));
          case PurchaseStatus.error:
            final msg = p.error?.message ?? '';
            done.complete(msg.toLowerCase().contains('owned')
                ? const PlayBuyResult(PlayBuyStatus.alreadyOwned)
                : PlayBuyResult(PlayBuyStatus.error, message: p.error?.message));
        }
      }
    });
    try {
      final started = await _iap.buyConsumable(
        purchaseParam: PurchaseParam(productDetails: _products[productId]!, applicationUserName: accountId),
        autoConsume: false, // the server consumes after it gave the order
      );
      if (!started) {
        // Google Play refuses to open, most often: the same product is still owned (not consumed)
        final owned = await this.owned();
        return owned.any((o) => o.productId == productId)
            ? const PlayBuyResult(PlayBuyStatus.alreadyOwned)
            : const PlayBuyResult(PlayBuyStatus.error, message: 'Google Play could not start the payment.');
      }
      return await done.future.timeout(const Duration(minutes: 15),
          onTimeout: () => const PlayBuyResult(PlayBuyStatus.error, message: 'Google Play did not answer.'));
    } catch (e) {
      final text = '$e';
      return text.toLowerCase().contains('owned')
          ? const PlayBuyResult(PlayBuyStatus.alreadyOwned)
          : const PlayBuyResult(PlayBuyStatus.error, message: 'Google Play could not start the payment.');
    } finally {
      await sub.cancel();
    }
  }

  @override
  Future<List<PlayOwnedPurchase>> owned() async {
    final android = _iap.getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
    final res = await android.queryPastPurchases();
    return [
      for (final p in res.pastPurchases)
        PlayOwnedPurchase(
          productId: p.productID,
          token: p.verificationData.serverVerificationData,
          accountId: p.billingClientPurchase.obfuscatedAccountId,
          pending: p.status == PurchaseStatus.pending,
        ),
    ];
  }
}

/// What a Google Play payment came to. [order] is set when the server
/// answered with the order (paid when [paid]).
class GooglePlayOutcome {
  final OrderData? order;
  final String message;
  final bool pending;
  final String? code;
  const GooglePlayOutcome({this.order, this.message = '', this.pending = false, this.code});

  bool get paid => order?.isPaid ?? false;
}

class GooglePlayCheckout {
  GooglePlayCheckout._();
  static final GooglePlayCheckout instance = GooglePlayCheckout._();

  /// Tests: a fake Google Play.
  @visibleForTesting
  static PlayStore? debugStore;
  static PlayStore? _real;
  static PlayStore get _store => debugStore ?? (_real ??= InAppPlayStore());

  final _repo = CheckoutRepository.instance;

  static const pendingMessage =
      'Your Google Play payment is pending. Your order is completed as soon as Google confirms it: '
      'tap "Already paid? Check status" later.';

  /// Pays [order] with Google Play. Server errors of the product call
  /// (`order_paid`, `order_expired`, `google_play_off` …) are thrown as [ApiException].
  Future<GooglePlayOutcome> pay(OrderData order) async {
    final product = await _repo.googlePlayProduct(order.ref);
    if (!await _store.isAvailable()) {
      return const GooglePlayOutcome(
          message: 'Google Play is not available on this phone. Please install or update the Play Store '
              'app, sign in to it and try again.',
          code: 'play_unavailable');
    }

    // paid earlier but not finished (no internet, app closed): finish that first
    final earlier = await recover(order, productId: product.productId);
    if (earlier != null) return earlier;

    if (!await _hasProduct(product.productId)) {
      return GooglePlayOutcome(
          message: 'This amount (${product.amountText}) cannot be paid with Google Play yet. '
              'Please contact us (product ${product.productId}).',
          code: 'product_not_found');
    }

    var r = await _store.buy(product.productId, product.accountId);
    if (r.status == PlayBuyStatus.alreadyOwned && await _finishOtherOrders(product.productId, order.ref)) {
      r = await _store.buy(product.productId, product.accountId); // the old one is consumed now
    }
    switch (r.status) {
      case PlayBuyStatus.purchased:
        return _verify(order.ref, product.productId, r.token ?? '');
      case PlayBuyStatus.pending:
        return const GooglePlayOutcome(message: pendingMessage, pending: true, code: 'purchase_pending');
      case PlayBuyStatus.canceled:
        return const GooglePlayOutcome(message: 'The payment was cancelled.', code: 'canceled');
      case PlayBuyStatus.alreadyOwned:
        final again = await recover(order, productId: product.productId);
        return again ??
            const GooglePlayOutcome(
                message: 'An earlier Google Play payment of this amount is not finished yet. '
                    'Please try again in a few minutes or contact us.',
                code: 'already_owned');
      case PlayBuyStatus.error:
        return GooglePlayOutcome(
            message: r.message?.isNotEmpty == true
                ? '${r.message} Please try again.'
                : 'Google Play could not complete the payment. Please try again.',
            code: 'play_error');
    }
  }

  Future<bool> _hasProduct(String id) async {
    try {
      return await _store.hasProduct(id);
    } catch (_) {
      return false;
    }
  }

  /// A Google Play purchase of this order that is still open (paid, not
  /// verified yet) → verified now. Null when there is none.
  Future<GooglePlayOutcome?> recover(OrderData order, {String? productId}) async {
    final owned = await _owned();
    for (final p in owned) {
      if (p.accountId != order.ref || (productId != null && p.productId != productId)) continue;
      if (p.pending) {
        return const GooglePlayOutcome(message: pendingMessage, pending: true, code: 'purchase_pending');
      }
      return _verify(order.ref, p.productId, p.token);
    }
    return null;
  }

  /// "Item already owned": an open purchase of the same product for an older
  /// order of this student. Finished for that order (the server consumes it),
  /// so the product can be bought again. True when one was finished.
  Future<bool> _finishOtherOrders(String productId, String ref) async {
    var any = false;
    for (final p in await _owned()) {
      final other = p.accountId;
      if (p.productId != productId || p.pending || other == null || other.isEmpty || other == ref) continue;
      try {
        await _repo.googlePlayVerify(other, p.productId, p.token);
        any = true;
      } on ApiException catch (_) {
        // not this student's / expired order: stays open, Google refunds it by itself
      }
    }
    return any;
  }

  Future<List<PlayOwnedPurchase>> _owned() async {
    try {
      if (!await _store.isAvailable()) return const [];
      return await _store.owned();
    } catch (_) {
      return const [];
    }
  }

  Future<GooglePlayOutcome> _verify(String ref, String productId, String token) async {
    try {
      final o = await _repo.googlePlayVerify(ref, productId, token);
      return GooglePlayOutcome(order: o, message: 'Payment completed.');
    } on ApiException catch (e) {
      switch (e.code) {
        case 'purchase_pending':
          return const GooglePlayOutcome(message: pendingMessage, pending: true, code: 'purchase_pending');
        case 'order_paid':
          return GooglePlayOutcome(order: await _repo.order(ref), message: e.message, code: e.code);
        case 'google_unreachable':
        case null when e.isNetwork:
          return GooglePlayOutcome(
              message: '${e.message} Your payment is safe: tap "Already paid? Check status" in a moment.',
              code: e.code ?? 'network');
        default:
          return GooglePlayOutcome(message: e.message, code: e.code);
      }
    }
  }
}
