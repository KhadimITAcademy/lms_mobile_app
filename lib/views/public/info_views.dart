import 'package:material_ui/material_ui.dart';

import '../../controllers/app_settings_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../core/network/api_client.dart';
import '../../core/config/feature_flags.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/html_text.dart';
import '../../data/repositories/public_repository.dart';
import '../../models/catalog_models.dart';
import '../../models/content_models.dart';
import '../../models/course_model.dart';
import '../../models/info_models.dart';
import '../../data/repositories/checkout_repository.dart';
import '../widgets/app_logo.dart';
import '../widgets/upload_picker.dart';
import 'cart_checkout_views.dart';
import '../widgets/async_views.dart';
import '../widgets/common_widgets.dart';
import '../widgets/report_button.dart';

/// F15 – Certificate verification (GET /v1/certificates/verify?code=).
class CertificateVerifyView extends StatefulWidget {
  const CertificateVerifyView({super.key});

  @override
  State<CertificateVerifyView> createState() => _CertificateVerifyViewState();
}

class _CertificateVerifyViewState extends State<CertificateVerifyView> {
  final _ctrl = TextEditingController();
  CertificateCheck? _result;
  String? _error;
  bool _busy = false;

  Future<void> _verify() async {
    final code = _ctrl.text.trim();
    if (code.isEmpty) {
      setState(() {
        _result = null;
        _error = 'Please enter the certificate number.';
      });
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
      _result = null;
    });
    try {
      final r = await PublicRepository.instance.verifyCertificate(code);
      if (mounted) setState(() => _result = r);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Something went wrong. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verify Certificate')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Icon(
            Icons.verified_user_rounded,
            size: 64,
            color: AppColors.primary,
          ),
          const SizedBox(height: 10),
          const Text(
            'Check that a certificate is real',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            'Enter the certificate number printed on it.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.text),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _ctrl,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _verify(),
            decoration: const InputDecoration(
              hintText: 'Certificate number',
              prefixIcon: Icon(Icons.badge_outlined),
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _busy ? null : _verify,
            child: _busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                    ),
                  )
                : const Text('Verify'),
          ),
          const SizedBox(height: 18),
          if (_error != null)
            AppCard(
              color: const Color(0xFFFDECEC),
              child: Row(
                children: [
                  const Icon(Icons.error_outline_rounded, color: AppColors.red),
                  const SizedBox(width: 10),
                  Expanded(child: Text(_error!)),
                ],
              ),
            ),
          if (_result != null)
            AppCard(
              color: AppColors.mint,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.check_circle_rounded, color: AppColors.green),
                      SizedBox(width: 8),
                      Text(
                        'Valid certificate',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.green,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 22),
                  InfoRow(
                    'Student',
                    _result!.student.isEmpty ? '-' : _result!.student,
                  ),
                  InfoRow('Course', _result!.course),
                  if (_result!.instructor.isNotEmpty)
                    InfoRow('Instructor', _result!.instructor),
                  InfoRow('Issued', _result!.issued),
                  InfoRow('Certificate no.', _result!.identifier),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// F16 – About us (GET /v1/pages/about: counters, leadership, instructors).
class AboutView extends StatelessWidget {
  const AboutView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: const Text('About Us')),
      body: ApiLoader<AboutData>(
        load: PublicRepository.instance.about,
        builder: (context, a) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.heroBg,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Column(
                children: [
                  AppLogo(height: 50),
                  SizedBox(height: 12),
                  Text(
                    'Empowering Careers Through Industry Relevant Learning',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            const SectionHeader(
              'Our Story',
              padding: EdgeInsets.fromLTRB(0, 22, 0, 8),
            ),
            Text(
              'IT Academy Pro is an online learning platform for IT certification training in Pakistan. '
              'We help students and professionals get certified in CompTIA, AWS, Microsoft, Cisco, PMI and more, '
              '${FeatureFlags.examSales ? 'with video courses, live trainings, official exam vouchers and proctored exam centers.' : 'with video courses, live trainings and quizzes.'}',
              style: const TextStyle(color: AppColors.text, height: 1.6),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: StatCard(
                    icon: Icons.groups_rounded,
                    value: SiteStats.label(a.stats.students),
                    label: 'Learners',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatCard(
                    icon: Icons.verified_rounded,
                    value: SiteStats.label(a.stats.instructors),
                    label: 'Instructors',
                    color: AppColors.orange,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatCard(
                    icon: Icons.ondemand_video_rounded,
                    value: SiteStats.label(a.stats.courses),
                    label: 'Courses',
                    color: AppColors.red,
                  ),
                ),
              ],
            ),
            if (a.leadership != null) ...[
              SectionHeader(
                a.leadership!.tag.isNotEmpty ? a.leadership!.tag : 'Leadership',
                padding: const EdgeInsets.fromLTRB(0, 22, 0, 8),
              ),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        UserAvatar(
                          a.leadership!.name,
                          size: 60,
                          photo: a.leadership!.photo,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                a.leadership!.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                a.leadership!.designation,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.text,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (a.leadership!.title.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        a.leadership!.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    for (final p in a.leadership!.paragraphs) ...[
                      const SizedBox(height: 8),
                      Text(
                        htmlToText(p),
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.text,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            if (a.instructors.isNotEmpty) ...[
              const SectionHeader(
                'Meet our instructors',
                padding: EdgeInsets.fromLTRB(0, 22, 0, 8),
              ),
              SizedBox(
                height: 120,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: a.instructors.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, i) {
                    final ins = a.instructors[i];
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => context.go(AppRoutes.instructorProfile, ins),
                      child: SizedBox(
                        width: 90,
                        child: Column(
                          children: [
                            UserAvatar(ins.name, size: 64, photo: ins.photo),
                            const SizedBox(height: 6),
                            Text(
                              ins.name,
                              maxLines: 2,
                              textAlign: TextAlign.center,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// F16 – Contact us. Contact details, office locations and the subjects come
/// from GET /v1/pages/contact (the app settings copy shows while it loads /
/// offline); the form sends POST /v1/contact.
class ContactView extends StatefulWidget {
  /// "Report" of a visitor: subject and message are filled in.
  final ReportItem? report;
  const ContactView({super.key, this.report});

  @override
  State<ContactView> createState() => _ContactViewState();
}

class _ContactViewState extends State<ContactView> {
  ContactPageData? _page;
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  late final _subject = TextEditingController(text: widget.report?.subject);
  late final _message = TextEditingController(text: widget.report?.message);
  String? _pickedSubject;
  Map<String, String> _errors = {};
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final u = AuthController.instance.user;
    if (u != null) {
      _name.text = u.name;
      _email.text = u.email;
      _phone.text = u.phone;
    }
    PublicRepository.instance
        .contactPage()
        .then((p) {
          if (mounted) setState(() => _page = p);
        })
        .catchError((_) {
          // the settings copy stays
        });
  }

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _subject, _message]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _send() async {
    final subject = _pickedSubject ?? _subject.text;
    setState(() {
      _busy = true;
      _errors = {};
    });
    try {
      final msg = await PublicRepository.instance.sendContact(
        name: _name.text,
        email: _email.text,
        phone: _phone.text,
        subject: subject,
        message: _message.text,
      );
      if (!mounted) return;
      _message.clear();
      _subject.clear();
      setState(() => _pickedSubject = null);
      showSnack(context, msg);
      if (widget.report != null) Navigator.pop(context);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(
        () => _errors = {
          for (final f in ['name', 'email', 'phone', 'subject', 'message'])
            if (e.field(f) != null) f: e.field(f)!,
        },
      );
      showSnack(context, e.message);
    } catch (_) {
      if (mounted) {
        showSnack(context, 'Something went wrong. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppSettingsController.instance.settings;
    final p = _page;
    String pick(String? a, String b) => (a ?? '').isNotEmpty ? a! : b;
    final items = [
      (Icons.location_on_rounded, 'Address', pick(p?.address, s.address)),
      (Icons.phone_rounded, 'Phone', pick(p?.phone, s.phone)),
      (Icons.email_rounded, 'Email', pick(p?.email, s.email)),
      if (FeatureFlags.chat) (Icons.chat_rounded, 'WhatsApp', pick(p?.whatsapp, s.whatsapp)),
      (
        Icons.schedule_rounded,
        'Office hours',
        pick(p?.officeHours, s.officeHours),
      ),
    ].where((i) => i.$3.isNotEmpty).toList();
    final report = widget.report != null;
    final subjects = report ? const <String>[] : p?.subjects ?? const <String>[];
    return Scaffold(
      appBar: AppBar(title: Text(report ? 'Report' : 'Contact Us')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (!report && p != null && p.subtitle.isNotEmpty) ...[
            Text(
              p.subtitle,
              style: const TextStyle(color: AppColors.text, height: 1.5),
            ),
            const SizedBox(height: 14),
          ],
          if (!report) for (final i in items)
            AppCard(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.lightBlue,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(i.$1, color: AppColors.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          i.$2,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                        Text(
                          i.$3,
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          if (!report && p != null && p.locations.isNotEmpty) ...[
            const SectionHeader(
              'Our offices',
              padding: EdgeInsets.fromLTRB(0, 8, 0, 8),
            ),
            for (final l in p.locations)
              AppCard(
                margin: const EdgeInsets.only(bottom: 10),
                onTap: l.mapUrl == null
                    ? null
                    : () => showSnack(context, l.mapUrl!),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.map_rounded, color: AppColors.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.city,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          if (l.tag.isNotEmpty)
                            Text(
                              l.tag,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.primary,
                              ),
                            ),
                          Text(
                            l.address,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
          SectionHeader(
            report ? 'Tell us what is wrong' : 'Send us a message',
            padding: const EdgeInsets.fromLTRB(0, 14, 0, 10),
          ),
          LabeledField(
            'Name',
            hint: 'Your name',
            controller: _name,
            errorText: _errors['name'],
          ),
          LabeledField(
            'Email',
            hint: 'you@example.com',
            controller: _email,
            keyboard: TextInputType.emailAddress,
            errorText: _errors['email'],
          ),
          LabeledField(
            'Phone',
            hint: '+92 300 1234567',
            controller: _phone,
            keyboard: TextInputType.phone,
            errorText: _errors['phone'],
          ),
          if (subjects.isNotEmpty)
            LabeledDropdown(
              'Subject',
              value: _pickedSubject,
              items: subjects,
              onChanged: (v) => setState(() => _pickedSubject = v),
            )
          else
            LabeledField(
              'Subject',
              hint: 'How can we help?',
              controller: _subject,
              errorText: _errors['subject'],
            ),
          if (subjects.isNotEmpty && _errors['subject'] != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                _errors['subject']!,
                style: const TextStyle(color: AppColors.red, fontSize: 12),
              ),
            ),
          LabeledField(
            'Message',
            hint: 'Write your message (at least 10 letters)',
            maxLines: report ? 8 : 4,
            controller: _message,
            errorText: _errors['message'],
          ),
          ElevatedButton(
            onPressed: _busy ? null : _send,
            child: Text(_busy ? 'Sending…' : 'Send Message'),
          ),
        ],
      ),
    );
  }
}

/// F16 – Careers (GET /v1/careers: open jobs) and job details.
/// Applying needs a CV file: the app has no file picker yet, so the details
/// sheet points to the website for now.
class CareersView extends StatelessWidget {
  const CareersView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Careers')),
      body: ApiLoader<List<JobModel>>(
        load: PublicRepository.instance.careers,
        builder: (context, jobs) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Join our team',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const Text(
              'Help us build the future of IT education in Pakistan.',
              style: TextStyle(color: AppColors.text),
            ),
            const SizedBox(height: 16),
            if (jobs.isEmpty)
              const EmptyState(
                icon: Icons.work_off_outlined,
                title: 'No open jobs right now',
                message: 'Please check again later.',
              ),
            for (final j in jobs)
              AppCard(
                margin: const EdgeInsets.only(bottom: 12),
                onTap: () => _details(context, j),
                child: Row(
                  children: [
                    const Icon(
                      Icons.work_outline_rounded,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            j.title,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              if (j.type.isNotEmpty) TagChip(j.type),
                              if (j.location.isNotEmpty)
                                TagChip(j.location, color: AppColors.purple),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Text(
                      j.posted,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _details(BuildContext context, JobModel j) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (c) => SizedBox(
        height: MediaQuery.of(c).size.height * 0.8,
        child: ApiLoader<JobDetails>(
          load: () => PublicRepository.instance.career(j.id),
          refreshable: false,
          builder: (c, d) => ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            children: [
              Text(
                d.job.title,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                [
                  d.job.type,
                  d.job.location,
                  d.job.hours,
                ].where((x) => x.isNotEmpty).join(' · '),
                style: const TextStyle(color: AppColors.text),
              ),
              const SizedBox(height: 10),
              if (d.job.salary.isNotEmpty) InfoRow('Salary', d.job.salary),
              if (d.job.vacancies > 0)
                InfoRow('Vacancies', '${d.job.vacancies}'),
              if (d.job.deadline.isNotEmpty)
                InfoRow('Apply by', d.job.deadline),
              for (final (title, html) in [
                ('Job description', d.description),
                ('Requirements', d.requirements),
                ('Benefits', d.benefits),
              ])
                if (htmlToText(html).isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    htmlToText(html),
                    style: const TextStyle(color: AppColors.text, height: 1.5),
                  ),
                ],
              const SizedBox(height: 16),
              ElevatedButton.icon(
                key: const ValueKey('applyJob'),
                onPressed: () {
                  Navigator.pop(c);
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => CareerApplyView(job: d.job)));
                },
                icon: const Icon(Icons.send_rounded),
                label: const Text('Apply Now'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// F16 – Apply for a job (POST /v1/careers/{id}/apply): name, email, phone,
/// cover letter, CV (PDF / Word, max 2 MB), like the website's Careers form.
class CareerApplyView extends StatefulWidget {
  final JobModel job;
  const CareerApplyView({super.key, required this.job});

  @override
  State<CareerApplyView> createState() => _CareerApplyViewState();
}

class _CareerApplyViewState extends State<CareerApplyView> {
  late final _name = TextEditingController(text: AuthController.instance.user?.name ?? '');
  late final _email = TextEditingController(text: AuthController.instance.user?.email ?? '');
  late final _phone = TextEditingController(text: AuthController.instance.user?.phone ?? '');
  final _letter = TextEditingController();
  UploadFile? _cv;
  Map<String, String> _errors = {};
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _letter]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pick() async {
    final f = await UploadPicker.pick(context, types: const ['pdf', 'doc', 'docx'], maxKb: 2048);
    if (f != null && mounted) setState(() => _cv = f);
  }

  Future<void> _submit() async {
    final errors = <String, String>{};
    if (_name.text.trim().isEmpty) errors['full_name'] = 'Please enter your full name.';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(_email.text.trim())) {
      errors['email'] = 'Please enter a valid email address.';
    }
    if (_cv == null) errors['cv'] = 'Please upload your CV.';
    if (errors.isNotEmpty) return setState(() => _errors = errors);

    setState(() {
      _busy = true;
      _errors = {};
    });
    try {
      final msg = await PublicRepository.instance.applyCareer(widget.job.id,
          name: _name.text, email: _email.text, phone: _phone.text, coverLetter: _letter.text, cv: _cv!);
      if (!mounted) return;
      showSnack(context, msg);
      Navigator.pop(context);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errors = {
            for (final k in ['full_name', 'email', 'phone', 'cover_letter', 'cv'])
              if (e.field(k) != null) k: e.field(k)!,
          });
      if (e.errors.isEmpty) showSnack(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Apply for this job')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(widget.job.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 14),
          LabeledField('Full name', controller: _name, errorText: _errors['full_name']),
          LabeledField('Email',
              controller: _email, keyboard: TextInputType.emailAddress, errorText: _errors['email']),
          LabeledField('Phone (optional)',
              controller: _phone, keyboard: TextInputType.phone, errorText: _errors['phone']),
          LabeledField('Cover letter (optional)',
              controller: _letter, maxLines: 5, errorText: _errors['cover_letter']),
          UploadBox(
            title: 'Upload your CV',
            hint: 'PDF, DOC or DOCX · max 2 MB',
            fileName: _cv?.name,
            onTap: _busy ? () {} : _pick,
          ),
          if (_errors['cv'] != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(_errors['cv']!, style: const TextStyle(color: AppColors.red, fontSize: 12)),
            ),
          ElevatedButton(
            onPressed: _busy ? null : _submit,
            child: Text(_busy ? 'Sending…' : 'Submit Application'),
          ),
        ],
      ),
    );
  }
}

/// F16 – FAQ (GET /v1/pages/faq: admin > Website settings > FAQs).
class FaqView extends StatelessWidget {
  const FaqView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('FAQ')),
      body: ApiLoader<List<FaqModel>>(
        load: () async => FeatureFlags.faqs(await PublicRepository.instance.faq()),
        isEmpty: (l) => l.isEmpty,
        builder: (context, faqs) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [for (final f in faqs) FaqTile(f)],
        ),
      ),
    );
  }
}

class FaqTile extends StatelessWidget {
  final FaqModel f;
  const FaqTile(this.f, {super.key});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.zero,
      child: ExpansionTile(
        shape: const Border(),
        title: Text(
          f.question,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        expandedAlignment: Alignment.centerLeft,
        children: [
          Text(
            htmlToText(f.answer),
            style: const TextStyle(color: AppColors.text, height: 1.5),
          ),
        ],
      ),
    );
  }
}

/// F16 – Help center (GET /v1/help-center: knowledge base groups → articles).
/// The search box filters the loaded article titles.
class HelpCenterView extends StatefulWidget {
  const HelpCenterView({super.key});

  @override
  State<HelpCenterView> createState() => _HelpCenterViewState();
}

class _HelpCenterViewState extends State<HelpCenterView> {
  String _q = '';

  Future<(List<HelpGroup>, List<FaqModel>)> _load() async {
    final (first, faqs) = await PublicRepository.instance.helpCenter();
    final groups = [...first.items];
    // the knowledge base is small: load every page
    var page = first;
    while (page.hasMore && page.page < 10) {
      page = (await PublicRepository.instance.helpCenter(page: page.page + 1))
          .$1;
      groups.addAll(page.items);
    }
    return (groups, FeatureFlags.faqs(faqs));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Help Center')),
      body: ApiLoader<(List<HelpGroup>, List<FaqModel>)>(
        load: _load,
        builder: (context, data) {
          final (groups, faqs) = data;
          final q = _q.toLowerCase();
          final shown = [
            for (final g in groups)
              if (q.isEmpty || g.title.toLowerCase().contains(q))
                g
              else if (g.articles.any((a) => a.$2.toLowerCase().contains(q)))
                HelpGroup(
                  g.id,
                  g.title,
                  g.articles
                      .where((a) => a.$2.toLowerCase().contains(q))
                      .toList(),
                ),
          ];
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              if (groups.isNotEmpty) ...[
                TextField(
                  onChanged: (v) => setState(() => _q = v.trim()),
                  decoration: const InputDecoration(
                    hintText: 'Search help articles',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              if (groups.isNotEmpty && shown.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(bottom: 16),
                  child: Text(
                    'No articles match your search.',
                    style: TextStyle(color: AppColors.muted),
                  ),
                ),
              for (final g in shown)
                AppCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: EdgeInsets.zero,
                  child: ExpansionTile(
                    // a new tile when a search starts / ends, so the matching
                    // groups open (initiallyExpanded is read only once)
                    key: ValueKey('help-${g.id}-${q.isNotEmpty}'),
                    shape: const Border(),
                    initiallyExpanded: q.isNotEmpty,
                    leading: const Icon(
                      Icons.menu_book_rounded,
                      color: AppColors.primary,
                    ),
                    title: Text(
                      g.title,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${g.articles.length} articles',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                    children: [
                      for (final a in g.articles)
                        ListTile(
                          dense: true,
                          leading: const Icon(Icons.article_outlined),
                          title: Text(a.$2),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  HelpArticleView(id: a.$1, title: a.$2),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              if (faqs.isNotEmpty) ...[
                const SectionHeader(
                  'Frequently asked questions',
                  padding: EdgeInsets.fromLTRB(0, 14, 0, 8),
                ),
                for (final f in faqs) FaqTile(f),
              ],
              const SizedBox(height: 8),
              MenuTile(
                icon: Icons.quiz_rounded,
                title: 'All frequently asked questions',
                onTap: () => context.go(AppRoutes.faq),
              ),
              MenuTile(
                icon: Icons.mail_rounded,
                title: 'Still need help? Contact us',
                onTap: () => context.go(AppRoutes.contact),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// One help article (GET /v1/help-center/articles/{id}).
class HelpArticleView extends StatelessWidget {
  final int id;
  final String title;
  const HelpArticleView({super.key, required this.id, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      body: ApiLoader<HelpArticle>(
        load: () => PublicRepository.instance.helpArticle(id),
        builder: (context, a) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          children: [
            if (a.group.isNotEmpty) TagChip(a.group),
            const SizedBox(height: 10),
            Text(
              a.title,
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
            ),
            if (a.updated.isNotEmpty)
              Text(
                'Updated ${a.updated}',
                style: const TextStyle(color: AppColors.muted, fontSize: 12.5),
              ),
            const SizedBox(height: 16),
            Text(
              htmlToText(a.content),
              style: const TextStyle(color: AppColors.text, height: 1.6),
            ),
            if (a.related.isNotEmpty) ...[
              const SectionHeader(
                'Related articles',
                padding: EdgeInsets.fromLTRB(0, 22, 0, 8),
              ),
              for (final r in a.related)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.article_outlined),
                  title: Text(r.$2),
                  onTap: () => Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (_) => HelpArticleView(id: r.$1, title: r.$2),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// F16 – NCTA page (GET /v1/pages/ncta: title, text, fee, NCTA list) and its
/// booking form (POST /v1/ncta, multipart). Countries and universities come
/// from GET /v1/exam-booking, like the website form. A guest gets an account
/// (and its token) with the booking; then the fee is paid like on the website.
class NctaView extends StatefulWidget {
  const NctaView({super.key});

  @override
  State<NctaView> createState() => _NctaViewState();
}

class _NctaViewState extends State<NctaView> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _universityText = TextEditingController();
  String? _country = 'Pakistan';
  String? _university;
  String? _ncta;
  UploadFile? _cnic;
  UploadFile? _approval;
  bool _sending = false;
  Map<String, List<String>> _errors = const {};
  ExamBookingInfo _lists = const ExamBookingInfo();

  @override
  void initState() {
    super.initState();
    final u = AuthController.instance.user;
    if (u != null) {
      _name.text = u.name;
      _email.text = u.email;
      _phone.text = u.phone;
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _address, _universityText]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<NctaPageData> _load() async {
    final page = await PublicRepository.instance.ncta();
    try {
      _lists = await PublicRepository.instance.examBooking();
    } catch (_) {
      _lists = const ExamBookingInfo();
    }
    return page;
  }

  String? _err(String key) => _errors[key]?.first;

  List<String> get _universities => _lists.universities[_country] ?? const [];

  Future<void> _pick(bool cnic) async {
    final f = await UploadPicker.pick(
      context,
      types: const ['pdf', 'jpg', 'jpeg', 'png'],
      maxKb: 5120,
    );
    if (f != null) setState(() => cnic ? _cnic = f : _approval = f);
  }

  Future<void> _submit() async {
    final local = <String, List<String>>{
      if (_name.text.trim().length < 2)
        'name': ['Please enter your full name.'],
      if (!_email.text.contains('@'))
        'email': ['Please enter your email address.'],
      if (_phone.text.trim().length < 7)
        'phone': ['Please enter your phone number.'],
      if ((_country ?? '').isEmpty) 'country': ['Please choose your country.'],
      if ((_universities.isNotEmpty
                  ? _university ?? ''
                  : _universityText.text.trim())
              .length <
          2)
        'university': ['Please choose your university.'],
      if (_address.text.trim().length < 5)
        'address': ['Please enter your address.'],
      if (_ncta == null) 'ncta': ['Please choose an NCTA.'],
      if (_cnic == null)
        'documents.cnic': ['Please upload your CNIC or passport.'],
      if (_approval == null)
        'documents.approval': ['Please upload your university approval.'],
    };
    setState(() => _errors = local);
    if (local.isNotEmpty) {
      showSnack(context, local.values.first.first);
      return;
    }
    setState(() => _sending = true);
    try {
      final res = await CheckoutRepository.instance.ncta(
        {
          'name': _name.text.trim(),
          'email': _email.text.trim(),
          'phone': _phone.text.trim(),
          'country': _country!,
          'university': _universities.isNotEmpty
              ? _university!
              : _universityText.text.trim(),
          'address': _address.text.trim(),
          'ncta': _ncta!,
          'device_name': 'phone',
        },
        _cnic!,
        _approval!,
      );
      if (mounted) await openBookingResult(context, res);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errors = e.errors);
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
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Widget _errorLine(String key) => _err(key) == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            _err(key)!,
            style: const TextStyle(color: AppColors.red, fontSize: 12),
          ),
        );

  @override
  Widget build(BuildContext context) {
    final loggedIn = AuthController.instance.isLoggedIn;
    return Scaffold(
      appBar: AppBar(title: const Text('NCTA Proctoring')),
      body: ApiLoader<NctaPageData>(
        load: _load,
        builder: (context, n) {
          final body = htmlToText(n.body);
          final countries = [for (final c in _lists.countries) c.$2];
          if (_country != null &&
              countries.isNotEmpty &&
              !countries.contains(_country)) {
            _country = null;
          }
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          n.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (n.subtitle.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            n.subtitle,
                            style: const TextStyle(
                              color: Colors.white70,
                              height: 1.5,
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Text(
                          'Fee: ${n.feeText}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (body.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      body,
                      style: const TextStyle(
                        color: AppColors.text,
                        height: 1.6,
                      ),
                    ),
                  ],
                  const SectionHeader(
                    'Book your seat',
                    padding: EdgeInsets.fromLTRB(0, 22, 0, 10),
                  ),
                  LabeledField(
                    'Full name',
                    controller: _name,
                    hint: 'As on your ID',
                    errorText: _err('name'),
                  ),
                  LabeledField(
                    'Email',
                    controller: _email,
                    hint: 'you@example.com',
                    readOnly: loggedIn,
                    keyboard: TextInputType.emailAddress,
                    errorText: _err('email'),
                  ),
                  LabeledField(
                    'Phone',
                    controller: _phone,
                    hint: '+92 300 1234567',
                    keyboard: TextInputType.phone,
                    errorText: _err('phone'),
                  ),
                  if (countries.isNotEmpty)
                    LabeledDropdown(
                      'Country',
                      value: _country,
                      items: countries,
                      hint: 'Choose your country',
                      onChanged: (v) => setState(() {
                        _country = v;
                        _university = null;
                      }),
                    ),
                  _errorLine('country'),
                  if (_universities.isNotEmpty)
                    LabeledDropdown(
                      'University',
                      value: _universities.contains(_university)
                          ? _university
                          : null,
                      items: _universities,
                      hint: 'Choose your university',
                      onChanged: (v) => setState(() => _university = v),
                    )
                  else
                    LabeledField(
                      'University',
                      controller: _universityText,
                      hint: 'e.g. University of Phoenix',
                    ),
                  _errorLine('university'),
                  LabeledField(
                    'Address',
                    controller: _address,
                    hint: 'Street, city, postal code',
                    maxLines: 2,
                    errorText: _err('address'),
                  ),
                  LabeledDropdown(
                    'NCTA',
                    value: n.options.contains(_ncta) ? _ncta : null,
                    items: n.options,
                    hint: 'Choose an NCTA',
                    onChanged: (v) => setState(() => _ncta = v),
                  ),
                  _errorLine('ncta'),
                  UploadBox(
                    title: 'CNIC / passport',
                    hint: 'JPG, PNG or PDF · max 5 MB',
                    fileName: _cnic == null ? null : UploadPicker.label(_cnic!),
                    onTap: () => _pick(true),
                  ),
                  _errorLine('documents.cnic'),
                  UploadBox(
                    title: 'University approval / exam instructions',
                    hint: 'JPG, PNG or PDF · max 5 MB',
                    fileName: _approval == null
                        ? null
                        : UploadPicker.label(_approval!),
                    onTap: () => _pick(false),
                  ),
                  _errorLine('documents.approval'),
                  const SizedBox(height: 6),
                  ElevatedButton(
                    onPressed: _sending || n.options.isEmpty ? null : _submit,
                    child: _sending
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.4),
                          )
                        : Text(
                            n.buttonLabel.isNotEmpty
                                ? n.buttonLabel
                                : 'Book NCTA Exam',
                          ),
                  ),
                  if (n.options.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        'No NCTA is open for booking right now.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.text),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// F16 – Legal pages (GET /v1/pages/policy/{privacy|terms|refund|cookie}).
class LegalView extends StatelessWidget {
  final String title;
  const LegalView({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: Text(title)),
      body: ApiLoader<PolicyPage>(
        load: () => PublicRepository.instance.policy(PolicyPage.slugFor(title)),
        builder: (context, p) {
          final intro = htmlToText(p.intro);
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                p.title.isNotEmpty ? p.title : title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (p.updated.isNotEmpty)
                Text(
                  'Last updated: ${p.updated}',
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12.5,
                  ),
                ),
              if (p.subtitle.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(p.subtitle, style: const TextStyle(color: AppColors.text)),
              ],
              const SizedBox(height: 16),
              if (intro.isNotEmpty) ...[
                Text(
                  intro,
                  style: const TextStyle(color: AppColors.text, height: 1.6),
                ),
                const SizedBox(height: 16),
              ],
              for (final (h, html) in p.sections) ...[
                Text(
                  h,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  htmlToText(html),
                  style: const TextStyle(color: AppColors.text, height: 1.6),
                ),
                const SizedBox(height: 16),
              ],
              if (p.helpTitle.isNotEmpty || p.helpText.isNotEmpty)
                AppCard(
                  color: AppColors.lightBlue,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.helpTitle,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        htmlToText(p.helpText),
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// F24 – AI chatbot (web: /chatbot/message).
class ChatbotView extends StatefulWidget {
  const ChatbotView({super.key});

  @override
  State<ChatbotView> createState() => _ChatbotViewState();
}

class _ChatbotViewState extends State<ChatbotView> {
  final _ctrl = TextEditingController();
  final List<ChatMessage> _messages = [
    const ChatMessage(
      'Hi! 👋 I am the IT Academy assistant. Ask me about courses, vouchers or exam booking.',
      false,
      'now',
    ),
  ];

  void _send([String? text]) {
    final t = (text ?? _ctrl.text).trim();
    if (t.isEmpty) return;
    setState(() {
      _messages.add(ChatMessage(t, true, 'now'));
      _messages.add(
        const ChatMessage(
          'Great question! Our Security+ course is \$149 and the exam voucher is \$299. '
              'Would you like me to open the course page?',
          false,
          'now',
        ),
      );
    });
    _ctrl.clear();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            CircleAvatar(
              backgroundColor: AppColors.lavender,
              child: Icon(Icons.smart_toy_rounded, color: AppColors.purple),
            ),
            SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('AI Assistant'),
                Text(
                  'Online',
                  style: TextStyle(fontSize: 11.5, color: AppColors.green),
                ),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [for (final m in _messages) ChatBubble(message: m)],
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (final q in [
                  'Security+ price?',
                  'How to book an exam?',
                  'Do you have AWS courses?',
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      label: Text(q),
                      onPressed: () => _send(q),
                    ),
                  ),
              ],
            ),
          ),
          ChatInput(controller: _ctrl, onSend: _send),
        ],
      ),
    );
  }
}

/// Chat bubble shared by Messages, Support and Chatbot.
class ChatBubble extends StatelessWidget {
  final ChatMessage message;
  const ChatBubble({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final me = message.fromMe;
    return Align(
      alignment: me ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.76,
        ),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
        decoration: BoxDecoration(
          color: me ? AppColors.primary : Colors.white,
          border: me ? null : Border.all(color: AppColors.border),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(me ? 16 : 4),
            bottomRight: Radius.circular(me ? 4 : 16),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              message.text,
              style: TextStyle(
                color: me ? Colors.white : AppColors.dark,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  message.time,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: me ? Colors.white70 : AppColors.muted,
                  ),
                ),
                if (me) ...[
                  const SizedBox(width: 4),
                  Icon(
                    Icons.done_all_rounded,
                    size: 14,
                    color: message.read ? AppColors.lime : Colors.white70,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class ChatInput extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSend;
  final bool attach;

  /// The paper-clip button (pick a picture / video); [busy] = sending.
  final VoidCallback? onAttach;
  final bool busy;
  const ChatInput({
    super.key,
    required this.controller,
    required this.onSend,
    this.attach = false,
    this.onAttach,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        8,
        8,
        8,
        8 + MediaQuery.of(context).padding.bottom,
      ),
      color: Colors.white,
      child: Row(
        children: [
          if (attach)
            IconButton(
              tooltip: 'Attach a picture or video',
              icon: const Icon(Icons.attach_file_rounded),
              onPressed: busy ? null : (onAttach ?? () => showSnack(context, 'Pick an image or video')),
            ),
          Expanded(
            child: TextField(
              controller: controller,
              onSubmitted: (_) => onSend(),
              decoration: InputDecoration(
                hintText: 'Type a message…',
                fillColor: AppColors.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          IconButton.filled(
            tooltip: 'Send',
            onPressed: busy ? null : onSend,
            icon: busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                : const Icon(Icons.send_rounded),
          ),
        ],
      ),
    );
  }
}
