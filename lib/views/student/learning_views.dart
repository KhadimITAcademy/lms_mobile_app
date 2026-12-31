import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/catalog_controller.dart';
import '../../core/config/feature_flags.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/network/api_client.dart';
import '../../core/utils/open_link.dart';
import '../../data/repositories/account_repository.dart';
import '../../data/repositories/learning_repository.dart';
import '../../data/repositories/purchase_repository.dart';
import '../../models/account_models.dart';
import '../../models/catalog_models.dart';
import '../../models/checkout_models.dart';
import '../../models/content_models.dart';
import '../../models/course_model.dart';
import '../../models/learning_models.dart';
import '../../models/purchase_models.dart';
import '../widgets/async_views.dart';
import '../widgets/common_widgets.dart';
import '../widgets/course_card.dart';
import 'player_quiz_views.dart';

/// S02 – My courses (GET /v1/student/courses): search, category, sort,
/// progress, expiry, certificate; tap = the course player.
class MyCoursesView extends StatefulWidget {
  final bool asTab;
  const MyCoursesView({super.key, this.asTab = false});

  @override
  State<MyCoursesView> createState() => _MyCoursesViewState();
}

class _MyCoursesViewState extends State<MyCoursesView> {
  String _q = '';
  bool _oldest = false;
  int? _category;
  List<(int, String)> _categories = const [];
  Timer? _typing;
  int _reload = 0;

  @override
  void initState() {
    super.initState();
    if (AuthController.instance.isStudent) _loadCategories();
  }

  @override
  void dispose() {
    _typing?.cancel();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final d = await LearningRepository.instance.dashboard();
      if (mounted) setState(() => _categories = d.categories);
    } catch (_) {
      // the filter is optional
    }
  }

  void _search(String v) {
    _typing?.cancel();
    _typing = Timer(const Duration(milliseconds: 400), () {
      if (mounted) {
        setState(() {
          _q = v;
          _reload++;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final student = AuthController.instance.isStudent;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.asTab,
        title: const Text('My Learning'),
        actions: [
          IconButton(
            tooltip: 'Certificates',
            icon: const Icon(Icons.workspace_premium_outlined),
            onPressed: () => context.go(AppRoutes.certificates),
          ),
          IconButton(
            tooltip: 'Trainings',
            icon: const Icon(Icons.cast_for_education_outlined),
            onPressed: () => context.go(AppRoutes.myTrainings),
          ),
        ],
      ),
      body: !student
          ? EmptyState(
              icon: Icons.menu_book_outlined,
              title: 'Log in as a student',
              message: 'Your courses appear here after you log in with a student account.',
              action: 'Log In',
              onAction: () => context.go(AppRoutes.login),
            )
          : PagedList<MyCourse>(
              key: ValueKey('my-courses-$_reload'),
              load: (page) => LearningRepository.instance.myCourses(
                page: page,
                search: _q,
                category: _category,
                oldest: _oldest,
              ),
              padding: const EdgeInsets.all(16),
              header: _filters(),
              empty: EmptyState(
                icon: Icons.menu_book_outlined,
                title: _q.isEmpty && _category == null
                    ? 'No courses yet'
                    : 'No courses found',
                message: _q.isEmpty && _category == null
                    ? 'Courses you buy will appear here.'
                    : 'Try another search or category.',
                action: 'Browse courses',
                onAction: () => context.go(AppRoutes.courseList),
              ),
              itemBuilder: (context, e) =>
                  MyCourseCard(e, onChanged: () => setState(() => _reload++)),
            ),
    );
  }

  Widget _filters() => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                onChanged: _search,
                decoration: const InputDecoration(
                  hintText: 'Search my courses',
                  prefixIcon: Icon(Icons.search_rounded),
                  contentPadding: EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
            const SizedBox(width: 8),
            PopupMenuButton<bool>(
              tooltip: 'Sort',
              icon: const Icon(Icons.sort_rounded),
              initialValue: _oldest,
              onSelected: (v) => setState(() {
                _oldest = v;
                _reload++;
              }),
              itemBuilder: (_) => const [
                PopupMenuItem(value: false, child: Text('Latest')),
                PopupMenuItem(value: true, child: Text('Oldest')),
              ],
            ),
          ],
        ),
        if (_categories.length > 1) ...[
          const SizedBox(height: 10),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('All'),
                    selected: _category == null,
                    onSelected: (_) => setState(() {
                      _category = null;
                      _reload++;
                    }),
                  ),
                ),
                for (final c in _categories)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(c.$2),
                      selected: _category == c.$1,
                      onSelected: (_) => setState(() {
                        _category = c.$1;
                        _reload++;
                      }),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}

/// One enrolled course: thumbnail, progress, expiry, Start / Continue.
class MyCourseCard extends StatelessWidget {
  final MyCourse e;
  final VoidCallback? onChanged;
  const MyCourseCard(this.e, {super.key, this.onChanged});

  Future<void> _open(BuildContext context) async {
    await context.go(AppRoutes.player, PlayerArgs(e.course.id));
    onChanged?.call(); // progress may have changed
  }

  @override
  Widget build(BuildContext context) {
    final expiry = e.expiresAt;
    return AppCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(10),
      onTap: e.expired ? null : () => _open(context),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 110,
                  child: AspectRatio(
                    aspectRatio: 16 / 10,
                    child: NetImage(e.course.thumbnail),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      e.course.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
                    ),
                    if (e.course.instructor.isNotEmpty)
                      Text(
                        'by ${e.course.instructor}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.text,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '${e.doneLessons}/${e.totalLessons} lessons',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.muted,
                          ),
                        ),
                        if (e.expired)
                          const StatusBadge('Expired')
                        else if (expiry != null)
                          Text(
                            'Expires ${expiry.day}/${expiry.month}/${expiry.year}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.orange,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ProgressLine(e.fraction),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  children: [
                    if (e.certificateUrl != null)
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () => openLink(context, e.certificateUrl!),
                        icon: const Icon(
                          Icons.workspace_premium_outlined,
                          size: 18,
                        ),
                        label: const Text('Certificate'),
                      )
                    else if (FeatureFlags.reviews)
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () => context.go(AppRoutes.reviews),
                        icon: const Icon(Icons.star_outline_rounded, size: 18),
                        label: const Text('Rate'),
                      ),
                  ],
                ),
              ),
              if (e.expired)
                OutlinedButton(
                  onPressed: () => context.go(
                    AppRoutes.courseDetails,
                    CourseModel.fromJson({
                      'id': e.course.id,
                      'slug': e.course.slug,
                      'title': e.course.title,
                      'thumbnail': e.course.thumbnail,
                    }),
                  ),
                  child: const Text('Buy again'),
                )
              else
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: () => _open(context),
                  child: Text(e.progress == 0 ? 'Start' : 'Continue'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// S05 – My certificates + requests (GET /v1/student/certificates).
class CertificatesView extends StatelessWidget {
  const CertificatesView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Certificates')),
      body: ApiLoader<CertificatesData>(
        load: LearningRepository.instance.certificates,
        isEmpty: (d) => d.certificates.isEmpty && d.requests.isEmpty,
        empty: const EmptyState(
          icon: Icons.workspace_premium_outlined,
          title: 'No certificates yet',
          message: 'Finish a course and pass its quizzes, then request your certificate from the course player.',
        ),
        builder: (context, d) {
          final student = AuthController.instance.user?.name ?? '';
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final c in d.certificates)
                AppCard(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      Container(
                        height: 130,
                        width: double.infinity,
                        decoration: const BoxDecoration(
                          gradient: AppColors.primaryGradient,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(14),
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.workspace_premium_rounded,
                              color: AppColors.lime,
                              size: 40,
                            ),
                            const Text(
                              'CERTIFICATE OF COMPLETION',
                              style: TextStyle(
                                color: Colors.white,
                                letterSpacing: 1.2,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              student,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.course,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              [
                                if (c.issuedAt != null)
                                  'Issued ${c.issuedAt!.day}/${c.issuedAt!.month}/${c.issuedAt!.year}',
                                'ID ${c.identifier}',
                              ].join(' · '),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.text,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: TextButton.icon(
                                    onPressed: () => openLink(context, c.url),
                                    icon: const Icon(
                                      Icons.visibility_outlined,
                                      size: 18,
                                    ),
                                    label: const Text('View / PDF'),
                                  ),
                                ),
                                Expanded(
                                  child: TextButton.icon(
                                    onPressed: () {
                                      Clipboard.setData(
                                        ClipboardData(text: c.url),
                                      );
                                      showSnack(
                                        context,
                                        'Certificate link copied',
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.link_rounded,
                                      size: 18,
                                    ),
                                    label: const Text('Copy link'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              if (d.requests.isNotEmpty) ...[
                const SectionHeader(
                  'Certificate requests',
                  padding: EdgeInsets.fromLTRB(0, 8, 0, 10),
                ),
                for (final r in d.requests)
                  AppCard(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Icon(
                          r.status == 'approved'
                              ? Icons.verified_rounded
                              : r.status == 'rejected'
                              ? Icons.cancel_rounded
                              : Icons.pending_actions_rounded,
                          color: r.status == 'approved'
                              ? AppColors.green
                              : r.status == 'rejected'
                              ? AppColors.red
                              : AppColors.orange,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            r.course,
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                        ),
                        StatusBadge(r.status),
                      ],
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// S06 – My trainings with progress steps (API Phase 5.2).
class MyTrainingsView extends StatelessWidget {
  const MyTrainingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Trainings')),
      body: ApiLoader<List<MyTraining>>(
        load: PurchaseRepository.instance.trainings,
        isEmpty: (l) => l.isEmpty,
        empty: EmptyState(
          icon: Icons.cast_for_education_outlined,
          title: 'You have no trainings yet',
          message: 'Add a training on the checkout page when you buy a course, or on its own.',
          action: 'Browse courses',
          onAction: () => context.go(AppRoutes.courseList),
        ),
        builder: (context, list) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final t in list)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: MyTrainingCard(t),
              ),
          ],
        ),
      ),
    );
  }
}

class MyTrainingCard extends StatelessWidget {
  final MyTraining t;
  const MyTrainingCard(this.t, {super.key});

  @override
  Widget build(BuildContext context) {
    final payColor = switch (t.paymentStatus) {
      'paid' => AppColors.green,
      'declined' => AppColors.red,
      _ => AppColors.orange,
    };
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  t.title,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(t.amountText, style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  StatusBadge(t.paymentLabel, color: payColor),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final s in t.schedule) TagChip(s, color: AppColors.purple),
              if (t.requestNo.isNotEmpty) TagChip('# ${t.requestNo}'),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            [t.boughtWith, t.dateText].where((s) => s.isNotEmpty).join(' · '),
            style: const TextStyle(fontSize: 12, color: AppColors.text),
          ),
          const SizedBox(height: 12),
          if (t.cancelled)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.cancel_rounded, color: AppColors.red, size: 18),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    t.cancelText ?? 'This training was cancelled.',
                    style: const TextStyle(color: AppColors.red, fontSize: 12.5),
                  ),
                ),
              ],
            )
          else
            _Steps(t.steps, t.step ?? 0),
          const Divider(height: 24),
          if (t.teacher != null)
            Row(
              children: [
                UserAvatar(t.teacher!.name, photo: t.teacher!.photo, size: 42),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Your teacher', style: TextStyle(fontSize: 11.5, color: AppColors.muted)),
                      Text(t.teacher!.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                      if (t.teacher!.email.isNotEmpty)
                        SelectableText(t.teacher!.email,
                            style: const TextStyle(fontSize: 12, color: AppColors.primary)),
                      if (t.teacher!.assignedAt != null)
                        Text('Assigned on ${t.teacher!.assignedAt}',
                            style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
                    ],
                  ),
                ),
              ],
            )
          else if (!t.cancelled)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.hourglass_top_rounded, color: AppColors.orange),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Your teacher', style: TextStyle(fontSize: 11.5, color: AppColors.muted)),
                      const Text('Not assigned yet', style: TextStyle(fontWeight: FontWeight.w600)),
                      if (t.teacherNote != null)
                        Text(t.teacherNote!, style: const TextStyle(fontSize: 12, color: AppColors.text)),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Steps extends StatelessWidget {
  final List<String> steps;
  final int step;
  const _Steps(this.steps, this.step);

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          Expanded(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 11,
                  backgroundColor: i <= step ? AppColors.green : AppColors.border,
                  child: i < step
                      ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
                      : Text('${i + 1}',
                          style: TextStyle(
                              fontSize: 11,
                              color: i == step ? Colors.white : AppColors.muted,
                              fontWeight: FontWeight.w600)),
                ),
                const SizedBox(height: 4),
                Text(
                  steps[i],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: i == step ? FontWeight.w700 : FontWeight.w400,
                    color: i <= step ? AppColors.dark : AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// S07 – Live classes (GET /v1/student/live-classes, 12 a page): upcoming /
/// running first, then past ones, like the website's Live Classes tab. Join
/// opens the meeting link (after paying); Pay / Enroll opens the checkout
/// (online payment).
class LiveClassesView extends StatefulWidget {
  final bool asTab;
  const LiveClassesView({super.key, this.asTab = false});

  @override
  State<LiveClassesView> createState() => _LiveClassesViewState();
}

class _LiveClassesViewState extends State<LiveClassesView> {
  final _upcoming = ValueNotifier<int?>(null);
  int _version = 0;

  @override
  void dispose() {
    _upcoming.dispose();
    super.dispose();
  }

  Future<void> _join(LiveClassItem c) async {
    try {
      final url = await AccountRepository.instance.joinLive(c.id);
      if (mounted) await openLink(context, url);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    }
  }

  Future<void> _pay(LiveClassItem c) async {
    await context.go(AppRoutes.checkout, CheckoutRequest.liveClass(c.id, title: c.title));
    if (mounted) setState(() => _version++);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.asTab,
        title: const Text('Live Classes'),
      ),
      body: PagedList<LiveClassItem>(
        key: ValueKey('live$_version'),
        load: (page) async {
          final r = await AccountRepository.instance.liveClasses(page: page);
          _upcoming.value = r.upcoming;
          return Paged(r.items, page: r.page, lastPage: r.lastPage);
        },
        header: ValueListenableBuilder<int?>(
          valueListenable: _upcoming,
          builder: (context, n, _) => n == null
              ? const SizedBox.shrink()
              : AppCard(
                  color: AppColors.lightBlue,
                  child: Row(
                    children: [
                      const Icon(Icons.event_rounded, color: AppColors.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '$n upcoming class${n == 1 ? '' : 'es'}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
        empty: const EmptyState(
          icon: Icons.videocam_off_rounded,
          title: 'No live classes right now',
          message: 'Scheduled live classes from your instructors will appear here.',
        ),
        itemBuilder: (context, c) => StudentLiveCard(c, onJoin: () => _join(c), onPay: () => _pay(c)),
      ),
    );
  }
}

/// A live class card of the student list (server data).
class StudentLiveCard extends StatelessWidget {
  final LiveClassItem c;
  final VoidCallback onJoin;
  final VoidCallback onPay;
  const StudentLiveCard(this.c, {super.key, required this.onJoin, required this.onPay});

  @override
  Widget build(BuildContext context) {
    final live = c.isLive;
    final badge = live ? 'Live now' : (c.ended ? 'Completed' : 'Upcoming');
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: NetImage(c.thumbnail, width: 72, height: 48),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
                    Text(
                      [c.instructor, ?c.courseTitle].join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.text),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              StatusBadge(badge),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _m(Icons.calendar_today_rounded, c.dateText),
              _m(Icons.access_time_rounded, c.timeText),
              _m(Icons.timer_outlined, '${c.duration} min'),
              _m(Icons.sell_outlined, c.priceText),
            ],
          ),
          if (c.description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(c.description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12.5, color: AppColors.text)),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: switch (c.action) {
              'join' => ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    backgroundColor: live ? AppColors.red : AppColors.primary,
                  ),
                  onPressed: onJoin,
                  icon: const Icon(Icons.login_rounded),
                  label: const Text('Join Class'),
                ),
              'pay' => ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(minimumSize: const Size(0, 44), backgroundColor: AppColors.orange),
                  onPressed: onPay,
                  icon: const Icon(Icons.payment_rounded),
                  label: const Text('Complete Payment'),
                ),
              'enroll' => ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(minimumSize: const Size(0, 44)),
                  onPressed: onPay,
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: Text('Enroll · ${c.priceText}'),
                ),
              _ => OutlinedButton(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                  onPressed: null,
                  child: Text(c.paid ? 'Class Completed' : 'Class Ended'),
                ),
            },
          ),
        ],
      ),
    );
  }

  Widget _m(IconData i, String t) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(i, size: 14, color: AppColors.muted),
          const SizedBox(width: 4),
          Text(t, style: const TextStyle(fontSize: 12, color: AppColors.text)),
        ],
      );
}

/// A live class card of the instructor's demo list (Phase 6 brings it to the server).
class LiveClassCard extends StatelessWidget {
  final LiveClassModel liveClass;
  final bool host;
  final Widget? actions;
  const LiveClassCard({
    super.key,
    required this.liveClass,
    this.host = false,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    final c = liveClass;
    final live = c.status == 'live';
    return AppCard(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: (live ? AppColors.red : AppColors.primary).withValues(
                    alpha: 0.1,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.videocam_rounded,
                  color: live ? AppColors.red : AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14.5,
                      ),
                    ),
                    Text(
                      host
                          ? '${c.category} · ${c.studentsPaid} students paid'
                          : '${c.instructor} · ${c.category}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.text,
                      ),
                    ),
                  ],
                ),
              ),
              StatusBadge(live ? 'Live now' : c.status),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _m(Icons.calendar_today_rounded, c.date),
              _m(Icons.access_time_rounded, c.time),
              _m(Icons.timer_outlined, c.duration),
              _m(Icons.sell_outlined, c.price),
            ],
          ),
          if (c.status != 'ended') ...[
            const SizedBox(height: 12),
            actions ??
                Row(
                  children: [
                    if (!host)
                      IconButton.outlined(
                        onPressed: () =>
                            showSnack(context, 'Added to your calendar'),
                        icon: const Icon(Icons.event_available_rounded),
                      ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 44),
                          backgroundColor: live
                              ? AppColors.red
                              : AppColors.primary,
                        ),
                        onPressed: () {
                          if (host) {
                            showSnack(
                              context,
                              'Starting Zoom meeting as host…',
                            );
                          } else {
                            showSnack(context, 'Open Live Classes to join or pay.');
                          }
                        },
                        icon: Icon(
                          host
                              ? Icons.play_arrow_rounded
                              : c.paid
                              ? Icons.login_rounded
                              : Icons.payment_rounded,
                        ),
                        label: Text(
                          host
                              ? 'Start'
                              : c.paid
                              ? 'Join'
                              : 'Pay ${c.price} to join',
                        ),
                      ),
                    ),
                  ],
                ),
          ],
        ],
      ),
    );
  }

  Widget _m(IconData i, String t) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(i, size: 14, color: AppColors.muted),
      const SizedBox(width: 4),
      Text(t, style: const TextStyle(fontSize: 12, color: AppColors.text)),
    ],
  );
}

/// S10 – Wishlist (GET /v1/student/wishlist, 12 a page, newest first).
/// The bin calls POST /v1/student/wishlist/{id} (toggle); the list reloads.
class WishlistView extends StatefulWidget {
  const WishlistView({super.key});

  @override
  State<WishlistView> createState() => _WishlistViewState();
}

class _WishlistViewState extends State<WishlistView> {
  int _version = 0;
  final _total = ValueNotifier<int?>(null);

  @override
  void dispose() {
    _total.dispose();
    super.dispose();
  }

  Future<void> _remove(CourseModel course) async {
    try {
      final msg = await CatalogController.instance.toggleWishlist(course.id);
      if (!mounted) return;
      if (msg != null) showSnack(context, msg);
      setState(() => _version++);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: ValueListenableBuilder<int?>(
          valueListenable: _total,
          builder: (context, n, _) => Text(n == null ? 'Wishlist' : 'Wishlist ($n)'),
        ),
      ),
      body: PagedList<CourseModel>(
        key: ValueKey('wish$_version'),
        load: (page) async {
          final r = await AccountRepository.instance.wishlist(page: page);
          CatalogController.instance.wishlistLoaded(r.items, firstPage: page == 1);
          _total.value = r.total;
          return r;
        },
        spacing: 0,
        empty: EmptyState(
          icon: Icons.favorite_border_rounded,
          title: 'Your wishlist is empty',
          message: 'Tap the heart on any course to save it here.',
          action: 'Explore Courses',
          onAction: () => context.go(AppRoutes.courseList),
        ),
        itemBuilder: (context, course) => CourseListTile(
          course,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Add to cart',
                icon: const Icon(Icons.add_shopping_cart_rounded, color: AppColors.primary),
                onPressed: () => addToCart(context, course),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Remove',
                icon: const Icon(Icons.delete_outline_rounded, color: AppColors.red),
                onPressed: () => _remove(course),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// S18 – My Reviews (GET /v1/student/reviews): every enrolled course with my
/// review. Save = POST /v1/student/courses/{id}/review (one per course, a
/// second save changes it); delete = DELETE /v1/student/reviews/{id}.
class ReviewsView extends StatelessWidget {
  const ReviewsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Reviews')),
      body: ApiLoader<List<ReviewCourse>>(
        load: AccountRepository.instance.reviews,
        isEmpty: (l) => l.isEmpty,
        empty: EmptyState(
          icon: Icons.rate_review_outlined,
          title: 'No courses to review yet',
          message: 'Courses you are enrolled in appear here so you can rate them.',
          action: 'Explore Courses',
          onAction: () => context.go(AppRoutes.courseList),
        ),
        builder: (context, list) => ListView(
          padding: const EdgeInsets.all(16),
          children: [for (final c in list) ReviewCourseCard(c, key: ValueKey('rv${c.courseId}'))],
        ),
      ),
    );
  }
}

/// One course on My Reviews: stars + text, Submit / Edit / Delete.
class ReviewCourseCard extends StatefulWidget {
  final ReviewCourse item;
  const ReviewCourseCard(this.item, {super.key});

  @override
  State<ReviewCourseCard> createState() => _ReviewCourseCardState();
}

class _ReviewCourseCardState extends State<ReviewCourseCard> {
  late MyReview? _review = widget.item.review;
  late int _rating = _review?.rating ?? 0;
  late final _text = TextEditingController(text: _review?.text ?? '');
  late bool _editing = _review == null;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_rating < 1) return setState(() => _error = 'Please select a rating star.');
    if (_text.text.trim().isEmpty) {
      return setState(() => _error = 'Please write your feedback in the box.');
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await AccountRepository.instance.saveReview(widget.item.courseId, _rating, _text.text);
      if (!mounted) return;
      setState(() {
        _review = r;
        _rating = r.rating;
        _editing = false;
      });
      showSnack(context, 'Your review has been saved.');
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.field('review') ?? e.field('rating') ?? e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final r = _review;
    if (r == null) return;
    if (!await confirmDialog(context, 'Delete review', 'Delete your review of this course?')) return;
    setState(() => _busy = true);
    try {
      final msg = await AccountRepository.instance.deleteReview(r.id);
      if (!mounted) return;
      setState(() {
        _review = null;
        _rating = 0;
        _text.clear();
        _editing = true;
      });
      showSnack(context, msg);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.item;
    final r = _review;
    return AppCard(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: NetImage(c.thumbnail, width: 64, height: 42),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(c.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
              if (r != null && !_editing) ...[
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Edit',
                  icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
                  onPressed: _busy ? null : () => setState(() => _editing = true),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Delete',
                  icon: const Icon(Icons.delete_outline_rounded, color: AppColors.red),
                  onPressed: _busy ? null : _delete,
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            children: [
              for (var s = 1; s <= 5; s++)
                InkWell(
                  key: ValueKey('star$s'),
                  onTap: _editing && !_busy ? () => setState(() => _rating = s) : null,
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Icon(
                      s <= _rating ? Icons.star_rounded : Icons.star_outline_rounded,
                      color: AppColors.star,
                      size: 30,
                    ),
                  ),
                ),
            ],
          ),
          if (!_editing && r != null) ...[
            const SizedBox(height: 6),
            Text(r.text, style: const TextStyle(fontSize: 13, color: AppColors.text)),
            if (r.date.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(r.date, style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
              ),
          ],
          if (_editing) ...[
            const SizedBox(height: 8),
            TextField(
              controller: _text,
              maxLines: 3,
              maxLength: 1000,
              enabled: !_busy,
              decoration: InputDecoration(hintText: 'Write your review', errorText: _error),
            ),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              children: [
                if (r != null)
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => setState(() {
                              _editing = false;
                              _rating = r.rating;
                              _text.text = r.text;
                              _error = null;
                            }),
                    child: const Text('Cancel'),
                  ),
                ElevatedButton(
                  onPressed: _busy ? null : _save,
                  child: Text(_busy ? 'Saving…' : (r == null ? 'Submit review' : 'Update review')),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
