import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform, visibleForTesting;
import 'package:in_app_purchase_storekit/store_kit_2_wrappers.dart' as sk2;

import '../../data/repositories/checkout_repository.dart';
import '../../models/checkout_models.dart';
import '../network/api_client.dart';

/// Apple In-App Purchase (iOS app from the App Store / TestFlight only; never the website).
///
/// How a payment works (Laravel: Api/V1/AppStoreController):
///   1. the order is made as usual (checkout/start, guest checkout, booking …);
///   2. `GET checkout/orders/{ref}/app-store` → the Apple product for the
///      amount (`lms_12000` = 120.00) and the order's account token (a UUID);
///   3. StoreKit 2 sells that consumable; the account token goes with the
///      purchase as its `appAccountToken`;
///   4. `POST …/app-store/verify` with the transaction id: the server asks
///      Apple, then gives the order (the website's own success code). Only
///      after the server said "paid" the app finishes the transaction.
///
/// A purchase that was paid but not verified (no internet, app closed) stays
/// an unfinished transaction in StoreKit with the order's account token, so
/// [AppStoreCheckout.recover] can finish it later ("Already paid? Check
/// status", or the next Pay tap).

enum AppleBuyStatus { purchased, pending, canceled, error }

class AppleBuyResult {
  final AppleBuyStatus status;
  final String? transactionId;
  final String? message;
  const AppleBuyResult(this.status, {this.transactionId, this.message});
}

/// A StoreKit transaction that is not finished yet.
class AppleOpenPurchase {
  final String productId;
  final String transactionId;
  final String? accountToken;
  const AppleOpenPurchase({required this.productId, required this.transactionId, this.accountToken});
}

/// The phone's App Store. [StoreKitAppleStore] in the app, a fake in tests.
abstract class AppleStore {
  Future<bool> isAvailable();
  Future<bool> hasProduct(String productId);
  Future<AppleBuyResult> buy(String productId, String accountToken);
  Future<List<AppleOpenPurchase>> unfinished();
  Future<void> finish(String transactionId);
}

/// The App Store through StoreKit 2 (`in_app_purchase_storekit`), iOS only.
class StoreKitAppleStore implements AppleStore {
  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  final Set<String> _known = {};

  @override
  Future<bool> isAvailable() async {
    if (!supported) return false;
    try {
      return await sk2.AppStore().canMakePayments();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> hasProduct(String productId) async {
    if (_known.contains(productId)) return true;
    final list = await sk2.SK2Product.products([productId]);
    for (final p in list) {
      _known.add(p.id);
    }
    return _known.contains(productId);
  }

  @override
  Future<AppleBuyResult> buy(String productId, String accountToken) async {
    final sk2.SK2ProductPurchaseResult result;
    try {
      result = await sk2.SK2Product.purchase(productId,
          options: sk2.SK2ProductPurchaseOptions(appAccountToken: accountToken, quantity: 1));
    } catch (e) {
      return const AppleBuyResult(AppleBuyStatus.error, message: 'The App Store could not start the payment.');
    }
    switch (result) {
      case sk2.SK2ProductPurchaseResult.userCancelled:
        return const AppleBuyResult(AppleBuyStatus.canceled);
      case sk2.SK2ProductPurchaseResult.pending:
        return const AppleBuyResult(AppleBuyStatus.pending);
      case sk2.SK2ProductPurchaseResult.unverified:
        return const AppleBuyResult(AppleBuyStatus.error, message: 'The App Store could not verify this payment.');
      case sk2.SK2ProductPurchaseResult.success:
        // the new transaction: unfinished, this product, this order's token (newest first)
        final open = (await unfinished())
            .where((t) => t.productId == productId && t.accountToken == accountToken.toLowerCase())
            .toList();
        if (open.isEmpty) {
          return const AppleBuyResult(AppleBuyStatus.error,
              message: 'The payment went through but its receipt was not found yet.');
        }
        return AppleBuyResult(AppleBuyStatus.purchased, transactionId: open.first.transactionId);
    }
  }

  @override
  Future<List<AppleOpenPurchase>> unfinished() async {
    final list = await sk2.SK2Transaction.unfinishedTransactions();
    list.sort((a, b) => (int.tryParse(b.purchaseDate) ?? 0).compareTo(int.tryParse(a.purchaseDate) ?? 0));
    return [
      for (final t in list)
        AppleOpenPurchase(productId: t.productId, transactionId: t.id, accountToken: t.appAccountToken?.toLowerCase()),
    ];
  }

  @override
  Future<void> finish(String transactionId) => sk2.SK2Transaction.finish(int.parse(transactionId));
}

/// What an App Store payment came to. [order] is set when the server
/// answered with the order (paid when [paid]).
class AppStoreOutcome {
  final OrderData? order;
  final String message;
  final bool pending;
  final String? code;
  const AppStoreOutcome({this.order, this.message = '', this.pending = false, this.code});

  bool get paid => order?.isPaid ?? false;
}

class AppStoreCheckout {
  AppStoreCheckout._();
  static final AppStoreCheckout instance = AppStoreCheckout._();

  /// Tests: a fake App Store.
  @visibleForTesting
  static AppleStore? debugStore;
  static AppleStore? _real;
  static AppleStore get _store => debugStore ?? (_real ??= StoreKitAppleStore());

  final _repo = CheckoutRepository.instance;

  static const pendingMessage =
      'Your App Store payment is waiting for approval (for example Ask to Buy). Your order is completed as soon '
      'as Apple confirms it: tap "Already paid? Check status" later.';

  /// Pays [order] with the App Store. Server errors of the product call
  /// (`order_paid`, `order_expired`, `app_store_off` …) are thrown as [ApiException].
  Future<AppStoreOutcome> pay(OrderData order) async {
    final product = await _repo.appStoreProduct(order.ref);
    if (!await _available()) {
      return const AppStoreOutcome(
          message: 'Payments are not allowed on this device. Please check that you are signed in to the App Store '
              'and that In-App Purchases are allowed (Settings > Screen Time), then try again.',
          code: 'store_unavailable');
    }

    // paid earlier but not finished (no internet, app closed): finish that first
    final earlier = await recover(order, productId: product.productId, accountToken: product.accountToken);
    if (earlier != null) return earlier;

    if (!await _hasProduct(product.productId)) {
      return AppStoreOutcome(
          message: 'This amount (${product.amountText}) cannot be paid with the App Store yet. '
              'Please contact us (product ${product.productId}).',
          code: 'product_not_found');
    }

    final r = await _store.buy(product.productId, product.accountToken);
    switch (r.status) {
      case AppleBuyStatus.purchased:
        return _verify(order.ref, product.productId, r.transactionId ?? '');
      case AppleBuyStatus.pending:
        return const AppStoreOutcome(message: pendingMessage, pending: true, code: 'purchase_pending');
      case AppleBuyStatus.canceled:
        return const AppStoreOutcome(message: 'The payment was cancelled.', code: 'canceled');
      case AppleBuyStatus.error:
        return AppStoreOutcome(
            message: r.message?.isNotEmpty == true
                ? '${r.message} Please try again.'
                : 'The App Store could not complete the payment. Please try again.',
            code: 'store_error');
    }
  }

  /// An unfinished App Store transaction of this order (paid, not verified
  /// yet) → verified now. Null when there is none. Without [accountToken] the
  /// server is asked for it.
  Future<AppStoreOutcome?> recover(OrderData order, {String? productId, String? accountToken}) async {
    final open = await _unfinished();
    if (open.isEmpty) return null;
    var token = accountToken;
    var product = productId;
    if (token == null) {
      try {
        final p = await _repo.appStoreProduct(order.ref);
        token = p.accountToken;
        product ??= p.productId;
      } on ApiException catch (_) {
        return null; // paid already / expired / off: the caller reads the order
      }
    }
    final want = token.toLowerCase();
    for (final t in open) {
      if (t.accountToken != want || (product != null && t.productId != product)) continue;
      return _verify(order.ref, t.productId, t.transactionId);
    }
    return null;
  }

  Future<bool> _available() async {
    try {
      return await _store.isAvailable();
    } catch (_) {
      return false;
    }
  }

  Future<bool> _hasProduct(String id) async {
    try {
      return await _store.hasProduct(id);
    } catch (_) {
      return false;
    }
  }

  Future<List<AppleOpenPurchase>> _unfinished() async {
    try {
      if (!await _available()) return const [];
      return await _store.unfinished();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _finish(String transactionId) async {
    try {
      await _store.finish(transactionId);
    } catch (_) {
      // stays unfinished: the next check verifies it again (the server answers "paid")
    }
  }

  Future<AppStoreOutcome> _verify(String ref, String productId, String transactionId) async {
    try {
      final o = await _repo.appStoreVerify(ref, productId, transactionId);
      if (o.isPaid) await _finish(transactionId);
      return AppStoreOutcome(order: o, message: 'Payment completed.');
    } on ApiException catch (e) {
      switch (e.code) {
        case 'order_paid':
          final o = await _repo.order(ref);
          if (o.isPaid) await _finish(transactionId);
          return AppStoreOutcome(order: o, message: e.message, code: e.code);
        case 'store_unreachable':
        case null when e.isNetwork:
          return AppStoreOutcome(
              message: '${e.message} Your payment is safe: tap "Already paid? Check status" in a moment.',
              code: e.code ?? 'network');
        default:
          return AppStoreOutcome(message: e.message, code: e.code);
      }
    }
  }
}
