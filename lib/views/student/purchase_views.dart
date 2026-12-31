import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/feature_flags.dart';
import '../../core/network/api_client.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/invoice_pdf.dart';
import '../../data/repositories/checkout_repository.dart';
import '../../data/repositories/purchase_repository.dart';
import '../../models/checkout_models.dart';
import '../../models/purchase_models.dart';
import '../widgets/app_logo.dart';
import '../widgets/async_views.dart';
import '../widgets/common_widgets.dart';

/// API Phase 5.2 – student purchases, all from the server
/// (Laravel Api/V1/PurchaseController). Paying an approved voucher offer or an
/// unpaid booking opens the Phase 4 checkout.

/// S11 – Purchase history: paid orders (→ invoice) and offline payments
/// waiting for the admin / rejected.
class PurchaseHistoryView extends StatelessWidget {
  const PurchaseHistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Purchase History')),
      body: PagedList<PurchaseRow>(
        load: (page) => PurchaseRepository.instance.purchases(page: page),
        empty: EmptyState(
          icon: Icons.receipt_long_outlined,
          title: 'No purchase history found',
          message: 'Your orders will show here.',
          action: 'Browse courses',
          onAction: () => context.go(AppRoutes.courseList),
        ),
        itemBuilder: (context, p) => PurchaseCard(p),
      ),
    );
  }
}

class PurchaseCard extends StatelessWidget {
  final PurchaseRow p;
  const PurchaseCard(this.p, {super.key});

  IconData get _icon => switch (p.itemType) {
        'voucher' => Icons.confirmation_number_rounded,
        'training' => Icons.cast_for_education_rounded,
        'ncta' || 'ncta_booking' || 'exam_booking' => Icons.event_available_rounded,
        'other' => Icons.account_balance_wallet_rounded,
        _ => Icons.play_circle_outline_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final badge = switch (p.status) {
      'pending' => 'Pending',
      'rejected' => 'Rejected',
      _ => null,
    };
    return AppCard(
      onTap: p.hasInvoice ? () => context.go(AppRoutes.invoice, p.invoiceId) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: p.thumbnail != null
                    ? NetImage(p.thumbnail, width: 64, height: 44, fallback: _iconBox())
                    : _iconBox(),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.title.isEmpty ? 'Order' : p.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [p.dateText, p.method].where((s) => s.isNotEmpty).join(' · '),
                      style: const TextStyle(fontSize: 12, color: AppColors.text),
                    ),
                  ],
                ),
              ),
              if (badge != null) ...[
                const SizedBox(width: 8),
                StatusBadge(badge),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 6,
            children: [
              Text(
                p.amountText,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.dark),
              ),
              if (p.hasInvoice)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.receipt_long_rounded, size: 16, color: AppColors.primary),
                    const SizedBox(width: 4),
                    Text(
                      'Invoice ${p.invoiceNo ?? ''}',
                      style: const TextStyle(
                          fontSize: 12.5, color: AppColors.primary, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
            ],
          ),
          if (p.note != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                p.note!,
                style: TextStyle(
                  fontSize: 12,
                  color: p.status == 'rejected' ? AppColors.red : AppColors.orange,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _iconBox() => Container(
        width: 64,
        height: 44,
        color: AppColors.lightBlue,
        child: Icon(_icon, color: AppColors.primary),
      );
}

/// S11 – Invoice (the website's invoice sheet) with Download PDF, Share, Print.
class InvoiceView extends StatefulWidget {
  final int invoiceId;
  const InvoiceView({super.key, required this.invoiceId});

  @override
  State<InvoiceView> createState() => _InvoiceViewState();
}

class _InvoiceViewState extends State<InvoiceView> {
  InvoiceData? _data;
  bool _busy = false;

  Future<InvoiceData> _load() async {
    final d = await PurchaseRepository.instance.invoice(widget.invoiceId);
    if (mounted) setState(() => _data = d);
    return d;
  }

  Future<void> _pdf(Future<bool> Function(InvoiceData) action, String done) async {
    final d = _data;
    if (d == null || _busy) return;
    setState(() => _busy = true);
    try {
      final ok = await action(d);
      if (mounted && ok) showSnack(context, done);
    } catch (_) {
      if (mounted) showSnack(context, 'The PDF could not be made. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ready = _data != null && !_busy;
    return Scaffold(
      appBar: AppBar(
        title: Text(_data == null ? 'Invoice' : 'Invoice ${_data!.invoiceNo}'),
        actions: [
          IconButton(
            tooltip: 'Share PDF',
            icon: const Icon(Icons.share_rounded),
            onPressed: ready ? () => _pdf(InvoicePdf.share, 'Invoice shared') : null,
          ),
          IconButton(
            tooltip: 'Print',
            icon: const Icon(Icons.print_rounded),
            onPressed: ready ? () => _pdf(InvoicePdf.print, 'Sent to the printer') : null,
          ),
        ],
      ),
      body: ApiLoader<InvoiceData>(
        load: _load,
        builder: (context, d) => ListView(
          padding: const EdgeInsets.all(16),
          children: [InvoiceSheet(d)],
        ),
      ),
      bottomNavigationBar: _data == null
          ? null
          : BottomActionBar(
              child: ElevatedButton.icon(
                onPressed: ready ? () => _pdf(InvoicePdf.download, 'Invoice PDF saved') : null,
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.download_rounded),
                label: const Text('Download PDF'),
              ),
            ),
    );
  }
}

/// The invoice on screen (same parts as the PDF).
class InvoiceSheet extends StatelessWidget {
  final InvoiceData d;
  const InvoiceSheet(this.d, {super.key});

  static const _label = TextStyle(
      fontSize: 11, color: AppColors.muted, fontWeight: FontWeight.w700, letterSpacing: 0.8);

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.start,
            spacing: 16,
            runSpacing: 12,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppLogo(height: 34),
                  const SizedBox(height: 6),
                  Text(d.companyName, style: const TextStyle(fontWeight: FontWeight.w700)),
                  for (final s in [d.companyAddress, d.companyEmail, d.companyPhone])
                    if (s.isNotEmpty)
                      Text(s, style: const TextStyle(fontSize: 12, color: AppColors.text)),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'INVOICE',
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 20,
                        letterSpacing: 2,
                        color: AppColors.navy),
                  ),
                  Text(d.invoiceNo, style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  const StatusBadge('Paid'),
                ],
              ),
            ],
          ),
          const Divider(height: 28, thickness: 2, color: AppColors.navy),
          const Text('BILLED TO', style: _label),
          const SizedBox(height: 4),
          Text(d.customerName.isEmpty ? '-' : d.customerName,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          if (d.customerEmail.isNotEmpty) Text(d.customerEmail, style: const TextStyle(fontSize: 13)),
          if (d.customerPhone.isNotEmpty) Text(d.customerPhone, style: const TextStyle(fontSize: 13)),
          const SizedBox(height: 12),
          InfoRow('Issue Date', d.issueDate),
          InfoRow('Payment Date', d.paymentDate),
          InfoRow('Payment Method', d.method),
          const Divider(height: 24),
          const Text('ITEMS', style: _label),
          const SizedBox(height: 6),
          for (final i in d.items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(i.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                        if (i.sub != null)
                          Text(i.sub!, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                        Text('${i.quantity} × ${i.unitText}',
                            style: const TextStyle(fontSize: 12, color: AppColors.text)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(i.amountText, style: const TextStyle(fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          const Divider(height: 20),
          InfoRow('Subtotal', d.subtotalText),
          if (d.discount > 0)
            InfoRow('Discount${d.coupon == null ? '' : ' (${d.coupon})'}', '- ${d.discountText}'),
          InfoRow('Tax', d.taxText),
          const Divider(),
          InfoRow('Grand Total', d.totalText, bold: true, valueColor: AppColors.primary),
          const SizedBox(height: 12),
          Text(d.thanks, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          if (d.transactionId != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: SelectableText('Transaction ID: ${d.transactionId}',
                  style: const TextStyle(fontSize: 12, color: AppColors.text)),
            ),
        ],
      ),
    );
  }
}

/// S12 – My vouchers + course voucher offers (request → admin approves → pay).
/// [FeatureFlags.examSales] off: only the vouchers the student owns.
class MyVouchersView extends StatefulWidget {
  const MyVouchersView({super.key});

  @override
  State<MyVouchersView> createState() => _MyVouchersViewState();
}

class _MyVouchersViewState extends State<MyVouchersView> {
  int _round = 0;
  int? _sending;

  void _reload() => setState(() => _round++);

  Future<void> _request(VoucherOfferCard o) async {
    setState(() => _sending = o.courseId);
    try {
      final msg = await CheckoutRepository.instance.requestVoucher(o.courseId);
      if (!mounted) return;
      showSnack(context, msg);
      _reload();
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    } finally {
      if (mounted) setState(() => _sending = null);
    }
  }

  Future<void> _pay(VoucherOfferCard o) async {
    await context.go(AppRoutes.checkout, CheckoutRequest.voucherOffer(o.requestId!));
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final sales = FeatureFlags.examSales;
    return Scaffold(
      appBar: AppBar(title: const Text('My Vouchers')),
      body: ApiLoader<VouchersData>(
        key: ValueKey(_round),
        load: PurchaseRepository.instance.vouchers,
        isEmpty: (d) => sales ? d.isEmpty : d.vouchers.isEmpty,
        empty: EmptyState(
          icon: Icons.confirmation_number_outlined,
          title: 'No vouchers found',
          message: sales
              ? 'Exam vouchers you buy, and the voucher offers of your courses, show here.'
              : 'Vouchers you own show here.',
          action: sales ? 'Browse vouchers' : null,
          onAction: () => context.go(AppRoutes.vendors),
        ),
        builder: (context, d) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (sales && d.offers.isNotEmpty) ...[
              const SectionHeader('Course Voucher Offers', padding: EdgeInsets.only(bottom: 4)),
              const Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: Text(
                  'Your courses come with a discount on their exam voucher. Request it, and pay once the admin approves.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.text),
                ),
              ),
              for (final o in d.offers)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _OfferCard(
                    o,
                    sending: _sending == o.courseId,
                    onRequest: () => _request(o),
                    onPay: () => _pay(o),
                  ),
                ),
              const SizedBox(height: 8),
            ],
            if (d.vouchers.isNotEmpty) ...[
              const SectionHeader('My Vouchers', padding: EdgeInsets.only(bottom: 10)),
              for (final v in d.vouchers)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _VoucherCard(v),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  final VoucherOfferCard o;
  final bool sending;
  final VoidCallback onRequest;
  final VoidCallback onPay;
  const _OfferCard(this.o, {required this.sending, required this.onRequest, required this.onPay});

  @override
  Widget build(BuildContext context) {
    final (String? state, Color color) = switch (o.status) {
      'paid' => ('Voucher received', AppColors.green),
      'approved' => ('Approved', AppColors.primary),
      'pending' => ('Request sent, waiting for approval', AppColors.orange),
      'rejected' => ('Rejected${o.adminNote == null ? '' : ': ${o.adminNote}'}', AppColors.red),
      _ => (null, AppColors.text),
    };
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.card_giftcard_rounded, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(child: TagChip(o.discountLabel, color: AppColors.green)),
            ],
          ),
          const SizedBox(height: 8),
          Text(o.voucherTitle, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 2),
          Text(o.courseTitle, style: const TextStyle(fontSize: 12.5, color: AppColors.text)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(o.priceText,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.primary)),
              Text(o.oldPriceText,
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.muted, decoration: TextDecoration.lineThrough)),
            ],
          ),
          if (state != null) ...[
            const SizedBox(height: 8),
            Text(state, style: TextStyle(fontSize: 12.5, color: color, fontWeight: FontWeight.w500)),
          ],
          if (o.canPay || o.canRequest) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(minimumSize: const Size(0, 42)),
                onPressed: sending ? null : (o.canPay ? onPay : onRequest),
                icon: Icon(o.canPay ? Icons.credit_card_rounded : Icons.send_rounded, size: 18),
                label: Text(o.canPay
                    ? 'Pay ${o.priceText}'
                    : (o.status == 'rejected' ? 'Request again' : 'Request Voucher')),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _VoucherCard extends StatelessWidget {
  final MyVoucher v;
  const _VoucherCard(this.v);

  void _copy(BuildContext context) {
    Clipboard.setData(ClipboardData(text: v.code));
    showSnack(context, 'Voucher code copied: ${v.code}');
  }

  void _details(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(v.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
              const SizedBox(height: 12),
              InfoRow('Code', v.code),
              InfoRow('Quantity', '${v.quantity}'),
              InfoRow('Discount', v.discountText),
              InfoRow('Actual Price', v.actualPriceText),
              InfoRow('Status', v.used ? 'Used' : 'Active'),
              InfoRow('Expiry Date', v.expiryDate ?? 'N/A'),
              if (v.usedAt != null)
                InfoRow('Used At',
                    '${v.usedAt!.day.toString().padLeft(2, '0')}/${v.usedAt!.month.toString().padLeft(2, '0')}/${v.usedAt!.year}'),
              const SizedBox(height: 8),
              const Text('Description', style: TextStyle(fontSize: 12, color: AppColors.muted)),
              Text(v.description.isEmpty ? 'N/A' : v.description),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () => _copy(c),
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: const Text('Copy Code'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => _details(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.confirmation_number_rounded, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(v.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text('Quantity: ${v.quantity} · Discount: ${v.discountText}',
                        style: const TextStyle(fontSize: 12, color: AppColors.text)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(v.used ? 'Used' : 'Active', color: v.used ? AppColors.red : AppColors.green),
            ],
          ),
          if (v.code.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 4, 4, 4),
              decoration: BoxDecoration(
                color: AppColors.lightBlue,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      v.code,
                      style: const TextStyle(fontWeight: FontWeight.w700, letterSpacing: 1.5, fontSize: 15),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Copy code',
                    icon: const Icon(Icons.copy_rounded, color: AppColors.primary),
                    onPressed: () => _copy(context),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// S13 – My exam bookings (exam bookings, then NCTA bookings).
class ExamBookingsView extends StatefulWidget {
  const ExamBookingsView({super.key});

  @override
  State<ExamBookingsView> createState() => _ExamBookingsViewState();
}

class _ExamBookingsViewState extends State<ExamBookingsView> {
  BookingsData? _data;
  Object? _error;
  bool _loading = true;
  bool _more = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final d = await PurchaseRepository.instance.bookings();
      if (mounted) setState(() => _data = d);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadMore() async {
    final d = _data;
    if (d == null || !d.hasMore || _more) return;
    setState(() => _more = true);
    try {
      final next = await PurchaseRepository.instance.bookings(page: d.page + 1);
      if (!mounted) return;
      setState(() => _data = BookingsData(
            title: d.title,
            subtitle: d.subtitle,
            emptyText: d.emptyText,
            bookText: d.bookText,
            exams: [...d.exams, ...next.exams],
            ncta: d.ncta,
            page: next.page,
            lastPage: next.lastPage,
          ));
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    } finally {
      if (mounted) setState(() => _more = false);
    }
  }

  Future<void> _open(BookingRow b) async {
    await context.go(AppRoutes.bookingDetails, b.ref);
    if (mounted) _load(); // paid / status may have changed
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    final Widget body;
    if (_loading && d == null) {
      body = const LoadingView();
    } else if (_error != null && d == null) {
      body = ErrorView.of(_error!, onRetry: _load);
    } else if (d == null || d.isEmpty) {
      body = EmptyState(
        icon: Icons.event_busy_outlined,
        title: d?.emptyText ?? 'You have no exam bookings yet.',
        message: FeatureFlags.examSales
            ? 'Book a proctored exam or an NCTA exam from the app.'
            : 'Your bookings show here.',
        action: FeatureFlags.examSales ? (d?.bookText ?? 'Book an Exam') : null,
        onAction: () => context.go(AppRoutes.examBooking),
      );
    } else {
      body = RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
          children: [
            if (d.subtitle.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(d.subtitle, style: const TextStyle(color: AppColors.text)),
              ),
            for (final b in d.exams)
              Padding(padding: const EdgeInsets.only(bottom: 12), child: _BookingCard(b, onTap: () => _open(b))),
            if (d.hasMore)
              Center(
                child: TextButton(
                  onPressed: _more ? null : _loadMore,
                  child: Text(_more ? 'Loading…' : 'Show more'),
                ),
              ),
            if (d.ncta.isNotEmpty) ...[
              const SectionHeader('NCTA bookings', padding: EdgeInsets.fromLTRB(0, 8, 0, 10)),
              for (final b in d.ncta)
                Padding(padding: const EdgeInsets.only(bottom: 12), child: _BookingCard(b, onTap: () => _open(b))),
            ],
          ],
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(d?.title ?? 'My Exam Bookings')),
      floatingActionButton: !FeatureFlags.examSales ? null : FloatingActionButton.extended(
        onPressed: () => context.go(AppRoutes.examBooking),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Book exam'),
      ),
      body: body,
    );
  }
}

class _BookingCard extends StatelessWidget {
  final BookingRow b;
  final VoidCallback onTap;
  const _BookingCard(this.b, {required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(b.bookingNo,
                        style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary)),
                    if (b.type == 'ncta') const TagChip('NCTA', color: AppColors.navy),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(b.statusLabel),
            ],
          ),
          const SizedBox(height: 8),
          Text(b.title, style: const TextStyle(fontWeight: FontWeight.w600)),
          if (b.center != null) _line(Icons.location_on_outlined, b.center!),
          if (b.when != null) _line(Icons.event_rounded, b.when!),
          _line(Icons.payments_outlined, b.amountText),
          if (FeatureFlags.examSales && b.canPay)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text('Not paid yet – tap to complete the payment',
                  style: TextStyle(fontSize: 12, color: AppColors.orange)),
            ),
        ],
      ),
    );
  }

  Widget _line(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 15, color: AppColors.muted),
            const SizedBox(width: 4),
            Expanded(child: Text(text, style: const TextStyle(fontSize: 12, color: AppColors.text))),
          ],
        ),
      );
}

/// S13 – One booking (exam or NCTA): details, the status box, Pay.
class BookingDetailsView extends StatefulWidget {
  final BookingRef booking;
  const BookingDetailsView({super.key, required this.booking});

  @override
  State<BookingDetailsView> createState() => _BookingDetailsViewState();
}

class _BookingDetailsViewState extends State<BookingDetailsView> {
  int _round = 0;
  BookingDetail? _data;

  Future<BookingDetail> _load() async {
    final d = await PurchaseRepository.instance.booking(widget.booking);
    if (mounted) setState(() => _data = d);
    return d;
  }

  Future<void> _pay() async {
    final b = widget.booking;
    await context.go(AppRoutes.checkout, CheckoutRequest.booking(b.checkoutType, b.bookingNo));
    if (mounted) setState(() => _round++);
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    return Scaffold(
      appBar: AppBar(title: Text(widget.booking.bookingNo)),
      body: ApiLoader<BookingDetail>(
        key: ValueKey(_round),
        load: _load,
        builder: (context, d) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(d.row.title,
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                      ),
                      const SizedBox(width: 8),
                      StatusBadge(d.row.statusLabel),
                    ],
                  ),
                  if (d.row.when != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(d.row.when!, style: const TextStyle(fontSize: 12.5, color: AppColors.text)),
                    ),
                  const Divider(height: 24),
                  for (final (k, v) in d.rows) InfoRow(k, v.isEmpty ? '–' : v),
                ],
              ),
            ),
            // "complete the payment" is not offered while exam sales are off
            if (d.box != null && (FeatureFlags.examSales || !d.row.canPay)) ...[
              const SizedBox(height: 14),
              _StatusBox(d.box!),
            ],
            const SizedBox(height: 14),
            TextButton.icon(
              onPressed: () => context.go(AppRoutes.contact),
              icon: const Icon(Icons.support_agent_rounded),
              label: const Text('Need help?'),
            ),
          ],
        ),
      ),
      bottomNavigationBar: FeatureFlags.examSales && d != null && d.row.canPay
          ? BottomActionBar(
              child: ElevatedButton(
                onPressed: _pay,
                child: Text('${d.payLabel} · ${d.row.amountText}'),
              ),
            )
          : null,
    );
  }
}

class _StatusBox extends StatelessWidget {
  final BookingBox box;
  const _StatusBox(this.box);

  @override
  Widget build(BuildContext context) {
    final color = switch (box.kind) {
      'danger' => AppColors.red,
      'warn' => AppColors.orange,
      _ => AppColors.primary,
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (box.title != null) ...[
            Text(box.title!, style: TextStyle(fontWeight: FontWeight.w700, color: color)),
            const SizedBox(height: 4),
          ],
          Text(box.text, style: const TextStyle(fontSize: 13, color: AppColors.dark, height: 1.45)),
        ],
      ),
    );
  }
}
