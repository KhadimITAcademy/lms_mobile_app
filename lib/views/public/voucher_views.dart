import 'package:material_ui/material_ui.dart';

import '../../controllers/app_settings_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/html_text.dart';
import '../../data/repositories/public_repository.dart';
import '../../models/checkout_models.dart';
import '../../models/commerce_models.dart';
import '../widgets/async_views.dart';
import '../widgets/common_widgets.dart';

/// F11 – Exam voucher vendors (GET /v1/vouchers).
class VendorsView extends StatelessWidget {
  final bool asTab;
  const VendorsView({super.key, this.asTab = false});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !asTab,
        title: const Text('Exam Vouchers'),
      ),
      body: ApiLoader<List<VendorModel>>(
        load: PublicRepository.instance.vendors,
        isEmpty: (l) => l.isEmpty,
        empty: const EmptyState(
          icon: Icons.confirmation_number_outlined,
          title: 'No vouchers yet',
          message: 'Exam vouchers will show here.',
        ),
        builder: (context, vendors) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Official Exam Vouchers in Pakistan',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          '100% genuine codes, delivered after payment.',
                          style:
                              TextStyle(color: Colors.white70, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.verified_rounded, color: Colors.white, size: 44),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Choose a vendor',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            AutoGrid(
              children: [
                for (final v in vendors)
                  AppCard(
                    onTap: () => context.go(AppRoutes.vendorVouchers, v),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _VendorLogo(v, size: 54),
                        const SizedBox(height: 10),
                        Text(
                          v.name,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: v.color,
                          ),
                        ),
                        Text(
                          '${v.voucherCount} vouchers',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The vendor's logo from the admin, or a coloured badge.
class _VendorLogo extends StatelessWidget {
  final VendorModel v;
  final double size;
  const _VendorLogo(this.v, {this.size = 48});

  @override
  Widget build(BuildContext context) {
    final badge = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: v.color.withValues(alpha: 0.1),
        shape: BoxShape.circle,
      ),
      child: Icon(Icons.workspace_premium_rounded,
          color: v.color, size: size * 0.55),
    );
    if (v.image == null) return badge;
    return SizedBox(
      width: size * 1.6,
      height: size,
      child: NetImage(v.image, fit: BoxFit.contain, fallback: badge),
    );
  }
}

/// F12 – One vendor (GET /v1/vouchers/{id}): exam / learning / bundle
/// products, about, skills, exam details, resources; voucher details sheet.
/// Buying goes to checkout (API Phase 4).
class VendorVouchersView extends StatelessWidget {
  final VendorModel vendor;
  const VendorVouchersView({super.key, required this.vendor});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${vendor.name} Vouchers')),
      body: ApiLoader<VendorDetails>(
        load: () => PublicRepository.instance.vendor(vendor.id),
        builder: (context, d) => _body(context, d),
      ),
    );
  }

  Widget _body(BuildContext context, VendorDetails d) {
    final about = htmlToText(d.description);
    final objectives = htmlToText(d.objectives);
    final career = htmlToText(d.careerPathText);
    final groups = [
      ('Exam Vouchers', d.exam),
      ('Learning Products', d.learning),
      ('Bundles', d.bundle),
    ];
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            _VendorLogo(d.vendor, size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '${d.vendor.name} Exam Vouchers in Pakistan',
                style:
                    const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Select a voucher to see details and buy.',
          style: TextStyle(color: AppColors.text),
        ),
        const SizedBox(height: 12),
        if (d.all.isEmpty)
          const AppCard(
            child: Text('No vouchers for this vendor yet.',
                style: TextStyle(color: AppColors.muted)),
          ),
        for (final (title, list) in groups)
          if (list.isNotEmpty) ...[
            SectionHeader(title, padding: const EdgeInsets.fromLTRB(0, 8, 0, 8)),
            for (final v in list)
              _VoucherTile(v, color: vendor.color, onTap: () => _details(context, d, v)),
          ],
        if (about.isNotEmpty) ...[
          const SectionHeader('About', padding: EdgeInsets.fromLTRB(0, 18, 0, 8)),
          Text(about, style: const TextStyle(color: AppColors.text, height: 1.55)),
        ],
        if (d.skills.isNotEmpty) ...[
          const SectionHeader('Skills you will prove',
              padding: EdgeInsets.fromLTRB(0, 18, 0, 8)),
          CheckList(d.skills),
        ],
        if (d.examDetails.isNotEmpty) ...[
          const SectionHeader('Exam details',
              padding: EdgeInsets.fromLTRB(0, 18, 0, 8)),
          AppCard(
            child: Column(
              children: [
                for (final (label, value) in d.examDetails)
                  label.isEmpty
                      ? Align(
                          alignment: Alignment.centerLeft,
                          child: Text(value))
                      : InfoRow(label, value),
              ],
            ),
          ),
        ],
        if (objectives.isNotEmpty) ...[
          const SectionHeader('Exam objectives',
              padding: EdgeInsets.fromLTRB(0, 18, 0, 8)),
          Text(objectives,
              style: const TextStyle(color: AppColors.text, height: 1.55)),
        ],
        if (d.careerPathImage != null || career.isNotEmpty) ...[
          const SectionHeader('Career path',
              padding: EdgeInsets.fromLTRB(0, 18, 0, 8)),
          if (d.careerPathImage != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: NetImage(d.careerPathImage, fit: BoxFit.contain),
            )
          else
            Text(career,
                style: const TextStyle(color: AppColors.text, height: 1.55)),
        ],
        if (d.resources.isNotEmpty) ...[
          const SectionHeader('Resources',
              padding: EdgeInsets.fromLTRB(0, 18, 0, 8)),
          for (final r in d.resources)
            AppCard(
              margin: const EdgeInsets.only(bottom: 10),
              padding: EdgeInsets.zero,
              // the app cannot open YouTube yet: a tap shows the link
              onTap: () => showSnack(context, r.url),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.horizontal(
                        left: Radius.circular(14)),
                    child: SizedBox(
                        width: 120, height: 68, child: NetImage(r.thumbnail)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(r.title.isEmpty ? 'Video' : r.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                  const Padding(
                    padding: EdgeInsets.all(10),
                    child: Icon(Icons.play_circle_fill_rounded,
                        color: AppColors.red),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }

  void _details(BuildContext context, VendorDetails d, VoucherModel v) {
    final money = AppSettingsController.instance.settings.money;
    final maxQty = v.maxQuantity ?? 10;
    var qty = 1;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (c) => StatefulBuilder(
        builder: (c, setState) {
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    v.examName,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [
                      d.vendor.name,
                      if (v.expiry.isNotEmpty) 'Valid until ${v.expiry}',
                    ].join(' · '),
                    style: const TextStyle(color: AppColors.text),
                  ),
                  if (v.details.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(v.details,
                        style: const TextStyle(
                            color: AppColors.text, height: 1.5)),
                  ],
                  const SizedBox(height: 14),
                  const CheckList([
                    'Official voucher code delivered to My Vouchers',
                    'Use at any Pearson VUE / NCTA center or online',
                  ]),
                  if (v.trainingCount > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Live training can be added at checkout '
                        '(${v.trainingCount} ${v.trainingCount == 1 ? 'option' : 'options'}).',
                        style: const TextStyle(
                            fontSize: 12.5, color: AppColors.primary),
                      ),
                    ),
                  const Divider(height: 24),
                  if (v.canBuy)
                    Row(
                      children: [
                        const Text(
                          'Quantity',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const Spacer(),
                        IconButton.outlined(
                          onPressed:
                              qty > 1 ? () => setState(() => qty--) : null,
                          icon: const Icon(Icons.remove_rounded),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Text(
                            '$qty',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton.outlined(
                          onPressed: qty < maxQty
                              ? () => setState(() => qty++)
                              : null,
                          icon: const Icon(Icons.add_rounded),
                        ),
                      ],
                    ),
                  if (v.stockLeft != null && v.canBuy)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text('Only ${v.stockLeft} left',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.orange)),
                    ),
                  const SizedBox(height: 8),
                  InfoRow(
                    'Total',
                    qty == 1 ? v.priceText : money(v.price * qty),
                    bold: true,
                    valueColor: AppColors.primary,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: v.canBuy
                          ? () {
                              Navigator.pop(c);
                              // website: voucher payment needs a logged-in student
                              if (!context.requireLogin()) return;
                              if (!AuthController.instance.isStudent) {
                                showSnack(context, 'Log in as a student to buy vouchers.');
                                return;
                              }
                              context.go(
                                AppRoutes.checkout,
                                CheckoutRequest.voucher(v.id, quantity: qty, title: v.examName),
                              );
                            }
                          : null,
                      child: Text(v.soldOut
                          ? 'Sold out'
                          : (v.available ? 'Buy Now' : 'Not available')),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _VoucherTile extends StatelessWidget {
  final VoucherModel v;
  final Color color;
  final VoidCallback onTap;
  const _VoucherTile(this.v, {required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final off = v.soldOut || !v.available;
    final code = v.examCode.trim();
    final tags = <Widget>[
      if (code.isNotEmpty && code.toLowerCase() != v.examName.toLowerCase())
        _VoucherTag(code, AppColors.text),
      if (off)
        _VoucherTag(v.soldOut ? 'Sold out' : 'Not available', AppColors.red)
      else ...[
        if (v.savePercent > 0)
          _VoucherTag('Save ${v.savePercent}%', AppColors.green),
        if (v.stockLeft != null && v.stockLeft! > 0 && v.stockLeft! <= 5)
          _VoucherTag('Only ${v.stockLeft} left', AppColors.orange),
      ],
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // vendor colour strip
                  Container(
                    width: 5,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [color, color.withValues(alpha: 0.45)],
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  v.examName,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                    height: 1.3,
                                    color: off
                                        ? AppColors.muted
                                        : AppColors.dark,
                                  ),
                                ),
                                if (tags.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Wrap(spacing: 6, runSpacing: 6, children: tags),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                v.priceText,
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: off ? AppColors.muted : AppColors.primary,
                                ),
                              ),
                              if (v.oldPriceText != null)
                                Text(
                                  v.oldPriceText!,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.muted,
                                    decoration: TextDecoration.lineThrough,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small soft pill under a voucher name (exam code, save %, stock, sold out).
class _VoucherTag extends StatelessWidget {
  final String text;
  final Color color;
  const _VoucherTag(this.text, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
