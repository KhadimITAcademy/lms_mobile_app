import 'package:material_ui/material_ui.dart';

/// Brand colours taken from the website design tokens
/// (public/assets/frontend/lms/common/common.css).
class AppColors {
  AppColors._();

  static const primary = Color(0xFF076FE6); // --primary
  static const primaryDark = Color(0xFF0562CE); // --primary-dark
  static const navy = Color(0xFF1B4597); // --navy
  static const dark = Color(0xFF04152C); // --dark (headings)
  static const text = Color(0xFF4B5563); // --text
  static const muted = Color(0xFF8A94A6);
  static const yellow = Color(0xFFF2FB00); // "New" badge
  static const lime = Color(0xFFC0FB3F); // "Featured" badge
  static const lightBlue = Color(0xFFE7F3FD); // section backgrounds
  static const heroBg = Color(0xFFEDF6FD);
  static const lavender = Color(0xFFE7E7FD);
  static const mint = Color(0xFFE4FBEB);
  static const purple = Color(0xFF5A3EF9);
  static const green = Color(0xFF04BC5F);
  static const orange = Color(0xFFF59E0B);
  static const red = Color(0xFFE5484D);
  static const star = Color(0xFFFFB400);
  static const whatsapp = Color(0xFF25D366);

  static const background = Color(0xFFF6F9FD);
  static const surface = Colors.white;
  static const border = Color(0xFFE3E8EF);

  static const primaryGradient = LinearGradient(
    colors: [primary, navy],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
