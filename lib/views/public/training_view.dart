import 'package:material_ui/material_ui.dart';

import '../../controllers/app_settings_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/cart_controller.dart';
import '../../core/config/feature_flags.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../data/repositories/catalog_repository.dart';
import '../../data/repositories/checkout_repository.dart';
import '../../models/catalog_models.dart';
import '../../models/checkout_models.dart';
import '../../models/course_model.dart';
import '../widgets/async_views.dart';
import '../widgets/common_widgets.dart';

/// F08 – Training formats & schedule (web: training/enroll). The formats,
/// prices, 1-on-1 hours / schedules and the Public Batch dates come with the
/// course (GET /v1/courses/{slug} → training_formats). Paying for a training
/// is API Phase 4: "Enroll Now" still uses the demo cart.
class TrainingView extends StatelessWidget {
  final CourseModel course;
  const TrainingView({super.key, required this.course});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Training Formats')),
      body: ApiLoader<CourseDetails>(
        load: () => CatalogRepository.instance
            .course(course.slug.isNotEmpty ? course.slug : '${course.id}'),
        refreshable: false,
        isEmpty: (d) => d.trainingFormats.isEmpty,
        empty: const EmptyState(
          icon: Icons.co_present_outlined,
          title: 'No live training',
          message: 'This course has no live training right now.',
        ),
        builder: (context, d) => _TrainingForm(course: course, formats: d.trainingFormats),
      ),
    );
  }
}

class _TrainingForm extends StatefulWidget {
  final CourseModel course;
  final List<TrainingFormatInfo> formats;
  const _TrainingForm({required this.course, required this.formats});

  @override
  State<_TrainingForm> createState() => _TrainingFormState();
}

class _TrainingFormState extends State<_TrainingForm> {
  int _format = 0;
  String? _duration;
  ScheduleChoice? _schedule;
  DateTime? _start;
  int? _batch; // batch id
  bool _addCourse = false;
  DateTime? _end;
  String? _time;
  String? _timezone;
  TrainingOptions _options = const TrainingOptions();

  TrainingFormatInfo get _f => widget.formats[_format];

  @override
  void initState() {
    super.initState();
    _pick(0);
    // the website's 1-on-1 lists: start times and time zones
    CheckoutRepository.instance.trainingOptions().then((o) {
      if (!mounted) return;
      setState(() {
        _options = o;
        _time ??= o.times.contains('09:00 AM') ? '09:00 AM' : o.times.firstOrNull;
        _timezone ??= o.timezones.firstOrNull?.$1;
      });
    }).catchError((_) {});
  }

  void _pick(int i) {
    _format = i;
    final f = widget.formats[i];
    _duration = f.durationChoices.firstOrNull;
    _schedule = f.scheduleChoices.firstOrNull;
    _start = null;
    _end = null;
    _batch = f.batches.where((b) => !b.isFull).firstOrNull?.id;
  }

  static String _ymd(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _pickEnd() async {
    final start = _start;
    if (start == null) {
      showSnack(context, 'Please choose a start date first.');
      return;
    }
    final allowed = _schedule?.days ?? const [1, 2, 3, 4, 5, 6, 7];
    var first = start;
    while (!allowed.contains(first.weekday)) {
      first = first.add(const Duration(days: 1));
    }
    final d = await showDatePicker(
      context: context,
      initialDate: _end != null && !_end!.isBefore(first) ? _end! : first,
      firstDate: first,
      lastDate: DateTime.now().add(const Duration(days: 365)),
      selectableDayPredicate: (d) => allowed.contains(d.weekday),
      helpText: 'End date',
    );
    if (d != null) setState(() => _end = d);
  }

  /// Enroll Now: the website's training/enroll fields → checkout.
  void _enroll() {
    final f = _f;
    final auth = AuthController.instance;
    final cart = CartController.instance;
    if (auth.isInstructor) {
      showSnack(context, 'Log in as a student to enroll in a training.');
      return;
    }
    if (f.format == 'one_on_one') {
      if (_start == null) return showSnack(context, 'Please choose a start date.');
      if (_end == null) return showSnack(context, 'Please choose an end date.');
      if (_time == null || _timezone == null) {
        return showSnack(context, 'Please choose the time and time zone.');
      }
    }
    if (f.format == 'public' && _batch == null) {
      return showSnack(context, 'Please choose a batch.');
    }
    if (!auth.isLoggedIn && !cart.guestCheckoutOn) {
      context.go(AppRoutes.login);
      return;
    }
    final fields = <String, dynamic>{
      'training_id': f.id,
      'with_course': _addCourse ? 1 : 0,
      if (f.format == 'public') 'batch_id': _batch,
      if (f.format == 'one_on_one') ...{
        if (_duration != null) 'duration': _duration,
        if (_schedule != null) 'days': _schedule!.label,
        'time': _time,
        'timezone': _timezone,
        'start_date': _ymd(_start!),
        'end_date': _ymd(_end!),
      },
    };
    context.go(AppRoutes.checkout, CheckoutRequest.training(fields, title: '${f.name} training'));
  }

  double get _coursePrice => _addCourse ? (_f.courseFee ?? 0) : 0;

  Future<void> _pickDate() async {
    final allowed = _schedule?.days ?? const [1, 2, 3, 4, 5, 6, 7];
    var first = DateTime.now().add(const Duration(days: 1));
    while (!allowed.contains(first.weekday)) {
      first = first.add(const Duration(days: 1));
    }
    final d = await showDatePicker(
      context: context,
      initialDate: _start ?? first,
      firstDate: first,
      lastDate: DateTime.now().add(const Duration(days: 120)),
      selectableDayPredicate: (d) => allowed.contains(d.weekday),
      helpText: _schedule == null
          ? 'Start date'
          : 'Start date (${_schedule!.daysLabel} only)',
    );
    if (d != null) {
      setState(() {
        _start = d;
        if (_end != null && _end!.isBefore(d)) _end = null;
      });
    }
  }

  static IconData _icon(String format) => switch (format) {
        'one_on_one' => Icons.person_rounded,
        'public' => Icons.groups_rounded,
        _ => Icons.self_improvement_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final money = AppSettingsController.instance.settings.money;
    final formats = widget.formats;
    final f = _f;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(widget.course.title,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              const Text('Choose how you want to learn with a teacher.',
                  style: TextStyle(color: AppColors.text)),
              const SizedBox(height: 16),
              Row(
                children: [
                  for (var i = 0; i < formats.length; i++)
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _pick(i)),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: EdgeInsets.only(
                              right: i < formats.length - 1 ? 8 : 0),
                          padding: const EdgeInsets.symmetric(
                              vertical: 12, horizontal: 6),
                          decoration: BoxDecoration(
                            color: _format == i
                                ? AppColors.primary
                                : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: _format == i
                                    ? AppColors.primary
                                    : AppColors.border),
                          ),
                          child: Column(
                            children: [
                              Icon(_icon(formats[i].format),
                                  color: _format == i
                                      ? Colors.white
                                      : AppColors.primary),
                              const SizedBox(height: 4),
                              Text(formats[i].name,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12.5,
                                      color: _format == i
                                          ? Colors.white
                                          : AppColors.dark)),
                              Text(formats[i].priceText,
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: _format == i
                                          ? Colors.white70
                                          : AppColors.text)),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              if (f.duration.isNotEmpty || f.mode.isNotEmpty)
                Text(
                    [f.duration, f.mode].where((x) => x.isNotEmpty).join(' · '),
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600)),
              if (f.features.isNotEmpty || f.points.isNotEmpty) ...[
                const SizedBox(height: 8),
                CheckList([...f.features, ...f.points]),
              ],
              if (f.priceNote.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(f.priceNote,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.muted)),
                ),
              const SizedBox(height: 16),
              if (f.format == 'one_on_one') ..._oneOnOne(f),
              if (f.format == 'public') ..._batches(f),
              if (f.format == 'self_paced')
                AppCard(
                  color: AppColors.lightBlue,
                  child: Text(
                    f.description.isNotEmpty
                        ? f.description.join('\n')
                        : 'Self-paced: study the recorded course${FeatureFlags.chat ? ' with teacher support by message' : ''}. '
                            'You can start right after payment.',
                    style: const TextStyle(height: 1.5),
                  ),
                ),
              const SizedBox(height: 16),
              AppCard(
                child: Column(
                  children: [
                    if (f.courseFee != null)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: _addCourse,
                        onChanged: (v) => setState(() => _addCourse = v!),
                        title: const Text('Add the video course'),
                        subtitle: Text('+ ${f.courseFeeText ?? money(f.courseFee!)}'),
                      ),
                    if (f.courseFee != null) const Divider(),
                    InfoRow('Training (${f.name})', money(f.price)),
                    if (_addCourse) InfoRow('Course', money(_coursePrice)),
                    const Divider(),
                    InfoRow('Total', money(f.price + _coursePrice),
                        bold: true, valueColor: AppColors.primary),
                  ],
                ),
              ),
            ],
          ),
        ),
        BottomActionBar(
          child: ElevatedButton(
            onPressed: _enroll,
            child: const Text('Enroll Now'),
          ),
        ),
      ],
    );
  }

  List<Widget> _oneOnOne(TrainingFormatInfo f) => [
        if (f.durationChoices.isNotEmpty)
          LabeledDropdown('Hours per day',
              value: _duration,
              items: f.durationChoices.toSet().toList(),
              onChanged: (v) => setState(() => _duration = v)),
        if (f.scheduleChoices.isNotEmpty)
          LabeledDropdown('Weekly schedule',
              value: _schedule?.label,
              items: f.scheduleChoices.map((s) => s.label).toSet().toList(),
              onChanged: (v) => setState(() {
                    _schedule =
                        f.scheduleChoices.where((s) => s.label == v).firstOrNull;
                    _start = null;
                    _end = null;
                  })),
        const Text('Start date',
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500)),
        const SizedBox(height: 6),
        InkWell(
          onTap: _pickDate,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_month_rounded,
                    color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _start == null
                        ? (_schedule == null
                            ? 'Choose a start date'
                            : 'Choose a ${_schedule!.daysLabel} date')
                        : '${_start!.day}/${_start!.month}/${_start!.year}',
                    style: TextStyle(
                        color:
                            _start == null ? AppColors.muted : AppColors.dark),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        _dateBox('End date', _end, 'Choose an end date', _pickEnd),
        const SizedBox(height: 14),
        if (_options.times.isNotEmpty)
          LabeledDropdown('Start time',
              value: _time, items: _options.times, onChanged: (v) => setState(() => _time = v)),
        if (_options.timezones.isNotEmpty)
          LabeledDropdown('Time zone',
              value: _options.timezones.where((t) => t.$1 == _timezone).firstOrNull?.$2,
              items: [for (final t in _options.timezones) t.$2],
              onChanged: (v) => setState(() =>
                  _timezone = _options.timezones.where((t) => t.$2 == v).firstOrNull?.$1)),
      ];

  Widget _dateBox(String label, DateTime? value, String hint, VoidCallback onTap) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500)),
          const SizedBox(height: 6),
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.event_rounded, color: AppColors.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      value == null ? hint : '${value.day}/${value.month}/${value.year}',
                      style: TextStyle(color: value == null ? AppColors.muted : AppColors.dark),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );

  List<Widget> _batches(TrainingFormatInfo f) => [
        const Text('Upcoming batches',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        if (f.batches.isEmpty)
          const Text('No upcoming batches right now.',
              style: TextStyle(color: AppColors.muted))
        else
          RadioGroup<int>(
            groupValue: _batch,
            onChanged: (v) => setState(() => _batch = v),
            child: Column(
              children: [
                for (final b in f.batches)
                  AppCard(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    onTap: b.isFull ? null : () => setState(() => _batch = b.id),
                    child: RadioListTile<int>(
                      value: b.id,
                      enabled: !b.isFull,
                      title: Text(b.dateLabel,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(b.timeLabel),
                      secondary: b.isFull
                          ? const TagChip('Full', color: AppColors.red)
                          : (b.seatsLeft == null
                              ? null
                              : TagChip('${b.seatsLeft} seats',
                                  color: b.seatsLeft! < 5
                                      ? AppColors.red
                                      : AppColors.green)),
                    ),
                  ),
              ],
            ),
          ),
      ];
}
