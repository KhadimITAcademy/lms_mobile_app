import 'package:material_ui/material_ui.dart';

import '../../controllers/app_settings_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/exam_booking_controller.dart';
import '../../core/network/api_client.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../data/repositories/public_repository.dart';
import '../../models/info_models.dart';
import '../widgets/async_views.dart';
import '../widgets/common_widgets.dart';
import '../widgets/upload_picker.dart';
import 'cart_checkout_views.dart';

/// F14 – Exam booking, 6 steps (web: /exam-booking ExamBookingController).
/// Centers, exam types, courses, universities, countries, documents, open
/// days, time slots and the fee come from the server (GET /v1/exam-booking).
/// Uploading the documents and paying is API Phase 4: the last step still
/// goes to the demo checkout.
class ExamBookingView extends StatefulWidget {
  final bool asTab;
  const ExamBookingView({super.key, this.asTab = false});

  @override
  State<ExamBookingView> createState() => _ExamBookingViewState();
}

class _ExamBookingViewState extends State<ExamBookingView> {
  final c = ExamBookingController();

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  bool _valid() {
    switch (c.step) {
      case 0:
        final needsType = c.center?.examTypes.isNotEmpty ?? true;
        if (c.center == null ||
            (needsType && c.examType == null) ||
            c.courseId == null) {
          showSnack(context, 'Please choose the center, exam type and course.');
          return false;
        }
        if (c.examName.text.trim().length < 2) {
          showSnack(context, 'Please enter the exam name.');
          return false;
        }
      case 1:
        if ([
          c.name,
          c.email,
          c.phone,
          c.address,
          c.zipCode,
        ].any((t) => t.text.trim().isEmpty)) {
          showSnack(context, 'Please fill in all your details.');
          return false;
        }
      case 5:
        if (!c.agree) {
          showSnack(
            context,
            c.info.label('msg_agree', 'Please accept the terms to continue.'),
          );
          return false;
        }
      case 3:
        if (c.slot == null) {
          showSnack(
            context,
            c.info.label('pick_slot', 'Please pick a time slot.'),
          );
          return false;
        }
      case 4:
        final required = [
          for (var i = 0; i < c.info.documents.length; i++)
            if (c.info.documents[i].required) i,
        ];
        if (!required.every(c.uploaded.contains)) {
          showSnack(context, 'Please upload the required documents.');
          return false;
        }
    }
    return true;
  }

  /// Last step: sends the booking with the documents (POST /v1/exam-booking).
  Future<void> _submit() async {
    try {
      final res = await c.submit();
      if (mounted) await openBookingResult(context, res);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == 'email_exists') {
        final login = await confirmDialog(
          context,
          'Account found',
          '${e.message} Log in, then book again.',
          confirm: 'Log In',
          danger: false,
        );
        if (login && mounted) context.go(AppRoutes.login);
        return;
      }
      showSnack(context, e.message);
    }
  }

  Future<void> _pickDocument(int i) async {
    final f = await UploadPicker.pick(
      context,
      types: const ['pdf', 'jpg', 'jpeg', 'png'],
      maxKb: 5120,
    );
    if (f != null) c.update(() => c.files[i] = f);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.asTab,
        title: const Text('Exam Booking'),
        actions: [
          if (AuthController.instance.isLoggedIn)
            TextButton(
              onPressed: () => context.go(AppRoutes.examBookings),
              child: const Text('My bookings'),
            ),
        ],
      ),
      body: ApiLoader<ExamBookingInfo>(
        load: () async {
          final info = await PublicRepository.instance.examBooking();
          c.setInfo(info);
          c.prefill(AuthController.instance.user);
          c.loadSlots();
          return info;
        },
        refreshable: false,
        builder: (context, info) => ListenableBuilder(
          listenable: c,
          builder: (context, _) => _form(info),
        ),
      ),
    );
  }

  Widget _form(ExamBookingInfo info) {
    if (!info.canBook) {
      return EmptyState(
        icon: Icons.event_busy_rounded,
        title: 'Students only',
        message: info.label(
          'msg_student_only',
          'Exam booking is for students. Please use a student account.',
        ),
      );
    }
    final last = c.step == ExamBookingController.steps.length - 1;
    return Column(
      children: [
        _stepper(),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Step ${c.step + 1} of 6 · ${ExamBookingController.steps[c.step]}',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              ...switch (c.step) {
                0 => _exam(),
                1 => _personal(),
                2 => _education(),
                3 => _dateTime(),
                4 => _documents(),
                _ => _review(),
              },
            ],
          ),
        ),
        BottomActionBar(
          child: Row(
            children: [
              if (c.step > 0)
                Expanded(
                  child: OutlinedButton(
                    onPressed: c.back,
                    child: const Text('Back'),
                  ),
                ),
              if (c.step > 0) const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: c.submitting
                      ? null
                      : () {
                          if (!_valid()) return;
                          if (last) {
                            _submit();
                          } else {
                            c.next();
                          }
                        },
                  child: c.submitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.4),
                        )
                      : Text(last ? 'Book & continue to payment' : 'Continue'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _stepper() => Container(
    color: Colors.white,
    padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
    child: Row(
      children: [
        for (var i = 0; i < 6; i++) ...[
          GestureDetector(
            onTap: i < c.step ? () => c.goTo(i) : null,
            child: CircleAvatar(
              radius: 14,
              backgroundColor: i <= c.step
                  ? AppColors.primary
                  : AppColors.lightBlue,
              child: i < c.step
                  ? const Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: Colors.white,
                    )
                  : Text(
                      '${i + 1}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: i == c.step ? Colors.white : AppColors.primary,
                      ),
                    ),
            ),
          ),
          if (i < 5)
            Expanded(
              child: Container(
                height: 2,
                color: i < c.step ? AppColors.primary : AppColors.border,
              ),
            ),
        ],
      ],
    ),
  );

  /// Dropdown values must be unique.
  static List<String> _unique(Iterable<String> l) =>
      l.where((x) => x.isNotEmpty).toSet().toList();

  List<Widget> _exam() {
    final info = c.info;
    final courseTitles = _unique(info.courses.map((e) => e.$2));
    return [
      LabeledDropdown(
        'Exam center',
        value: c.center?.name,
        items: _unique(info.centers.map((e) => e.name)),
        onChanged: (v) =>
            c.pickCenter(info.centers.where((e) => e.name == v).firstOrNull),
      ),
      if (c.center != null && c.center!.address.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            '${c.center!.address}\n${c.center!.city}',
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ),
      LabeledDropdown(
        info.label('label_exam_type', 'Exam type'),
        key: ValueKey('type-${c.center?.index}'),
        value: c.examType,
        items: _unique(c.center?.examTypes ?? const []),
        hint: c.center == null ? 'Choose the center first' : 'Select',
        onChanged: (v) => c.update(() => c.examType = v),
      ),
      LabeledDropdown(
        info.label('label_course', 'Course / exam'),
        value: c.courseTitle,
        items: courseTitles,
        onChanged: (v) =>
            c.pickCourse(info.courses.where((e) => e.$2 == v).firstOrNull?.$1),
      ),
      if (c.courseId != null) _priceNote(),
      LabeledField(
        info.label('label_exam', 'Exam name'),
        controller: c.examName,
        hint: info.label('ph_exam', 'e.g. CompTIA Security+ SY0-701'),
        errorText: c.error('exam_name'),
      ),
      if (info.showExamCode)
        LabeledField(
          info.label('label_exam_code', 'Exam code'),
          controller: c.examCode,
          hint: info.label('ph_exam_code', 'e.g. 220-1101'),
        ),
    ];
  }

  Widget _priceNote() {
    final info = c.info;
    final String text;
    final Color color;
    if (c.loadingPrice) {
      text = info.label('checking_price', 'Checking the exam price…');
      color = AppColors.muted;
    } else if (c.examPrice != null) {
      text =
          '${info.label('exam_price_label', 'Exam price')}: ${c.examPriceText}';
      color = AppColors.green;
    } else {
      text = c.examPriceNote;
      color = AppColors.orange;
    }
    if (text.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Text(text, style: TextStyle(fontSize: 12.5, color: color)),
    );
  }

  List<Widget> _personal() {
    final info = c.info;
    final u = AuthController.instance.user;
    final dial =
        info.countries.where((e) => e.$2 == c.country).firstOrNull?.$3 ?? '+92';
    return [
      LabeledField(
        info.label('label_name', 'Full name'),
        controller: c.name,
        hint: info.label('ph_name', 'As on your CNIC / passport'),
        errorText: c.error('name'),
      ),
      LabeledField(
        info.label('label_email', 'Email'),
        controller: c.email,
        hint: info.label('ph_email', 'you@example.com'),
        readOnly: u != null,
        keyboard: TextInputType.emailAddress,
        errorText: c.error('email'),
      ),
      LabeledDropdown(
        info.label('label_country', 'Country'),
        value: c.country,
        items: _unique(info.countries.map((e) => e.$2)),
        onChanged: c.pickCountry,
      ),
      LabeledField(
        info.label('label_phone', 'Phone'),
        key: ValueKey('phone-$dial'),
        controller: c.phone,
        hint: info.label('ph_phone', '300 1234567'),
        keyboard: TextInputType.phone,
        errorText: c.error('phone'),
        prefix: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
          child: Text(dial, style: const TextStyle(fontSize: 14)),
        ),
      ),
      LabeledField(
        info.label('label_address', 'Address'),
        controller: c.address,
        hint: info.label('ph_address', 'Street, city'),
        errorText: c.error('address'),
      ),
      LabeledField(
        info.label('label_zip_code', 'Zip code'),
        controller: c.zipCode,
        hint: info.label('ph_zip_code', '54000'),
        keyboard: TextInputType.number,
        errorText: c.error('zip_code'),
      ),
    ];
  }

  List<Widget> _education() {
    final info = c.info;
    return [
      LabeledDropdown(
        info.label('label_university', 'University'),
        key: ValueKey('uni-${c.country}'),
        value: c.university,
        items: _unique(c.universityChoices),
        onChanged: (v) => c.update(() => c.university = v),
      ),
      if (c.university == 'Other')
        LabeledField(
          'University name',
          controller: c.universityOther,
          hint: 'Type your university',
          errorText: c.error('university'),
        ),
      if (info.showStudentId)
        LabeledField(
          '${info.label('label_student_id', 'Student ID')} (${info.label('optional', 'optional')})',
          controller: c.studentId,
          hint: info.label('ph_student_id', 'e.g. 21-ARID-1234'),
        ),
      if (info.showRequirements)
        LabeledField(
          info.label('label_requirements', 'Special requirements'),
          controller: c.requirements,
          hint: info.label(
            'ph_requirements',
            'Anything the center should know',
          ),
          maxLines: 3,
        ),
    ];
  }

  List<Widget> _dateTime() {
    final info = c.info;
    final first = info.firstOpenDate;
    final lastDay = info.lastOpenDate;
    if (first == null || lastDay == null) {
      return [
        Text(
          info.label(
            'no_slots',
            'No open days right now. Please check again later.',
          ),
          style: const TextStyle(color: AppColors.muted),
        ),
      ];
    }
    final date = c.date ?? first;
    return [
      if (info.hoursLabel.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            info.hoursLabel,
            style: const TextStyle(fontSize: 12.5, color: AppColors.text),
          ),
        ),
      AppCard(
        padding: const EdgeInsets.all(4),
        child: CalendarDatePicker(
          initialDate: info.isOpen(date) ? date : first,
          firstDate: first,
          lastDate: lastDay,
          selectableDayPredicate: info.isOpen,
          onDateChanged: c.pickDate,
        ),
      ),
      const SizedBox(height: 14),
      const Text(
        'Available time slots',
        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 8),
      if (c.center == null)
        const Text(
          'Choose the exam center first (step 1).',
          style: TextStyle(color: AppColors.muted),
        )
      else if (c.loadingSlots)
        Text(
          info.label('loading_slots', 'Loading time slots…'),
          style: const TextStyle(color: AppColors.muted),
        )
      else if (c.slotsError != null)
        TextButton.icon(
          onPressed: c.loadSlots,
          icon: const Icon(Icons.refresh_rounded),
          label: Text(c.slotsError!),
        )
      else if (c.slots.isEmpty)
        Text(
          info.label('no_slots', 'No free slots on this day.'),
          style: const TextStyle(color: AppColors.muted),
        )
      else
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in c.slots)
              ChoiceChip(
                label: Text(
                  s.left <= 0
                      ? '${s.label} · full'
                      : (s.left == 1 ? '${s.label} · 1 seat' : s.label),
                ),
                selected: c.slot?.start == s.start,
                onSelected: s.left <= 0
                    ? null
                    : (_) => c.update(() => c.slot = s),
              ),
          ],
        ),
    ];
  }

  List<Widget> _documents() {
    final info = c.info;
    if (info.documents.isEmpty) {
      return [
        Text(
          info.label('no_documents', 'No documents are needed.'),
          style: const TextStyle(color: AppColors.text),
        ),
      ];
    }
    return [
      const Text(
        'Upload the documents required by the exam center.',
        style: TextStyle(color: AppColors.text),
      ),
      const SizedBox(height: 14),
      for (var i = 0; i < info.documents.length; i++)
        UploadBox(
          title: info.documents[i].required
              ? info.documents[i].label
              : '${info.documents[i].label} (${info.label('optional', 'optional')})',
          hint: info.documents[i].hint.isNotEmpty
              ? info.documents[i].hint
              : 'JPG, PNG or PDF · max 5 MB',
          fileName: c.files[i] == null ? null : UploadPicker.label(c.files[i]!),
          onTap: () => _pickDocument(i),
        ),
      for (final e in c.errors.entries)
        if (e.key.startsWith('documents'))
          Text(
            e.value.first,
            style: const TextStyle(color: AppColors.red, fontSize: 12),
          ),
    ];
  }

  List<Widget> _review() {
    final info = c.info;
    final money = AppSettingsController.instance.settings.money;
    final d = c.date;
    return [
      AppCard(
        child: Column(
          children: [
            InfoRow('Center', c.center?.name ?? '-'),
            InfoRow('Exam type', c.examType ?? '-'),
            InfoRow(
              'Exam',
              c.examName.text.trim().isEmpty
                  ? (c.courseTitle ?? '-')
                  : c.examName.text.trim(),
            ),
            InfoRow('Date', d == null ? '-' : '${d.day}/${d.month}/${d.year}'),
            InfoRow('Time', c.slot?.label ?? '-'),
            InfoRow('University', c.university ?? '-'),
            InfoRow('Documents', '${c.uploaded.length} uploaded'),
            if (c.examPriceText.isNotEmpty)
              InfoRow('Exam price', c.examPriceText),
            const Divider(),
            InfoRow(
              info.label('fee_label', 'Exam booking fee'),
              info.fee > 0 ? money(info.fee) : info.label('free_label', 'Free'),
              bold: true,
              valueColor: AppColors.primary,
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      const AppCard(
        color: AppColors.lightBlue,
        child: Row(
          children: [
            Icon(Icons.info_outline_rounded, color: AppColors.primary),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'After payment you get a booking number. Offline payments are confirmed after review.',
                style: TextStyle(fontSize: 12.5),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      CheckboxListTile(
        value: c.agree,
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        onChanged: (v) => c.update(() => c.agree = v ?? false),
        title: Text(
          info.label(
            'agree_text',
            'I confirm the details are correct and accept the booking terms.',
          ),
          style: const TextStyle(fontSize: 13),
        ),
      ),
      if (c.error('agree') != null)
        Text(
          c.error('agree')!,
          style: const TextStyle(color: AppColors.red, fontSize: 12),
        ),
    ];
  }
}
