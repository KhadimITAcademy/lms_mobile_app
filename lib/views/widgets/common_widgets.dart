import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Section title with an optional "View all" action.
class SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? action;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry padding;

  const SectionHeader(
    this.title, {
    super.key,
    this.subtitle,
    this.action,
    this.onAction,
    this.padding = const EdgeInsets.fromLTRB(16, 22, 8, 10),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      subtitle!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.text,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (action != null)
            TextButton(
              onPressed: onAction,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(action!, style: const TextStyle(fontSize: 13)),
                  const Icon(Icons.arrow_forward_rounded, size: 16),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// White rounded box with a light border.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final Color? color;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin ?? EdgeInsets.zero,
      child: Material(
        color: color ?? Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Grid for a few cards inside a scrolling page. Unlike a GridView with a
/// fixed aspect ratio, every row is as tall as its tallest card, so cards
/// never get cut on small phones or with a large system font.
class AutoGrid extends StatelessWidget {
  final List<Widget> children;
  final int columns;
  final double spacing;

  const AutoGrid({
    super.key,
    required this.children,
    this.columns = 2,
    this.spacing = 12,
  });

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += columns) {
      if (i > 0) rows.add(SizedBox(height: spacing));
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var j = 0; j < columns; j++) ...[
                if (j > 0) SizedBox(width: spacing),
                Expanded(
                  child: i + j < children.length
                      ? children[i + j]
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      );
    }
    return Column(mainAxisSize: MainAxisSize.min, children: rows);
  }
}

/// Horizontally scrolling row of a few cards (featured / related courses).
/// The row is as tall as its tallest card – no fixed height – so cards are
/// never cut with a larger system font. Only for short lists (all cards are
/// built at once).
class HorizontalCards extends StatelessWidget {
  final List<Widget> children;
  final double spacing;

  const HorizontalCards({super.key, required this.children, this.spacing = 12});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) SizedBox(width: spacing),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// Coloured pill used for statuses (active, pending, paid, ...).
class StatusBadge extends StatelessWidget {
  final String label;
  final Color? color;

  const StatusBadge(this.label, {super.key, this.color});

  static Color colorFor(String status) {
    final s = status.toLowerCase();
    if (s.contains('reject') ||
        s.contains('cancel') ||
        s.contains('expired') ||
        s.contains('fail') ||
        s.contains('not verified') ||
        s.contains('inactive') ||
        s.contains('closed')) {
      return AppColors.red;
    }
    if (s.contains('pending') ||
        s.contains('awaiting') ||
        s.contains('review') ||
        s.contains('draft') ||
        s.contains('upcoming')) {
      return AppColors.orange;
    }
    if (s.contains('live') || s.contains('private')) return AppColors.purple;
    if (s.contains('open') ||
        s.contains('approved') ||
        s.contains('assigned')) {
      return AppColors.primary;
    }
    if (s.contains('ended') || s.contains('completed')) return AppColors.navy;
    return AppColors.green;
  }

  @override
  Widget build(BuildContext context) {
    final c = color ?? colorFor(label);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label[0].toUpperCase() + label.substring(1),
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? action;
  final VoidCallback? onAction;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    // scrolls when the screen is too short (landscape phones, big fonts)
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: box.maxHeight.isFinite ? box.maxHeight : 0,
          ),
          child: Center(child: _content()),
        ),
      ),
    );
  }

  Widget _content() {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: const BoxDecoration(
              color: AppColors.lightBlue,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 42, color: AppColors.primary),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.text, fontSize: 13.5),
          ),
          if (action != null) ...[
            const SizedBox(height: 18),
            ElevatedButton(onPressed: onAction, child: Text(action!)),
          ],
        ],
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;
  final String? footnote;

  const StatCard({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    this.color = AppColors.primary,
    this.footnote,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: AppColors.text),
          ),
          if (footnote != null)
            Text(
              footnote!,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.green,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }
}

class RatingStars extends StatelessWidget {
  final double rating;
  final double size;
  final int? count;

  const RatingStars(this.rating, {super.key, this.size = 14, this.count});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          rating.toStringAsFixed(1),
          style: TextStyle(
            fontSize: size - 1,
            fontWeight: FontWeight.w700,
            color: const Color(0xFFB7791F),
          ),
        ),
        const SizedBox(width: 3),
        for (var i = 1; i <= 5; i++)
          Icon(
            rating >= i
                ? Icons.star_rounded
                : rating >= i - 0.5
                ? Icons.star_half_rounded
                : Icons.star_outline_rounded,
            size: size,
            color: AppColors.star,
          ),
        if (count != null) ...[
          const SizedBox(width: 4),
          Text(
            '($count)',
            style: TextStyle(fontSize: size - 2, color: AppColors.muted),
          ),
        ],
      ],
    );
  }
}

/// Avatar with the first letters when there is no photo.
/// A picture from the server (http/https URL) or from the app's assets
/// (the old static data). [fallback] shows when it is missing or fails.
class NetImage extends StatelessWidget {
  final String? path;
  final BoxFit fit;
  final double? width;
  final double? height;
  final Widget? fallback;

  const NetImage(
    this.path, {
    super.key,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.fallback,
  });

  static bool isUrl(String? p) =>
      p != null && (p.startsWith('http://') || p.startsWith('https://'));

  @override
  Widget build(BuildContext context) {
    final p = path ?? '';
    final fb =
        fallback ??
        Container(
          width: width,
          height: height,
          color: AppColors.lightBlue,
          child: const Icon(Icons.image_outlined, color: AppColors.primary),
        );
    if (p.isEmpty) return fb;
    // .svg (the website's default course picture) cannot be drawn by Image
    if (p.toLowerCase().endsWith('.svg')) return fb;
    return isUrl(p)
        ? Image.network(
            p,
            fit: fit,
            width: width,
            height: height,
            errorBuilder: (_, _, _) => fb,
            loadingBuilder: (context, child, progress) => progress == null
                ? child
                : Container(
                    width: width,
                    height: height,
                    color: AppColors.lightBlue,
                  ),
          )
        : Image.asset(
            p,
            fit: fit,
            width: width,
            height: height,
            errorBuilder: (_, _, _) => fb,
          );
  }
}

class UserAvatar extends StatelessWidget {
  final String name;
  final double size;
  final Color? color;

  /// Photo URL from the server; the website's grey placeholder picture is
  /// skipped (the initials look better).
  final String? photo;

  const UserAvatar(
    this.name, {
    super.key,
    this.size = 44,
    this.color,
    this.photo,
  });

  static const _palette = [
    AppColors.primary,
    AppColors.purple,
    AppColors.green,
    Color(0xFFE11D48),
    AppColors.orange,
    AppColors.navy,
  ];

  @override
  Widget build(BuildContext context) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    final initials = parts.length > 1
        ? '${parts[0][0]}${parts[1][0]}'
        : (parts.isEmpty ? '?' : parts[0][0]);
    final c = color ?? _palette[name.length % _palette.length];
    final circle = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.15),
        shape: BoxShape.circle,
      ),
      child: Text(
        initials.toUpperCase(),
        style: TextStyle(
          color: c,
          fontWeight: FontWeight.w700,
          fontSize: size * 0.36,
        ),
      ),
    );
    final p = photo;
    if (!NetImage.isUrl(p) || p!.contains('/placeholder')) return circle;
    return ClipOval(
      child: NetImage(p, width: size, height: size, fallback: circle),
    );
  }
}

/// Label / value row used on detail and summary cards.
class InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final Color? valueColor;

  const InfoRow(
    this.label,
    this.value, {
    super.key,
    this.bold = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: bold ? AppColors.dark : AppColors.text,
                fontSize: bold ? 15 : 13.5,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                fontSize: bold ? 16 : 13.5,
                color: valueColor ?? AppColors.dark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Menu row (icon, title, optional trailing badge / chevron).
class MenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Color color;
  final String? badge;
  final Widget? trailing;

  const MenuTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.color = AppColors.primary,
    this.badge,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: 21),
      ),
      title: Text(
        title,
        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500),
      ),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
      trailing:
          trailing ??
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (badge != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.red,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    badge!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            ],
          ),
    );
  }
}

/// Icon button with a small count badge (cart, wishlist, notifications).
class BadgeIconButton extends StatelessWidget {
  final IconData icon;
  final int count;
  final VoidCallback onPressed;
  final Color? color;

  const BadgeIconButton({
    super.key,
    required this.icon,
    required this.count,
    required this.onPressed,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      icon: Badge(
        isLabelVisible: count > 0,
        backgroundColor: AppColors.primary,
        label: Text('$count'),
        child: Icon(icon, color: color),
      ),
    );
  }
}

/// Text field with its label above it (website form style).
class LabeledField extends StatelessWidget {
  final String label;
  final String? hint;
  final bool obscure;
  final int maxLines;
  final TextInputType? keyboard;
  final Widget? suffix;
  final Widget? prefix;
  final TextEditingController? controller;
  final String? initial;
  final bool readOnly;
  final ValueChanged<String>? onChanged;

  /// Red message under the field (e.g. a 422 error from the server).
  final String? errorText;

  const LabeledField(
    this.label, {
    super.key,
    this.hint,
    this.obscure = false,
    this.maxLines = 1,
    this.keyboard,
    this.suffix,
    this.prefix,
    this.controller,
    this.initial,
    this.readOnly = false,
    this.onChanged,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: controller,
            initialValue: controller == null ? initial : null,
            obscureText: obscure,
            maxLines: obscure ? 1 : maxLines,
            keyboardType: keyboard,
            readOnly: readOnly,
            onChanged: onChanged,
            decoration: InputDecoration(
              hintText: hint,
              errorText: errorText,
              errorMaxLines: 3,
              suffixIcon: suffix,
              prefixIcon: prefix,
              fillColor: readOnly ? AppColors.background : Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

/// Dropdown with a label above it.
class LabeledDropdown extends StatelessWidget {
  final String label;
  final String? value;
  final List<String> items;
  final ValueChanged<String?> onChanged;
  final String hint;

  const LabeledDropdown(
    this.label, {
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.hint = 'Select',
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            initialValue: value,
            isExpanded: true,
            hint: Text(hint),
            borderRadius: BorderRadius.circular(12),
            items: items
                .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                .toList(),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

/// Dashed "upload a file" box (receipts, documents, thumbnails).
class UploadBox extends StatelessWidget {
  final String title;
  final String hint;
  final String? fileName;
  final VoidCallback onTap;
  final IconData icon;

  const UploadBox({
    super.key,
    required this.title,
    required this.hint,
    required this.onTap,
    this.fileName,
    this.icon = Icons.cloud_upload_outlined,
  });

  @override
  Widget build(BuildContext context) {
    final done = fileName != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: done ? AppColors.mint : AppColors.lightBlue,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: done ? AppColors.green : AppColors.primary,
            width: 1.2,
            style: BorderStyle.solid,
          ),
        ),
        child: Column(
          children: [
            Icon(
              done ? Icons.check_circle_rounded : icon,
              color: done ? AppColors.green : AppColors.primary,
              size: 32,
            ),
            const SizedBox(height: 6),
            Text(
              done ? fileName! : title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 2),
            Text(
              done ? 'Tap to change' : hint,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: AppColors.text),
            ),
          ],
        ),
      ),
    );
  }
}

/// Thin progress bar with a percentage label.
class ProgressLine extends StatelessWidget {
  final double value;
  final bool showLabel;
  const ProgressLine(this.value, {super.key, this.showLabel = true});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: value,
              minHeight: 7,
              backgroundColor: AppColors.lightBlue,
              color: value >= 1 ? AppColors.green : AppColors.primary,
            ),
          ),
        ),
        if (showLabel) ...[
          const SizedBox(width: 8),
          Text(
            '${(value * 100).round()}%',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ],
    );
  }
}

/// Bottom bar with one main action (Buy now, Continue, Submit, ...).
class BottomActionBar extends StatelessWidget {
  final Widget child;
  const BottomActionBar({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        12 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: child,
    );
  }
}

/// Small filled chip for tags / skills.
class TagChip extends StatelessWidget {
  final String label;
  final Color color;
  const TagChip(this.label, {super.key, this.color = AppColors.primary});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          color: color,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

/// Bullet list with check icons (outcomes, requirements...).
class CheckList extends StatelessWidget {
  final List<String> items;
  final IconData icon;
  const CheckList(
    this.items, {
    super.key,
    this.icon = Icons.check_circle_rounded,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: items
          .map(
            (e) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 18, color: AppColors.green),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      e,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}

/// Simple confirm dialog. Returns true when confirmed.
Future<bool> confirmDialog(
  BuildContext context,
  String title,
  String message, {
  String confirm = 'Delete',
  bool danger = true,
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(c, true),
          style: TextButton.styleFrom(
            foregroundColor: danger ? AppColors.red : AppColors.primary,
          ),
          child: Text(confirm),
        ),
      ],
    ),
  );
  return r ?? false;
}
