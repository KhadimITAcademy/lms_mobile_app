import 'package:material_ui/material_ui.dart';

import '../../controllers/auth_controller.dart';
import '../../core/routes/app_routes.dart';

/// What is reported: fills in the support ticket form or the contact form.
class ReportItem {
  final String kind; // course | blog post | instructor
  final String name;
  final String link;
  const ReportItem({required this.kind, required this.name, required this.link});

  /// The server takes 200 letters.
  String get subject {
    final s = 'Report $kind: $name';
    return s.length > 200 ? s.substring(0, 200) : s;
  }

  String get message => 'I want to report this $kind.\nName: $name\nLink: $link\n\nWhat is wrong: ';
}

/// "Report" in the app bar of a course, blog post or instructor page.
/// Logged in: the support ticket form. Not logged in: the contact form.
class ReportButton extends StatelessWidget {
  final ReportItem item;
  final Color? color;
  const ReportButton(this.item, {super.key, this.color});

  @override
  Widget build(BuildContext context) => TextButton.icon(
        style: TextButton.styleFrom(
          foregroundColor: color,
          visualDensity: VisualDensity.compact,
          padding: const EdgeInsets.symmetric(horizontal: 10),
        ),
        onPressed: () => context.go(
            AuthController.instance.isLoggedIn ? AppRoutes.newTicket : AppRoutes.contact, item),
        icon: const Icon(Icons.flag_outlined, size: 19),
        label: const Text('Report'),
      );
}
