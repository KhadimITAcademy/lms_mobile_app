import 'package:material_ui/material_ui.dart';

import '../core/network/api_client.dart';
import '../data/repositories/checkout_repository.dart';
import '../data/repositories/public_repository.dart';
import '../models/checkout_models.dart';
import '../models/info_models.dart';
import '../models/user_model.dart';

/// 6-step exam booking form (F14). The choices come from GET /v1/exam-booking
/// ([info]); the free time slots of a day from /v1/exam-booking/slots; the
/// exam price from /v1/exam-booking/price. [submit] sends the form with the
/// documents (POST /v1/exam-booking, website ExamBookingController@store
/// rules); the answer carries the order to pay.
class ExamBookingController extends ChangeNotifier {
  int step = 0;
  static const steps = [
    'Exam',
    'Personal',
    'Education',
    'Date & time',
    'Documents',
    'Review & pay',
  ];

  ExamBookingInfo info = const ExamBookingInfo();

  ExamCenter? center;
  String? examType;
  int? courseId;
  String? country = 'Pakistan';
  String? university;
  DateTime? date;
  ExamSlot? slot;
  /// chosen documents: index → file
  final Map<int, UploadFile> files = {};
  Set<int> get uploaded => files.keys.toSet();

  // text fields (website form names)
  final name = TextEditingController();
  final email = TextEditingController();
  final phone = TextEditingController();
  final address = TextEditingController();
  final zipCode = TextEditingController();
  final examName = TextEditingController();
  final examCode = TextEditingController();
  final universityOther = TextEditingController();
  final studentId = TextEditingController();
  final requirements = TextEditingController();
  bool agree = false;
  bool submitting = false;
  Map<String, List<String>> errors = const {};

  // slots of [date]
  List<ExamSlot> slots = const [];
  bool loadingSlots = false;
  String? slotsError;

  // exam price of [courseId]
  double? examPrice;
  String examPriceText = '';
  String examPriceNote = '';
  bool loadingPrice = false;

  String? get courseTitle {
    for (final c in info.courses) {
      if (c.$1 == courseId) return c.$2;
    }
    return null;
  }

  List<String> get universityChoices => [
        ...?info.universities[country],
        'Other',
      ];

  void setInfo(ExamBookingInfo i) {
    info = i;
    if (i.centers.length == 1) center = i.centers.first;
    date ??= i.firstOpenDate;
  }

  void next() {
    if (step < steps.length - 1) {
      step++;
      notifyListeners();
    }
  }

  void back() {
    if (step > 0) {
      step--;
      notifyListeners();
    }
  }

  void goTo(int i) {
    step = i;
    notifyListeners();
  }

  void update(VoidCallback fn) {
    fn();
    notifyListeners();
  }

  void pickCenter(ExamCenter? c) {
    center = c;
    if (c != null && !c.examTypes.contains(examType)) examType = null;
    slot = null;
    slots = const [];
    notifyListeners();
    loadSlots();
  }

  void pickCountry(String? c) {
    country = c;
    university = null;
    notifyListeners();
  }

  Future<void> pickCourse(int? id) async {
    final oldTitle = courseTitle;
    courseId = id;
    // the exam name starts as the course title (the student can change it)
    if (examName.text.trim().isEmpty || examName.text == oldTitle) {
      examName.text = courseTitle ?? '';
    }
    examPrice = null;
    examPriceText = '';
    examPriceNote = '';
    notifyListeners();
    if (id == null) return;
    loadingPrice = true;
    notifyListeners();
    try {
      final (amount, text, note) = await PublicRepository.instance.examPrice(id);
      if (courseId != id) return; // another course was picked meanwhile
      examPrice = amount;
      examPriceText = text;
      examPriceNote = amount == null ? note : '';
    } catch (_) {
      examPriceNote = 'The exam price could not be checked right now.';
    } finally {
      loadingPrice = false;
      notifyListeners();
    }
  }

  void pickDate(DateTime d) {
    date = d;
    slot = null;
    notifyListeners();
    loadSlots();
  }

  Future<void> loadSlots() async {
    final c = center;
    final d = date;
    if (c == null || d == null) return;
    loadingSlots = true;
    slotsError = null;
    notifyListeners();
    try {
      final list = await PublicRepository.instance.examSlots(c.index, d);
      if (date != d || center != c) return;
      slots = list;
    } catch (_) {
      slots = const [];
      slotsError = 'Could not load the time slots.';
    } finally {
      loadingSlots = false;
      notifyListeners();
    }
  }

  // ---------------- sending (API Phase 4) ----------------

  /// Fills name / email / phone from the logged-in user (once).
  void prefill(UserModel? u) {
    if (u == null) return;
    if (name.text.isEmpty) name.text = u.name;
    if (email.text.isEmpty) email.text = u.email;
    if (phone.text.isEmpty) phone.text = u.phone;
  }

  String get dialCode =>
      info.countries.where((e) => e.$2 == country).firstOrNull?.$3 ?? '';

  /// The step that holds a form field (to jump to it after a server error).
  static int stepOf(String field) {
    if (field.startsWith('documents')) return 4;
    return switch (field) {
      'center' || 'exam_type' || 'course_id' || 'exam_name' => 0,
      'name' || 'email' || 'country' || 'phone' || 'address' || 'zip_code' => 1,
      'university' || 'student_id' || 'requirements' => 2,
      'exam_date' || 'start_time' => 3,
      _ => 5,
    };
  }

  String? error(String field) {
    final l = errors[field];
    return l == null || l.isEmpty ? null : l.first;
  }

  static String _ymd(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// The website form's fields.
  Map<String, String> fields() {
    final local = phone.text.trim();
    final dial = dialCode;
    return {
      'center': '${center?.index ?? ''}',
      'exam_type': examType ?? '',
      'course_id': '${courseId ?? ''}',
      'exam_name': examName.text.trim(),
      'name': name.text.trim(),
      'email': email.text.trim(),
      'country': country ?? '',
      // the website joins the dial code and the number the same way
      'phone': dial.isEmpty || local.startsWith('+') ? local : '$dial $local',
      'address': address.text.trim(),
      'zip_code': zipCode.text.trim(),
      'university': university == 'Other' ? universityOther.text.trim() : (university ?? ''),
      'student_id': studentId.text.trim(),
      'requirements': requirements.text.trim(),
      'exam_date': date == null ? '' : _ymd(date!),
      'start_time': slot?.start ?? '',
      'agree': agree ? '1' : '0',
    };
  }

  /// Sends the booking. Throws [ApiException]; its field errors go to
  /// [errors] and the form jumps to the first step with an error.
  Future<CheckoutResult> submit({String deviceName = 'phone'}) async {
    submitting = true;
    errors = const {};
    notifyListeners();
    try {
      return await CheckoutRepository.instance
          .examBooking({...fields(), 'device_name': deviceName}, files);
    } on ApiException catch (e) {
      errors = e.errors;
      if (e.errors.isNotEmpty) {
        step = e.errors.keys.map(stepOf).reduce((a, b) => a < b ? a : b);
      }
      rethrow;
    } finally {
      submitting = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    for (final c in [
      name, email, phone, address, zipCode, examName, examCode,
      universityOther, studentId, requirements,
    ]) {
      c.dispose();
    }
    super.dispose();
  }
}
