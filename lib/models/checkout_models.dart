import 'json.dart';

/// API Phase 4 – cart, checkout and payment (itacademylms/app/Http/Controllers/Api/V1:
/// CartController, CheckoutController, BookingController). Every amount comes
/// from the server (website's CartSummary / payment_details); the app only shows it.

/// A checkout training (admin > Training > Trainings, "Show on checkout").
class CheckoutTraining {
  final int id;
  final String title;
  final String mode;
  final String duration;
  final List<String> features;
  final List<String> description;
  final double price;
  final String priceText;
  final String? oldPriceText;

  const CheckoutTraining({
    required this.id,
    required this.title,
    this.mode = '',
    this.duration = '',
    this.features = const [],
    this.description = const [],
    this.price = 0,
    this.priceText = '',
    this.oldPriceText,
  });

  factory CheckoutTraining.fromJson(Map<String, dynamic> j) => CheckoutTraining(
        id: J.integer(j['id']),
        title: J.str(j['title']),
        mode: J.str(j['mode']),
        duration: J.str(j['duration']),
        features: J.strings(j['features']),
        description: J.strings(j['description']),
        price: J.dbl(j['price']),
        priceText: J.str(j['price_text']),
        oldPriceText: J.strOrNull(j['old_price_text']),
      );

  String get info => [duration, mode].where((x) => x.isNotEmpty).join(' · ');
}

/// One course of the cart (or a "You may also like" course).
class CartLine {
  final int id;
  final String title;
  final String slug;
  final String thumbnail;
  final String instructor;
  final bool isFree;
  final double price;
  final String priceText;
  final String? oldPriceText;

  const CartLine({
    required this.id,
    required this.title,
    this.slug = '',
    this.thumbnail = '',
    this.instructor = '',
    this.isFree = false,
    this.price = 0,
    this.priceText = '',
    this.oldPriceText,
  });

  factory CartLine.fromJson(Map<String, dynamic> j) => CartLine(
        id: J.integer(j['id']),
        title: J.str(j['title']),
        slug: J.str(j['slug']),
        thumbnail: J.str(j['thumbnail']),
        instructor: J.str(j['instructor']),
        isFree: J.boolean(j['is_free']),
        price: J.dbl(j['price']),
        priceText: J.str(j['price_text']),
        oldPriceText: J.strOrNull(j['old_price_text']),
      );
}

/// GET /v1/cart (student) or /v1/cart/guest (visitor): courses + totals.
class CartData {
  final List<CartLine> items;
  final List<CheckoutTraining> trainings; // ticked (in the totals)
  final List<CheckoutTraining> offeredTrainings; // can be ticked
  final String subtotalText;
  final String? coupon;
  final double couponPercent;
  final double couponDiscount;
  final String couponDiscountText;
  final double taxRate;
  final double tax;
  final String taxText;
  final double payable;
  final String payableText;
  final List<int> cartCourseIds;
  final bool giftAllowed;
  final List<CartLine> suggestions;

  const CartData({
    this.items = const [],
    this.trainings = const [],
    this.offeredTrainings = const [],
    this.subtotalText = '',
    this.coupon,
    this.couponPercent = 0,
    this.couponDiscount = 0,
    this.couponDiscountText = '',
    this.taxRate = 0,
    this.tax = 0,
    this.taxText = '',
    this.payable = 0,
    this.payableText = '',
    this.cartCourseIds = const [],
    this.giftAllowed = false,
    this.suggestions = const [],
  });

  factory CartData.fromJson(Map<String, dynamic> j) => CartData(
        items: J.objects(j['items'], CartLine.fromJson),
        trainings: J.objects(j['trainings'], CheckoutTraining.fromJson),
        offeredTrainings: J.objects(j['offered_trainings'], CheckoutTraining.fromJson),
        subtotalText: J.str(j['subtotal_text']),
        coupon: J.strOrNull(j['coupon']),
        couponPercent: J.dbl(j['coupon_percent']),
        couponDiscount: J.dbl(j['coupon_discount']),
        couponDiscountText: J.str(j['coupon_discount_text']),
        taxRate: J.dbl(j['tax_rate']),
        tax: J.dbl(j['tax']),
        taxText: J.str(j['tax_text']),
        payable: J.dbl(j['payable']),
        payableText: J.str(j['payable_text']),
        cartCourseIds: [for (final v in J.list(j['cart_course_ids'])) J.integer(v)],
        giftAllowed: J.boolean(j['gift_allowed']),
        suggestions: J.objects(j['suggestions'], CartLine.fromJson),
      );

  bool get isEmpty => items.isEmpty;
  int get count => items.length;
}

/// One line of an order (course, training, voucher, booking).
class OrderItem {
  final int id;
  final String type; // course | training | voucher | exam_booking | ncta_booking
  final String title;
  final String subtitle;
  final String? image;
  final int quantity;
  final String priceText;
  final String? oldPriceText;

  const OrderItem({
    required this.id,
    required this.type,
    required this.title,
    this.subtitle = '',
    this.image,
    this.quantity = 1,
    this.priceText = '',
    this.oldPriceText,
  });

  factory OrderItem.fromJson(Map<String, dynamic> j) => OrderItem(
        id: J.integer(j['id']),
        type: J.str(j['type'], 'course'),
        title: J.str(j['title']),
        subtitle: J.str(j['subtitle']),
        image: J.strOrNull(j['image']),
        quantity: J.integer(j['quantity'], 1),
        priceText: J.str(j['price_text']),
        oldPriceText: J.strOrNull(j['old_price_text']),
      );
}

/// A payment method the admin turned on (same list as the website's payment page).
class PayMethod {
  final String identifier;
  final String title;
  final bool isOffline;
  final bool isGooglePlay;
  final bool isAppStore;
  final String bankInformation;
  final List<String> receiptTypes;
  final int receiptMaxKb;

  const PayMethod({
    required this.identifier,
    required this.title,
    this.isOffline = false,
    this.isGooglePlay = false,
    this.isAppStore = false,
    this.bankInformation = '',
    this.receiptTypes = const [],
    this.receiptMaxKb = 0,
  });

  factory PayMethod.fromJson(Map<String, dynamic> j) => PayMethod(
        identifier: J.str(j['identifier']),
        title: J.str(j['title']),
        isOffline: J.boolean(j['is_offline']),
        isGooglePlay: J.boolean(j['is_google_play']) || J.str(j['identifier']) == 'googleplay',
        isAppStore: J.boolean(j['is_app_store']) || J.str(j['identifier']) == 'appstore',
        bankInformation: J.str(j['bank_information']),
        receiptTypes: J.strings(j['receipt_types']),
        receiptMaxKb: J.integer(j['receipt_max_kb']),
      );
}

/// An order made on the server (POST /v1/checkout/start, guest checkout,
/// a booking). [status]: unpaid · pending (offline receipt waiting) · paid · cancelled.
class OrderData {
  final String ref;
  final String type; // course | training | voucher | exam_booking | ncta_booking
  final List<OrderItem> items;
  final String? coupon;
  final String? couponDiscountText;
  final double tax;
  final String taxText;
  final double payable;
  final String payableText;
  final String currency;
  final String? giftTo;
  final String? gateway;
  final List<PayMethod> methods;
  final String status;

  const OrderData({
    required this.ref,
    this.type = 'course',
    this.items = const [],
    this.coupon,
    this.couponDiscountText,
    this.tax = 0,
    this.taxText = '',
    this.payable = 0,
    this.payableText = '',
    this.currency = '',
    this.giftTo,
    this.gateway,
    this.methods = const [],
    this.status = 'unpaid',
  });

  factory OrderData.fromJson(Map<String, dynamic> j) => OrderData(
        ref: J.str(j['order_ref']),
        type: J.str(j['type'], 'course'),
        items: J.objects(j['items'], OrderItem.fromJson),
        coupon: J.strOrNull(j['coupon']),
        couponDiscountText: J.strOrNull(j['coupon_discount_text']),
        tax: J.dbl(j['tax']),
        taxText: J.str(j['tax_text']),
        payable: J.dbl(j['payable']),
        payableText: J.str(j['payable_text']),
        currency: J.str(j['currency']),
        giftTo: J.strOrNull(j['gift_to']),
        gateway: J.strOrNull(j['gateway']),
        methods: J.objects(j['methods'], PayMethod.fromJson),
        status: J.str(j['status'], 'unpaid'),
      );

  bool get isPaid => status == 'paid';
  bool get isPending => status == 'pending';
  bool get isUnpaid => status == 'unpaid';

  PayMethod? method(String? identifier) =>
      methods.where((m) => m.identifier == identifier).firstOrNull;

  /// What the order is, for the result page buttons.
  bool get hasCourses => items.any((i) => i.type == 'course');
  bool get isVoucher => type == 'voucher';
  bool get isBooking => type == 'exam_booking' || type == 'ncta_booking';
}

/// GET /v1/checkout/orders/{ref}/google-play: the Play product to buy for an
/// order. [accountId] (= the order ref) goes with the purchase to Google; the
/// server checks it when verifying.
class GooglePlayProduct {
  final String productId;
  final String accountId;
  final double amount;
  final String amountText;
  final String currency;

  const GooglePlayProduct({
    required this.productId,
    required this.accountId,
    this.amount = 0,
    this.amountText = '',
    this.currency = '',
  });

  factory GooglePlayProduct.fromJson(Map<String, dynamic> j) => GooglePlayProduct(
        productId: J.str(j['product_id']),
        accountId: J.str(j['account_id']),
        amount: J.dbl(j['amount']),
        amountText: J.str(j['amount_text']),
        currency: J.str(j['currency']),
      );
}

/// GET /v1/checkout/orders/{ref}/app-store: the Apple product to buy for an
/// order. [accountToken] (a UUID made from the order ref) goes with the
/// purchase to Apple as its appAccountToken; the server checks it when verifying.
class AppStoreProduct {
  final String productId;
  final String accountToken;
  final double amount;
  final String amountText;
  final String currency;

  const AppStoreProduct({
    required this.productId,
    required this.accountToken,
    this.amount = 0,
    this.amountText = '',
    this.currency = '',
  });

  factory AppStoreProduct.fromJson(Map<String, dynamic> j) => AppStoreProduct(
        productId: J.str(j['product_id']),
        accountToken: J.str(j['account_token']),
        amount: J.dbl(j['amount']),
        amountText: J.str(j['amount_text']),
        currency: J.str(j['currency']),
      );
}

/// POST /v1/checkout/orders/{ref}/pay → the website's payment page, one time.
class PayLink {
  final String url;
  final String returnUrl; // itacademylms://checkout/{ref} ("Back to mobile app")
  final List<String> donePaths; // website pages that mean "finished"
  final int expiresIn;

  const PayLink({
    required this.url,
    this.returnUrl = '',
    this.donePaths = const [],
    this.expiresIn = 900,
  });

  factory PayLink.fromJson(Map<String, dynamic> j) => PayLink(
        url: J.str(j['payment_url']),
        returnUrl: J.str(j['return_url']),
        donePaths: J.strings(j['done_paths']),
        expiresIn: J.integer(j['expires_in'], 900),
      );

  /// The WebView reached a page that ends the payment (or "Back to mobile app").
  bool isDone(String url) {
    if (url.startsWith('itacademylms:')) return true;
    final u = Uri.tryParse(url);
    if (u == null) return false;
    final base = Uri.tryParse(this.url);
    if (base != null && u.host.isNotEmpty && u.host != base.host) {
      return false; // a gateway's own page (Stripe, Zen …)
    }
    if (u.path.startsWith('/payment') || u.path.startsWith('/api/')) return false;
    // the website's "cancel" pages (cart, booking pages, home after a submitted payment)
    if (cancelPaths.contains(u.path)) return true;
    return donePaths.any((p) => u.path.startsWith(p));
  }

  static const cancelPaths = {'', '/', '/cart', '/exam-booking', '/ncta', '/login', '/vouchers'};
}

/// Answer of guest checkout and of a booking (exam / NCTA): a guest gets an
/// account and its token; [order] is null when nothing has to be paid.
class CheckoutResult {
  final String message;
  final String? token;
  final Map<String, dynamic>? user;
  final bool completed;
  final OrderData? order;
  final String? bookingNo;

  const CheckoutResult({
    this.message = '',
    this.token,
    this.user,
    this.completed = false,
    this.order,
    this.bookingNo,
  });

  factory CheckoutResult.fromJson(Map<String, dynamic> j, String message) {
    final order = J.mapOrNull(j['order']);
    return CheckoutResult(
      message: message,
      token: J.strOrNull(j['token']),
      user: J.mapOrNull(j['user']),
      completed: J.boolean(j['completed']),
      order: order == null ? null : OrderData.fromJson(order),
      bookingNo: J.strOrNull(j['booking_no']),
    );
  }
}

/// GET /v1/vouchers/{id}/checkout – the trainings that can be added to a voucher.
class VoucherCheckout {
  final int voucherId;
  final String title;
  final String priceText;
  final bool soldOut;
  final int maxQuantity;
  final bool alreadyBought;
  final List<CheckoutTraining> trainings;

  const VoucherCheckout({
    required this.voucherId,
    this.title = '',
    this.priceText = '',
    this.soldOut = false,
    this.maxQuantity = 10,
    this.alreadyBought = false,
    this.trainings = const [],
  });

  factory VoucherCheckout.fromJson(Map<String, dynamic> j) => VoucherCheckout(
        voucherId: J.integer(j['voucher_id']),
        title: J.str(j['title']),
        priceText: J.str(j['price_text']),
        soldOut: J.boolean(j['sold_out']),
        maxQuantity: J.integer(j['max_quantity'], 10),
        alreadyBought: J.boolean(j['already_bought']),
        trainings: J.objects(j['trainings'], CheckoutTraining.fromJson),
      );
}

/// GET /v1/checkout/training-options – the website's 1-on-1 form lists.
class TrainingOptions {
  final List<String> times;
  final List<(String, String)> timezones; // code, label

  const TrainingOptions({this.times = const [], this.timezones = const []});

  factory TrainingOptions.fromJson(Map<String, dynamic> j) => TrainingOptions(
        times: J.strings(j['times']),
        timezones: [
          for (final t in J.list(j['timezones']))
            (J.str(J.map(t)['code']), J.str(J.map(t)['label'])),
        ],
      );
}

/// What to buy: the fields of POST /v1/checkout/start (or guest checkout).
class CheckoutRequest {
  final String type; // cart | voucher | training | exam_booking | ncta_booking | voucher_offer
  final Map<String, dynamic> fields;
  final String title;
  final bool gift;

  // cart only
  final List<int>? courseIds; // null = every course of the cart
  final List<int> trainingIds;
  final String? coupon;

  const CheckoutRequest(
    this.type,
    this.fields, {
    this.title = 'Checkout',
    this.gift = false,
    this.courseIds,
    this.trainingIds = const [],
    this.coupon,
  });

  factory CheckoutRequest.cart(
          {List<int>? courseIds, List<int> trainingIds = const [], String? coupon, bool gift = false}) =>
      CheckoutRequest('cart', const {},
          title: gift ? 'Gift Checkout' : 'Checkout',
          gift: gift,
          courseIds: courseIds,
          trainingIds: trainingIds,
          coupon: coupon);

  factory CheckoutRequest.voucher(int voucherId, {int quantity = 1, String title = 'Exam Voucher'}) =>
      CheckoutRequest('voucher', {'voucher_id': voucherId, 'quantity': quantity}, title: title);

  factory CheckoutRequest.training(Map<String, dynamic> fields, {String title = 'Training'}) =>
      CheckoutRequest('training', fields, title: title);

  factory CheckoutRequest.booking(String type, String bookingNo) =>
      CheckoutRequest(type, {'booking_no': bookingNo}, title: 'Booking payment');

  /// A paid live class (online payment only).
  factory CheckoutRequest.liveClass(int liveClassId, {String title = 'Live class'}) =>
      CheckoutRequest('live_class', {'live_class_id': liveClassId}, title: title);

  factory CheckoutRequest.voucherOffer(int requestId) =>
      CheckoutRequest('voucher_offer', {'request_id': requestId}, title: 'Voucher offer');

  /// An exam voucher or an exam / NCTA booking.
  bool get isExamSale => const {'voucher', 'voucher_offer', 'exam_booking', 'ncta_booking'}.contains(type);

  /// The body of POST /v1/checkout/start.
  Map<String, dynamic> body({Map<String, dynamic> extra = const {}}) => {
        'type': type,
        ...fields,
        if (type == 'cart') ...{
          if (courseIds != null) 'course_ids': courseIds,
          'training_ids': trainingIds,
          if (coupon != null && coupon!.isNotEmpty) 'coupon': coupon,
        },
        ...extra,
      };
}
