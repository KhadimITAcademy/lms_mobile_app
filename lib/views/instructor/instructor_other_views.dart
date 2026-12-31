import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/instructor_controller.dart';
import '../../controllers/notification_controller.dart';
import '../../core/network/api_client.dart';
import '../../core/config/feature_flags.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/open_link.dart';
import '../../data/repositories/instructor_repository.dart';
import '../../models/account_models.dart';
import '../../models/catalog_models.dart';
import '../../models/content_models.dart';
import '../../models/instructor_models.dart';
import '../student/learning_views.dart';
import '../widgets/async_views.dart';
import '../widgets/common_widgets.dart';
import '../widgets/upload_picker.dart';
import 'instructor_widgets.dart';

final _repo = InstructorRepository.instance;

LiveClassModel _card(HostLiveClass l) => LiveClassModel(
      id: l.id,
      title: l.title,
      instructor: '',
      category: [l.category?.title, l.course?.title].whereType<String>().join(' · '),
      date: l.dateText,
      time: l.timeText,
      duration: '${l.duration} min',
      price: l.priceText,
      status: l.state,
      studentsPaid: l.paidStudents,
    );

// =====================================================================
/// I08 – Live classes (host). GET /api/v1/instructor/live-classes
class LiveManageView extends StatefulWidget {
  final bool asTab;
  const LiveManageView({super.key, this.asTab = false});

  @override
  State<LiveManageView> createState() => _LiveManageViewState();
}

class _LiveManageViewState extends State<LiveManageView> {
  final _search = TextEditingController();
  Timer? _debounce;
  String _query = '';
  List<IdTitle> _categories = const [];
  List<IdTitle> _courses = const [];
  bool _zoomReady = true;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<Paged<HostLiveClass>> _load(int page, bool archive) async {
    final r = await _repo.liveClasses(page: page, archive: archive, search: _query);
    if (mounted && page == 1 && !archive) {
      setState(() {
        _categories = r.categories;
        _courses = r.courses;
        _zoomReady = r.zoomReady;
      });
    }
    return r.page;
  }

  void _openForm([HostLiveClass? l]) => context.go(
      AppRoutes.liveForm, LiveFormArgs(liveClass: l, categories: _categories, courses: _courses));

  @override
  Widget build(BuildContext context) {
    final c = InstructorController.instance;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: !widget.asTab,
          title: const Text('Live Classes'),
          bottom: const TabBar(tabs: [Tab(text: 'Live & Upcoming'), Tab(text: 'Archive')]),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _openForm(),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Add class'),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                onChanged: (v) {
                  _debounce?.cancel();
                  _debounce = Timer(const Duration(milliseconds: 500), () {
                    if (mounted && v.trim() != _query) setState(() => _query = v.trim());
                  });
                },
                decoration: const InputDecoration(hintText: 'Search classes', prefixIcon: Icon(Icons.search_rounded)),
              ),
            ),
            if (!_zoomReady)
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: AppCard(
                  color: Color(0xFFFFF7E6),
                  child: Text('Zoom is not set up by the admin yet, so new classes cannot get a meeting.',
                      style: TextStyle(fontSize: 12.5)),
                ),
              ),
            Expanded(
              child: ListenableBuilder(
                listenable: c,
                builder: (context, _) => TabBarView(
                  children: [
                    _list(false, c.version, 'No upcoming classes', 'Tap "Add class" to schedule one.'),
                    _list(true, c.version, 'No past classes', 'Ended classes show here.'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _list(bool archive, int version, String empty, String hint) => PagedList<HostLiveClass>(
        key: ValueKey('$archive|$version|$_query'),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
        spacing: 0,
        load: (p) => _load(p, archive),
        empty: EmptyState(icon: Icons.videocam_off_outlined, title: empty, message: hint),
        itemBuilder: (context, l) => LiveClassCard(
          liveClass: _card(l),
          host: true,
          actions: Row(
            children: [
              IconButton.outlined(
                tooltip: 'Edit',
                onPressed: () => _openForm(l),
                icon: const Icon(Icons.edit_outlined),
              ),
              const SizedBox(width: 8),
              IconButton.outlined(
                tooltip: 'Delete',
                color: AppColors.red,
                onPressed: () async {
                  if (l.paidStudents > 0) {
                    showSnack(context, 'Students have paid for this class, so it cannot be deleted.');
                    return;
                  }
                  if (await confirmDialog(context, 'Delete class?', '"${l.title}" and its Zoom meeting will be deleted.')) {
                    if (context.mounted && await runAction(context, () => _repo.deleteLive(l.id))) {
                      InstructorController.instance.changed();
                    }
                  }
                },
                icon: const Icon(Icons.delete_outline_rounded),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    backgroundColor: l.state == 'live' ? AppColors.red : AppColors.primary,
                  ),
                  onPressed: l.hasMeeting ? () => _start(context, l) : null,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(l.hasMeeting ? 'Start' : 'No meeting'),
                ),
              ),
            ],
          ),
        ),
      );

  Future<void> _start(BuildContext context, HostLiveClass l) async {
    try {
      final url = await _repo.startLive(l.id);
      if (context.mounted) await openLink(context, url);
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }
}

// =====================================================================
/// I09 – Add / edit live class. The server makes (or moves) the Zoom meeting.
class LiveClassFormView extends StatelessWidget {
  final LiveFormArgs? args;
  const LiveClassFormView({super.key, this.args});

  @override
  Widget build(BuildContext context) {
    final a = args ?? const LiveFormArgs();
    if (a.categories.isNotEmpty) return _LiveForm(args: a);
    // opened without the choices: take them from the class list
    return ApiLoader<LivePage>(
      load: () => _repo.liveClasses(),
      refreshable: false,
      builder: (context, p) =>
          _LiveForm(args: LiveFormArgs(liveClass: a.liveClass, categories: p.categories, courses: p.courses)),
    );
  }
}

class _LiveForm extends StatefulWidget {
  final LiveFormArgs args;
  const _LiveForm({required this.args});

  @override
  State<_LiveForm> createState() => _LiveFormState();
}

class _LiveFormState extends State<_LiveForm> {
  late final _old = widget.args.liveClass;
  late final _topic = TextEditingController(text: _old?.title);
  late final _duration = TextEditingController(text: '${_old?.duration ?? 60}');
  late final _price = TextEditingController(text: _old == null ? '0' : _num(_old.price));
  late final _description = TextEditingController(text: _old?.description);
  late int? _category = _old?.category?.id;
  late int? _course = _old?.course?.id;
  late DateTime? _date = DateTime.tryParse(_old?.classDate ?? '');
  late TimeOfDay? _time = _parseTime(_old?.startTime);
  bool _saving = false;
  Map<String, List<String>> _errors = const {};

  static String _num(double v) => v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(2);

  static TimeOfDay? _parseTime(String? hm) {
    final p = (hm ?? '').split(':');
    if (p.length < 2) return null;
    final h = int.tryParse(p[0]), m = int.tryParse(p[1]);
    return h == null || m == null ? null : TimeOfDay(hour: h, minute: m);
  }

  String? _err(String f) => (_errors[f]?.isNotEmpty ?? false) ? _errors[f]!.first : null;

  @override
  void dispose() {
    _topic.dispose();
    _duration.dispose();
    _price.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final minutes = int.tryParse(_duration.text.trim()) ?? 0;
    final price = double.tryParse(_price.text.trim());
    final start = _date == null || _time == null
        ? null
        : DateTime(_date!.year, _date!.month, _date!.day, _time!.hour, _time!.minute);
    final err = switch (null) {
      _ when _category == null => 'Please choose a category.',
      _ when _topic.text.trim().isEmpty => 'Please enter the topic.',
      _ when start == null => 'Please pick the date and start time.',
      _ when _old == null && start.isBefore(DateTime.now()) => 'Choose a date and time in the future.',
      _ when minutes < 10 || minutes > 600 => 'Duration must be 10 to 600 minutes.',
      _ when price == null || price < 0 => 'Please enter the price (0 = free).',
      _ => null,
    };
    if (err != null) {
      showSnack(context, err);
      return;
    }
    setState(() {
      _saving = true;
      _errors = const {};
    });
    try {
      final msg = await _repo.saveLive(
        id: _old?.id,
        title: _topic.text,
        categoryId: _category!,
        courseId: _course,
        date: _date!,
        hour: _time!.hour,
        minute: _time!.minute,
        duration: minutes,
        price: price!,
        description: _description.text,
      );
      InstructorController.instance.changed();
      if (!mounted) return;
      Navigator.pop(context);
      showSnack(context, msg);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _errors = e.errors);
        showSnack(context, e.message);
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.args;
    return Scaffold(
      appBar: AppBar(title: Text(_old == null ? 'Add Live Class' : 'Edit Live Class')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PickField<int>('Category *',
              value: _category,
              items: [for (final c in a.categories) (c.id, c.title)],
              errorText: _err('category_id'),
              onChanged: (v) => setState(() => _category = v)),
          if (a.courses.isNotEmpty)
            PickField<int?>('Course (optional)',
                value: _course,
                hint: 'No course',
                items: [(null, 'No course'), for (final c in a.courses) (c.id, c.title)],
                onChanged: (v) => setState(() => _course = v)),
          LabeledField('Topic *', controller: _topic, hint: 'e.g. Security+ exam Q&A', errorText: _err('title')),
          Row(
            children: [
              Expanded(
                child: _pickerField(
                  'Date *',
                  _date == null ? 'Select date' : dayText(_date!),
                  Icons.calendar_today_rounded,
                  () async {
                    final now = DateTime.now();
                    final first = DateTime(now.year, now.month, now.day);
                    final d = await showDatePicker(
                      context: context,
                      initialDate: _date != null && !_date!.isBefore(first) ? _date! : first,
                      firstDate: _date != null && _date!.isBefore(first) ? _date! : first,
                      lastDate: first.add(const Duration(days: 365)),
                    );
                    if (d != null) setState(() => _date = d);
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _pickerField(
                  'Start time *',
                  _time == null ? 'Select time' : _time!.format(context),
                  Icons.access_time_rounded,
                  () async {
                    final t = await showTimePicker(
                      context: context,
                      initialTime: _time ?? const TimeOfDay(hour: 19, minute: 0),
                    );
                    if (t != null) setState(() => _time = t);
                  },
                ),
              ),
            ],
          ),
          if (_err('class_date') != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(_err('class_date')!, style: const TextStyle(color: AppColors.red, fontSize: 12.5)),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: LabeledField('Duration (min) *',
                    controller: _duration, keyboard: TextInputType.number, errorText: _err('duration')),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: LabeledField('Price (USD) *',
                    controller: _price,
                    hint: '0 = free',
                    keyboard: const TextInputType.numberWithOptions(decimal: true),
                    errorText: _err('price')),
              ),
            ],
          ),
          LabeledField('Description', controller: _description, maxLines: 4, errorText: _err('description')),
          const AppCard(
            color: AppColors.lightBlue,
            child: Row(
              children: [
                Icon(Icons.videocam_rounded, color: AppColors.primary),
                SizedBox(width: 10),
                Expanded(
                  child: Text('A Zoom meeting is made for this class. Students who pay can join from the app.',
                      style: TextStyle(fontSize: 12.5)),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: ElevatedButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
              : Text(_old == null ? 'Schedule class' : 'Save changes'),
        ),
      ),
    );
  }

  Widget _pickerField(String label, String value, IconData icon, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(12),
              child: InputDecorator(
                decoration: InputDecoration(prefixIcon: Icon(icon, size: 20)),
                child: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14)),
              ),
            ),
          ],
        ),
      );
}

// =====================================================================
/// I10 – Enrolled students. GET /api/v1/instructor/students
class EnrolledStudentsView extends StatefulWidget {
  const EnrolledStudentsView({super.key});

  @override
  State<EnrolledStudentsView> createState() => _EnrolledStudentsViewState();
}

class _EnrolledStudentsViewState extends State<EnrolledStudentsView> {
  final _search = TextEditingController();
  Timer? _debounce;
  String _query = '';
  int? _course;
  List<IdTitle> _courses = const [];
  int _total = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<Paged<EnrolledStudent>> _load(int page) async {
    final r = await _repo.students(page: page, course: _course, search: _query);
    if (mounted && page == 1) {
      setState(() {
        _courses = r.courses;
        _total = r.page.total;
      });
    }
    return r.page;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Enrolled Students')),
      body: PagedList<EnrolledStudent>(
        key: ValueKey('$_query|$_course'),
        spacing: 10,
        load: _load,
        header: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              onChanged: (v) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 500), () {
                  if (mounted && v.trim() != _query) setState(() => _query = v.trim());
                });
              },
              decoration: const InputDecoration(
                hintText: 'Search by name or email',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: 12),
            if (_courses.isNotEmpty)
              PickField<int?>('Course',
                  value: _course,
                  hint: 'All courses',
                  items: [(null, 'All courses'), for (final c in _courses) (c.id, c.title)],
                  onChanged: (v) => setState(() => _course = v)),
            Text('$_total students', style: const TextStyle(color: AppColors.text, fontSize: 13)),
            const SizedBox(height: 8),
          ],
        ),
        empty: const EmptyState(
          icon: Icons.people_outline_rounded,
          title: 'No students found',
          message: 'Students who enrol in your courses show here.',
        ),
        itemBuilder: (context, s) => AppCard(
          onTap: () => _details(context, s),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  UserAvatar(s.name, size: 42, photo: s.photo),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text(s.email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                      ],
                    ),
                  ),
                  if (FeatureFlags.chat) IconButton(
                    tooltip: 'Message',
                    icon: const Icon(Icons.chat_bubble_outline_rounded, color: AppColors.primary),
                    onPressed: () => context.go(AppRoutes.chat, _chat(s)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                  s.courses.isEmpty
                      ? ''
                      : '${s.courses.first.title}'
                          '${s.courses.first.enrolledAt == null ? '' : ' · enrolled ${dayText(s.courses.first.enrolledAt!)}'}'
                          '${s.courses.length > 1 ? ' · +${s.courses.length - 1} more' : ''}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, color: AppColors.text)),
            ],
          ),
        ),
      ),
    );
  }

  static ChatTarget _chat(EnrolledStudent s) => ChatTarget(userId: s.id, name: s.name, photo: s.photo);

  void _details(BuildContext context, EnrolledStudent s) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            UserAvatar(s.name, size: 64, photo: s.photo),
            const SizedBox(height: 8),
            Text(s.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            Text(s.email, style: const TextStyle(color: AppColors.text)),
            if (s.phone.isNotEmpty) Text(s.phone, style: const TextStyle(color: AppColors.text)),
            const SizedBox(height: 12),
            for (final c in s.courses) InfoRow(c.title, c.enrolledAt == null ? '' : dayText(c.enrolledAt!)),
            const SizedBox(height: 16),
            if (FeatureFlags.chat) SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  context.go(AppRoutes.chat, _chat(s));
                },
                icon: const Icon(Icons.chat_rounded),
                label: const Text('Message'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================================
/// I16 – Resume (education) + About of the public profile.
/// GET /api/v1/instructor/resume
class ResumeView extends StatelessWidget {
  const ResumeView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = InstructorController.instance;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => ApiLoader<ResumeData>(
        key: ValueKey(c.version),
        load: _repo.resume,
        builder: (context, d) => Scaffold(
          appBar: AppBar(title: const Text('Resume')),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _edit(context),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add education'),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            children: [
              AppCard(
                margin: const EdgeInsets.only(bottom: 16),
                onTap: () => _about(context, d),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Expanded(child: Text('About me', style: TextStyle(fontWeight: FontWeight.w700))),
                        Icon(Icons.edit_outlined, size: 18, color: AppColors.primary),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(d.about.isEmpty ? 'Tell students about yourself (shown on your public profile).' : d.about,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, color: d.about.isEmpty ? AppColors.muted : AppColors.text)),
                    if (d.videoUrl.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Row(
                          children: [
                            const Icon(Icons.ondemand_video_rounded, size: 16, color: AppColors.primary),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(d.videoUrl,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12, color: AppColors.primary)),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const Text('Education is shown on your public instructor profile.',
                  style: TextStyle(color: AppColors.text, fontSize: 13)),
              const SizedBox(height: 12),
              if (d.educations.isEmpty)
                const EmptyState(
                  icon: Icons.school_outlined,
                  title: 'No education yet',
                  message: 'Add your degrees and certificates.',
                ),
              for (final e in d.educations)
                AppCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration:
                            BoxDecoration(color: AppColors.lightBlue, borderRadius: BorderRadius.circular(12)),
                        child: const Icon(Icons.school_rounded, color: AppColors.primary),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(e.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                            Text(e.institute, style: const TextStyle(fontSize: 13)),
                            Text([e.years, [e.city, e.country].where((x) => x.isNotEmpty).join(', ')]
                                .where((x) => x.isNotEmpty)
                                .join(' · '),
                                style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                            if (e.description.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(e.description, style: const TextStyle(fontSize: 12.5, color: AppColors.text)),
                              ),
                          ],
                        ),
                      ),
                      PopupMenuButton<String>(
                        onSelected: (v) async {
                          if (v == 'edit') {
                            _edit(context, e);
                          } else if (await confirmDialog(context, 'Remove education?', '"${e.title}" will be removed.',
                              confirm: 'Remove')) {
                            if (context.mounted && await runAction(context, () => _repo.deleteEducation(e.index))) {
                              InstructorController.instance.changed();
                            }
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'edit', child: Text('Edit')),
                          PopupMenuItem(value: 'remove', child: Text('Remove', style: TextStyle(color: AppColors.red))),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _about(BuildContext context, ResumeData d) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _AboutSheet(data: d),
    );
  }

  void _edit(BuildContext context, [Education? e]) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _EducationSheet(education: e),
    );
  }
}

class _AboutSheet extends StatefulWidget {
  final ResumeData data;
  const _AboutSheet({required this.data});

  @override
  State<_AboutSheet> createState() => _AboutSheetState();
}

class _AboutSheetState extends State<_AboutSheet> {
  late final _about = TextEditingController(text: widget.data.about);
  late final _video = TextEditingController(text: widget.data.videoUrl);
  bool _busy = false;
  Map<String, List<String>> _errors = const {};

  String? _err(String f) => (_errors[f]?.isNotEmpty ?? false) ? _errors[f]!.first : null;

  @override
  void dispose() {
    _about.dispose();
    _video.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final v = _video.text.trim();
    if (v.isNotEmpty && !v.startsWith('https://')) {
      setState(() => _errors = {
            'video_url': ['Enter a valid link starting with https://'],
          });
      return;
    }
    setState(() {
      _busy = true;
      _errors = const {};
    });
    try {
      final msg = await _repo.saveAbout(_about.text, v);
      InstructorController.instance.changed();
      if (!mounted) return;
      Navigator.pop(context);
      showSnack(context, msg);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _errors = e.errors);
        showSnack(context, e.message);
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('About me', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            LabeledField('About', controller: _about, maxLines: 6, hint: 'No links here', errorText: _err('about')),
            LabeledField('Intro video link',
                controller: _video,
                hint: 'https://youtube.com/…',
                keyboard: TextInputType.url,
                errorText: _err('video_url')),
            ElevatedButton(onPressed: _busy ? null : _save, child: const Text('Save')),
          ],
        ),
      ),
    );
  }
}

class _EducationSheet extends StatefulWidget {
  final Education? education;
  const _EducationSheet({this.education});

  @override
  State<_EducationSheet> createState() => _EducationSheetState();
}

class _EducationSheetState extends State<_EducationSheet> {
  late final _e = widget.education;
  late final _title = TextEditingController(text: _e?.title);
  late final _institute = TextEditingController(text: _e?.institute);
  late final _country = TextEditingController(text: _e?.country);
  late final _city = TextEditingController(text: _e?.city);
  late final _description = TextEditingController(text: _e?.description);
  late DateTime? _start = DateTime.tryParse(_e?.startDate ?? '');
  late DateTime? _end = DateTime.tryParse(_e?.endDate ?? '');
  late bool _ongoing = _e?.ongoing ?? false;
  bool _busy = false;
  Map<String, List<String>> _errors = const {};

  String? _err(String f) => (_errors[f]?.isNotEmpty ?? false) ? _errors[f]!.first : null;

  @override
  void dispose() {
    for (final t in [_title, _institute, _country, _city, _description]) {
      t.dispose();
    }
    super.dispose();
  }

  Future<DateTime?> _pick(DateTime? initial) => showDatePicker(
        context: context,
        initialDate: initial ?? DateTime.now(),
        firstDate: DateTime(1960),
        lastDate: DateTime(DateTime.now().year + 6, 12, 31),
        initialDatePickerMode: DatePickerMode.year,
      );

  Future<void> _save() async {
    final err = switch (null) {
      _ when _title.text.trim().isEmpty => 'Please enter the degree / title.',
      _ when _institute.text.trim().isEmpty => 'Please enter the institute.',
      _ when _country.text.trim().isEmpty || _city.text.trim().isEmpty => 'Please enter the country and city.',
      _ when _start == null => 'Please pick the start date.',
      _ when !_ongoing && _end != null && _end!.isBefore(_start!) => 'The end date must be after the start date.',
      _ => null,
    };
    if (err != null) {
      showSnack(context, err);
      return;
    }
    setState(() {
      _busy = true;
      _errors = const {};
    });
    try {
      final msg = await _repo.saveEducation(
        index: _e?.index,
        title: _title.text,
        institute: _institute.text,
        country: _country.text,
        city: _city.text,
        start: _start!,
        end: _ongoing ? null : _end,
        ongoing: _ongoing,
        description: _description.text,
      );
      InstructorController.instance.changed();
      if (!mounted) return;
      Navigator.pop(context);
      showSnack(context, msg);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _errors = e.errors);
        showSnack(context, e.message);
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _dateBox(String label, DateTime? value, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(12),
              child: InputDecorator(
                decoration: const InputDecoration(prefixIcon: Icon(Icons.calendar_today_rounded, size: 20)),
                child: Text(value == null ? 'Select' : dayText(value), maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(_e == null ? 'Add education' : 'Edit education',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            LabeledField('Degree / title *', controller: _title, errorText: _err('title')),
            LabeledField('Institute *', controller: _institute, errorText: _err('institute')),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: LabeledField('Country *', controller: _country, errorText: _err('country'))),
                const SizedBox(width: 12),
                Expanded(child: LabeledField('City *', controller: _city, errorText: _err('city'))),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: _dateBox('From *', _start, () async {
                    final d = await _pick(_start);
                    if (d != null) setState(() => _start = d);
                  }),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ongoing
                      ? const Padding(
                          padding: EdgeInsets.only(bottom: 14),
                          child: Text('To: Present', style: TextStyle(color: AppColors.text)),
                        )
                      : _dateBox('To', _end, () async {
                          final d = await _pick(_end ?? _start);
                          if (d != null) setState(() => _end = d);
                        }),
                ),
              ],
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _ongoing,
              onChanged: (v) => setState(() => _ongoing = v ?? false),
              title: const Text('I study here now'),
            ),
            LabeledField('Description', controller: _description, maxLines: 3, errorText: _err('description')),
            ElevatedButton(onPressed: _busy ? null : _save, child: const Text('Save')),
          ],
        ),
      ),
    );
  }
}

// =====================================================================
/// I17 – My blogs (only when the admin allows instructor blogs).
/// GET /api/v1/instructor/blogs
class MyBlogsView extends StatefulWidget {
  const MyBlogsView({super.key});

  @override
  State<MyBlogsView> createState() => _MyBlogsViewState();
}

class _MyBlogsViewState extends State<MyBlogsView> {
  List<IdTitle> _categories = const [];
  bool _off = false;

  Future<Paged<InstructorBlog>> _load(int page) async {
    try {
      final r = await _repo.blogs(page: page);
      if (mounted && page == 1) setState(() => _categories = r.categories);
      return r.page;
    } on ApiException catch (e) {
      if (e.code == 'blogs_off' && mounted) setState(() => _off = true);
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = InstructorController.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('My Blogs')),
      floatingActionButton: _off
          ? null
          : FloatingActionButton.extended(
              onPressed: () => context.go(AppRoutes.blogEditor, BlogEditorArgs(categories: _categories)),
              icon: const Icon(Icons.edit_rounded),
              label: const Text('New post'),
            ),
      body: _off
          ? const EmptyState(
              icon: Icons.article_outlined,
              title: 'Blogs are turned off',
              message: 'The admin has not allowed instructor blogs.',
            )
          : ListenableBuilder(
              listenable: c,
              builder: (context, _) => PagedList<InstructorBlog>(
                key: ValueKey(c.version),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                load: _load,
                header: const AppCard(
                  color: AppColors.lightBlue,
                  child: Text('New posts wait for admin approval before they are published.',
                      style: TextStyle(fontSize: 13)),
                ),
                empty: const EmptyState(
                  icon: Icons.article_outlined,
                  title: 'No posts yet',
                  message: 'Write your first article.',
                ),
                itemBuilder: (context, b) => AppCard(
                  padding: const EdgeInsets.all(10),
                  onTap: b.url != null ? () => openLink(context, b.url!) : null,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SizedBox(
                          width: 90,
                          height: 64,
                          child: NetImage(
                            b.thumbnail,
                            fallback: Container(
                              color: AppColors.lightBlue,
                              child: const Icon(Icons.article_rounded, color: AppColors.primary),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            StatusBadge(b.status),
                            const SizedBox(height: 4),
                            Text(b.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                            Text(
                                [b.category?.title, if (b.date != null) dayText(b.date!), '${b.views} views']
                                    .whereType<String>()
                                    .join(' · '),
                                style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
                          ],
                        ),
                      ),
                      PopupMenuButton<String>(
                        onSelected: (v) async {
                          if (v == 'edit') {
                            context.go(AppRoutes.blogEditor, BlogEditorArgs(blog: b, categories: _categories));
                          } else if (await confirmDialog(context, 'Delete post?', '"${b.title}" will be deleted.')) {
                            if (context.mounted && await runAction(context, () => _repo.deleteBlog(b.id))) {
                              InstructorController.instance.changed();
                            }
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'edit', child: Text('Edit')),
                          PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: AppColors.red))),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

/// I17 – Create / edit blog post.
class BlogEditorView extends StatelessWidget {
  final BlogEditorArgs? args;
  const BlogEditorView({super.key, this.args});

  @override
  Widget build(BuildContext context) {
    final a = args ?? const BlogEditorArgs();
    if (a.categories.isNotEmpty) return _BlogEditor(args: a);
    return ApiLoader<BlogsPage>(
      load: () => _repo.blogs(),
      refreshable: false,
      builder: (context, p) => _BlogEditor(args: BlogEditorArgs(blog: a.blog, categories: p.categories)),
    );
  }
}

class _BlogEditor extends StatefulWidget {
  final BlogEditorArgs args;
  const _BlogEditor({required this.args});

  @override
  State<_BlogEditor> createState() => _BlogEditorState();
}

class _BlogEditorState extends State<_BlogEditor> {
  late final _old = widget.args.blog;
  late final _title = TextEditingController(text: _old?.title);
  late final _content = TextEditingController(text: _old?.description);
  final _metaTitle = TextEditingController();
  final _metaDesc = TextEditingController();
  final _keyword = TextEditingController();
  late int? _category = _old?.category?.id;
  late final List<String> _keywords = List.of(_old?.keywords ?? const []);
  UploadFile? _thumb;
  UploadFile? _banner;
  bool _busy = false;
  Map<String, List<String>> _errors = const {};

  String? _err(String f) => (_errors[f]?.isNotEmpty ?? false) ? _errors[f]!.first : null;

  @override
  void dispose() {
    for (final t in [_title, _content, _metaTitle, _metaDesc, _keyword]) {
      t.dispose();
    }
    super.dispose();
  }

  void _addKeyword(String v) {
    final k = v.replaceAll(',', ' ').trim();
    if (k.isEmpty || _keywords.contains(k)) return;
    setState(() => _keywords.add(k));
    _keyword.clear();
  }

  Future<void> _save() async {
    final err = switch (null) {
      _ when _title.text.trim().isEmpty => 'Please enter the title.',
      _ when _category == null => 'Please choose a category.',
      _ when _content.text.trim().isEmpty => 'Please write the content.',
      _ => null,
    };
    if (err != null) {
      showSnack(context, err);
      return;
    }
    if (_keyword.text.trim().isNotEmpty) _addKeyword(_keyword.text);
    setState(() {
      _busy = true;
      _errors = const {};
    });
    try {
      final msg = await _repo.saveBlog(
        id: _old?.id,
        title: _title.text,
        categoryId: _category!,
        description: _content.text,
        keywords: _keywords,
        metaTitle: _metaTitle.text,
        metaDescription: _metaDesc.text,
        thumbnail: _thumb,
        banner: _banner,
      );
      InstructorController.instance.changed();
      if (!mounted) return;
      Navigator.pop(context);
      showSnack(context, msg);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _errors = e.errors);
        showSnack(context, e.message);
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_old == null ? 'New Post' : 'Edit Post')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          LabeledField('Title *', controller: _title, errorText: _err('title')),
          PickField<int>('Category *',
              value: _category,
              items: [for (final c in widget.args.categories) (c.id, c.title)],
              errorText: _err('category_id'),
              onChanged: (v) => setState(() => _category = v)),
          UploadBox(
            title: 'Picture',
            hint: _old?.thumbnail != null ? 'A picture is saved · pick to change' : 'JPG, PNG or WEBP · shown on the blog list',
            fileName: _thumb == null ? null : UploadPicker.label(_thumb!),
            icon: Icons.image_outlined,
            onTap: () async {
              final f = await UploadPicker.pick(context, types: const ['jpg', 'jpeg', 'png', 'webp'], maxKb: 5120);
              if (f != null) setState(() => _thumb = f);
            },
          ),
          UploadBox(
            title: 'Banner',
            hint: _old?.banner != null ? 'A banner is saved · pick to change' : 'Wide picture on top of the post',
            fileName: _banner == null ? null : UploadPicker.label(_banner!),
            icon: Icons.panorama_outlined,
            onTap: () async {
              final f = await UploadPicker.pick(context, types: const ['jpg', 'jpeg', 'png', 'webp'], maxKb: 5120);
              if (f != null) setState(() => _banner = f);
            },
          ),
          LabeledField('Content *',
              controller: _content,
              maxLines: 10,
              hint: 'Leave an empty line between paragraphs',
              errorText: _err('description')),
          const Text('Keywords', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final k in _keywords) InputChip(label: Text(k), onDeleted: () => setState(() => _keywords.remove(k))),
            ],
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _keyword,
            decoration: const InputDecoration(hintText: 'Type a keyword and press enter'),
            onSubmitted: _addKeyword,
          ),
          const SectionHeader('SEO', padding: EdgeInsets.fromLTRB(0, 20, 0, 8)),
          LabeledField('Meta title', controller: _metaTitle, errorText: _err('meta_title')),
          LabeledField('Meta description', controller: _metaDesc, maxLines: 3, errorText: _err('meta_description')),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: ElevatedButton(
          onPressed: _busy ? null : _save,
          child: _busy
              ? const SizedBox(
                  height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
              : Text(_old == null ? 'Submit for approval' : 'Save changes'),
        ),
      ),
    );
  }
}

// =====================================================================
/// Instructor shell – "More" tab: every instructor module that is not a
/// bottom tab (documentation section 4.1).
class InstructorMoreView extends StatelessWidget {
  const InstructorMoreView({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = AuthController.instance;
    return ListenableBuilder(
      listenable: Listenable.merge([auth, NotificationController.instance]),
      builder: (context, _) {
        final user = auth.user;
        return Scaffold(
          appBar: AppBar(automaticallyImplyLeading: false, title: const Text('More')),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              if (user != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: AppCard(
                    child: Row(
                      children: [
                        UserAvatar(user.name, size: 56, photo: user.photo),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(user.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                              Text(user.email, style: const TextStyle(fontSize: 12.5, color: AppColors.text)),
                              const SizedBox(height: 4),
                              StatusBadge(user.roleLabel, color: AppColors.purple),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () => context.go(AppRoutes.instructorProfile,
                              InstructorModel.fromJson({'id': user.id, 'name': user.name, 'photo': user.photo})),
                          child: const Text('Public\nprofile', textAlign: TextAlign.center),
                        ),
                      ],
                    ),
                  ),
                ),
              _Group('Teaching', [
                MenuTile(icon: Icons.quiz_rounded, title: 'Assessments', color: AppColors.purple, onTap: () => context.go(AppRoutes.assessments)),
                MenuTile(icon: Icons.bar_chart_rounded, title: 'Sales Report', color: AppColors.green, onTap: () => context.go(AppRoutes.salesReport)),
                MenuTile(icon: Icons.view_list_rounded, title: 'Curriculum', onTap: () => context.go(AppRoutes.curriculum)),
              ]),
              _Group('Community', [
                MenuTile(icon: Icons.people_alt_rounded, title: 'Enrolled Students', onTap: () => context.go(AppRoutes.enrolledStudents)),
                if (FeatureFlags.chat) MenuTile(icon: Icons.chat_rounded, title: 'Messages', onTap: () => context.go(AppRoutes.messages)),
                MenuTile(
                  icon: Icons.notifications_rounded,
                  title: 'Notifications',
                  color: AppColors.orange,
                  badge: NotificationController.instance.unreadCount > 0
                      ? '${NotificationController.instance.unreadCount}'
                      : null,
                  onTap: () => context.go(AppRoutes.notifications),
                ),
                if (FeatureFlags.chat) MenuTile(icon: Icons.support_agent_rounded, title: 'Support Tickets', onTap: () => context.go(AppRoutes.support)),
              ]),
              _Group('Earnings', [
                MenuTile(icon: Icons.wallet_rounded, title: 'Payout Settings', subtitle: 'Crypto wallets for withdrawals', color: AppColors.green, onTap: () => context.go(AppRoutes.payoutSettings)),
              ]),
              _Group('Settings', [
                MenuTile(icon: Icons.manage_accounts_rounded, title: 'Profile Settings', onTap: () => context.go(AppRoutes.profileSettings)),
                MenuTile(icon: Icons.school_rounded, title: 'Resume', color: AppColors.navy, onTap: () => context.go(AppRoutes.resume)),
                MenuTile(icon: Icons.article_rounded, title: 'My Blogs', color: AppColors.purple, onTap: () => context.go(AppRoutes.myBlogs)),
                MenuTile(icon: Icons.settings_rounded, title: 'App Settings', color: AppColors.text, onTap: () => context.go(AppRoutes.settings)),
              ]),
              _Group('Website', [
                MenuTile(icon: Icons.menu_book_rounded, title: 'Browse Courses', onTap: () => context.go(AppRoutes.courseList)),
                if (FeatureFlags.examSales) MenuTile(icon: Icons.confirmation_number_rounded, title: 'Exam Vouchers', onTap: () => context.go(AppRoutes.vendors)),
                MenuTile(icon: Icons.newspaper_rounded, title: 'Blog', onTap: () => context.go(AppRoutes.blogs)),
                MenuTile(icon: Icons.help_center_rounded, title: 'Help Center', onTap: () => context.go(AppRoutes.helpCenter)),
              ]),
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
        );
      },
    );
  }
}

class _Group extends StatelessWidget {
  final String title;
  final List<Widget> items;
  const _Group(this.title, this.items);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 0, 8),
            child: Text(title.toUpperCase(),
                style: const TextStyle(
                    fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w600, letterSpacing: 0.8)),
          ),
          AppCard(padding: const EdgeInsets.symmetric(vertical: 4), child: Column(children: items)),
        ],
      ),
    );
  }
}
