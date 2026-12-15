import 'package:material_ui/material_ui.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/notification_controller.dart';
import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../models/account_models.dart' show timeAgo;
import '../../models/catalog_models.dart';
import '../../models/notification_models.dart';
import '../widgets/async_views.dart';
import '../widgets/common_widgets.dart';

/// F22 / I11 – Notifications (API Phase 7: from the server, newest first).
///
/// What was new when the screen opened stays highlighted; opening it marks
/// everything seen, so the badge goes to 0.
class NotificationsView extends StatefulWidget {
  const NotificationsView({super.key});

  static (IconData, Color) iconFor(String kind) => switch (kind) {
        'order' => (Icons.receipt_long_rounded, AppColors.green),
        'course' => (Icons.school_rounded, AppColors.primary),
        'course_rejected' => (Icons.report_gmailerrorred_rounded, AppColors.red),
        'account' => (Icons.verified_user_rounded, AppColors.green),
        'welcome' => (Icons.auto_awesome_rounded, AppColors.purple),
        'certificate' => (Icons.workspace_premium_rounded, AppColors.orange),
        'booking' => (Icons.event_available_rounded, AppColors.primary),
        'training' => (Icons.co_present_rounded, AppColors.navy),
        'gift' => (Icons.card_giftcard_rounded, AppColors.purple),
        'live' => (Icons.videocam_rounded, AppColors.red),
        'payout' => (Icons.account_balance_wallet_rounded, AppColors.green),
        'message' => (Icons.mail_outline_rounded, AppColors.navy),
        _ => (Icons.notifications_rounded, AppColors.navy),
      };

  @override
  State<NotificationsView> createState() => _NotificationsViewState();
}

class _NotificationsViewState extends State<NotificationsView> {
  final c = NotificationController.instance;
  late int? _since = c.seenId;
  int _reload = 0;
  bool _marked = false;

  Future<Paged<AppNotification>> _load(int page) async {
    final p = await c.load(page);
    if (page == 1 && !_marked) {
      _marked = true;
      await c.markAllSeen();
    }
    return p.page;
  }

  Future<void> _refresh() async {
    setState(() {
      _since = c.seenId;
      _marked = false;
      _reload++;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!AuthController.instance.isLoggedIn) {
      return Scaffold(
        appBar: AppBar(title: const Text('Notifications')),
        body: EmptyState(
          icon: Icons.notifications_off_outlined,
          title: 'Log in to see notifications',
          message: 'Course, booking and training updates show here.',
          action: 'Log In',
          onAction: () => context.go(AppRoutes.login),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: PagedList<AppNotification>(
          key: ValueKey(_reload),
          padding: const EdgeInsets.symmetric(vertical: 4),
          spacing: 0,
          load: _load,
          empty: const EmptyState(
            icon: Icons.notifications_off_outlined,
            title: 'No notifications',
            message: 'We will let you know when something happens.',
          ),
          itemBuilder: (context, n) {
            final isNew = NotificationController.isNew(n, _since);
            final (icon, color) = NotificationsView.iconFor(n.kind);
            return Material(
              color: isNew ? AppColors.lightBlue : Colors.white,
              child: Column(
                children: [
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    leading: CircleAvatar(
                      backgroundColor: color.withValues(alpha: 0.12),
                      child: Icon(icon, color: color, size: 21),
                    ),
                    title: Text(n.title,
                        style: TextStyle(fontWeight: isNew ? FontWeight.w700 : FontWeight.w500, fontSize: 14)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (n.message.isNotEmpty) Text(n.message, style: const TextStyle(fontSize: 12.5)),
                        const SizedBox(height: 2),
                        Text(timeAgo(n.date), style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                      ],
                    ),
                    trailing: isNew ? const CircleAvatar(radius: 4, backgroundColor: AppColors.primary) : null,
                  ),
                  const Divider(height: 1, indent: 72),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// F23 – App settings.
class AppSettingsView extends StatelessWidget {
  const AppSettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = NotificationController.instance;
    final auth = AuthController.instance;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Settings')),
        body: ListView(
          children: [
            _group('Preferences'),
            MenuTile(
              icon: Icons.language_rounded,
              title: 'Language',
              subtitle: c.language,
              onTap: () => _pick(context, 'Language', ['English', 'اردو (Urdu)'],
                  (v) => c.update(() => c.language = v)),
            ),
            MenuTile(
              icon: Icons.attach_money_rounded,
              title: 'Currency',
              subtitle: c.currency,
              onTap: () => _pick(context, 'Currency', ['USD', 'PKR'],
                  (v) => c.update(() => c.currency = v)),
            ),
            SwitchListTile(
              secondary: const Icon(Icons.dark_mode_outlined,
                  color: AppColors.primary),
              title: const Text('Dark mode'),
              value: c.darkMode,
              onChanged: (v) => c.update(() => c.darkMode = v),
            ),
            if (auth.isLoggedIn) ...[
              _group('Email notifications'),
              SwitchListTile(
                title: const Text('Orders & payments'),
                value: c.emailOrders,
                onChanged: (v) => c.update(() => c.emailOrders = v),
              ),
              SwitchListTile(
                title: const Text('Live class reminders'),
                value: c.emailLive,
                onChanged: (v) => c.update(() => c.emailLive = v),
              ),
              SwitchListTile(
                title: const Text('News & offers'),
                value: c.emailNews,
                onChanged: (v) => c.update(() => c.emailNews = v),
              ),
            ],
            _group('App'),
            MenuTile(
              icon: Icons.cleaning_services_outlined,
              title: 'Clear cache',
              onTap: () => showSnack(context, 'Cache cleared (12.4 MB)'),
            ),
            MenuTile(
              icon: Icons.star_outline_rounded,
              title: 'Rate the app',
              color: AppColors.orange,
              onTap: () => showSnack(context, 'Opening store…'),
            ),
            for (final l in [
              'Privacy Policy',
              'Terms & Conditions',
              'Refund Policy',
              'Cookie Policy'
            ])
              MenuTile(
                icon: Icons.policy_outlined,
                title: l,
                color: AppColors.navy,
                onTap: () => context.go(AppRoutes.legal, l),
              ),
            const MenuTile(
              icon: Icons.info_outline_rounded,
              title: 'App version',
              trailing: Text(AppConfig.appVersion,
                  style: TextStyle(color: AppColors.muted)),
            ),
            if (auth.isLoggedIn) ...[
              const SizedBox(height: 8),
              MenuTile(
                icon: Icons.logout_rounded,
                title: 'Log out',
                color: AppColors.red,
                onTap: () {
                  auth.logout();
                  context.goShell();
                },
              ),
              MenuTile(
                icon: Icons.delete_forever_outlined,
                title: 'Delete account',
                color: AppColors.red,
                onTap: () => _deleteAccount(context),
              ),
            ],
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  /// Asks for the password, then POST /api/v1/auth/delete-account (the
  /// account is switched off on the server, like the website's old app API).
  Future<void> _deleteAccount(BuildContext context) async {
    final ok = await confirmDialog(context, 'Delete account?',
        'Your account will be disabled and you will lose access to your courses.');
    if (!ok || !context.mounted) return;
    final pass = TextEditingController();
    final password = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Confirm with your password'),
        content: TextField(
          controller: pass,
          obscureText: true,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Password'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.red),
            onPressed: () => Navigator.pop(c, pass.text),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    pass.dispose();
    if (password == null || password.isEmpty || !context.mounted) return;
    try {
      final msg = await AuthController.instance.deleteAccount(password);
      if (!context.mounted) return;
      showSnack(context, msg);
      context.goShell();
    } on ApiException catch (e) {
      if (context.mounted) showSnack(context, e.field('password') ?? e.message);
    }
  }

  Widget _group(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 6),
        child: Text(t.toUpperCase(),
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.muted,
                letterSpacing: 0.8)),
      );

  void _pick(BuildContext context, String title, List<String> items,
      ValueChanged<String> onPick) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title,
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            for (final i in items)
              ListTile(
                title: Text(i),
                onTap: () {
                  onPick(i.split(' ').first);
                  Navigator.pop(c);
                },
              ),
          ],
        ),
      ),
    );
  }
}
