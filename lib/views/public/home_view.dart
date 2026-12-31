import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../controllers/app_settings_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/cart_controller.dart';
import '../../controllers/catalog_controller.dart';
import '../../controllers/notification_controller.dart';
import '../../core/config/feature_flags.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/open_link.dart';
import '../../data/repositories/catalog_repository.dart';
import '../../data/repositories/public_repository.dart';
import '../../models/catalog_models.dart';
import '../../models/info_models.dart';
import '../widgets/app_logo.dart';
import '../widgets/async_views.dart';
import '../widgets/common_widgets.dart';
import '../widgets/course_card.dart';
import '../widgets/help_fab.dart';

/// F03 – Home (web: / HomeController@index).
class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  bool _showNews = true;
  final _reviewsScroll = ScrollController();

  @override
  void dispose() {
    _reviewsScroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final catalog = CatalogController.instance;
    return Scaffold(
      backgroundColor: Colors.white,
      floatingActionButton: const HelpFab(),
      appBar: AppBar(
        titleSpacing: 16,
        title: const AppLogo(height: 32),
        actions: [
          ListenableBuilder(
            listenable: Listenable.merge([
              NotificationController.instance,
              CartController.instance,
              CatalogController.instance,
              AuthController.instance,
            ]),
            builder: (context, _) {
              final auth = AuthController.instance;
              return Row(
                children: [
                  if (auth.isStudent)
                    BadgeIconButton(
                      icon: Icons.favorite_border_rounded,
                      count: catalog.wishlistCount,
                      onPressed: () => context.go(AppRoutes.wishlist),
                    ),
                  if (!auth.isInstructor)
                    BadgeIconButton(
                      icon: Icons.shopping_cart_outlined,
                      count: CartController.instance.count,
                      onPressed: () => context.go(AppRoutes.cart),
                    ),
                  BadgeIconButton(
                    icon: Icons.notifications_none_rounded,
                    count: auth.isLoggedIn
                        ? NotificationController.instance.unreadCount
                        : 0,
                    onPressed: () => context.go(AppRoutes.notifications),
                  ),
                  const SizedBox(width: 4),
                ],
              );
            },
          ),
        ],
      ),
      // GET /v1/home (+ the most enrolled courses); pull down to refresh
      body: ApiLoader<HomeData>(
        load: () async {
          final home = await CatalogRepository.instance.home();
          catalog.remember([...home.featured, ...home.popular]);
          return home;
        },
        builder: (context, home) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 90),
          children: [
            if (_showNews &&
                home.news != null &&
                !FeatureFlags.hidesText('${home.news!.title} ${home.news!.description}'))
              _newsStrip(home.news!),
            _hero(context, home),
            _counters(home.stats),
            SectionHeader(
              'Browse Top Categories',
              subtitle: 'Find the right course for you',
              action: 'View all',
              onAction: () => context.go(AppRoutes.categories),
            ),
            SizedBox(
              height: 112,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: home.categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (_, i) {
                  final c = home.categories[i];
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => context.go(
                      AppRoutes.courseList,
                      CategoryArg(c.slug, c.name),
                    ),
                    child: Container(
                      width: 100,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      // scaleDown: logo + 2 lines never overflow the fixed
                      // 112 px row (large system font, long names)
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: SizedBox(
                          width: 80,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CategoryLogo(c, size: 38),
                              const SizedBox(height: 8),
                              Text(
                                c.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                '${c.courseCount} courses',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  color: AppColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            SectionHeader(
              'Featured Courses',
              subtitle: 'Hand-picked by our academy',
              action: 'View all',
              onAction: () => context.go(AppRoutes.courseList),
            ),
            // Two cards per screen with ‹ › arrows (carousel).
            if (home.featured.isNotEmpty) CourseCarousel(home.featured),
            if (FeatureFlags.examSales) _vouchersBanner(context),
            if (home.popular.isNotEmpty) ...[
              SectionHeader(
                'Popular Courses',
                action: 'View all',
                onAction: () => context.go(AppRoutes.courseList),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: home.popular.map((c) => CourseListTile(c)).toList(),
                ),
              ),
            ],
            _quickLinks(context),
            _instructorBanner(context),
            if (FeatureFlags.reviews) const SectionHeader('What Our Students Say'),
            // Always-visible scroll bar under the cards shows that the
            // row scrolls; it can also be dragged.
            if (FeatureFlags.reviews) SizedBox(
              height: 168 + 18,
              child: RawScrollbar(
                controller: _reviewsScroll,
                thumbVisibility: true,
                trackVisibility: true,
                interactive: true,
                thickness: 5,
                radius: const Radius.circular(5),
                trackRadius: const Radius.circular(5),
                thumbColor: AppColors.primary,
                trackColor: AppColors.lightBlue,
                trackBorderColor: Colors.transparent,
                mainAxisMargin: 16,
                child: ListView.separated(
                  controller: _reviewsScroll,
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                  scrollDirection: Axis.horizontal,
                  itemCount: home.testimonials.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (_, i) {
                    final r = home.testimonials[i];
                    return SizedBox(
                      width: 280,
                      child: AppCard(
                        color: AppColors.lightBlue,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.format_quote_rounded,
                              color: AppColors.primary,
                              size: 28,
                            ),
                            Expanded(
                              child: Text(
                                r.quote,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  height: 1.45,
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                UserAvatar(r.name, size: 30, photo: r.photo),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    r.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                RatingStars(r.rating.toDouble(), size: 12),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SocialFooter(),
          ],
        ),
      ),
    );
  }

  /// Admin > System Settings > Latest News (the website shows it as a popup).
  Widget _newsStrip(LatestNews news) => Container(
    color: AppColors.dark,
    padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
    child: Row(
      children: [
        const Icon(Icons.campaign_rounded, color: AppColors.lime, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            news.title.isNotEmpty ? news.title : news.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 12.5),
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          icon: const Icon(
            Icons.close_rounded,
            color: Colors.white70,
            size: 18,
          ),
          onPressed: () => setState(() => _showNews = false),
        ),
      ],
    ),
  );

  Widget _hero(BuildContext context, HomeData home) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 22),
      decoration: const BoxDecoration(color: AppColors.heroBg),
      child: Stack(
        children: [
          Positioned(
            right: -30,
            top: -10,
            child: Container(
              width: 170,
              height: 170,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  width: 26,
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'LEARN • UPSKILL • GROW',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 8),
              Text.rich(
                TextSpan(
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 27,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                    color: AppColors.dark,
                  ),
                  children: [
                    const TextSpan(text: 'IT Certification Training & '),
                    TextSpan(
                      text: FeatureFlags.examSales ? 'Exam Vouchers' : 'Online Courses',
                      style: const TextStyle(color: AppColors.primary),
                    ),
                    const TextSpan(text: ' in Pakistan'),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text.rich(
                const TextSpan(
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.dark,
                  ),
                  children: [
                    TextSpan(text: 'Your Skills Build a '),
                    TextSpan(
                      text: 'Brighter Future',
                      style: TextStyle(color: AppColors.primary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: () => context.go(AppRoutes.search),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.search_rounded, color: AppColors.muted),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'What do you want to learn today?',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: const Text(
                          'Search',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              // Three buttons on one line. Labels scale down a little on
              // very small phones / large system font instead of wrapping.
              Row(
                children: [
                  Expanded(
                    flex: 10,
                    child: _heroButton(
                      icon: Icons.explore_rounded,
                      label: 'Explore',
                      filled: true,
                      onTap: () => context.go(AppRoutes.courseList),
                    ),
                  ),
                  // shown only when the admin has the page on (as the website)
                  if (FeatureFlags.examSales && home.examBooking) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 12,
                      child: _heroButton(
                        icon: Icons.event_rounded,
                        label: 'Book Exam',
                        onTap: () => context.go(AppRoutes.examBooking),
                      ),
                    ),
                  ],
                  if (FeatureFlags.examSales && home.ncta) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 9,
                      child: _heroButton(
                        icon: Icons.verified_outlined,
                        label: home.nctaLabel,
                        onTap: () => context.go(AppRoutes.ncta),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// One of the three hero buttons: icon + short label on one line. The
  /// label shrinks (FittedBox) rather than wrap or overlap the icon.
  Widget _heroButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool filled = false,
  }) {
    final content = FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17),
          const SizedBox(width: 6),
          Text(
            label,
            maxLines: 1,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
    const pad = EdgeInsets.symmetric(horizontal: 8);
    const size = Size(0, 46);
    return filled
        ? ElevatedButton(
            style: ElevatedButton.styleFrom(minimumSize: size, padding: pad),
            onPressed: onTap,
            child: content,
          )
        : OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: size,
              padding: pad,
              backgroundColor: Colors.white,
            ),
            onPressed: onTap,
            child: content,
          );
  }

  Widget _counters(SiteStats s) {
    final items = [
      (
        Icons.groups_rounded,
        SiteStats.label(s.students),
        'Active Learners',
        AppColors.primary,
      ),
      (
        Icons.verified_rounded,
        SiteStats.label(s.instructors),
        'Expert Instructors',
        AppColors.orange,
      ),
      (
        Icons.ondemand_video_rounded,
        SiteStats.label(s.courses),
        'Courses',
        AppColors.red,
      ),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      // IntrinsicHeight + stretch: all three cards get the same height,
      // also when one label wraps to two lines.
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final it in items)
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(it.$1, color: it.$4, size: 24),
                      const SizedBox(height: 4),
                      Text(
                        it.$2,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        it.$3,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.text,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _vouchersBanner(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
    child: Container(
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
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.lime,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'SAVE UP TO 30%',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Official Exam Vouchers',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'CompTIA, AWS, Microsoft, Cisco and more',
                  style: TextStyle(color: Colors.white70, fontSize: 12.5),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.primary,
                    minimumSize: const Size(0, 40),
                  ),
                  onPressed: () => context.go(AppRoutes.vendors),
                  child: const Text('Buy Vouchers'),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.confirmation_number_rounded,
            color: Colors.white24,
            size: 90,
          ),
        ],
      ),
    ),
  );

  Widget _quickLinks(BuildContext context) {
    final links = [
      (
        Icons.people_alt_rounded,
        'Instructors',
        AppRoutes.instructors,
        AppColors.primary,
      ),
      (Icons.article_rounded, 'Blog', AppRoutes.blogs, AppColors.purple),
      (
        Icons.verified_user_rounded,
        'Verify\nCertificate',
        AppRoutes.certificateVerify,
        AppColors.green,
      ),
      (
        Icons.help_center_rounded,
        'Help\nCenter',
        AppRoutes.helpCenter,
        AppColors.orange,
      ),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          for (final l in links)
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => context.go(l.$3),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: l.$4.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(l.$1, color: l.$4),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l.$2,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _instructorBanner(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
    child: Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.lavender,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.co_present_rounded,
              color: AppColors.purple,
              size: 32,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Become an Instructor',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const Text(
                  'Teach what you love and earn.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.text),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    foregroundColor: AppColors.purple,
                  ),
                  onPressed: () => context.go(AppRoutes.becomeInstructorInfo),
                  child: const Text('Start teaching today →'),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Home footer, like the website footer (`frontend/lms/partials/footer.blade.php`):
/// logo, the about line, the social icons (Facebook, Instagram, YouTube,
/// LinkedIn, same order) and the CEO line ("Founder & CEO: name" → About).
/// Social links come from GET /v1/app/settings (`social`): an icon whose link
/// the admin left empty is hidden. The CEO (name + designation, admin >
/// About Page) comes from GET /v1/pages/about, loaded once per app run;
/// no name (or leadership turned off) = no CEO line.
class SocialFooter extends StatefulWidget {
  const SocialFooter({super.key});

  static Future<Leadership?>? _ceo;

  /// Tests: forget the loaded CEO.
  static void reset() => _ceo = null;

  static Future<Leadership?> _loadCeo() =>
      _ceo ??= PublicRepository.instance.about().then((a) => a.leadership)
        ..catchError((_) {
          _ceo = null; // try again next time the home page opens
          return null;
        });

  static const _instagram = LinearGradient(
    begin: Alignment.bottomLeft,
    end: Alignment.topRight,
    colors: [
      Color(0xFFFEDA75),
      Color(0xFFFA7E1E),
      Color(0xFFD62976),
      Color(0xFF962FBF),
      Color(0xFF4F5BD5),
    ],
  );

  /// key in `social`, label, icon, colour (null = Instagram gradient)
  static const items = <(String, String, FaIconData, Color?)>[
    ('facebook', 'Facebook', FontAwesomeIcons.facebook, Color(0xFF1877F2)),
    ('instagram', 'Instagram', FontAwesomeIcons.squareInstagram, null),
    ('youtube', 'YouTube', FontAwesomeIcons.youtube, Color(0xFFFF0000)),
    ('linkedin', 'LinkedIn', FontAwesomeIcons.linkedin, Color(0xFF0A66C2)),
  ];

  @override
  State<SocialFooter> createState() => _SocialFooterState();
}

class _SocialFooterState extends State<SocialFooter> {
  late final Future<Leadership?> _ceo = SocialFooter._loadCeo().catchError(
    (_) => null,
  );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 26, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 20),
          const AppLogo(height: 34),
          const SizedBox(height: 12),
          const Text(
            'Empowering learners worldwide with expert led courses in '
            'technology, business, and beyond.',
            style: TextStyle(
              fontSize: 13.5,
              height: 1.6,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 8),
          _socials(),
          FutureBuilder<Leadership?>(
            future: _ceo,
            builder: (context, snap) {
              final ceo = snap.data;
              if (ceo == null || ceo.name.trim().isEmpty) {
                return const SizedBox.shrink();
              }
              final title = ceo.designation.trim().isNotEmpty
                  ? ceo.designation.trim()
                  : 'CEO';
              return Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Divider(height: 1, color: AppColors.border),
                    const SizedBox(height: 12),
                    Text.rich(
                      key: const ValueKey('footer-ceo'),
                      textAlign: TextAlign.center,
                      TextSpan(
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13,
                          color: AppColors.text,
                        ),
                        children: [
                          TextSpan(text: '$title: '),
                          WidgetSpan(
                            alignment: PlaceholderAlignment.baseline,
                            baseline: TextBaseline.alphabetic,
                            child: GestureDetector(
                              onTap: () => context.go(AppRoutes.about),
                              child: Text(
                                ceo.name.trim(),
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 13,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _socials() => ListenableBuilder(
    listenable: AppSettingsController.instance,
    builder: (context, _) {
      final social = AppSettingsController.instance.settings.social;
      final shown = [
        for (final i in SocialFooter.items)
          if ((social[i.$1] ?? '').trim().isNotEmpty) i,
      ];
      if (shown.isEmpty) return const SizedBox.shrink();
      return Wrap(
        spacing: 2,
        children: [
          for (final (key, label, icon, color) in shown)
            IconButton(
              key: ValueKey('social-$key'),
              tooltip: label,
              iconSize: 26,
              onPressed: () => openLink(context, social[key]!.trim()),
              icon: color != null
                  ? FaIcon(icon, color: color, semanticLabel: label)
                  : ShaderMask(
                      blendMode: BlendMode.srcIn,
                      shaderCallback: SocialFooter._instagram.createShader,
                      child: FaIcon(icon, semanticLabel: label),
                    ),
            ),
        ],
      );
    },
  );
}
