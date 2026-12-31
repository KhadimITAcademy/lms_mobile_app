import 'package:material_ui/material_ui.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/catalog_controller.dart';
import '../../core/config/app_config.dart';
import '../../core/config/feature_flags.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/html_text.dart';
import '../../data/repositories/public_repository.dart';
import '../../models/catalog_models.dart';
import '../../models/content_models.dart';
import '../student/communication_views.dart' show messageInstructor;
import '../widgets/async_views.dart';
import '../widgets/common_widgets.dart';
import '../widgets/course_card.dart';
import '../widgets/report_button.dart';

/// F09 – Become an Instructor (info page). The "top instructors" row comes
/// from GET /v1/instructors/top.
class BecomeInstructorInfoView extends StatelessWidget {
  const BecomeInstructorInfoView({super.key});

  @override
  Widget build(BuildContext context) {
    const benefits = [
      (Icons.public_rounded, 'Reach learners', 'Teach thousands of IT students across Pakistan and abroad.'),
      (Icons.schedule_rounded, 'Flexible schedule', 'Record courses and run live classes when it suits you.'),
      (Icons.payments_rounded, 'Earn money', 'Get a share of every sale and withdraw to your crypto wallet.'),
      (Icons.emoji_events_rounded, 'Make an impact', 'Help people start their IT careers.'),
    ];
    const steps = [
      'Create a student account',
      'Apply with your phone, experience and a document',
      'Our team reviews your application',
      'Start creating courses and live classes',
    ];
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: const Text('Become an Instructor')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.co_present_rounded, color: Colors.white, size: 40),
                SizedBox(height: 10),
                Text('Teach on IT Academy Pro',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700)),
                SizedBox(height: 6),
                Text(
                    'Share your knowledge, build your brand and earn from your expertise.',
                    style: TextStyle(color: Colors.white70, height: 1.4)),
              ],
            ),
          ),
          const SectionHeader('Why teach with us',
              padding: EdgeInsets.fromLTRB(0, 22, 0, 10)),
          AutoGrid(
            children: [
              for (final b in benefits)
                AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(b.$1, color: AppColors.primary, size: 30),
                      const SizedBox(height: 10),
                      Text(b.$2,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(b.$3,
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.text)),
                    ],
                  ),
                ),
            ],
          ),
          const SectionHeader('How it works',
              padding: EdgeInsets.fromLTRB(0, 22, 0, 10)),
          for (var i = 0; i < steps.length; i++)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: AppColors.lightBlue,
                child: Text('${i + 1}',
                    style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700)),
              ),
              title: Text(steps[i], style: const TextStyle(fontSize: 14)),
            ),
          const _TopInstructors(),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: ElevatedButton(
          onPressed: () {
            final auth = AuthController.instance;
            if (auth.isInstructor) {
              showSnack(context, 'You are already an instructor.');
            } else if (auth.isStudent) {
              context.go(AppRoutes.becomeInstructorApply);
            } else {
              context.go(AppRoutes.signup, 'instructor');
            }
          },
          child: const Text('Apply Now'),
        ),
      ),
    );
  }
}

/// "Our top instructors" – hidden while loading or when the server fails
/// (the rest of the page is static).
class _TopInstructors extends StatefulWidget {
  const _TopInstructors();

  @override
  State<_TopInstructors> createState() => _TopInstructorsState();
}

class _TopInstructorsState extends State<_TopInstructors> {
  late final Future<List<InstructorModel>> _top =
      PublicRepository.instance.topInstructors();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<InstructorModel>>(
      future: _top,
      builder: (context, snap) {
        final list = snap.data ?? const <InstructorModel>[];
        if (list.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader('Our top instructors',
                padding: EdgeInsets.fromLTRB(0, 22, 0, 10)),
            for (final i in list)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InstructorTile(i),
              ),
          ],
        );
      },
    );
  }
}

/// One instructor card (list, top instructors).
class InstructorTile extends StatelessWidget {
  final InstructorModel ins;
  const InstructorTile(this.ins, {super.key});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => context.go(AppRoutes.instructorProfile, ins),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UserAvatar(ins.name, size: 60, photo: ins.photo),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ins.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700)),
                Text(ins.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        const TextStyle(fontSize: 12.5, color: AppColors.text)),
                if (FeatureFlags.reviews) ...[
                  const SizedBox(height: 6),
                  RatingStars(ins.rating, size: 13, count: ins.reviews),
                ],
                const SizedBox(height: 6),
                Text(
                  '${ins.courses} courses · ${SiteStats.label(ins.students)} students',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
                if (ins.skills.length > 1) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: ins.skills.skip(1).take(3).map((s) => TagChip(s)).toList(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// F10 – Instructors list (GET /v1/instructors, 20 a page, search by name).
class InstructorsView extends StatefulWidget {
  const InstructorsView({super.key});

  @override
  State<InstructorsView> createState() => _InstructorsViewState();
}

class _InstructorsViewState extends State<InstructorsView> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _run() {
    final q = _search.text.trim();
    if (q != _query) setState(() => _query = q);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Our Instructors')),
      body: PagedList<InstructorModel>(
        key: ValueKey(_query),
        load: (page) =>
            PublicRepository.instance.instructors(page: page, search: _query),
        header: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _run(),
            decoration: InputDecoration(
              hintText: 'Search instructors',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: IconButton(
                icon: const Icon(Icons.arrow_forward_rounded),
                onPressed: _run,
              ),
            ),
          ),
        ),
        empty: const EmptyState(
          icon: Icons.person_search_rounded,
          title: 'No instructors found',
          message: 'Try another name.',
        ),
        itemBuilder: (context, ins) => InstructorTile(ins),
      ),
    );
  }
}

/// F10 – Instructor public profile (GET /v1/instructors/{id}). The card it
/// was opened from shows at once; the rest loads.
class InstructorProfileView extends StatefulWidget {
  final InstructorModel instructor;
  const InstructorProfileView({super.key, required this.instructor});

  @override
  State<InstructorProfileView> createState() => _InstructorProfileViewState();
}

class _InstructorProfileViewState extends State<InstructorProfileView> {
  /// The name in the website's address (only the id opens the page).
  static String _slug(String name) {
    final s = name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
    return s.isEmpty ? 'instructor' : s;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Instructor'),
        actions: [
          ReportButton(ReportItem(
            kind: 'instructor',
            name: widget.instructor.name,
            link: '${AppConfig.baseUrl}/instructor-details/${_slug(widget.instructor.name)}/${widget.instructor.id}',
          )),
        ],
      ),
      body: ApiLoader<InstructorProfile>(
        load: () async {
          final p = await PublicRepository.instance.instructor(widget.instructor.id);
          CatalogController.instance.remember(p.courses);
          return p;
        },
        builder: (context, p) => _body(context, p),
      ),
      bottomNavigationBar: !FeatureFlags.chat ? null : BottomActionBar(
        child: ElevatedButton.icon(
          onPressed: () => messageInstructor(
              context, widget.instructor.id, widget.instructor.name,
              photo: widget.instructor.photo),
          icon: const Icon(Icons.chat_bubble_outline_rounded),
          label: const Text('Message'),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, InstructorProfile p) {
    final ins = p.card;
    final bio = htmlToText(p.biography);
    const socialIcons = {
      'facebook': Icons.facebook_rounded,
      'twitter': Icons.alternate_email_rounded,
      'linkedin': Icons.work_outline_rounded,
    };
    final links = <(IconData, String)>[
      if (p.website.isNotEmpty) (Icons.language_rounded, p.website),
      for (final e in p.social.entries) (socialIcons[e.key]!, e.value),
    ];
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        Center(child: UserAvatar(ins.name, size: 96, photo: ins.photo)),
        const SizedBox(height: 12),
        Text(ins.name,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
        Text(ins.title,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.text)),
        if (FeatureFlags.reviews) ...[
          const SizedBox(height: 6),
          Center(child: RatingStars(ins.rating, size: 15, count: ins.reviews)),
        ],
        if (links.isNotEmpty) ...[
          const SizedBox(height: 10),
          // the app cannot open links yet: a tap shows the address
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final l in links)
                IconButton.filledTonal(
                  tooltip: l.$2,
                  onPressed: () => showSnack(context, l.$2),
                  icon: Icon(l.$1, size: 20),
                ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
                child: StatCard(
                    icon: Icons.video_library_rounded,
                    value: '${ins.courses}',
                    label: 'Courses')),
            const SizedBox(width: 10),
            Expanded(
                child: StatCard(
                    icon: Icons.people_alt_rounded,
                    value: SiteStats.label(ins.students),
                    label: 'Students',
                    color: AppColors.green)),
            if (FeatureFlags.reviews) ...[
              const SizedBox(width: 10),
              Expanded(
                  child: StatCard(
                      icon: Icons.star_rounded,
                      value: '${ins.reviews}',
                      label: 'Reviews',
                      color: AppColors.orange)),
            ],
          ],
        ),
        if (bio.isNotEmpty) ...[
          const SectionHeader('About', padding: EdgeInsets.fromLTRB(0, 22, 0, 8)),
          Text(bio, style: const TextStyle(color: AppColors.text, height: 1.55)),
        ],
        if (ins.skills.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: ins.skills.map((s) => TagChip(s)).toList(),
          ),
        ],
        if (p.educations.isNotEmpty) ...[
          const SectionHeader('Education',
              padding: EdgeInsets.fromLTRB(0, 22, 0, 8)),
          for (final e in p.educations)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading:
                  const Icon(Icons.school_rounded, color: AppColors.primary),
              title: Text(e.degree,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text([e.institute, e.years]
                  .where((x) => x.isNotEmpty)
                  .join(' · ')),
            ),
        ],
        SectionHeader('Courses (${p.courseTotal})',
            padding: const EdgeInsets.fromLTRB(0, 22, 0, 8)),
        if (p.courses.isEmpty)
          const Text('No courses yet.', style: TextStyle(color: AppColors.muted))
        else
          _InstructorCourses(id: ins.id, first: p),
        if (FeatureFlags.reviews && p.reviews.isNotEmpty) ...[
          const SectionHeader('Latest reviews',
              padding: EdgeInsets.fromLTRB(0, 22, 0, 8)),
          for (final r in p.reviews)
            AppCard(
              margin: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      UserAvatar(r.user, size: 32, photo: r.photo),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(r.user,
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                      ),
                      Text(r.date,
                          style: const TextStyle(
                              fontSize: 11, color: AppColors.muted)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  RatingStars(r.rating, size: 13),
                  if (r.text.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(r.text, style: const TextStyle(fontSize: 13)),
                  ],
                  if (r.course.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(r.course,
                        style: const TextStyle(
                            fontSize: 11.5, color: AppColors.muted)),
                  ],
                ],
              ),
            ),
        ],
      ],
    );
  }
}

/// The profile's courses: the first page came with the profile, "Show more"
/// loads the next ones (GET /v1/instructors/{id}/courses).
class _InstructorCourses extends StatefulWidget {
  final int id;
  final InstructorProfile first;
  const _InstructorCourses({required this.id, required this.first});

  @override
  State<_InstructorCourses> createState() => _InstructorCoursesState();
}

class _InstructorCoursesState extends State<_InstructorCourses> {
  late final _courses = [...widget.first.courses];
  late int _page = 1;
  late int _last = widget.first.courseLastPage;
  bool _busy = false;

  Future<void> _more() async {
    setState(() => _busy = true);
    try {
      final p = await PublicRepository.instance
          .instructorCourses(widget.id, page: _page + 1);
      CatalogController.instance.remember(p.items);
      if (!mounted) return;
      setState(() {
        _courses.addAll(p.items);
        _page = p.page;
        _last = p.lastPage;
      });
    } catch (_) {
      if (mounted) showSnack(context, 'Could not load more courses.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final c in _courses) CourseListTile(c),
        if (_page < _last)
          TextButton(
            onPressed: _busy ? null : _more,
            child: Text(_busy ? 'Loading…' : 'Show more courses'),
          ),
      ],
    );
  }
}
