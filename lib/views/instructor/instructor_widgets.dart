import 'package:material_ui/material_ui.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../widgets/common_widgets.dart';

/// Small pieces shared by the instructor screens (Phase 6).

/// The message of a failed call for a snackbar.
String errorText(Object e) => e is ApiException ? e.message : 'Something went wrong. Please try again.';

void showError(BuildContext context, Object e) {
  if (context.mounted) showSnack(context, errorText(e));
}

/// Runs a save / delete call: shows the server's message (or error) and
/// returns true when it worked.
Future<bool> runAction(BuildContext context, Future<String> Function() call, {String? done}) async {
  try {
    final msg = await call();
    if (context.mounted) showSnack(context, done ?? (msg.isEmpty ? 'Saved' : msg));
    return true;
  } catch (e) {
    if (context.mounted) showError(context, e);
    return false;
  }
}

/// Labelled dropdown of any value type, with an error line like LabeledField.
class PickField<T> extends StatelessWidget {
  final String label;
  final T? value;
  final List<(T, String)> items;
  final ValueChanged<T?> onChanged;
  final String hint;
  final String? errorText;

  const PickField(
    this.label, {
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.hint = 'Select',
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    final has = items.any((i) => i.$1 == value);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500)),
          const SizedBox(height: 6),
          DropdownButtonFormField<T>(
            // a new value from outside (loaded data) shows at once
            key: ValueKey('$label:$value:${items.length}'),
            initialValue: has ? value : null,
            isExpanded: true,
            hint: Text(hint),
            borderRadius: BorderRadius.circular(12),
            decoration: InputDecoration(errorText: errorText),
            items: [
              for (final (v, text) in items)
                DropdownMenuItem<T>(value: v, child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

/// A one-line text dialog (section title...). Null when cancelled.
Future<String?> askText(BuildContext context, String title, {String initial = '', String hint = ''}) {
  final ctrl = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        decoration: InputDecoration(hintText: hint),
        onSubmitted: (v) => Navigator.pop(c, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(c, ctrl.text), child: const Text('Save')),
      ],
    ),
  ).whenComplete(() => Future.delayed(const Duration(milliseconds: 400), ctrl.dispose));
}

/// "08 Dec 2026" of a date.
String dayText(DateTime d) {
  const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${d.day.toString().padLeft(2, '0')} ${m[d.month - 1]} ${d.year}';
}

/// Date range chip of the sales report and payout history (null = all time).
class RangeChip extends StatelessWidget {
  final DateTimeRange? range;
  final ValueChanged<DateTimeRange?> onChanged;
  const RangeChip(this.range, this.onChanged, {super.key});

  @override
  Widget build(BuildContext context) {
    final r = range;
    return Wrap(
      spacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ActionChip(
          avatar: const Icon(Icons.date_range_rounded, size: 18),
          label: Text(r == null ? 'All time' : '${dayText(r.start)} – ${dayText(r.end)}'),
          onPressed: () async {
            final now = DateTime.now();
            final picked = await showDateRangePicker(
              context: context,
              initialDateRange: r ?? DateTimeRange(start: DateTime(now.year, now.month, 1), end: now),
              firstDate: DateTime(2020),
              lastDate: DateTime(now.year + 1, 12, 31),
            );
            if (picked != null) onChanged(picked);
          },
        ),
        if (r != null)
          IconButton(
            tooltip: 'All time',
            visualDensity: VisualDensity.compact,
            onPressed: () => onChanged(null),
            icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.muted),
          ),
      ],
    );
  }
}
