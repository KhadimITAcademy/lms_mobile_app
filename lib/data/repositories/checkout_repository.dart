import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';
import '../../models/checkout_models.dart';

/// API Phase 4: cart, coupon, checkout, payment link, offline receipt, order
/// status, exam / NCTA booking forms, course voucher offer request.
/// Laravel: Api/V1/CartController, CheckoutController, BookingController.
class CheckoutRepository {
  CheckoutRepository._();
  static final CheckoutRepository instance = CheckoutRepository._();

  final _api = ApiClient.instance;

  /// "path?a=1&ids[]=2&ids[]=3" – ApiClient's query map keeps one value per
  /// key, the cart needs lists.
  static String _withQuery(String path, List<(String, Object?)> pairs) {
    final parts = [
      for (final p in pairs)
        if (p.$2 != null && '${p.$2}'.isNotEmpty)
          '${Uri.encodeQueryComponent(p.$1)}=${Uri.encodeQueryComponent('${p.$2}')}',
    ];
    return parts.isEmpty ? path : '$path?${parts.join('&')}';
  }

  // ---------- cart (F17) ----------

  /// The student's cart. 422 `coupon_invalid` when the coupon is wrong / expired.
  Future<CartData> cart({String? coupon, List<int>? courseIds, List<int> trainingIds = const []}) async {
    final path = _withQuery(ApiEndpoints.cart, [
      ('coupon', coupon),
      for (final id in courseIds ?? const <int>[]) ('course_ids[]', id),
      for (final id in trainingIds) ('training_ids[]', id),
    ]);
    return CartData.fromJson((await _api.v1Get(path)).map);
  }

  /// A visitor's cart (ids kept on the phone). 403 `guest_checkout_off`.
  Future<CartData> guestCart(List<int> courseIds, {String? coupon}) async {
    final path = _withQuery(ApiEndpoints.guestCart, [
      ('coupon', coupon),
      for (final id in courseIds) ('course_ids[]', id),
    ]);
    return CartData.fromJson((await _api.v1Get(path)).map);
  }

  /// Returns the server message.
  Future<String> add(int courseId) async =>
      (await _api.v1Post(ApiEndpoints.cartItem(courseId))).message;

  Future<String> remove(int courseId) async =>
      (await _api.v1Delete(ApiEndpoints.cartItem(courseId))).message;

  Future<String> enrollFree(int courseId) async =>
      (await _api.v1Post(ApiEndpoints.enrollFree(courseId))).message;

  Future<String> requestVoucher(int courseId) async =>
      (await _api.v1Post(ApiEndpoints.voucherRequest(courseId))).message;

  // ---------- checkout (F18) ----------

  Future<VoucherCheckout> voucherOptions(int voucherId) async =>
      VoucherCheckout.fromJson((await _api.v1Get(ApiEndpoints.voucherCheckout(voucherId))).map);

  Future<TrainingOptions> trainingOptions() async =>
      TrainingOptions.fromJson((await _api.v1Get(ApiEndpoints.trainingOptions)).map);

  /// Makes the order on the server. `completed` (100 % voucher offer): null.
  Future<OrderData?> start(CheckoutRequest r, {Map<String, dynamic> extra = const {}}) async {
    final res = await _api.v1Post(ApiEndpoints.checkoutStart, body: r.body(extra: extra));
    final m = res.map;
    return m['completed'] == true ? null : OrderData.fromJson(m);
  }

  /// Guest checkout: name, email, phone, address, gateway (+ training fields).
  Future<CheckoutResult> guestCheckout(Map<String, dynamic> fields, List<int> courseIds,
      {String? coupon, String deviceName = 'phone'}) async {
    final res = await _api.v1Post(ApiEndpoints.checkoutGuest, body: {
      ...fields,
      'course_ids': courseIds,
      if (coupon != null && coupon.isNotEmpty) 'coupon': coupon,
      'device_name': deviceName,
    });
    return CheckoutResult.fromJson(res.map, res.message);
  }

  Future<OrderData> order(String ref) async =>
      OrderData.fromJson((await _api.v1Get(ApiEndpoints.order(ref))).map);

  Future<PayLink> payLink(String ref, String gateway) async => PayLink.fromJson(
      (await _api.v1Post(ApiEndpoints.orderPay(ref), body: {'gateway': gateway})).map);

  /// Returns (message, order). 422: receipt type / size (`errors.receipt`).
  Future<(String, OrderData)> sendReceipt(String ref, UploadFile receipt) async {
    final res = await _api.v1Upload(ApiEndpoints.orderOffline(ref), uploads: {'receipt': receipt});
    return (res.message, OrderData.fromJson(res.map));
  }

  // ---------- Google Play Billing (Android app only) ----------

  /// 422 `google_play_off`, `order_paid`, `nothing_to_pay`; 404 `order_expired`.
  Future<GooglePlayProduct> googlePlayProduct(String ref) async =>
      GooglePlayProduct.fromJson((await _api.v1Get(ApiEndpoints.orderGooglePlay(ref))).map);

  /// Google confirms the purchase on the server, then the order is given.
  /// 422 `purchase_pending`, `purchase_invalid`, `product_mismatch`,
  /// `token_used`; 503 `google_unreachable`; 500 `order_not_completed`.
  Future<OrderData> googlePlayVerify(String ref, String productId, String purchaseToken) async =>
      OrderData.fromJson((await _api.v1Post(ApiEndpoints.orderGooglePlayVerify(ref),
              body: {'product_id': productId, 'purchase_token': purchaseToken}))
          .map);

  // ---------- Apple In-App Purchase (iOS app only) ----------

  /// 422 `app_store_off`, `order_paid`, `nothing_to_pay`; 404 `order_expired`.
  Future<AppStoreProduct> appStoreProduct(String ref) async =>
      AppStoreProduct.fromJson((await _api.v1Get(ApiEndpoints.orderAppStore(ref))).map);

  /// Apple confirms the transaction on the server, then the order is given.
  /// 422 `purchase_invalid`, `product_mismatch`, `token_used`;
  /// 503 `store_unreachable`; 500 `order_not_completed`.
  Future<OrderData> appStoreVerify(String ref, String productId, String transactionId) async =>
      OrderData.fromJson((await _api.v1Post(ApiEndpoints.orderAppStoreVerify(ref),
              body: {'product_id': productId, 'transaction_id': transactionId}))
          .map);

  // ---------- bookings (F14, F16) ----------

  /// Fields of the website form; documents[0..n]. Without a token: a guest
  /// account is made and its token comes back.
  Future<CheckoutResult> examBooking(Map<String, String> fields, Map<int, UploadFile> documents) async {
    final res = await _api.v1Upload(ApiEndpoints.examBookingSubmit,
        fields: fields, uploads: {for (final d in documents.entries) 'documents[${d.key}]': d.value});
    return CheckoutResult.fromJson(res.map, res.message);
  }

  Future<CheckoutResult> ncta(Map<String, String> fields, UploadFile cnic, UploadFile approval) async {
    final res = await _api.v1Upload(ApiEndpoints.nctaSubmit,
        fields: fields, uploads: {'documents[cnic]': cnic, 'documents[approval]': approval});
    return CheckoutResult.fromJson(res.map, res.message);
  }
}
