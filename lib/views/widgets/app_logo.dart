import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Website logo (uploads/dark_logo) with the "IT ACADEMY LMS" wordmark.
class AppLogo extends StatelessWidget {
  final double height;
  final bool showText;
  final bool light;

  const AppLogo({
    super.key,
    this.height = 34,
    this.showText = false,
    this.light = false,
  });

  @override
  Widget build(BuildContext context) {
    final img = Image.asset('assets/images/logo.png', height: height);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        light
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: img,
              )
            : img,
        if (showText) ...[
          const SizedBox(width: 10),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'IT ACADEMY',
                style: TextStyle(
                  fontSize: height * 0.36,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                  color: light ? Colors.white : AppColors.dark,
                  letterSpacing: 0.5,
                ),
              ),
              Text(
                'LMS',
                style: TextStyle(
                  fontSize: height * 0.32,
                  fontWeight: FontWeight.w600,
                  height: 1.1,
                  color: light ? Colors.white70 : AppColors.primary,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
