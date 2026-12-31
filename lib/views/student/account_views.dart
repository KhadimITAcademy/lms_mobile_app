import 'package:material_ui/material_ui.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/notification_controller.dart';
import '../../core/network/api_client.dart';
import '../../core/config/feature_flags.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../data/repositories/account_repository.dart';
import '../../data/repositories/learning_repository.dart';
import '../../data/repositories/public_repository.dart';
import '../../models/account_models.dart';
import '../../models/learning_models.dart';
import '../widgets/app_logo.dart';
import '../widgets/async_views.dart';
import '../widgets/common_widgets.dart';
import '../widgets/upload_picker.dart';
import 'learning_views.dart';

/// Guest shell – Account tab (log in / sign up and public pages).
class AccountView extends StatelessWidget {
  const AccountView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Account')),
      body: ListView(
        children: [
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppLogo(height: 34, light: true),
                const SizedBox(height: 14),
                const Text(
                  'Join IT ACADEMY LMS',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  FeatureFlags.examSales
                      ? 'Log in to track your courses, vouchers and exams.'
                      : 'Log in to track your courses, progress and certificates.',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.primary,
                          minimumSize: const Size(0, 44),
                        ),
                        onPressed: () => context.go(AppRoutes.login),
                        child: const Text('Log In'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white),
                          minimumSize: const Size(0, 44),
                        ),
                        onPressed: () => context.go(AppRoutes.signup),
                        child: const Text('Sign Up'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          ..._publicMenu(context),
          const Padding(padding: EdgeInsets.all(16), child: NewsletterBox()),
        ],
      ),
    );
  }
}

/// "Subscribe to our newsletter" (POST /v1/newsletter, as the website form).
class NewsletterBox extends StatefulWidget {
  const NewsletterBox({super.key});

  @override
  State<NewsletterBox> createState() => _NewsletterBoxState();
}

class _NewsletterBoxState extends State<NewsletterBox> {
  final _email = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _subscribe() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final msg = await PublicRepository.instance.subscribe(_email.text);
      if (!mounted) return;
      _email.clear();
      showSnack(context, msg);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.field('email') ?? e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Something went wrong. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.lightBlue,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Subscribe to our newsletter',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  onSubmitted: (_) => _subscribe(),
                  decoration: InputDecoration(
                    hintText: 'Your email address',
                    errorText: _error,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: _busy ? null : _subscribe,
                child: Text(_busy ? '…' : 'Subscribe'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

List<Widget> _publicMenu(BuildContext context) => [
  _MenuGroup('Explore', [
    MenuTile(
      icon: Icons.category_rounded,
      title: 'All Categories',
      onTap: () => context.go(AppRoutes.categories),
    ),
    MenuTile(
      icon: Icons.people_alt_rounded,
      title: 'Instructors',
      onTap: () => context.go(AppRoutes.instructors),
    ),
    MenuTile(
      icon: Icons.article_rounded,
      title: 'Blog',
      color: AppColors.purple,
      onTap: () => context.go(AppRoutes.blogs),
    ),
    MenuTile(
      icon: Icons.verified_user_rounded,
      title: 'Certificate Verification',
      color: AppColors.green,
      onTap: () => context.go(AppRoutes.certificateVerify),
    ),
    MenuTile(
      icon: Icons.co_present_rounded,
      title: 'Become an Instructor',
      color: AppColors.purple,
      onTap: () => context.go(AppRoutes.becomeInstructorInfo),
    ),
    if (FeatureFlags.examSales) MenuTile(
      icon: Icons.assignment_ind_rounded,
      title: 'NCTA',
      color: AppColors.navy,
      onTap: () => context.go(AppRoutes.ncta),
    ),
  ]),
  _MenuGroup('Help & Info', [
    MenuTile(
      icon: Icons.info_outline_rounded,
      title: 'About Us',
      onTap: () => context.go(AppRoutes.about),
    ),
    MenuTile(
      icon: Icons.mail_outline_rounded,
      title: 'Contact Us',
      onTap: () => context.go(AppRoutes.contact),
    ),
    MenuTile(
      icon: Icons.work_outline_rounded,
      title: 'Careers',
      onTap: () => context.go(AppRoutes.careers),
    ),
    MenuTile(
      icon: Icons.quiz_outlined,
      title: 'FAQ',
      onTap: () => context.go(AppRoutes.faq),
    ),
    MenuTile(
      icon: Icons.help_center_outlined,
      title: 'Help Center',
      onTap: () => context.go(AppRoutes.helpCenter),
    ),
    MenuTile(
      icon: Icons.settings_outlined,
      title: 'Settings',
      color: AppColors.text,
      onTap: () => context.go(AppRoutes.settings),
    ),
  ]),
];

class _MenuGroup extends StatelessWidget {
  final String title;
  final List<Widget> items;
  const _MenuGroup(this.title, this.items);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 0, 8),
            child: Text(
              title.toUpperCase(),
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.muted,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.8,
              ),
            ),
          ),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(children: items),
          ),
        ],
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader();

  @override
  Widget build(BuildContext context) {
    final u = AuthController.instance.user!;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Stack(
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: UserAvatar(u.name, size: 62),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: InkWell(
                  onTap: () => showSnack(context, 'Choose a new photo'),
                  child: const CircleAvatar(
                    radius: 12,
                    backgroundColor: AppColors.lime,
                    child: Icon(
                      Icons.camera_alt_rounded,
                      size: 14,
                      color: AppColors.dark,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  u.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  u.email,
                  style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        u.roleLabel,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.account_balance_wallet_rounded,
                      color: AppColors.lime,
                      size: 15,
                    ),
                    Text(
                      ' ${u.balance}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Student shell – Profile tab: all student menus.
class StudentProfileView extends StatelessWidget {
  const StudentProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = AuthController.instance;
    if (!auth.isLoggedIn) return const SizedBox();
    return ListenableBuilder(
      listenable: NotificationController.instance,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: const Text('My Profile'),
          actions: [
            BadgeIconButton(
              icon: Icons.notifications_none_rounded,
              count: NotificationController.instance.unreadCount,
              onPressed: () => context.go(AppRoutes.notifications),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: _ProfileHeader(),
            ),
            _MenuGroup('My Learning', [
              MenuTile(
                icon: Icons.dashboard_rounded,
                title: 'Dashboard',
                onTap: () => context.go(AppRoutes.studentDashboard),
              ),
              MenuTile(
                icon: Icons.play_circle_rounded,
                title: 'My Courses',
                onTap: () => context.go(AppRoutes.myCourses),
              ),
              MenuTile(
                icon: Icons.cast_for_education_rounded,
                title: 'My Trainings',
                color: AppColors.purple,
                onTap: () => context.go(AppRoutes.myTrainings),
              ),
              MenuTile(
                icon: Icons.workspace_premium_rounded,
                title: 'My Certificates',
                color: AppColors.orange,
                onTap: () => context.go(AppRoutes.certificates),
              ),
              MenuTile(
                icon: Icons.people_alt_rounded,
                title: 'Teachers',
                onTap: () => context.go(AppRoutes.teachers),
              ),
              if (FeatureFlags.chat) MenuTile(
                icon: Icons.chat_rounded,
                title: 'Messages',
                badge: '2',
                onTap: () => context.go(AppRoutes.messages),
              ),
              if (FeatureFlags.reviews) MenuTile(
                icon: Icons.rate_review_rounded,
                title: 'My Reviews',
                color: AppColors.star,
                onTap: () => context.go(AppRoutes.reviews),
              ),
            ]),
            _MenuGroup('Purchases', [
              MenuTile(
                icon: Icons.favorite_rounded,
                title: 'Wishlist',
                color: AppColors.red,
                onTap: () => context.go(AppRoutes.wishlist),
              ),
              MenuTile(
                icon: Icons.receipt_long_rounded,
                title: 'Purchase History',
                color: AppColors.green,
                onTap: () => context.go(AppRoutes.purchases),
              ),
              MenuTile(
                icon: Icons.confirmation_number_rounded,
                title: 'My Vouchers',
                onTap: () => context.go(AppRoutes.myVouchers),
              ),
              MenuTile(
                icon: Icons.event_available_rounded,
                title: 'My Exam Bookings',
                color: AppColors.navy,
                onTap: () => context.go(AppRoutes.examBookings),
              ),
              MenuTile(
                icon: Icons.card_giftcard_rounded,
                title: 'Gift a Course',
                color: AppColors.purple,
                onTap: () => context.go(AppRoutes.giftCourse),
              ),
            ]),
            _MenuGroup('Account', [
              if (FeatureFlags.chat) MenuTile(
                icon: Icons.support_agent_rounded,
                title: 'Support Tickets',
                onTap: () => context.go(AppRoutes.support),
              ),
              MenuTile(
                icon: Icons.manage_accounts_rounded,
                title: 'Profile Settings',
                onTap: () => context.go(AppRoutes.profileSettings),
              ),
              MenuTile(
                icon: Icons.co_present_rounded,
                title: 'Become an Instructor',
                color: AppColors.purple,
                onTap: () => context.go(AppRoutes.becomeInstructorApply),
              ),
              MenuTile(
                icon: Icons.settings_rounded,
                title: 'App Settings',
                color: AppColors.text,
                onTap: () => context.go(AppRoutes.settings),
              ),
            ]),
            ..._publicMenu(context),
            Padding(
              padding: const EdgeInsets.all(16),
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.red,
                  side: const BorderSide(color: AppColors.red),
                ),
                onPressed: () {
                  auth.logout();
                  context.goShell();
                },
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Log Out'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// S01 – Student dashboard (GET /v1/student/dashboard): the website's
/// dashboard tab – stats, "continue learning" and the counters.
class StudentDashboardView extends StatelessWidget {
  const StudentDashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard')),
      body: ApiLoader<StudentDashboard>(
        load: LearningRepository.instance.dashboard,
        builder: (context, d) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const _ProfileHeader(),
            const SizedBox(height: 14),
            AutoGrid(
              children: [
                _DashStat(value: d.enrolled, label: 'Enrolled courses'),
                _DashStat(
                  value: d.active,
                  label: 'Active courses',
                  color: AppColors.orange,
                ),
                _DashStat(
                  value: d.completed,
                  label: 'Completed',
                  color: AppColors.green,
                ),
                _DashStat(
                  value: d.instructors,
                  label: d.instructors == 1 ? 'Instructor' : 'Instructors',
                  color: AppColors.purple,
                ),
              ],
            ),
            SectionHeader(
              'Continue learning',
              action: d.continueLearning.isEmpty ? null : 'All',
              onAction: () => context.go(AppRoutes.myCourses),
              padding: const EdgeInsets.fromLTRB(0, 22, 0, 10),
            ),
            if (d.continueLearning.isEmpty)
              EmptyState(
                icon: Icons.menu_book_outlined,
                title: 'No enrolled courses yet',
                message: 'Courses you buy will appear here.',
                action: 'Browse courses',
                onAction: () => context.go(AppRoutes.courseList),
              )
            else
              for (final e in d.continueLearning.take(3)) MyCourseCard(e),
            const SizedBox(height: 12),
            AutoGrid(
              children: [
                _counter(
                  context,
                  'Live classes',
                  '${d.upcomingLive} upcoming',
                  AppRoutes.liveClasses,
                ),
                _counter(
                  context,
                  'Certificates',
                  '${d.certificates}',
                  AppRoutes.certificates,
                ),
                _counter(
                  context,
                  'Wishlist',
                  '${d.wishlist} courses',
                  AppRoutes.wishlist,
                ),
                _counter(
                  context,
                  'Vouchers',
                  '${d.vouchers}',
                  AppRoutes.myVouchers,
                ),
                _counter(
                  context,
                  'Trainings',
                  'My trainings',
                  AppRoutes.myTrainings,
                ),
                if (FeatureFlags.chat) _counter(
                  context,
                  'Support',
                  '${d.openTickets} open ticket${d.openTickets == 1 ? '' : 's'}',
                  AppRoutes.support,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // shortcut card (no icon): title + one line under it
  Widget _counter(
    BuildContext context,
    String title,
    String sub,
    String route,
  ) => AppCard(
    onTap: () => context.go(route),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 2),
        Text(sub, style: const TextStyle(fontSize: 12, color: AppColors.text)),
      ],
    ),
  );
}

/// S15 / I15 – Profile settings (+ photo, change password).
/// Profile: POST /v1/student/profile (the website's rules: name letters only,
/// links only on their own site, up to 20 skills, biography max 1000, no
/// links / code). Photo: POST /v1/student/profile/photo. Password: POST
/// /v1/student/password (other phones are logged out). An instructor can
/// change photo + password here; the instructor profile comes in Phase 6.
class ProfileSettingsView extends StatefulWidget {
  const ProfileSettingsView({super.key});

  @override
  State<ProfileSettingsView> createState() => _ProfileSettingsViewState();
}

class _ProfileSettingsViewState extends State<ProfileSettingsView> {
  final _auth = AuthController.instance;
  late final _u = _auth.user!;
  late final _name = TextEditingController(text: _u.name);
  late final _phone = TextEditingController(text: _u.phone);
  late final _website = TextEditingController(text: _u.website);
  late final _facebook = TextEditingController(text: _u.facebook);
  late final _twitter = TextEditingController(text: _u.twitter);
  late final _linkedin = TextEditingController(text: _u.linkedin);
  late final _bio = TextEditingController(text: _u.biography);
  late final List<String> _skills = List.of(_u.skills);
  final _skill = TextEditingController();

  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();

  Map<String, String> _errors = {};
  Map<String, String> _pwErrors = {};
  bool _saving = false;
  bool _savingPw = false;
  bool _savingPhoto = false;

  @override
  void dispose() {
    for (final c in [_name, _phone, _website, _facebook, _twitter, _linkedin, _bio, _skill, _current, _new, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  static Map<String, String> _fieldErrors(ApiException e) => {
        for (final k in e.errors.keys)
          if (e.field(k) != null) k.split('.').first: e.field(k)!,
      };

  void _addSkill(String v) {
    final s = v.trim();
    if (s.isEmpty) return;
    if (_skills.length >= 20) {
      showSnack(context, 'Up to 20 skills.');
      return;
    }
    if (s.length > 40) {
      showSnack(context, 'A skill can have up to 40 characters.');
      return;
    }
    if (!_skills.any((k) => k.toLowerCase() == s.toLowerCase())) setState(() => _skills.add(s));
    _skill.clear();
  }

  Future<void> _pickPhoto() async {
    final f = await UploadPicker.pick(context, types: const ['jpg', 'jpeg', 'png', 'webp'], maxKb: 3072);
    if (f == null || !mounted) return;
    setState(() => _savingPhoto = true);
    try {
      final json = await AccountRepository.instance.updatePhoto(f);
      await _auth.updateUser(json);
      if (mounted) showSnack(context, 'Profile picture updated.');
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.field('photo') ?? e.message);
    } finally {
      if (mounted) setState(() => _savingPhoto = false);
    }
  }

  Future<void> _save() async {
    final errors = <String, String>{};
    if (_name.text.trim().length < 2) errors['name'] = 'Please enter your full name.';
    if (_bio.text.trim().length > 1000) errors['biography'] = 'Biography can have up to 1000 characters.';
    if (errors.isNotEmpty) return setState(() => _errors = errors);
    if (_skill.text.trim().isNotEmpty) _addSkill(_skill.text);

    setState(() {
      _saving = true;
      _errors = {};
    });
    try {
      final json = await AccountRepository.instance.updateProfile(ProfileDraft(
        name: _name.text,
        phone: _phone.text,
        website: _website.text,
        facebook: _facebook.text,
        twitter: _twitter.text,
        linkedin: _linkedin.text,
        skills: _skills,
        biography: _bio.text,
      ));
      await _auth.updateUser(json);
      final u = _auth.user;
      if (u != null && mounted) {
        // the server cleans links ("x.com/me" → "https://x.com/me")
        _website.text = u.website;
        _facebook.text = u.facebook;
        _twitter.text = u.twitter;
        _linkedin.text = u.linkedin;
        setState(() => _skills
          ..clear()
          ..addAll(u.skills));
      }
      if (mounted) showSnack(context, 'Profile updated successfully.');
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errors = _fieldErrors(e));
      showSnack(context, e.errors.isEmpty ? e.message : 'Please check the marked fields.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _changePassword() async {
    final errors = <String, String>{};
    if (_current.text.isEmpty) errors['current_password'] = 'Please enter your current password.';
    if (_new.text.length < 4) errors['new_password'] = 'The new password must have at least 4 characters.';
    if (_confirm.text != _new.text) errors['confirm_password'] = 'The passwords do not match.';
    if (errors.isNotEmpty) return setState(() => _pwErrors = errors);

    setState(() {
      _savingPw = true;
      _pwErrors = {};
    });
    try {
      final msg = await AccountRepository.instance.changePassword(_current.text, _new.text, _confirm.text);
      if (!mounted) return;
      _current.clear();
      _new.clear();
      _confirm.clear();
      showSnack(context, msg);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _pwErrors = _fieldErrors(e));
      if (e.errors.isEmpty) showSnack(context, e.message);
    } finally {
      if (mounted) setState(() => _savingPw = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final student = _auth.isStudent;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Profile Settings'),
          bottom: const TabBar(tabs: [Tab(text: 'Profile'), Tab(text: 'Password')]),
        ),
        body: TabBarView(
          children: [
            ListenableBuilder(
              listenable: _auth,
              builder: (context, _) {
                final u = _auth.user ?? _u;
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Center(
                      child: Stack(
                        children: [
                          UserAvatar(u.name, size: 96, photo: u.photo),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: _savingPhoto
                                ? const SizedBox(
                                    width: 36, height: 36, child: CircularProgressIndicator(strokeWidth: 3))
                                : IconButton.filled(
                                    key: const ValueKey('photoBtn'),
                                    tooltip: 'Change photo',
                                    onPressed: _pickPhoto,
                                    icon: const Icon(Icons.camera_alt_rounded, size: 18),
                                  ),
                          ),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(top: 6, bottom: 12),
                      child: Text('JPG, PNG or WEBP · max 3 MB',
                          textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, color: AppColors.muted)),
                    ),
                    if (!student)
                      const AppCard(
                        color: AppColors.lightBlue,
                        child: Text(
                          'You can change your photo and password here. Editing the instructor profile comes with the instructor panel.',
                          style: TextStyle(fontSize: 13),
                        ),
                      )
                    else ...[
                      LabeledField('Full name', controller: _name, errorText: _errors['name']),
                      LabeledField(
                        'Email',
                        initial: u.email,
                        readOnly: true,
                        suffix: const Icon(Icons.lock_outline_rounded, size: 18),
                      ),
                      LabeledField('Phone',
                          controller: _phone,
                          hint: '+92 300 1234567',
                          keyboard: TextInputType.phone,
                          errorText: _errors['phone']),
                      LabeledField('Website',
                          controller: _website,
                          hint: 'https://',
                          keyboard: TextInputType.url,
                          errorText: _errors['website']),
                      LabeledField('Facebook',
                          controller: _facebook,
                          hint: 'https://facebook.com/…',
                          keyboard: TextInputType.url,
                          errorText: _errors['facebook']),
                      LabeledField('X / Twitter',
                          controller: _twitter,
                          hint: 'https://x.com/…',
                          keyboard: TextInputType.url,
                          errorText: _errors['twitter']),
                      LabeledField('LinkedIn',
                          controller: _linkedin,
                          hint: 'https://linkedin.com/in/…',
                          keyboard: TextInputType.url,
                          errorText: _errors['linkedin']),
                      Text('Skills (${_skills.length}/20)',
                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final s in _skills)
                            InputChip(label: Text(s), onDeleted: () => setState(() => _skills.remove(s))),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _skill,
                        decoration: InputDecoration(
                          hintText: 'Add a skill and press enter',
                          errorText: _errors['skills'],
                          errorMaxLines: 3,
                        ),
                        onSubmitted: _addSkill,
                      ),
                      const SizedBox(height: 14),
                      LabeledField('Biography (max 1000)',
                          controller: _bio, maxLines: 4, errorText: _errors['biography']),
                      ElevatedButton(
                        onPressed: _saving ? null : _save,
                        child: Text(_saving ? 'Saving…' : 'Save Changes'),
                      ),
                    ],
                  ],
                );
              },
            ),
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                LabeledField('Current password',
                    controller: _current, obscure: true, hint: '••••••••', errorText: _pwErrors['current_password']),
                LabeledField('New password',
                    controller: _new, obscure: true, hint: 'At least 4 characters', errorText: _pwErrors['new_password']),
                LabeledField('Confirm new password',
                    controller: _confirm,
                    obscure: true,
                    hint: 'Repeat password',
                    errorText: _pwErrors['confirm_password']),
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text('Other phones logged in to this account will be logged out.',
                      style: TextStyle(fontSize: 12, color: AppColors.muted)),
                ),
                ElevatedButton(
                  onPressed: _savingPw ? null : _changePassword,
                  child: Text(_savingPw ? 'Saving…' : 'Update Password'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// S16 – Become an instructor (GET / POST /v1/student/become-instructor):
/// closed / pending / rejected / form (phone, about, document) like the
/// website's student "Become an Instructor" tab.
class BecomeInstructorApplyView extends StatefulWidget {
  const BecomeInstructorApplyView({super.key});

  @override
  State<BecomeInstructorApplyView> createState() => _BecomeInstructorApplyViewState();
}

class _BecomeInstructorApplyViewState extends State<BecomeInstructorApplyView> {
  int _version = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Become an Instructor')),
      body: ApiLoader<InstructorApplicationInfo>(
        key: ValueKey('apply$_version'),
        load: AccountRepository.instance.instructorApplication,
        builder: (context, info) {
          if (info.status == 'pending') {
            return EmptyState(
              icon: Icons.hourglass_top_rounded,
              title: 'Your request is in process',
              message:
                  'Our team is reviewing your application${info.lastDate.isEmpty ? '' : ' (sent ${info.lastDate})'}. You will get an email when it is approved.',
              action: 'Back',
              onAction: () => Navigator.maybePop(context),
            );
          }
          if (!info.allowed) {
            return EmptyState(
              icon: Icons.lock_clock_outlined,
              title: 'Applications are closed',
              message: 'Instructor applications are closed right now. Please check again later.',
              action: 'Back',
              onAction: () => Navigator.maybePop(context),
            );
          }
          return InstructorApplyForm(info, onSent: () => setState(() => _version++));
        },
      ),
    );
  }
}

/// The application form (phone, about you, CV / certificate).
class InstructorApplyForm extends StatefulWidget {
  final InstructorApplicationInfo info;
  final VoidCallback onSent;
  const InstructorApplyForm(this.info, {super.key, required this.onSent});

  @override
  State<InstructorApplyForm> createState() => _InstructorApplyFormState();
}

class _InstructorApplyFormState extends State<InstructorApplyForm> {
  late final _phone = TextEditingController(
      text: widget.info.phone.isNotEmpty ? widget.info.phone : (AuthController.instance.user?.phone ?? ''));
  final _about = TextEditingController();
  UploadFile? _doc;
  Map<String, String> _errors = {};
  bool _busy = false;

  @override
  void dispose() {
    _phone.dispose();
    _about.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final f = await UploadPicker.pick(context, types: widget.info.documentTypes, maxKb: widget.info.documentMaxKb);
    if (f != null && mounted) setState(() => _doc = f);
  }

  Future<void> _submit() async {
    final errors = <String, String>{};
    if (!RegExp(r'^\+?[0-9\s\-()]{7,20}$').hasMatch(_phone.text.trim())) {
      errors['phone'] = 'Enter a valid phone number, e.g. +92 300 1234567.';
    }
    if (_about.text.trim().isEmpty) errors['description'] = 'Please tell us about yourself.';
    if (_doc == null) errors['document'] = 'Please upload a document.';
    if (errors.isNotEmpty) return setState(() => _errors = errors);

    setState(() {
      _busy = true;
      _errors = {};
    });
    try {
      final json = await AccountRepository.instance
          .applyInstructor(phone: _phone.text, description: _about.text, document: _doc!);
      await AuthController.instance.updateUser(json);
      if (!mounted) return;
      showSnack(context, 'Your application has been sent.');
      widget.onSent();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errors = {
            for (final k in ['phone', 'description', 'document'])
              if (e.field(k) != null) k: e.field(k)!,
          });
      if (e.errors.isEmpty) showSnack(context, e.message);
      if (e.code == 'application_pending') widget.onSent();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.info;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const AppCard(
          color: AppColors.lavender,
          child: Row(
            children: [
              Icon(Icons.co_present_rounded, color: AppColors.purple, size: 34),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Tell us about yourself. After approval your account becomes an Instructor account.',
                  style: TextStyle(fontSize: 13),
                ),
              ),
            ],
          ),
        ),
        if (info.status == 'rejected') ...[
          const SizedBox(height: 12),
          AppCard(
            color: const Color(0xFFFFF1F2),
            child: Text(
              'Your last application${info.lastDate.isEmpty ? '' : ' (${info.lastDate})'} was not approved. You can apply again.',
              style: const TextStyle(fontSize: 13, color: AppColors.red),
            ),
          ),
        ],
        const SizedBox(height: 18),
        LabeledField('Phone',
            controller: _phone, hint: '+92 300 1234567', keyboard: TextInputType.phone, errorText: _errors['phone']),
        LabeledField('About you / what you teach',
            controller: _about,
            hint: 'Experience, certifications, topics…',
            maxLines: 5,
            errorText: _errors['description']),
        UploadBox(
          title: 'Upload a document (CV / certificate)',
          hint: '${info.documentTypes.join(', ')} · max ${(info.documentMaxKb / 1024).round()} MB',
          fileName: _doc?.name,
          onTap: _busy ? () {} : _pick,
        ),
        if (_errors['document'] != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(_errors['document']!, style: const TextStyle(color: AppColors.red, fontSize: 12)),
          ),
        ElevatedButton(
          onPressed: _busy ? null : _submit,
          child: Text(_busy ? 'Sending…' : 'Submit Application'),
        ),
      ],
    );
  }
}

/// Student dashboard number card: no icon, a soft tint of its colour,
/// and the number counts up smoothly when the dashboard opens.
class _DashStat extends StatelessWidget {
  final int value;
  final String label;
  final Color color;

  const _DashStat({
    required this.value,
    required this.label,
    this.color = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: 0.12),
            color.withValues(alpha: 0.03),
          ],
        ),
        border: Border.all(color: color.withValues(alpha: 0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: value.toDouble()),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => Text(
              '${v.round()}',
              style: TextStyle(
                fontSize: 28,
                height: 1.1,
                fontWeight: FontWeight.w700,
                color: Color.lerp(color, AppColors.dark, 0.35),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: AppColors.text,
            ),
          ),
        ],
      ),
    );
  }
}
