import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../controllers/instructor_controller.dart';
import '../../core/network/api_client.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../data/repositories/instructor_repository.dart';
import '../../models/account_models.dart';
import '../../models/catalog_models.dart';
import '../../models/course_model.dart';
import '../../models/instructor_models.dart';
import '../widgets/async_views.dart';
import '../widgets/common_widgets.dart';
import '../widgets/upload_picker.dart';
import 'instructor_widgets.dart';

final _repo = InstructorRepository.instance;

/// Rebuilds [builder] with a new key after a change elsewhere in the panel
/// (InstructorController.changed), so the lists below load again.
class _OnChange extends StatelessWidget {
  final Widget Function(BuildContext context, int version) builder;
  const _OnChange({required this.builder});

  @override
  Widget build(BuildContext context) {
    final c = InstructorController.instance;
    return ListenableBuilder(listenable: c, builder: (context, _) => builder(context, c.version));
  }
}

Widget _thumb(String url, {double width = 112, double radius = 10}) => ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: width,
        height: width * 2 / 3,
        child: NetImage(
          url,
          fallback: Container(
            color: AppColors.lightBlue,
            child: const Icon(Icons.image_outlined, color: AppColors.primary),
          ),
        ),
      ),
    );

// =====================================================================
/// I02 – My courses (manage). GET /api/v1/instructor/courses
class ManageCoursesView extends StatefulWidget {
  final bool asTab;
  const ManageCoursesView({super.key, this.asTab = false});

  @override
  State<ManageCoursesView> createState() => _ManageCoursesViewState();
}

class _ManageCoursesViewState extends State<ManageCoursesView> {
  static const _statuses = ['active', 'pending', 'draft', 'private', 'upcoming', 'inactive'];
  static const _statusText = {
    'active': 'Active',
    'pending': 'In review',
    'draft': 'Draft',
    'private': 'Private',
    'upcoming': 'Upcoming',
    'inactive': 'Inactive',
  };

  final _search = TextEditingController();
  Timer? _debounce;
  String _query = '';
  int? _category;
  String? _status;
  String _price = 'all';
  CourseCounts _counts = const CourseCounts();
  int _total = 0;
  List<IdTitle> _categories = const [];

  bool get _filtered => _category != null || _status != null || _price != 'all';

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<Paged<InstructorCourse>> _load(int page) async {
    final r = await _repo.courses(
      page: page,
      status: _status,
      price: _price == 'all' ? null : _price,
      category: _category,
      search: _query,
    );
    if (mounted && page == 1) {
      setState(() {
        _counts = r.counts;
        _total = r.page.total;
      });
    }
    return r.page;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.asTab,
        title: const Text('My Courses'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go(AppRoutes.courseWizard),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Create course'),
      ),
      body: _OnChange(
        builder: (context, v) => PagedList<InstructorCourse>(
          key: ValueKey('$v|$_query|$_category|$_status|$_price'),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
          load: _load,
          header: _header(),
          empty: const EmptyState(
            icon: Icons.video_library_outlined,
            title: 'No courses found',
            message: 'Change the filters or create a new course.',
          ),
          itemBuilder: (context, c) => _courseCard(context, c),
        ),
      ),
    );
  }

  Widget _header() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            // grows with the system font size
            height: 24 + MediaQuery.textScalerOf(context).scale(60),
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _counter('Active', _counts['active'], AppColors.green),
                _counter('In review', _counts['pending'], AppColors.orange),
                _counter('Draft', _counts['draft'], AppColors.purple),
                _counter('Paid', _counts['paid'], AppColors.primary),
                _counter('Free', _counts['free'], AppColors.navy),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onChanged: (v) {
                    _debounce?.cancel();
                    _debounce = Timer(const Duration(milliseconds: 500), () {
                      if (mounted && v.trim() != _query) setState(() => _query = v.trim());
                    });
                  },
                  onSubmitted: (v) => setState(() => _query = v.trim()),
                  decoration: const InputDecoration(
                    hintText: 'Search my courses',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: 'Filters',
                onPressed: _openFilters,
                icon: Badge(isLabelVisible: _filtered, smallSize: 8, child: const Icon(Icons.tune_rounded)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text('$_total courses', style: const TextStyle(color: AppColors.text, fontSize: 13)),
          const SizedBox(height: 8),
        ],
      );

  Widget _counter(String label, int count, Color color) => Container(
        width: 96,
        margin: const EdgeInsets.only(right: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('$count', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: color)),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: AppColors.text)),
          ],
        ),
      );

  Widget _courseCard(BuildContext context, InstructorCourse course) {
    return AppCard(
      padding: const EdgeInsets.all(10),
      onTap: () => context.go(AppRoutes.courseWizard, course.id),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _thumb(course.thumbnail),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(child: StatusBadge(course.statusLabel)),
                    const Spacer(),
                    SizedBox(
                      height: 28,
                      width: 28,
                      child: PopupMenuButton<String>(
                        padding: EdgeInsets.zero,
                        icon: const Icon(Icons.more_vert_rounded, size: 20),
                        onSelected: (v) => _action(context, course, v),
                        itemBuilder: (_) => [
                          const PopupMenuItem(value: 'edit', child: Text('Edit')),
                          const PopupMenuItem(value: 'curriculum', child: Text('Curriculum')),
                          const PopupMenuItem(value: 'duplicate', child: Text('Duplicate')),
                          if (course.status == 'active')
                            const PopupMenuItem(value: 'site', child: Text('View on site')),
                          const PopupMenuItem(
                              value: 'delete', child: Text('Delete', style: TextStyle(color: AppColors.red))),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(course.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                if (course.category != null)
                  Text(course.category!.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Flexible(
                      child: Text(course.priceText,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary)),
                    ),
                    const Spacer(),
                    const Icon(Icons.people_alt_outlined, size: 14, color: AppColors.muted),
                    Text(' ${course.students}', style: const TextStyle(fontSize: 12)),
                    const SizedBox(width: 10),
                    const Icon(Icons.play_lesson_outlined, size: 14, color: AppColors.muted),
                    Text(' ${course.lessons}', style: const TextStyle(fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _action(BuildContext context, InstructorCourse course, String v) async {
    final c = InstructorController.instance;
    switch (v) {
      case 'edit':
        context.go(AppRoutes.courseWizard, course.id);
      case 'curriculum':
        context.go(AppRoutes.curriculum, IdTitle(course.id, course.title));
      case 'duplicate':
        if (await runAction(context, () => _repo.duplicate(course.id))) c.changed();
      case 'site':
        context.go(AppRoutes.courseDetails, CourseModel.fromJson(course.catalogJson));
      case 'delete':
        if (await confirmDialog(
            context, 'Delete course?', '"${course.title}" and its sections, lessons and quizzes will be deleted.')) {
          if (context.mounted && await runAction(context, () => _repo.deleteCourse(course.id))) c.changed();
        }
    }
  }

  Future<void> _openFilters() async {
    if (_categories.isEmpty) {
      try {
        final f = await _repo.courseForm();
        _categories = f.flatCategories;
      } catch (_) {
        // the filter still works without categories
      }
      if (!mounted) return;
    }
    int? category = _category;
    String? status = _status;
    String price = _price;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Filters', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              PickField<int>('Category',
                  value: category,
                  hint: 'All categories',
                  items: [for (final c in _categories) (c.id, c.title)],
                  onChanged: (v) => setSheet(() => category = v)),
              const Text('Status', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final s in _statuses)
                    ChoiceChip(
                      label: Text(_statusText[s]!),
                      selected: status == s,
                      onSelected: (on) => setSheet(() => status = on ? s : null),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              const Text('Price', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500)),
              const SizedBox(height: 6),
              SegmentedButton<String>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 'all', label: Text('All')),
                  ButtonSegment(value: 'free', label: Text('Free')),
                  ButtonSegment(value: 'paid', label: Text('Paid')),
                ],
                selected: {price},
                onSelectionChanged: (s) => setSheet(() => price = s.first),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _category = null;
                          _status = null;
                          _price = 'all';
                        });
                        Navigator.pop(ctx);
                      },
                      child: const Text('Reset'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _category = category;
                          _status = status;
                          _price = price;
                        });
                        Navigator.pop(ctx);
                      },
                      child: const Text('Apply'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =====================================================================
/// I03 – Create / edit course wizard. [courseId] null = new course.
/// Basic and Media save the course (a new one as a draft); Curriculum edits
/// sections / lessons live; Publish sets draft / private / send for review.
class CourseWizardView extends StatelessWidget {
  final int? courseId;
  const CourseWizardView({super.key, this.courseId});

  Future<(CourseFormData, CourseDetail?)> _load() async {
    final form = _repo.courseForm();
    final course = courseId == null ? Future<CourseDetail?>.value() : _repo.course(courseId!);
    return (await form, await course);
  }

  @override
  Widget build(BuildContext context) {
    return ApiLoader<(CourseFormData, CourseDetail?)>(
      load: _load,
      refreshable: false,
      builder: (context, d) => _CourseWizard(form: d.$1, detail: d.$2),
    );
  }
}

class _CourseWizard extends StatefulWidget {
  final CourseFormData form;
  final CourseDetail? detail;
  const _CourseWizard({required this.form, this.detail});

  @override
  State<_CourseWizard> createState() => _CourseWizardState();
}

class _CourseWizardState extends State<_CourseWizard> {
  static const _steps = ['Basic', 'Media', 'Curriculum', 'Publish'];

  late CourseDetail? _detail = widget.detail;
  late final CourseDraft _d = _detail == null ? CourseDraft() : CourseDraft.from(_detail!);
  int _step = 0;
  bool _busy = false;
  Map<String, List<String>> _errors = const {};
  UploadFile? _thumbFile;
  UploadFile? _bannerFile;
  late String _publish = switch (_detail?.row.status) {
    'private' => 'private',
    'pending' => 'pending',
    _ => 'draft',
  };

  late final _title = TextEditingController(text: _d.title);
  late final _subtitle = TextEditingController(text: _d.subTitle);
  late final _short = TextEditingController(text: _d.shortDescription);
  late final _price = TextEditingController(text: _d.price);
  late final _discountPrice = TextEditingController(text: _d.discountedPrice);
  late final _description = TextEditingController(text: _d.description);
  late final _preview = TextEditingController(text: _d.previewLink);
  late final _metaTitle = TextEditingController(text: _d.metaTitle);
  late final _metaDesc = TextEditingController(text: _d.metaDescription);
  late final _months = TextEditingController(text: _d.expiryMonths);
  late final _minPercent = TextEditingController(text: _d.minimumPercentage);
  late final _minDuration = TextEditingController(text: _d.minimumDuration);
  late final _lockedMsg = TextEditingController(text: _d.lockedMessage);
  late bool _limited = _d.expiryMonths.isNotEmpty;

  int? get _id => _detail?.id;
  bool get _editing => widget.detail != null;
  bool get _active => _detail?.row.status == 'active';

  String? _err(String field) {
    final l = _errors[field];
    return l == null || l.isEmpty ? null : l.first;
  }

  @override
  void dispose() {
    for (final t in [
      _title, _subtitle, _short, _price, _discountPrice, _description, _preview, _metaTitle, _metaDesc, _months,
      _minPercent, _minDuration, _lockedMsg,
    ]) {
      t.dispose();
    }
    super.dispose();
  }

  void _collect() {
    _d
      ..title = _title.text
      ..subTitle = _subtitle.text
      ..shortDescription = _short.text
      ..price = _price.text
      ..discountedPrice = _discountPrice.text
      ..description = _description.text
      ..previewLink = _preview.text
      ..metaTitle = _metaTitle.text
      ..metaDescription = _metaDesc.text
      ..expiryMonths = _limited ? _months.text : ''
      ..minimumPercentage = _minPercent.text
      ..minimumDuration = _minDuration.text
      ..lockedMessage = _lockedMsg.text;
  }

  String? _validate() {
    if (_step == 0) {
      if (_d.title.trim().isEmpty) return 'Course title is required.';
      if (_d.categoryId == null) return 'Please choose a category.';
      if (_d.level == null) return 'Please choose a level.';
      if (_d.language == null) return 'Please choose a language.';
      final price = double.tryParse(_d.price.trim()) ?? 0;
      if (_d.paid && price < 1) return 'Please enter the course price.';
      if (_d.paid && _d.discount) {
        final disc = double.tryParse(_d.discountedPrice.trim()) ?? 0;
        if (disc < 1 || disc >= price) return 'The discounted price must be less than the price.';
      }
      if (_limited && (int.tryParse(_d.expiryMonths.trim()) ?? 0) < 1) {
        return 'Enter the access months (or turn limited access off).';
      }
      if (_d.drip && _d.dripRule == 'duration' && !InstructorController.validDuration(_d.minimumDuration)) {
        return 'Minimum duration must be hh:mm:ss.';
      }
    }
    if (_step == 1 && _d.previewLink.trim().isNotEmpty && !_d.previewLink.trim().startsWith('http')) {
      return 'The preview link must start with https://';
    }
    return null;
  }

  Future<void> _next() async {
    _collect();
    final err = _validate();
    if (err != null) {
      showSnack(context, err);
      return;
    }
    if (_step == 2) {
      if (_id != null) setState(() => _step++);
      return;
    }
    setState(() {
      _busy = true;
      _errors = const {};
    });
    try {
      if (_step == 3) {
        final msg = await _repo.setStatus(_id!, _publish);
        InstructorController.instance.changed();
        if (!mounted) return;
        showSnack(context, msg);
        Navigator.pop(context);
        return;
      }
      final (saved, msg) = await _repo.saveCourse(_d, id: _id, thumbnail: _thumbFile, banner: _bannerFile);
      InstructorController.instance.changed();
      if (!mounted) return;
      setState(() {
        _detail = saved;
        _thumbFile = null;
        _bannerFile = null;
        _step++;
      });
      showSnack(context, msg.isEmpty ? 'Saved' : msg);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errors = e.errors);
      // a field of the first step: show it there
      const basic = ['title', 'category_id', 'level', 'language', 'price', 'discounted_price', 'expiry_months'];
      if (_step == 1 && e.errors.keys.any(basic.contains)) setState(() => _step = 0);
      showSnack(context, e.message);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Edit Course' : 'Create Course')),
      body: Column(
        children: [
          _stepper(),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: switch (_step) {
                0 => _basic(),
                1 => _media(),
                2 => [
                    const Text('Add sections and lessons. Drag the handle to change the order.',
                        style: TextStyle(color: AppColors.text, fontSize: 13)),
                    const SizedBox(height: 12),
                    CurriculumEditor(courseId: _id!, embedded: true, documentTypes: widget.form.documentTypes),
                  ],
                _ => _publishStep(),
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: Row(
          children: [
            if (_step > 0) ...[
              Expanded(
                child: OutlinedButton(
                  onPressed: _busy ? null : () => setState(() => _step--),
                  child: const Text('Back'),
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: _busy ? null : _next,
                child: _busy
                    ? const SizedBox(
                        height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                    : Text(_step == _steps.length - 1
                        ? 'Save'
                        : _step == 2
                            ? 'Continue'
                            : 'Save & Continue'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepper() => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Row(
          children: [
            for (var i = 0; i < _steps.length; i++) ...[
              InkWell(
                // a saved course can jump to any step
                onTap: !_busy && i != _step && (i < _step || _id != null) ? () => setState(() => _step = i) : null,
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: i <= _step ? AppColors.primary : AppColors.lightBlue,
                      child: i < _step
                          ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                          : Text('${i + 1}',
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: i == _step ? Colors.white : AppColors.primary)),
                    ),
                    const SizedBox(height: 4),
                    Text(_steps[i],
                        style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: i == _step ? FontWeight.w600 : FontWeight.w400,
                            color: i == _step ? AppColors.dark : AppColors.muted)),
                  ],
                ),
              ),
              if (i < _steps.length - 1)
                Expanded(
                  child: Container(
                    height: 2,
                    margin: const EdgeInsets.only(bottom: 18),
                    color: i < _step ? AppColors.primary : AppColors.border,
                  ),
                ),
            ],
          ],
        ),
      );

  List<Widget> _basic() => [
        LabeledField('Title *',
            controller: _title, hint: 'e.g. CompTIA Security+ (SY0-701)', errorText: _err('title')),
        LabeledField('Subtitle', controller: _subtitle, errorText: _err('sub_title')),
        PickField<int>('Category *',
            value: _d.categoryId,
            items: [for (final c in widget.form.flatCategories) (c.id, c.title)],
            errorText: _err('category_id'),
            onChanged: (v) => setState(() => _d.categoryId = v)),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: PickField<String>('Level *',
                  value: _d.level,
                  items: [for (final l in widget.form.levels) (l.value, l.label)],
                  errorText: _err('level'),
                  onChanged: (v) => setState(() => _d.level = v)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: PickField<String>('Language *',
                  value: _d.language,
                  items: [for (final l in widget.form.languages) (l.value, l.label)],
                  errorText: _err('language'),
                  onChanged: (v) => setState(() => _d.language = v)),
            ),
          ],
        ),
        LabeledField('Short description', controller: _short, maxLines: 3, errorText: _err('short_description')),
        AppCard(
          margin: const EdgeInsets.only(bottom: 14),
          child: Column(
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Free course'),
                value: !_d.paid,
                onChanged: (v) => setState(() => _d.paid = !v),
              ),
              if (_d.paid) ...[
                LabeledField('Price (USD) *',
                    controller: _price,
                    keyboard: const TextInputType.numberWithOptions(decimal: true),
                    errorText: _err('price'),
                    prefix: const Icon(Icons.attach_money_rounded)),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Discount'),
                  value: _d.discount,
                  onChanged: (v) => setState(() => _d.discount = v),
                ),
                if (_d.discount)
                  LabeledField('Discounted price (USD)',
                      controller: _discountPrice,
                      keyboard: const TextInputType.numberWithOptions(decimal: true),
                      errorText: _err('discounted_price'),
                      prefix: const Icon(Icons.attach_money_rounded)),
              ],
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Limited access'),
                subtitle: const Text('Off = lifetime access'),
                value: _limited,
                onChanged: (v) => setState(() => _limited = v),
              ),
              if (_limited)
                LabeledField('Access (months)',
                    controller: _months, keyboard: TextInputType.number, errorText: _err('expiry_months')),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Drip content'),
                subtitle: const Text('Lessons unlock one after another'),
                value: _d.drip,
                onChanged: (v) => setState(() => _d.drip = v),
              ),
            ],
          ),
        ),
        if (_d.drip) _dripRules(),
        _RepeatableList('Requirements', _d.requirements),
        _RepeatableList('What students will learn (outcomes)', _d.outcomes),
        _RepeatableList('Who this course is for', _d.audience),
        _RepeatableList('This course includes', _d.includes),
      ];

  Widget _dripRules() => AppCard(
        margin: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Drip-content rules', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            PickField<String>('The next lesson unlocks after',
                value: _d.dripRule,
                items: const [('percentage', 'Watching a part (%)'), ('duration', 'Watching a minimum time')],
                onChanged: (v) => setState(() => _d.dripRule = v ?? 'percentage')),
            if (_d.dripRule == 'percentage')
              LabeledField('Minimum %',
                  controller: _minPercent, keyboard: TextInputType.number, errorText: _err('minimum_percentage'))
            else
              LabeledField('Minimum time (hh:mm:ss)',
                  controller: _minDuration, hint: '00:05:00', errorText: _err('minimum_duration')),
            LabeledField('Locked message', controller: _lockedMsg, maxLines: 2),
          ],
        ),
      );

  Future<void> _pickThumb() async {
    final f = await UploadPicker.pick(context, types: const ['jpg', 'jpeg', 'png'], maxKb: 5120);
    if (f != null) setState(() => _thumbFile = f);
  }

  Future<void> _pickBanner() async {
    final f = await UploadPicker.pick(context, types: const ['jpg', 'jpeg', 'png', 'webp'], maxKb: 5120);
    if (f != null) setState(() => _bannerFile = f);
  }

  List<Widget> _media() {
    final w = widget.form.thumbWidth, h = widget.form.thumbHeight;
    final row = _detail?.row;
    return [
      if (row != null && (_detail?.hasThumbnail ?? false) && _thumbFile == null) ...[
        Center(child: _thumb(row.thumbnail, width: 240, radius: 14)),
        const SizedBox(height: 10),
      ],
      UploadBox(
        title: 'Thumbnail',
        hint: 'Exactly $w×$h px · JPG or PNG',
        fileName: _thumbFile == null ? null : UploadPicker.label(_thumbFile!),
        icon: Icons.image_outlined,
        onTap: _pickThumb,
      ),
      if (_err('thumbnail') != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(_err('thumbnail')!, style: const TextStyle(color: AppColors.red, fontSize: 12.5)),
        ),
      UploadBox(
        title: 'Banner',
        hint: _detail?.banner == null ? 'Wide picture shown on the course page' : 'A banner is saved · pick to change',
        fileName: _bannerFile == null ? null : UploadPicker.label(_bannerFile!),
        icon: Icons.panorama_outlined,
        onTap: _pickBanner,
      ),
      LabeledField('Preview video (link)',
          controller: _preview,
          hint: 'https://youtube.com/…',
          keyboard: TextInputType.url,
          errorText: _err('preview_link')),
      LabeledField('Full description',
          controller: _description,
          maxLines: 8,
          hint: 'Paragraphs are kept; leave an empty line between them',
          errorText: _err('description')),
      const SectionHeader('SEO', padding: EdgeInsets.fromLTRB(0, 8, 0, 8)),
      LabeledField('Meta title', controller: _metaTitle, errorText: _err('meta_title')),
      LabeledField('Meta description', controller: _metaDesc, maxLines: 3, errorText: _err('meta_description')),
    ];
  }

  List<Widget> _publishStep() => [
        const Text('Who can see this course?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(
            _active
                ? 'This course is active (published by the admin). You can take it offline as a draft or make it private.'
                : 'Only the admin can make a course active. After approval it shows in the catalogue and you get a notification.',
            style: const TextStyle(color: AppColors.text, fontSize: 13)),
        const SizedBox(height: 12),
        RadioGroup<String>(
          groupValue: _publish,
          onChanged: (v) => setState(() => _publish = v!),
          child: Column(
            children: [
              for (final (s, title, sub, icon) in [
                ('private', 'Private', 'Only you can see it', Icons.lock_outline_rounded),
                ('draft', 'Draft', 'Keep working on it later', Icons.edit_note_rounded),
                if (!_active) ('pending', 'Submit for review', 'The admin checks and approves it', Icons.send_rounded),
              ])
                AppCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: EdgeInsets.zero,
                  color: _publish == s ? AppColors.lightBlue : null,
                  onTap: () => setState(() => _publish = s),
                  child: RadioListTile<String>(
                    value: s,
                    secondary: Icon(icon, color: AppColors.primary),
                    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(sub),
                  ),
                ),
            ],
          ),
        ),
      ];
}

/// Editable list of short lines (requirements, outcomes, ...).
class _RepeatableList extends StatefulWidget {
  final String label;
  final List<String> items;
  const _RepeatableList(this.label, this.items);

  @override
  State<_RepeatableList> createState() => _RepeatableListState();
}

class _RepeatableListState extends State<_RepeatableList> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _add() {
    if (_ctrl.text.trim().isEmpty) return;
    setState(() => widget.items.add(_ctrl.text.trim()));
    _ctrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.label, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500)),
          const SizedBox(height: 6),
          for (var i = 0; i < widget.items.length; i++)
            Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.only(left: 12),
              decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(10)),
              child: Row(
                children: [
                  const Icon(Icons.check_rounded, size: 16, color: AppColors.green),
                  const SizedBox(width: 8),
                  Expanded(child: Text(widget.items[i], style: const TextStyle(fontSize: 13))),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () => setState(() => widget.items.removeAt(i)),
                  ),
                ],
              ),
            ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  onSubmitted: (_) => _add(),
                  decoration: const InputDecoration(hintText: 'Add a line'),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(tooltip: 'Add', onPressed: _add, icon: const Icon(Icons.add_rounded)),
            ],
          ),
        ],
      ),
    );
  }
}

// =====================================================================
/// I04 – Curriculum (sections & lessons) of one course. Without a course (from
/// the More menu) it first asks which course.
class CurriculumView extends StatelessWidget {
  final IdTitle? course;
  const CurriculumView({super.key, this.course});

  @override
  Widget build(BuildContext context) {
    final c = course;
    if (c == null) return const _CoursePicker();
    return Scaffold(
      appBar: AppBar(title: const Text('Curriculum')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => CurriculumEditor.addSection(context, c.id),
        icon: const Icon(Icons.playlist_add_rounded),
        label: const Text('Add section'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
        children: [
          Text('${c.title} · drag the handle to change the order',
              style: const TextStyle(color: AppColors.text, fontSize: 13)),
          const SizedBox(height: 12),
          CurriculumEditor(courseId: c.id),
        ],
      ),
    );
  }
}

/// "Which course?" list before the curriculum.
class _CoursePicker extends StatelessWidget {
  const _CoursePicker();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Curriculum')),
      body: PagedList<InstructorCourse>(
        load: (page) async => (await _repo.courses(page: page)).page,
        header: const Padding(
          padding: EdgeInsets.only(bottom: 4),
          child: Text('Choose a course to edit its sections and lessons.', style: TextStyle(color: AppColors.text)),
        ),
        empty: EmptyState(
          icon: Icons.video_library_outlined,
          title: 'No courses yet',
          message: 'Create a course first.',
          action: 'Create course',
          onAction: () => context.go(AppRoutes.courseWizard),
        ),
        itemBuilder: (context, c) => AppCard(
          padding: const EdgeInsets.all(10),
          onTap: () => Navigator.of(context)
              .pushReplacementNamed(AppRoutes.curriculum, arguments: IdTitle(c.id, c.title)),
          child: Row(
            children: [
              _thumb(c.thumbnail, width: 72, radius: 8),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text('${c.sections} sections · ${c.lessons} lessons',
                        style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sections and lessons with drag-to-sort (I04 and step 3 of I03). Every change
/// goes to the server at once.
class CurriculumEditor extends StatefulWidget {
  final int courseId;
  final bool embedded;
  final List<String> documentTypes;
  const CurriculumEditor({
    super.key,
    required this.courseId,
    this.embedded = false,
    this.documentTypes = const ['pdf', 'doc', 'docx', 'ppt', 'pptx'],
  });

  static Future<void> addSection(BuildContext context, int courseId) async {
    final t = await askText(context, 'Add section', hint: 'Section title');
    if (t == null || !context.mounted) return;
    if (t.trim().isEmpty) {
      showSnack(context, 'Please enter a section title.');
      return;
    }
    if (await runAction(context, () => _repo.addSection(courseId, t))) InstructorController.instance.changed();
  }

  @override
  State<CurriculumEditor> createState() => _CurriculumEditorState();
}

class _CurriculumEditorState extends State<CurriculumEditor> {
  final _c = InstructorController.instance;
  Curriculum? _data;
  Object? _error;
  late int _version = _c.version;

  @override
  void initState() {
    super.initState();
    _c.addListener(_onChange);
    _load();
  }

  @override
  void dispose() {
    _c.removeListener(_onChange);
    super.dispose();
  }

  void _onChange() {
    if (_c.version != _version) {
      _version = _c.version;
      _load();
    } else if (mounted) {
      setState(() {}); // upload progress list
    }
  }

  Future<void> _load() async {
    try {
      final d = await _repo.curriculum(widget.courseId);
      if (mounted) {
        setState(() {
          _data = d;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _sortSections(int oldIndex, int newIndex) async {
    final list = _data!.sections;
    setState(() => list.insert(newIndex, list.removeAt(oldIndex)));
    try {
      await _repo.sortSections(widget.courseId, [for (final s in list) s.id]);
    } catch (e) {
      if (mounted) showError(context, e);
      _load();
    }
  }

  Future<void> _sortLessons(CurriculumSection s, int oldIndex, int newIndex) async {
    setState(() => s.lessons.insert(newIndex, s.lessons.removeAt(oldIndex)));
    try {
      await _repo.sortLessons(s.id, [for (final l in s.lessons) l.id]);
    } catch (e) {
      if (mounted) showError(context, e);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    final uploads = _c.uploadsOf(widget.courseId);
    if (d == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: _error == null
            ? const Center(child: CircularProgressIndicator())
            : ErrorView.of(_error!, onRetry: _load),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (uploads.isNotEmpty) _UploadsCard(uploads),
        if (d.sections.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: EmptyState(
              icon: Icons.view_list_rounded,
              title: 'No sections yet',
              message: 'Add your first section, then add lessons to it.',
            ),
          ),
        ReorderableListView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          onReorderItem: _sortSections,
          children: [
            for (var i = 0; i < d.sections.length; i++)
              _SectionCard(
                key: ValueKey('s${d.sections[i].id}'),
                data: d,
                section: d.sections[i],
                index: i,
                documentTypes: widget.documentTypes,
                onSort: (o, n) => _sortLessons(d.sections[i], o, n),
              ),
          ],
        ),
        if (d.looseLessons.isNotEmpty)
          AppCard(
            margin: const EdgeInsets.only(bottom: 12),
            color: const Color(0xFFFFF7E6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Lessons without a section', style: TextStyle(fontWeight: FontWeight.w700)),
                const Text('Edit a lesson to put it into a section.',
                    style: TextStyle(fontSize: 12, color: AppColors.text)),
                for (final l in d.looseLessons)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.play_circle_outline_rounded, color: AppColors.primary),
                    title: Text(l.title),
                    trailing: const Icon(Icons.edit_outlined, size: 18),
                    onTap: () => d.sections.isEmpty
                        ? showSnack(context, 'Add a section first.')
                        : LessonSheet.open(context, d, d.sections.first,
                            lesson: l, documentTypes: widget.documentTypes),
                  ),
              ],
            ),
          ),
        if (widget.embedded)
          OutlinedButton.icon(
            onPressed: () => CurriculumEditor.addSection(context, widget.courseId),
            icon: const Icon(Icons.playlist_add_rounded),
            label: const Text('Add section'),
          ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  final Curriculum data;
  final CurriculumSection section;
  final int index;
  final List<String> documentTypes;
  final void Function(int oldIndex, int newIndex) onSort;

  const _SectionCard({
    super.key,
    required this.data,
    required this.section,
    required this.index,
    required this.documentTypes,
    required this.onSort,
  });

  @override
  Widget build(BuildContext context) {
    final c = InstructorController.instance;
    return AppCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ReorderableDragStartListener(
                index: index,
                child: const Padding(
                  padding: EdgeInsets.all(8),
                  child: Icon(Icons.drag_indicator_rounded, color: AppColors.muted),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Section ${index + 1}: ${section.title}',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                    Text('${section.lessons.length} lessons',
                        style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (v) async {
                  switch (v) {
                    case 'lesson':
                      LessonSheet.open(context, data, section, documentTypes: documentTypes);
                    case 'rename':
                      final t = await askText(context, 'Rename section', initial: section.title);
                      if (t != null && context.mounted) {
                        if (await runAction(context, () => _repo.renameSection(section.id, t))) c.changed();
                      }
                    case 'delete':
                      if (section.lessons.isNotEmpty) {
                        showSnack(context, 'Delete or move the lessons of this section first.');
                      } else if (await confirmDialog(
                          context, 'Delete section?', '"${section.title}" will be deleted.')) {
                        if (context.mounted && await runAction(context, () => _repo.deleteSection(section.id))) {
                          c.changed();
                        }
                      }
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'lesson', child: Text('Add lesson')),
                  PopupMenuItem(value: 'rename', child: Text('Rename')),
                  PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: AppColors.red))),
                ],
              ),
            ],
          ),
          ReorderableListView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            onReorderItem: onSort,
            children: [
              for (var i = 0; i < section.lessons.length; i++) _lessonRow(context, section.lessons[i], i),
            ],
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => LessonSheet.open(context, data, section, documentTypes: documentTypes),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add lesson'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _lessonRow(BuildContext context, CurriculumLesson l, int i) {
    final c = InstructorController.instance;
    final time = shortDuration(l.duration);
    return Container(
      key: ValueKey('l${l.id}'),
      margin: const EdgeInsets.fromLTRB(8, 4, 8, 0),
      decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(10)),
      child: Row(
        children: [
          ReorderableDragStartListener(
            index: i,
            child: const Padding(
              padding: EdgeInsets.all(8),
              child: Icon(Icons.drag_handle_rounded, size: 20, color: AppColors.muted),
            ),
          ),
          Icon(l.hasVideo ? Icons.play_circle_outline_rounded : Icons.description_outlined,
              size: 20, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5)),
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (time.isNotEmpty) Text(time, style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
                    if (l.files.isNotEmpty)
                      Text('${l.files.length} file${l.files.length > 1 ? 's' : ''}',
                          style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
                    if (l.quiz != null) TagChip('Quiz · ${l.quiz!.questions} Q', color: AppColors.purple),
                  ],
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_horiz_rounded, size: 20),
            onSelected: (v) async {
              switch (v) {
                case 'edit':
                  LessonSheet.open(context, data, section, lesson: l, documentTypes: documentTypes);
                case 'quiz':
                  context.go(AppRoutes.quizManage,
                      QuizManageArgs(l.id, lessonTitle: l.title, courseTitle: data.courseTitle));
                case 'delete':
                  if (await confirmDialog(context, 'Delete lesson?',
                      '"${l.title}"${l.quiz == null ? '' : ' and its quiz'} will be deleted.')) {
                    if (context.mounted && await runAction(context, () => _repo.deleteLesson(l.id))) c.changed();
                  }
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'edit', child: Text('Edit')),
              PopupMenuItem(value: 'quiz', child: Text(l.quiz == null ? 'Add quiz' : 'Quiz')),
              const PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: AppColors.red))),
            ],
          ),
        ],
      ),
    );
  }
}

/// Lesson videos on their way to the server, with progress / retry.
class _UploadsCard extends StatelessWidget {
  final List<LessonUpload> uploads;
  const _UploadsCard(this.uploads);

  @override
  Widget build(BuildContext context) {
    final c = InstructorController.instance;
    return ListenableBuilder(
      listenable: Listenable.merge(uploads),
      builder: (context, _) => AppCard(
        margin: const EdgeInsets.only(bottom: 12),
        color: AppColors.lightBlue,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.cloud_upload_rounded, color: AppColors.primary),
                const SizedBox(width: 8),
                const Expanded(child: Text('Video uploads', style: TextStyle(fontWeight: FontWeight.w700))),
                if (uploads.any((u) => !u.running))
                  TextButton(onPressed: c.clearFinishedUploads, child: const Text('Clear')),
              ],
            ),
            const Text('Keep the app open until the upload is done.',
                style: TextStyle(fontSize: 11.5, color: AppColors.text)),
            for (final u in uploads)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${u.lessonTitle} · ${u.fileName}',
                              maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5)),
                          const SizedBox(height: 4),
                          if (u.processing)
                            const LinearProgressIndicator(minHeight: 6)
                          else
                            ProgressLine(u.done ? 1 : u.progress),
                          const SizedBox(height: 2),
                          Text(
                              u.error ??
                                  (u.done
                                      ? (u.message ?? 'Done')
                                      : u.processing
                                          ? 'Saving to Google Drive…'
                                          : '${(u.progress * 100).round()}%'),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 11.5, color: u.error != null ? AppColors.red : AppColors.text)),
                        ],
                      ),
                    ),
                    if (u.error != null)
                      IconButton(tooltip: 'Try again', icon: const Icon(Icons.refresh_rounded), onPressed: u.retry)
                    else if (u.done)
                      const Padding(
                        padding: EdgeInsets.all(12),
                        child: Icon(Icons.check_circle_rounded, color: AppColors.green),
                      )
                    else
                      const Padding(
                        padding: EdgeInsets.all(14),
                        child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Add / edit lesson bottom sheet (I04). A new lesson needs an MP4; the video
/// uploads in the background (InstructorController.uploadLesson).
class LessonSheet extends StatefulWidget {
  final Curriculum data;
  final CurriculumSection section;
  final CurriculumLesson? lesson;
  final List<String> documentTypes;

  const LessonSheet({
    super.key,
    required this.data,
    required this.section,
    this.lesson,
    this.documentTypes = const ['pdf', 'doc', 'docx', 'ppt', 'pptx'],
  });

  static void open(BuildContext context, Curriculum data, CurriculumSection section,
      {CurriculumLesson? lesson, List<String> documentTypes = const ['pdf', 'doc', 'docx', 'ppt', 'pptx']}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => LessonSheet(data: data, section: section, lesson: lesson, documentTypes: documentTypes),
    );
  }

  @override
  State<LessonSheet> createState() => _LessonSheetState();
}

class _LessonSheetState extends State<LessonSheet> {
  late final _title = TextEditingController(text: widget.lesson?.title);
  late final _description = TextEditingController(text: widget.lesson?.description);
  late final _summary = TextEditingController(text: widget.lesson?.summary);
  late final _duration = TextEditingController(text: widget.lesson?.duration);
  late int _sectionId = widget.section.id;
  UploadStream? _video;
  final List<UploadFile> _documents = [];
  final Set<String> _remove = {};
  bool _busy = false;
  Map<String, List<String>> _errors = const {};

  bool get _editing => widget.lesson != null;

  String? _err(String f) => (_errors[f]?.isNotEmpty ?? false) ? _errors[f]!.first : null;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _summary.dispose();
    _duration.dispose();
    super.dispose();
  }

  Future<void> _pickVideo() async {
    final v = await UploadPicker.pickStream(context, types: const ['mp4'], maxMb: 1024);
    if (v != null) setState(() => _video = v);
  }

  Future<void> _addDocument() async {
    if (_documents.length >= 10) {
      showSnack(context, 'Up to 10 files at a time.');
      return;
    }
    final f = await UploadPicker.pick(context, types: widget.documentTypes, maxKb: 10240);
    if (f != null) setState(() => _documents.add(f));
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    final duration = _duration.text.trim();
    final err = switch (null) {
      _ when title.isEmpty => 'Lesson title is required.',
      _ when !_editing && _video == null => 'Please choose the lesson video (MP4).',
      _ when duration.isNotEmpty && !InstructorController.validDuration(duration) => 'Duration must be hh:mm:ss.',
      _ when [
            for (final s in widget.data.sections) ...s.lessons,
            ...widget.data.looseLessons,
          ].any((l) => l.id != widget.lesson?.id && l.title.toLowerCase() == title.toLowerCase()) =>
        'A lesson with this title already exists in this course.',
      _ => null,
    };
    if (err != null) {
      showSnack(context, err);
      return;
    }
    final draft = LessonDraft(
      title: title,
      sectionId: _editing ? _sectionId : null,
      duration: duration,
      description: _description.text,
      summary: _summary.text,
      documents: List.of(_documents),
      removeFiles: _remove.toList(),
    );
    final c = InstructorController.instance;
    final messenger = ScaffoldMessenger.of(context);
    if (_video != null) {
      // big file: on in the background, the sheet closes
      c.uploadLesson(
        courseId: widget.data.courseId,
        sectionId: _editing ? null : _sectionId,
        lessonId: widget.lesson?.id,
        draft: draft,
        video: _video!,
      );
      Navigator.pop(context);
      messenger.showSnackBar(const SnackBar(content: Text('The video is uploading. You can keep working.')));
      return;
    }
    setState(() {
      _busy = true;
      _errors = const {};
    });
    try {
      await InstructorRepository.instance.updateLesson(widget.lesson!.id, draft);
      c.changed();
      if (!mounted) return;
      Navigator.pop(context);
      messenger.showSnackBar(const SnackBar(content: Text('Lesson updated')));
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
    final l = widget.lesson;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(_editing ? 'Edit lesson' : 'Add lesson',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            LabeledField('Title *', controller: _title, errorText: _err('title')),
            PickField<int>('Section *',
                value: _sectionId,
                items: [for (final s in widget.data.sections) (s.id, s.title)],
                onChanged: (v) => setState(() => _sectionId = v ?? _sectionId)),
            UploadBox(
              title: _editing ? 'New MP4 video (optional)' : 'MP4 video *',
              hint: _editing && (l?.hasVideo ?? false)
                  ? 'A video is saved · pick a file to replace it (up to 1 GB)'
                  : 'From gallery or files · up to 1 GB · the server puts it on Google Drive',
              fileName: _video == null ? null : UploadPicker.streamLabel(_video!),
              icon: Icons.video_file_outlined,
              onTap: _pickVideo,
            ),
            LabeledField('Duration (hh:mm:ss)', controller: _duration, hint: '00:12:30', errorText: _err('duration')),
            LabeledField('Description', controller: _description, maxLines: 3, errorText: _err('description')),
            LabeledField('Summary', controller: _summary, maxLines: 2, errorText: _err('summary')),
            const Text('Attachments', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final f in l?.files ?? const <LessonFile>[])
                  InputChip(
                    label: Text(f.name, style: TextStyle(decoration: _remove.contains(f.path) ? TextDecoration.lineThrough : null)),
                    avatar: Icon(_remove.contains(f.path) ? Icons.undo_rounded : Icons.description_outlined, size: 18),
                    onDeleted: () =>
                        setState(() => _remove.contains(f.path) ? _remove.remove(f.path) : _remove.add(f.path)),
                    deleteIcon: Icon(_remove.contains(f.path) ? Icons.undo_rounded : Icons.close_rounded, size: 18),
                  ),
                for (final d in _documents)
                  InputChip(
                    label: Text(d.name),
                    onDeleted: () => setState(() => _documents.remove(d)),
                  ),
                ActionChip(
                  avatar: const Icon(Icons.attach_file_rounded, size: 18),
                  label: const Text('Add file'),
                  onPressed: _addDocument,
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('${widget.documentTypes.map((t) => t.toUpperCase()).join(', ')} · 10 MB each',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted)),
            ),
            if (_err('documents.0') != null || _err('documents') != null)
              Text(_err('documents.0') ?? _err('documents')!, style: const TextStyle(color: AppColors.red, fontSize: 12)),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _busy ? null : _save,
              child: _busy
                  ? const SizedBox(
                      height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                  : const Text('Save lesson'),
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================================
/// I05 – Quiz & questions of one lesson. GET /api/v1/instructor/lessons/{id}/quiz
class QuizManageView extends StatefulWidget {
  final QuizManageArgs? args;
  const QuizManageView({super.key, this.args});

  @override
  State<QuizManageView> createState() => _QuizManageViewState();
}

class _QuizManageViewState extends State<QuizManageView> {
  LessonQuiz? _data;
  Object? _error;

  @override
  void initState() {
    super.initState();
    if (widget.args != null) _load();
  }

  Future<void> _load() async {
    try {
      final d = await _repo.quiz(widget.args!.lessonId);
      if (mounted) {
        setState(() {
          _data = d;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _set(LessonQuiz d) {
    setState(() => _data = d);
    InstructorController.instance.changed();
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.args;
    if (a == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Quiz & Questions')),
        body: EmptyState(
          icon: Icons.quiz_outlined,
          title: 'Choose a lesson',
          message: 'Open a lesson\'s quiz from the curriculum, or a quiz from Assessments.',
          action: 'Assessments',
          onAction: () => Navigator.of(context).pushReplacementNamed(AppRoutes.assessments),
        ),
      );
    }
    final d = _data;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Quiz & Questions'),
          bottom: const TabBar(tabs: [Tab(text: 'Quiz'), Tab(text: 'Questions'), Tab(text: 'Results')]),
        ),
        body: d == null
            ? (_error == null
                ? const LoadingView()
                : ErrorView.of(_error!, onRetry: _load))
            : TabBarView(
                children: [
                  _QuizSettingsTab(args: a, data: d, onSaved: _set),
                  _QuestionsTab(data: d, onChanged: _load),
                  _ResultsTab(data: d),
                ],
              ),
      ),
    );
  }
}

class _QuizSettingsTab extends StatefulWidget {
  final QuizManageArgs args;
  final LessonQuiz data;
  final ValueChanged<LessonQuiz> onSaved;
  const _QuizSettingsTab({required this.args, required this.data, required this.onSaved});

  @override
  State<_QuizSettingsTab> createState() => _QuizSettingsTabState();
}

class _QuizSettingsTabState extends State<_QuizSettingsTab> {
  late final _q = widget.data.quiz;
  late final _title = TextEditingController(text: _q?.title ?? '');
  late final _total = TextEditingController(text: _q == null ? '10' : '${_q.totalMark}');
  late final _pass = TextEditingController(text: _q == null ? '5' : '${_q.passMark}');
  late final _retakes = TextEditingController(text: _q == null ? '1' : '${_q.retake}');
  late final _duration = TextEditingController(text: _q?.duration ?? '00:15:00');
  bool _busy = false;

  @override
  void dispose() {
    for (final t in [_title, _total, _pass, _retakes, _duration]) {
      t.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final total = int.tryParse(_total.text.trim()) ?? 0;
    final pass = int.tryParse(_pass.text.trim()) ?? -1;
    final retakes = int.tryParse(_retakes.text.trim()) ?? 0;
    final err = InstructorController.checkQuiz(_title.text, total, pass, retakes, _duration.text);
    if (err != null) {
      showSnack(context, err);
      return;
    }
    setState(() => _busy = true);
    try {
      final (d, msg) = await _repo.saveQuiz(widget.args.lessonId,
          title: _title.text, totalMark: total, passMark: pass, retake: retakes, duration: _duration.text);
      if (!mounted) return;
      widget.onSaved(d);
      showSnack(context, msg);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lesson = widget.data.lessonTitle.isNotEmpty ? widget.data.lessonTitle : widget.args.lessonTitle;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        AppCard(
          color: AppColors.lightBlue,
          margin: const EdgeInsets.only(bottom: 16),
          child: Text(
              [
                'Lesson: $lesson',
                if (widget.args.courseTitle.isNotEmpty) 'Course: ${widget.args.courseTitle}',
                if (_q == null) 'No quiz yet: save these settings to create it.',
              ].join('\n'),
              style: const TextStyle(fontSize: 13)),
        ),
        LabeledField('Quiz title *', controller: _title),
        Row(
          children: [
            Expanded(child: LabeledField('Total mark *', controller: _total, keyboard: TextInputType.number)),
            const SizedBox(width: 12),
            Expanded(child: LabeledField('Pass mark *', controller: _pass, keyboard: TextInputType.number)),
          ],
        ),
        Row(
          children: [
            Expanded(child: LabeledField('Retakes', controller: _retakes, keyboard: TextInputType.number)),
            const SizedBox(width: 12),
            Expanded(child: LabeledField('Duration (h:m:s)', controller: _duration, hint: '00:15:00')),
          ],
        ),
        const SizedBox(height: 8),
        ElevatedButton(
          onPressed: _busy ? null : _save,
          child: Text(_q == null ? 'Create quiz' : 'Save quiz'),
        ),
      ],
    );
  }
}

class _QuestionsTab extends StatefulWidget {
  final LessonQuiz data;
  final Future<void> Function() onChanged;
  const _QuestionsTab({required this.data, required this.onChanged});

  @override
  State<_QuestionsTab> createState() => _QuestionsTabState();
}

class _QuestionsTabState extends State<_QuestionsTab> {
  late List<QuizQuestion> _items = List.of(widget.data.questions);

  @override
  void didUpdateWidget(_QuestionsTab old) {
    super.didUpdateWidget(old);
    if (old.data != widget.data) _items = List.of(widget.data.questions);
  }

  Future<void> _sort(int o, int n) async {
    setState(() => _items.insert(n, _items.removeAt(o)));
    try {
      await _repo.sortQuestions(widget.data.quiz!.id, [for (final q in _items) q.id]);
    } catch (e) {
      if (mounted) showError(context, e);
      widget.onChanged();
    }
  }

  Future<void> _open([QuizQuestion? q]) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _QuestionSheet(quizId: widget.data.quiz!.id, question: q),
    );
    if (saved == true) {
      await widget.onChanged();
      InstructorController.instance.changed();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.data.quiz == null) {
      return const EmptyState(
        icon: Icons.quiz_outlined,
        title: 'No quiz yet',
        message: 'Save the quiz settings first, then add questions.',
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: Text('${_items.length} questions · drag to sort', style: const TextStyle(color: AppColors.text)),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(minimumSize: const Size(0, 40)),
              onPressed: () => _open(),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_items.isEmpty)
          const EmptyState(
            icon: Icons.help_outline_rounded,
            title: 'No questions yet',
            message: 'Add multiple choice, fill in the blanks or true / false questions.',
          ),
        ReorderableListView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          onReorderItem: _sort,
          children: [
            for (var i = 0; i < _items.length; i++)
              AppCard(
                key: ValueKey('q${_items[i].id}'),
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
                onTap: () => _open(_items[i]),
                child: Row(
                  children: [
                    ReorderableDragStartListener(
                      index: i,
                      child: const Padding(
                        padding: EdgeInsets.all(8),
                        child: Icon(Icons.drag_indicator_rounded, color: AppColors.muted),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Q${i + 1}. ${_items[i].title}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13.5)),
                          const SizedBox(height: 4),
                          TagChip(_items[i].typeLabel, color: AppColors.purple),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Delete',
                      icon: const Icon(Icons.delete_outline_rounded, color: AppColors.red),
                      onPressed: () async {
                        final q = _items[i];
                        if (await confirmDialog(context, 'Delete question?', 'This question will be removed from the quiz.')) {
                          if (context.mounted && await runAction(context, () => _repo.deleteQuestion(q.id))) {
                            await widget.onChanged();
                            InstructorController.instance.changed();
                          }
                        }
                      },
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Add / edit a question by type. Pops true after a save.
class _QuestionSheet extends StatefulWidget {
  final int quizId;
  final QuizQuestion? question;
  const _QuestionSheet({required this.quizId, this.question});

  @override
  State<_QuestionSheet> createState() => _QuestionSheetState();
}

class _QuestionSheetState extends State<_QuestionSheet> {
  static const _types = [
    ('mcq', 'Multiple choice'),
    ('fill_blanks', 'Fill in the blanks'),
    ('true_false', 'True / False'),
  ];

  late String _type = widget.question?.type ?? 'mcq';
  late final _text = TextEditingController(text: widget.question?.title);
  late final List<TextEditingController> _options;
  late final List<TextEditingController> _blanks;
  final Set<int> _correct = {};
  late bool _trueAnswer = widget.question?.answers.firstOrNull != 'false';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final q = widget.question;
    final opts = q != null && q.type == 'mcq' && q.options.isNotEmpty ? q.options : ['', '', '', ''];
    _options = [for (final o in opts) TextEditingController(text: o)];
    if (q != null && q.type == 'mcq') {
      for (var i = 0; i < opts.length; i++) {
        if (q.answers.contains(opts[i])) _correct.add(i);
      }
    }
    final blanks = q != null && q.type == 'fill_blanks' && q.answers.isNotEmpty ? q.answers : [''];
    _blanks = [for (final b in blanks) TextEditingController(text: b)];
  }

  @override
  void dispose() {
    _text.dispose();
    for (final o in [..._options, ..._blanks]) {
      o.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final title = _text.text.trim();
    if (title.isEmpty) {
      showSnack(context, 'Please write the question.');
      return;
    }
    var options = <String>[];
    var answers = <String>[];
    switch (_type) {
      case 'true_false':
        answers = [_trueAnswer ? 'true' : 'false'];
      case 'fill_blanks':
        answers = [for (final b in _blanks) if (b.text.trim().isNotEmpty) b.text.trim()];
        if (answers.isEmpty) {
          showSnack(context, 'Add the right word(s) for the blanks.');
          return;
        }
      default:
        options = [for (final o in _options) if (o.text.trim().isNotEmpty) o.text.trim()];
        if (options.length < 2) {
          showSnack(context, 'Add at least two options.');
          return;
        }
        if (options.toSet().length != options.length) {
          showSnack(context, 'Two options are the same.');
          return;
        }
        answers = [
          for (final i in _correct)
            if (i < _options.length && _options[i].text.trim().isNotEmpty) _options[i].text.trim(),
        ];
        if (answers.isEmpty) {
          showSnack(context, 'Tick the right answer.');
          return;
        }
    }
    setState(() => _busy = true);
    try {
      final q = widget.question;
      if (q == null) {
        await _repo.addQuestion(widget.quizId, title: title, type: _type, options: options, answers: answers);
      } else {
        await _repo.updateQuestion(q.id, title: title, type: _type, options: options, answers: answers);
      }
      if (!mounted) return;
      Navigator.pop(context, true);
      showSnack(context, 'Question saved');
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
            Text(widget.question == null ? 'Add question' : 'Edit question',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            PickField<String>('Type',
                value: _type, items: _types, onChanged: (v) => setState(() => _type = v ?? 'mcq')),
            LabeledField('Question *',
                controller: _text, maxLines: 3, hint: _type == 'fill_blanks' ? 'Use ______ for each blank' : null),
            if (_type == 'true_false')
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('True')),
                  ButtonSegment(value: false, label: Text('False')),
                ],
                selected: {_trueAnswer},
                onSelectionChanged: (s) => setState(() => _trueAnswer = s.first),
              ),
            if (_type == 'fill_blanks') ...[
              const Text('Right word for each blank, in order',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500)),
              const SizedBox(height: 6),
              for (var i = 0; i < _blanks.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TextField(
                    controller: _blanks[i],
                    decoration: InputDecoration(hintText: 'Blank ${i + 1}'),
                  ),
                ),
            ],
            if (_type == 'mcq') ...[
              const Text('Options (tick the right answer or answers)',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500)),
              const SizedBox(height: 6),
              for (var i = 0; i < _options.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Checkbox(
                        value: _correct.contains(i),
                        onChanged: (on) => setState(() => on == true ? _correct.add(i) : _correct.remove(i)),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _options[i],
                          decoration: InputDecoration(hintText: 'Option ${String.fromCharCode(65 + i)}'),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            if (_type != 'true_false' && (_type == 'mcq' ? _options.length < 10 : _blanks.length < 10))
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => setState(
                      () => (_type == 'mcq' ? _options : _blanks).add(TextEditingController())),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(_type == 'mcq' ? 'Add option' : 'Add blank'),
                ),
              ),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _busy ? null : _save, child: const Text('Save question')),
          ],
        ),
      ),
    );
  }
}

class _ResultsTab extends StatelessWidget {
  final LessonQuiz data;
  const _ResultsTab({required this.data});

  static String _mark(double m) => m == m.roundToDouble() ? '${m.round()}' : m.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final total = data.quiz?.totalMark ?? 0;
    if (data.results.isEmpty) {
      return const EmptyState(
        icon: Icons.groups_outlined,
        title: 'No results yet',
        message: 'Students who take this quiz show here.',
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Pick a participant to see the attempts.', style: TextStyle(color: AppColors.text)),
        const SizedBox(height: 12),
        for (final p in data.results)
          AppCard(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            onTap: () => _attempts(context, p, total),
            child: Row(
              children: [
                UserAvatar(p.name, size: 40, photo: p.photo),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text('${p.attempts.length} attempt${p.attempts.length == 1 ? '' : 's'} · best ${_mark(p.best)}/$total',
                          style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
              ],
            ),
          ),
      ],
    );
  }

  void _attempts(BuildContext context, QuizParticipant p, int total) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Text('${p.name} · attempts', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          for (final a in p.attempts)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: (a.passed ? AppColors.green : AppColors.red).withValues(alpha: 0.12),
                child: Text('${a.attempt}',
                    style: TextStyle(color: a.passed ? AppColors.green : AppColors.red, fontWeight: FontWeight.w700)),
              ),
              title: Text('Attempt ${a.attempt} · ${_mark(a.mark)}/$total'),
              subtitle: Text('${a.right} right · ${a.wrong} wrong · ${a.date == null ? '' : dayText(a.date!)}'),
              trailing: StatusBadge(a.passed ? 'passed' : 'failed'),
            ),
        ],
      ),
    );
  }
}

// =====================================================================
/// I06 – Assessments: every quiz of my courses. GET /api/v1/instructor/assessments
class AssessmentsView extends StatelessWidget {
  const AssessmentsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Assessments')),
      body: _OnChange(
        builder: (context, v) => ApiLoader<List<AssessmentCourse>>(
          key: ValueKey(v),
          load: _repo.assessments,
          isEmpty: (l) => l.isEmpty,
          empty: const EmptyState(
            icon: Icons.quiz_outlined,
            title: 'No quizzes yet',
            message: 'Add a quiz to a lesson from the course curriculum.',
          ),
          builder: (context, list) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final c in list)
                AppCard(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: EdgeInsets.zero,
                  child: Theme(
                    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      leading: _thumb(c.thumbnail, width: 56, radius: 8),
                      title: Text(c.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      subtitle: Text('${c.quizzes.length} quiz${c.quizzes.length > 1 ? 'zes' : ''}',
                          style: const TextStyle(fontSize: 12)),
                      children: [
                        for (final q in c.quizzes)
                          ListTile(
                            dense: true,
                            leading: const Icon(Icons.quiz_outlined, color: AppColors.primary),
                            title: Text(q.title),
                            subtitle: Text(
                                '${q.section.isEmpty ? '' : '${q.section} · '}${q.lessonTitle}\n${q.questions} questions · ${q.participants} students',
                                maxLines: 3),
                            isThreeLine: true,
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => context.go(AppRoutes.quizManage,
                                QuizManageArgs(q.lessonId, lessonTitle: q.lessonTitle, courseTitle: c.title)),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The open-course helper for a published course (used by My Courses).
CourseModel catalogCourse(InstructorCourse c) => CourseModel.fromJson(c.catalogJson);

/// Kept for the student chat screen: start a chat with a student.
ChatTarget chatWith(EnrolledStudent s) => ChatTarget(userId: s.id, name: s.name, photo: s.photo);
