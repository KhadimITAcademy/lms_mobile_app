import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/utils/open_link.dart';

import '../../controllers/instructor_controller.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../data/repositories/instructor_repository.dart';
import '../../models/catalog_models.dart';
import '../../models/instructor_models.dart';
import '../widgets/async_views.dart';
import '../widgets/common_widgets.dart';
import 'instructor_widgets.dart';

final _repo = InstructorRepository.instance;

// =====================================================================
/// I07 – Sales report. GET /api/v1/instructor/sales
class SalesReportView extends StatefulWidget {
  const SalesReportView({super.key});

  @override
  State<SalesReportView> createState() => _SalesReportViewState();
}

class _SalesReportViewState extends State<SalesReportView> {
  DateTimeRange? _range;
  SalesTotals _totals = const SalesTotals();

  Future<Paged<SaleItem>> _load(int page) async {
    final r = await _repo.sales(page: page, from: _range?.start, to: _range?.end);
    if (mounted && page == 1) setState(() => _totals = r.totals);
    return r.page;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sales Report')),
      body: PagedList<SaleItem>(
        key: ValueKey(_range),
        load: _load,
        spacing: 10,
        header: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RangeChip(_range, (r) => setState(() => _range = r)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: StatCard(icon: Icons.shopping_bag_rounded, value: '${_totals.sales}', label: 'Sales'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatCard(
                      icon: Icons.payments_rounded,
                      value: _totals.amountText,
                      label: 'Total amount',
                      color: AppColors.navy),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatCard(
                      icon: Icons.account_balance_wallet_rounded,
                      value: _totals.revenueText,
                      label: 'Your revenue',
                      color: AppColors.green),
                ),
              ],
            ),
            const SectionHeader('Sales', padding: EdgeInsets.fromLTRB(0, 20, 0, 8)),
          ],
        ),
        empty: const EmptyState(
          icon: Icons.receipt_long_outlined,
          title: 'No sales in this period',
          message: 'Choose another date range.',
        ),
        itemBuilder: (context, s) => AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(s.invoice.isEmpty ? '#${s.id}' : s.invoice,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary)),
                  ),
                  Text(s.date == null ? '' : dayText(s.date!),
                      style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                ],
              ),
              const SizedBox(height: 4),
              Text(s.courseTitle, style: const TextStyle(fontWeight: FontWeight.w600)),
              Text('${s.studentName}${s.paymentType.isEmpty ? '' : ' · ${s.paymentType}'}',
                  style: const TextStyle(fontSize: 12.5, color: AppColors.text)),
              const Divider(height: 18),
              InfoRow('Amount', s.amountText),
              InfoRow('Instructor revenue', s.revenueText, valueColor: AppColors.green),
            ],
          ),
        ),
      ),
    );
  }
}

// =====================================================================
/// I12 – Earnings & withdraw. GET /api/v1/instructor/payouts
class EarningsView extends StatefulWidget {
  final bool asTab;
  const EarningsView({super.key, this.asTab = false});

  @override
  State<EarningsView> createState() => _EarningsViewState();
}

class _EarningsViewState extends State<EarningsView> {
  DateTimeRange? _range;
  PayoutsPage? _info;

  Future<Paged<Payout>> _load(int page) async {
    final r = await _repo.payouts(page: page, from: _range?.start, to: _range?.end);
    if (mounted && page == 1) setState(() => _info = r);
    return r.page;
  }

  @override
  Widget build(BuildContext context) {
    final c = InstructorController.instance;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.asTab,
        title: const Text('Earnings'),
        actions: [
          IconButton(
            tooltip: 'Payout settings',
            icon: const Icon(Icons.wallet_rounded),
            onPressed: () => context.go(AppRoutes.payoutSettings),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: c,
        builder: (context, _) => PagedList<Payout>(
          key: ValueKey('${c.version}|$_range'),
          load: _load,
          spacing: 10,
          header: _header(context),
          empty: const EmptyState(
            icon: Icons.history_rounded,
            title: 'No payouts in this period',
            message: 'Your withdrawal requests show here.',
          ),
          itemBuilder: (context, p) => _payoutCard(context, p),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final i = _info;
    final pending = i?.pending;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _balance(context, i),
        if (pending != null) ...[
          const SizedBox(height: 14),
          AppCard(
            color: const Color(0xFFFFF7E6),
            child: Row(
              children: [
                const Icon(Icons.hourglass_top_rounded, color: AppColors.orange),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Pending request · ${pending.amountText}', style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(
                          '${pending.wallet}${pending.shortAddress.isEmpty ? '' : ' · ${pending.shortAddress}'}'
                          '${pending.date == null ? '' : ' · ${dayText(pending.date!)}'}',
                          style: const TextStyle(fontSize: 12, color: AppColors.text)),
                    ],
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: AppColors.red),
                  onPressed: () async {
                    if (await confirmDialog(context, 'Cancel request?',
                        'Your pending withdrawal of ${pending.amountText} will be cancelled.',
                        confirm: 'Cancel request')) {
                      if (context.mounted && await runAction(context, () => _repo.cancelPayout(pending.id))) {
                        InstructorController.instance.changed();
                      }
                    }
                  },
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ),
        ],
        const SectionHeader('Payout history', padding: EdgeInsets.fromLTRB(0, 22, 0, 8)),
        RangeChip(_range, (r) => setState(() => _range = r)),
        const SizedBox(height: 10),
      ],
    );
  }

  Widget _balance(BuildContext context, PayoutsPage? i) {
    final pending = i?.pending != null;
    final can = i?.canRequest ?? false;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Available balance', style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 4),
          Text(i?.balanceText ?? '…',
              style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text('Total paid out: ${i?.totalPayoutText ?? ''}',
              style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
          Text('All revenue (${i?.totalRevenueText ?? ''}) − paid payouts',
              style: const TextStyle(color: Colors.white54, fontSize: 11)),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.lime,
                foregroundColor: AppColors.dark,
                disabledBackgroundColor: Colors.white24,
                disabledForegroundColor: Colors.white70,
                minimumSize: const Size(0, 46),
              ),
              onPressed: i == null || !can
                  ? null
                  : () => showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        showDragHandle: true,
                        builder: (_) => _WithdrawSheet(info: i),
                      ),
              icon: const Icon(Icons.north_east_rounded),
              label: Text(pending
                  ? 'One request is already pending'
                  : i != null && i.balance < 1
                      ? 'No balance to withdraw'
                      : 'Withdraw'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _payoutCard(BuildContext context, Payout p) => AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(p.amountText, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                const Spacer(),
                StatusBadge(p.status),
              ],
            ),
            const SizedBox(height: 4),
            Text(
                '${p.wallet}${p.shortAddress.isEmpty ? '' : ' · ${p.shortAddress}'}'
                '${p.date == null ? '' : ' · ${dayText(p.date!)}'}',
                style: const TextStyle(fontSize: 12.5, color: AppColors.text)),
            if (p.transactionId != null)
              InkWell(
                onTap: () async {
                  if (p.txUrl != null) {
                    await openLink(context, p.txUrl!);
                    return;
                  }
                  await Clipboard.setData(ClipboardData(text: p.transactionId!));
                  if (context.mounted) showSnack(context, 'Transaction id copied');
                },
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(
                    children: [
                      const Icon(Icons.tag_rounded, size: 15, color: AppColors.muted),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text('Tx: ${p.transactionId}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, fontFamily: 'monospace')),
                      ),
                      const SizedBox(width: 6),
                      Icon(p.txUrl == null ? Icons.copy_rounded : Icons.open_in_new_rounded,
                          size: 14, color: AppColors.primary),
                    ],
                  ),
                ),
              ),
            if (p.adminNote != null)
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.red.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text('Admin note: ${p.adminNote}', style: const TextStyle(fontSize: 12.5)),
              ),
          ],
        ),
      );
}

class _WithdrawSheet extends StatefulWidget {
  final PayoutsPage info;
  const _WithdrawSheet({required this.info});

  @override
  State<_WithdrawSheet> createState() => _WithdrawSheetState();
}

class _WithdrawSheetState extends State<_WithdrawSheet> {
  final _amount = TextEditingController();
  final _address = TextEditingController();
  late int? _walletId = widget.info.wallets.isEmpty ? null : widget.info.wallets.first.id;
  late String? _type = widget.info.walletTypes.isEmpty ? null : widget.info.walletTypes.first.key;
  bool _saveNew = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final i = widget.info;
    final amount = double.tryParse(_amount.text.trim()) ?? 0;
    String? err;
    if (amount < 1 || amount > i.balance) {
      err = 'Amount must be between \$1 and ${i.balanceText}.';
    } else if (_walletId == null) {
      if (_type == null) {
        err = 'Please choose the wallet type.';
      } else {
        err = InstructorController.typeOf(i.walletTypes, _type!).check(_address.text);
      }
    }
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final msg = await _repo.requestPayout(amount,
          walletId: _walletId, walletType: _type, address: _address.text, saveWallet: _saveNew);
      InstructorController.instance.changed();
      if (!mounted) return;
      Navigator.pop(context);
      showSnack(context, msg.isEmpty ? 'Withdrawal requested. The admin will pay it soon.' : msg);
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final i = widget.info;
    final type = _type == null ? null : InstructorController.typeOf(i.walletTypes, _type!);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Request withdrawal', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            Text('Available: ${i.balanceText}', style: const TextStyle(color: AppColors.text)),
            const SizedBox(height: 16),
            LabeledField('Amount (USD)',
                controller: _amount,
                keyboard: const TextInputType.numberWithOptions(decimal: true),
                prefix: const Icon(Icons.attach_money_rounded),
                suffix: TextButton(
                  onPressed: () => _amount.text = i.balance.toStringAsFixed(2),
                  child: const Text('Max'),
                )),
            const Text('Send to', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            RadioGroup<int?>(
              groupValue: _walletId,
              onChanged: (v) => setState(() => _walletId = v),
              child: Column(
                children: [
                  for (final w in i.wallets)
                    RadioListTile<int?>(
                      contentPadding: EdgeInsets.zero,
                      value: w.id,
                      title: Text(w.label),
                      subtitle: Text(w.shortAddress),
                    ),
                  const RadioListTile<int?>(
                    contentPadding: EdgeInsets.zero,
                    value: null,
                    title: Text('New wallet'),
                  ),
                ],
              ),
            ),
            if (_walletId == null) ...[
              PickField<String>('Wallet type',
                  value: _type,
                  items: [for (final t in i.walletTypes) (t.key, t.label)],
                  onChanged: (v) => setState(() => _type = v)),
              LabeledField('Wallet address',
                  controller: _address, hint: type == null || type.example.isEmpty ? null : type.example),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _saveNew,
                onChanged: (v) => setState(() => _saveNew = v ?? false),
                title: const Text('Save this wallet'),
              ),
            ],
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(_error!, style: const TextStyle(color: AppColors.red)),
              ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox(
                      height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                  : const Text('Request withdrawal'),
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================================
/// I13 – Payout settings (crypto wallets). GET /api/v1/instructor/wallets
class PayoutSettingsView extends StatelessWidget {
  const PayoutSettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = InstructorController.instance;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => ApiLoader<WalletsData>(
        key: ValueKey(c.version),
        load: _repo.wallets,
        builder: (context, d) => Scaffold(
          appBar: AppBar(title: const Text('Payout Settings')),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _edit(context, d),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add wallet'),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            children: [
              AppCard(
                color: AppColors.lightBlue,
                child: Text(
                    'Withdrawals are paid in crypto. You can keep one address per wallet type'
                    '${d.types.isEmpty ? '' : ': ${d.types.map((t) => t.label).join(', ')}'}.',
                    style: const TextStyle(fontSize: 13)),
              ),
              const SizedBox(height: 14),
              if (d.wallets.isEmpty)
                const EmptyState(
                  icon: Icons.wallet_rounded,
                  title: 'No wallets yet',
                  message: 'Add a wallet to receive your withdrawals.',
                ),
              for (final w in d.wallets) _walletCard(context, d, w),
            ],
          ),
        ),
      ),
    );
  }

  Widget _walletCard(BuildContext context, WalletsData d, Wallet w) {
    final color = InstructorController.hexColor(InstructorController.typeOf(d.types, w.type).color);
    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.14),
            child: Icon(Icons.currency_bitcoin_rounded, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(w.label, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(w.address, style: const TextStyle(fontSize: 12, color: AppColors.text)),
              ],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (v) async {
              switch (v) {
                case 'copy':
                  await Clipboard.setData(ClipboardData(text: w.address));
                  if (context.mounted) showSnack(context, 'Address copied');
                case 'edit':
                  _edit(context, d, w);
                case 'remove':
                  if (await confirmDialog(context, 'Remove wallet?', 'Your ${w.label} address will be removed.',
                      confirm: 'Remove')) {
                    if (context.mounted && await runAction(context, () => _repo.deleteWallet(w.id))) {
                      InstructorController.instance.changed();
                    }
                  }
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'copy', child: Text('Copy')),
              PopupMenuItem(value: 'edit', child: Text('Change')),
              PopupMenuItem(value: 'remove', child: Text('Remove', style: TextStyle(color: AppColors.red))),
            ],
          ),
        ],
      ),
    );
  }

  void _edit(BuildContext context, WalletsData d, [Wallet? w]) {
    var type = w?.type ?? (d.types.isEmpty ? null : d.types.first.key);
    final address = TextEditingController(text: w?.address);
    String? error;
    var busy = false;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final t = type == null ? null : InstructorController.typeOf(d.types, type!);
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + MediaQuery.of(ctx).viewInsets.bottom),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(w == null ? 'Add wallet' : 'Change wallet',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 16),
                  PickField<String>('Wallet type',
                      value: type,
                      items: [for (final x in d.types) (x.key, x.label)],
                      onChanged: (v) => setSheet(() => type = v)),
                  LabeledField('Address', controller: address, hint: t == null || t.example.isEmpty ? null : t.example),
                  if (d.wallets.any((x) => x.type == type && x.id != w?.id))
                    const Padding(
                      padding: EdgeInsets.only(bottom: 10),
                      child: Text('You already have a wallet of this type. Saving replaces it.',
                          style: TextStyle(fontSize: 12, color: AppColors.orange)),
                    ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(error!, style: const TextStyle(color: AppColors.red)),
                    ),
                  ElevatedButton(
                    onPressed: busy
                        ? null
                        : () async {
                            if (t == null) {
                              setSheet(() => error = 'Please choose the wallet type.');
                              return;
                            }
                            final err = t.check(address.text);
                            if (err != null) {
                              setSheet(() => error = err);
                              return;
                            }
                            setSheet(() {
                              busy = true;
                              error = null;
                            });
                            try {
                              final msg = await _repo.saveWallet(t.key, address.text);
                              // changing the type of a saved wallet: the old type goes
                              if (w != null && w.type != t.key) await _repo.deleteWallet(w.id);
                              InstructorController.instance.changed();
                              if (ctx.mounted) Navigator.pop(ctx);
                              if (context.mounted) showSnack(context, msg.isEmpty ? 'Wallet saved' : msg);
                            } catch (e) {
                              if (ctx.mounted) {
                                setSheet(() {
                                  busy = false;
                                  error = errorText(e);
                                });
                              }
                            }
                          },
                    child: const Text('Save wallet'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ).whenComplete(() => Future.delayed(const Duration(milliseconds: 400), address.dispose));
  }
}
