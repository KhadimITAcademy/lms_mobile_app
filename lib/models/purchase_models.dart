import 'json.dart';

/// API Phase 5.2 – student purchases (Laravel: Api/V1/PurchaseController).
/// Every model reads its JSON safely (missing / wrong values = defaults).

/// One card of the purchase history: a paid order (has an invoice) or an
/// offline payment still waiting / rejected.
class PurchaseRow {
  final String id;
  final String kind; // payment | offline
  final String itemType; // course | voucher | training | ncta | other | (offline) item type
  final String title;
  final double amount;
  final String amountText;
  final String method;
  final String status; // paid | pending | rejected
  final String? note;
  final String? thumbnail;
  final int quantity;
  final int? invoiceId;
  final String? invoiceNo;
  final DateTime? date;
  final String dateText;

  const PurchaseRow({
    required this.id,
    this.kind = 'payment',
    this.itemType = 'course',
    this.title = '',
    this.amount = 0,
    this.amountText = '',
    this.method = '',
    this.status = 'paid',
    this.note,
    this.thumbnail,
    this.quantity = 1,
    this.invoiceId,
    this.invoiceNo,
    this.date,
    this.dateText = '',
  });

  bool get hasInvoice => invoiceId != null && status == 'paid';

  factory PurchaseRow.fromJson(Map<String, dynamic> j) => PurchaseRow(
        id: J.str(j['id']),
        kind: J.str(j['kind'], 'payment'),
        itemType: J.str(j['item_type'], 'course'),
        title: J.str(j['title']),
        amount: J.dbl(j['amount']),
        amountText: J.str(j['amount_text']),
        method: J.str(j['method']),
        status: J.str(j['status'], 'paid'),
        note: J.strOrNull(j['note']),
        thumbnail: J.strOrNull(j['thumbnail']),
        quantity: J.integer(j['quantity'], 1),
        invoiceId: J.integerOrNull(j['invoice_id']),
        invoiceNo: J.strOrNull(j['invoice_no']),
        date: J.time(j['date']),
        dateText: J.date(j['date']),
      );
}

class InvoiceItem {
  final String title;
  final String? sub;
  final int quantity;
  final String unitText;
  final double amount;
  final String amountText;
  const InvoiceItem({
    this.title = '',
    this.sub,
    this.quantity = 1,
    this.unitText = '',
    this.amount = 0,
    this.amountText = '',
  });

  factory InvoiceItem.fromJson(Map<String, dynamic> j) => InvoiceItem(
        title: J.str(j['title']),
        sub: J.strOrNull(j['sub']),
        quantity: J.integer(j['quantity'], 1),
        unitText: J.str(j['unit_text']),
        amount: J.dbl(j['amount']),
        amountText: J.str(j['amount_text']),
      );
}

/// The website's invoice sheet (partials/invoice_sheet.blade.php) as data:
/// the app shows it and makes the PDF from it.
class InvoiceData {
  final int id;
  final String invoiceNo;
  final String companyName;
  final String companyAddress;
  final String companyEmail;
  final String companyPhone;
  final String? logoUrl;
  final String customerName;
  final String customerEmail;
  final String customerPhone;
  final String issueDate;
  final String paymentDate;
  final String method;
  final List<InvoiceItem> items;
  final String subtotalText;
  final String? coupon;
  final double discount;
  final String discountText;
  final String taxText;
  final String totalText;
  final String? transactionId;
  final String thanks;

  const InvoiceData({
    required this.id,
    this.invoiceNo = '',
    this.companyName = '',
    this.companyAddress = '',
    this.companyEmail = '',
    this.companyPhone = '',
    this.logoUrl,
    this.customerName = '',
    this.customerEmail = '',
    this.customerPhone = '',
    this.issueDate = '',
    this.paymentDate = '',
    this.method = '',
    this.items = const [],
    this.subtotalText = '',
    this.coupon,
    this.discount = 0,
    this.discountText = '',
    this.taxText = '',
    this.totalText = '',
    this.transactionId,
    this.thanks = 'Thank you for your purchase.',
  });

  /// A file name that is safe on every phone: "Invoice-INV-2026-000012.pdf".
  String get fileName {
    final safe = invoiceNo.replaceAll(RegExp(r'[^A-Za-z0-9\-]'), '');
    return 'Invoice-${safe.isEmpty ? id : safe}.pdf';
  }

  factory InvoiceData.fromJson(Map<String, dynamic> j) {
    final c = J.map(j['company']);
    final b = J.map(j['billed_to']);
    return InvoiceData(
      id: J.integer(j['id']),
      invoiceNo: J.str(j['invoice_no']),
      companyName: J.str(c['name']),
      companyAddress: J.str(c['address']),
      companyEmail: J.str(c['email']),
      companyPhone: J.str(c['phone']),
      logoUrl: J.strOrNull(c['logo']),
      customerName: J.str(b['name']),
      customerEmail: J.str(b['email']),
      customerPhone: J.str(b['phone']),
      issueDate: J.str(j['issue_date']),
      paymentDate: J.str(j['payment_date']),
      method: J.str(j['method'], '-'),
      items: J.objects(j['items'], InvoiceItem.fromJson),
      subtotalText: J.str(j['subtotal_text']),
      coupon: J.strOrNull(j['coupon']),
      discount: J.dbl(j['discount']),
      discountText: J.str(j['discount_text']),
      taxText: J.str(j['tax_text']),
      totalText: J.str(j['total_text']),
      transactionId: J.strOrNull(j['transaction_id']),
      thanks: J.str(j['thanks'], 'Thank you for your purchase.'),
    );
  }
}

/// An exam voucher the student owns (user_vouchers).
class MyVoucher {
  final int id;
  final String title;
  final String code;
  final int quantity;
  final String description;
  final String discountText;
  final String actualPriceText;
  final String? expiryDate;
  final bool used;
  final DateTime? usedAt;

  const MyVoucher({
    required this.id,
    this.title = 'Voucher',
    this.code = '',
    this.quantity = 1,
    this.description = '',
    this.discountText = '',
    this.actualPriceText = '',
    this.expiryDate,
    this.used = false,
    this.usedAt,
  });

  factory MyVoucher.fromJson(Map<String, dynamic> j) => MyVoucher(
        id: J.integer(j['id']),
        title: J.str(j['title'], 'Voucher'),
        code: J.str(j['code']),
        quantity: J.integer(j['quantity'], 1),
        description: J.str(j['description']),
        discountText: J.str(j['discount_text']),
        actualPriceText: J.str(j['actual_price_text']),
        expiryDate: J.strOrNull(j['expiry_date']),
        used: J.str(j['status']) == 'used',
        usedAt: J.time(j['used_at']),
      );
}

/// A course voucher offer card (a bought course's discounted exam voucher).
class VoucherOfferCard {
  final int courseId;
  final String courseTitle;
  final String voucherTitle;
  final String? image;
  final String discountLabel;
  final String priceText;
  final String oldPriceText;
  final String status; // none | pending | approved | rejected | paid
  final int? requestId;
  final String? adminNote;
  final bool canRequest;
  final bool canPay;

  const VoucherOfferCard({
    required this.courseId,
    this.courseTitle = '',
    this.voucherTitle = '',
    this.image,
    this.discountLabel = '',
    this.priceText = '',
    this.oldPriceText = '',
    this.status = 'none',
    this.requestId,
    this.adminNote,
    this.canRequest = false,
    this.canPay = false,
  });

  factory VoucherOfferCard.fromJson(Map<String, dynamic> j) => VoucherOfferCard(
        courseId: J.integer(j['course_id']),
        courseTitle: J.str(j['course_title']),
        voucherTitle: J.str(j['voucher_title']),
        image: J.strOrNull(j['image']),
        discountLabel: J.str(j['discount_label']),
        priceText: J.str(j['price_text']),
        oldPriceText: J.str(j['old_price_text']),
        status: J.str(j['status'], 'none'),
        requestId: J.integerOrNull(j['request_id']),
        adminNote: J.strOrNull(j['admin_note']),
        canRequest: J.boolean(j['can_request']),
        canPay: J.boolean(j['can_pay']) && J.integerOrNull(j['request_id']) != null,
      );
}

class VouchersData {
  final List<MyVoucher> vouchers;
  final List<VoucherOfferCard> offers;
  const VouchersData({this.vouchers = const [], this.offers = const []});

  bool get isEmpty => vouchers.isEmpty && offers.isEmpty;

  factory VouchersData.fromJson(Map<String, dynamic> j) => VouchersData(
        vouchers: J.objects(j['vouchers'], MyVoucher.fromJson),
        offers: J.objects(j['offers'], VoucherOfferCard.fromJson),
      );
}

/// Which booking a details screen opens.
class BookingRef {
  final String type; // exam | ncta
  final String bookingNo;
  const BookingRef(this.type, this.bookingNo);
  bool get isNcta => type == 'ncta';

  /// The checkout type of its payment (CheckoutRequest.booking).
  String get checkoutType => isNcta ? 'ncta_booking' : 'exam_booking';
}

/// A row of "My Exam Bookings" (exam or NCTA).
class BookingRow {
  final String type;
  final String bookingNo;
  final String title;
  final String? center;
  final String? when;
  final String statusKey; // awaiting | review | confirmed | completed | cancelled
  final String statusLabel;
  final String amountText;
  final bool canPay;

  const BookingRow({
    this.type = 'exam',
    required this.bookingNo,
    this.title = '',
    this.center,
    this.when,
    this.statusKey = 'awaiting',
    this.statusLabel = '',
    this.amountText = '',
    this.canPay = false,
  });

  BookingRef get ref => BookingRef(type, bookingNo);

  factory BookingRow.fromJson(Map<String, dynamic> j) => BookingRow(
        type: J.str(j['type'], 'exam'),
        bookingNo: J.str(j['booking_no']),
        title: J.str(j['title']),
        center: J.strOrNull(j['center']),
        when: J.strOrNull(j['when']),
        statusKey: J.str(j['status_key'], 'awaiting'),
        statusLabel: J.str(j['status_label']),
        amountText: J.str(j['amount_text']),
        canPay: J.boolean(j['can_pay']),
      );
}

class BookingsData {
  final String title;
  final String subtitle;
  final String emptyText;
  final String bookText;
  final List<BookingRow> exams;
  final List<BookingRow> ncta;
  final int page;
  final int lastPage;

  const BookingsData({
    this.title = 'My Exam Bookings',
    this.subtitle = '',
    this.emptyText = 'You have no exam bookings yet.',
    this.bookText = 'Book an Exam',
    this.exams = const [],
    this.ncta = const [],
    this.page = 1,
    this.lastPage = 1,
  });

  bool get isEmpty => exams.isEmpty && ncta.isEmpty;
  bool get hasMore => page < lastPage;

  factory BookingsData.fromJson(Map<String, dynamic> j, Map<String, dynamic>? meta) {
    final t = J.map(j['texts']);
    return BookingsData(
      title: J.str(t['title'], 'My Exam Bookings'),
      subtitle: J.str(t['subtitle']),
      emptyText: J.str(t['empty'], 'You have no exam bookings yet.'),
      bookText: J.str(t['book'], 'Book an Exam'),
      exams: J.objects(j['exam_bookings'], BookingRow.fromJson),
      ncta: J.objects(j['ncta_bookings'], BookingRow.fromJson),
      page: J.integer(meta?['current_page'], 1),
      lastPage: J.integer(meta?['last_page'], 1),
    );
  }
}

/// The status box under a booking's rows.
class BookingBox {
  final String kind; // info | warn | danger
  final String? title;
  final String text;
  const BookingBox({this.kind = 'info', this.title, this.text = ''});

  factory BookingBox.fromJson(Map<String, dynamic> j) => BookingBox(
        kind: J.str(j['kind'], 'info'),
        title: J.strOrNull(j['title']),
        text: J.str(j['text']),
      );
}

class BookingDetail {
  final BookingRow row;
  final List<(String, String)> rows;
  final BookingBox? box;
  final String payLabel;

  const BookingDetail({
    required this.row,
    this.rows = const [],
    this.box,
    this.payLabel = 'Complete Payment',
  });

  factory BookingDetail.fromJson(Map<String, dynamic> j) {
    final box = J.mapOrNull(j['box']);
    return BookingDetail(
      row: BookingRow.fromJson(j),
      rows: [
        for (final r in J.objects(j['rows'], (m) => m))
          (J.str(r['label']), J.str(r['value'])),
      ],
      box: box == null ? null : BookingBox.fromJson(box),
      payLabel: J.str(j['pay_label'], 'Complete Payment'),
    );
  }
}

/// The teacher the admin assigned to a training.
class TrainingTeacher {
  final String name;
  final String email;
  final String photo;
  final String? assignedAt;
  const TrainingTeacher({this.name = '', this.email = '', this.photo = '', this.assignedAt});

  factory TrainingTeacher.fromJson(Map<String, dynamic> j) => TrainingTeacher(
        name: J.str(j['name']),
        email: J.str(j['email']),
        photo: J.str(j['photo']),
        assignedAt: J.strOrNull(j['assigned_at']),
      );
}

/// A training bought on checkout (My Trainings).
class MyTraining {
  final int id;
  final String requestNo;
  final String title;
  final List<String> schedule;
  final String boughtWith;
  final String amountText;
  final String paymentStatus; // pending | paid | declined
  final String paymentLabel;
  final List<String> steps;
  final int? step; // null = cancelled
  final bool cancelled;
  final String? cancelText;
  final TrainingTeacher? teacher;
  final String? teacherNote;
  final String dateText;

  const MyTraining({
    required this.id,
    this.requestNo = '',
    this.title = '',
    this.schedule = const [],
    this.boughtWith = '',
    this.amountText = '',
    this.paymentStatus = 'pending',
    this.paymentLabel = '',
    this.steps = const ['Order received', 'Teacher assigned', 'In progress', 'Completed'],
    this.step,
    this.cancelled = false,
    this.cancelText,
    this.teacher,
    this.teacherNote,
    this.dateText = '',
  });

  factory MyTraining.fromJson(Map<String, dynamic> j) {
    final teacher = J.mapOrNull(j['teacher']);
    final steps = [for (final s in J.objects(j['steps'], (m) => m)) J.str(s['label'])];
    return MyTraining(
      id: J.integer(j['id']),
      requestNo: J.str(j['request_no']),
      title: J.str(j['title']),
      schedule: J.strings(j['schedule']),
      boughtWith: J.str(j['bought_with']),
      amountText: J.str(j['amount_text']),
      paymentStatus: J.str(j['payment_status'], 'pending'),
      paymentLabel: J.str(j['payment_label']),
      steps: steps.isEmpty ? const ['Order received', 'Teacher assigned', 'In progress', 'Completed'] : steps,
      step: J.integerOrNull(j['step']),
      cancelled: J.boolean(j['cancelled']),
      cancelText: J.strOrNull(j['cancel_text']),
      teacher: teacher == null ? null : TrainingTeacher.fromJson(teacher),
      teacherNote: J.strOrNull(j['teacher_note']),
      dateText: J.str(j['date_text']),
    );
  }
}
