import 'package:material_ui/material_ui.dart';

import '../../controllers/app_settings_controller.dart';
import '../../core/config/feature_flags.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import 'common_widgets.dart';

/// F24 – floating help button: WhatsApp, call, email and AI chatbot.
/// Numbers and email come from the server (GET /api/v1/app/settings →
/// Admin > Website settings > Contact info); empty ones are hidden.
class HelpFab extends StatelessWidget {
  const HelpFab({super.key});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      heroTag: 'help-fab',
      backgroundColor: AppColors.whatsapp,
      foregroundColor: Colors.white,
      shape: const CircleBorder(),
      onPressed: () => _open(context),
      child: const Icon(Icons.support_agent_rounded),
    );
  }

  void _open(BuildContext context) {
    final s = AppSettingsController.instance.settings;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('How can we help?',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            const Text('We usually reply within a few minutes',
                style: TextStyle(color: AppColors.text, fontSize: 13)),
            const SizedBox(height: 8),
            if (FeatureFlags.chat && s.whatsapp.isNotEmpty)
              MenuTile(
                icon: Icons.chat_rounded,
                color: AppColors.whatsapp,
                title: 'Chat on WhatsApp',
                subtitle: s.whatsapp,
                onTap: () {
                  Navigator.pop(c);
                  showSnack(context, 'Opening WhatsApp… (whatsapp_click)');
                },
              ),
            if (s.phone.isNotEmpty)
              MenuTile(
                icon: Icons.call_rounded,
                title: 'Call us',
                subtitle: s.officeHours.isEmpty
                    ? s.phone
                    : '${s.phone} · ${s.officeHours}',
                onTap: () {
                  Navigator.pop(c);
                  showSnack(context, 'Opening dialer… (phone_click)');
                },
              ),
            if (s.email.isNotEmpty)
              MenuTile(
                icon: Icons.email_rounded,
                color: AppColors.orange,
                title: 'Email us',
                subtitle: s.email,
                onTap: () {
                  Navigator.pop(c);
                  showSnack(context, 'Opening email… (email_click)');
                },
              ),
            if (FeatureFlags.chat && s.aiChatbot)
              MenuTile(
                icon: Icons.smart_toy_rounded,
                color: AppColors.purple,
                title: 'Ask our AI assistant',
                subtitle: 'Instant answers about courses & exams',
                onTap: () {
                  Navigator.pop(c);
                  context.go(AppRoutes.chatbot);
                },
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
