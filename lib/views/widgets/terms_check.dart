import 'package:material_ui/material_ui.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';

/// "I agree to the Terms & Conditions and Privacy Policy" with a link to both.
/// On every screen that makes a new account (sign up, guest checkout, Apple).
class TermsCheck extends StatelessWidget {
  static const required = 'Please agree to the Terms & Conditions and Privacy Policy.';

  final bool value;
  final ValueChanged<bool> onChanged;
  final String? error;
  const TermsCheck({super.key, required this.value, required this.onChanged, this.error});

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                key: const ValueKey('terms-check'),
                value: value,
                onChanged: (v) => onChanged(v ?? false),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text('I agree to the ', style: TextStyle(fontSize: 13)),
                      _link(context, 'Terms & Conditions'),
                      const Text(' and ', style: TextStyle(fontSize: 13)),
                      _link(context, 'Privacy Policy'),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(error!, style: const TextStyle(color: AppColors.red, fontSize: 12)),
            ),
        ],
      );

  Widget _link(BuildContext context, String title) => InkWell(
        onTap: () => context.go(AppRoutes.legal, title),
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.primary,
            fontWeight: FontWeight.w600,
            decoration: TextDecoration.underline,
          ),
        ),
      );
}
