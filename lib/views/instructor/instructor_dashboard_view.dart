import 'package:material_ui/material_ui.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/instructor_controller.dart';
import '../../controllers/notification_controller.dart';
import '../../core/config/feature_flags.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../data/repositories/instructor_repository.dart';
import '../../models/account_models.dart';
import '../../models/instructor_models.dart';
import '../widgets/app_logo.dart';
import '../widgets/async_views.dart';
import '../widgets/charts.dart';
import '../widgets/common_widgets.dart';

/// I01 – Instructor dashboard. GET /api/v1/instructor/dashboard (the numbers of
/// the website's instructor dashboard).
class InstructorDashboardView extends StatefulWidget {
  const InstructorDashboardView({super.key});

  @override
  State<InstructorDashboardView> createState() => _InstructorDashboardViewState();
}

class _InstructorDashboardViewState extends State<InstructorDashboardView> {
  final _c = InstructorController.instance;
  bool _thisYear = true;
  late int _version = _c.version;

  @override
  void initState() {
    super.initState();
    _c.addListener(_onChange);
  }

  @override
  void dispose() {
    _c.removeListener(_onChange);
    super.dispose();
  }

  // a change elsewhere in the panel: load the numbers again
  void _onChange() {
    if (_c.version != _version && mounted) setState(() => _version = _c.version);
  }

  static String _short(String m) => m.isEmpty ? m : m.substring(0, 1);

  @override
  Widget build(BuildContext context) {
    final u = AuthController.instance.user;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: const AppLogo(height: 30),
        actions: [
          ListenableBuilder(
            listenable: NotificationController.instance,
            builder: (context, _) => BadgeIconButton(
              icon: Icons.notifications_none_rounded,
              count: NotificationController.instance.unreadCount,
              onPressed: () => context.go(AppRoutes.notifications),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ApiLoader<InstructorDashboard>(
        key: ValueKey(_version),
        load: InstructorRepository.instance.dashboard,
        builder: (context, d) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Welcome back, ${u?.name.split(' ').first ?? ''} 👋',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const Text('Here is what is happening with your courses.', style: TextStyle(color: AppColors.text)),
            const SizedBox(height: 16),
            _balanceCard(context, d),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: StatCard(
                    icon: Icons.video_library_rounded,
                    value: '${d.courses}',
                    label: 'Courses',
                    footnote: '${d.active} active · ${d.draft} draft',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatCard(
                    icon: Icons.people_alt_rounded,
                    value: '${d.students}',
                    label: 'Students',
                    color: AppColors.green,
                    footnote: '+${d.newStudents} in 30 days',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatCard(
                    icon: Icons.play_lesson_rounded,
                    value: '${d.lessons}',
                    label: 'Lessons',
                    color: AppColors.purple,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _revenue(d),
            const SizedBox(height: 14),
            _views(d),
            if (FeatureFlags.reviews) ...[
              const SizedBox(height: 14),
              _rating(d),
            ],
            SectionHeader('Recent activity',
                action: 'All',
                onAction: () => context.go(AppRoutes.notifications),
                padding: const EdgeInsets.fromLTRB(0, 20, 0, 8)),
            if (d.activities.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('No activity yet.', style: TextStyle(color: AppColors.muted)),
              ),
            for (final n in d.activities)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                  child: const Icon(Icons.notifications_rounded, color: AppColors.primary, size: 20),
                ),
                title: Text(n.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                subtitle: Text(n.text, maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: Text(timeAgo(n.date), style: const TextStyle(fontSize: 11, color: AppColors.muted)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _revenue(InstructorDashboard d) {
    final year = DateTime.now().year;
    final values = _thisYear ? d.thisYear : d.lastYear;
    final sum = values.fold<double>(0, (s, v) => s + v);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Revenue', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(visualDensity: VisualDensity.compact),
                segments: [
                  ButtonSegment(value: true, label: Text('$year')),
                  ButtonSegment(value: false, label: Text('${year - 1}')),
                ],
                selected: {_thisYear},
                onSelectionChanged: (s) => setState(() => _thisYear = s.first),
              ),
            ],
          ),
          Text(
              _thisYear
                  ? '${d.yearTotalText.isEmpty ? '\$${sum.toStringAsFixed(0)}' : d.yearTotalText} this year'
                  : '\$${sum.toStringAsFixed(0)} last year',
              style: const TextStyle(color: AppColors.green, fontWeight: FontWeight.w600)),
          const SizedBox(height: 14),
          SimpleBarChart(
            values: values,
            labels: [for (final m in d.months) _short(m)],
            prefix: '\$',
          ),
        ],
      ),
    );
  }

  Widget _views(InstructorDashboard d) {
    final now = d.viewsWeek, before = d.viewsPrevious;
    final change = before == 0 ? null : ((now - before) / before * 100).round();
    final up = (change ?? 0) >= 0;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Profile views', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          Row(
            children: [
              Text('$now ', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              const Text('last 7 days', style: TextStyle(color: AppColors.text)),
              const Spacer(),
              if (change != null) ...[
                Icon(up ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                    color: up ? AppColors.green : AppColors.red, size: 18),
                Flexible(
                  child: Text(' ${up ? '+' : ''}$change% vs previous',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: up ? AppColors.green : AppColors.red, fontSize: 12, fontWeight: FontWeight.w600)),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          SimpleBarChart(
            values: d.viewsThisWeek,
            compare: d.viewsLastWeek.length == d.viewsThisWeek.length ? d.viewsLastWeek : null,
            labels: d.viewLabels,
            color: AppColors.purple,
            height: 130,
          ),
        ],
      ),
    );
  }

  Widget _rating(InstructorDashboard d) {
    final trend = d.trend;
    final low = trend.isEmpty ? 0.0 : trend.reduce((a, b) => a < b ? a : b);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Overall rating', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Row(
            children: [
              Column(
                children: [
                  Text(d.rating.toStringAsFixed(1),
                      style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w700)),
                  RatingStars(d.rating, size: 13),
                  Text('${d.reviews} reviews', style: const TextStyle(fontSize: 11.5, color: AppColors.text)),
                ],
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  children: [
                    for (final (s, p) in d.breakdown)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            Text('$s★', style: const TextStyle(fontSize: 11)),
                            const SizedBox(width: 6),
                            Expanded(
                              child: LinearProgressIndicator(
                                value: p / 100,
                                minHeight: 6,
                                borderRadius: BorderRadius.circular(6),
                                color: AppColors.star,
                                backgroundColor: AppColors.background,
                              ),
                            ),
                            SizedBox(
                              width: 34,
                              child: Text('$p%', textAlign: TextAlign.right, style: const TextStyle(fontSize: 11)),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (trend.length >= 2) ...[
            const SizedBox(height: 14),
            Text('Rating trend (${trend.length} months)',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            SimpleLineChart(
              values: trend,
              labels: d.trendLabels,
              minY: low >= 4 ? 4 : (low >= 1 ? low.floorToDouble() : 0),
              maxY: 5,
            ),
          ],
        ],
      ),
    );
  }

  Widget _balanceCard(BuildContext context, InstructorDashboard d) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Available balance', style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 4),
                  Text(d.balanceText.isEmpty ? '\$${d.balance.toStringAsFixed(2)}' : d.balanceText,
                      style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700)),
                  Text('Total paid out: \$${d.totalPayout.toStringAsFixed(2)}',
                      style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ],
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.lime,
                foregroundColor: AppColors.dark,
                minimumSize: const Size(0, 42),
              ),
              onPressed: () => context.go(AppRoutes.earnings),
              child: const Text('Withdraw'),
            ),
          ],
        ),
      );
}
