import 'account_models.dart';
import 'catalog_models.dart';

export 'account_models.dart' show IdTitle;
import 'json.dart';

/// API Phase 6 models (instructor panel). Laravel: Api/V1/InstructorCourseController
/// + InstructorPanelController. Every reader has a safe default (see [J]).

/// {value, label} of a dropdown (language, level, status).
class ValueLabel {
  final String value;
  final String label;
  const ValueLabel(this.value, this.label);

  factory ValueLabel.fromJson(Map<String, dynamic> j) =>
      ValueLabel(J.str(j['value']), J.str(j['label'], J.str(j['value'])));
}

/// "02:05:00" / "5:00" → seconds-free "2h 05m", "5 min" for lesson rows.
String shortDuration(String hms) {
  final p = hms.split(':').map((x) => int.tryParse(x) ?? 0).toList();
  if (p.length < 2) return hms;
  final s = p.length == 3 ? p[0] * 3600 + p[1] * 60 + p[2] : p[0] * 60 + p[1];
  if (s <= 0) return '';
  if (s < 60) return '$s sec';
  final h = s ~/ 3600, m = (s % 3600) ~/ 60;
  return h > 0 ? '${h}h ${m.toString().padLeft(2, '0')}m' : '$m min';
}

// ---------------------------------------------------------------- dashboard

class DashboardActivity {
  final String title;
  final String text;
  final DateTime? date;
  const DashboardActivity(this.title, this.text, this.date);

  factory DashboardActivity.fromJson(Map<String, dynamic> j) =>
      DashboardActivity(J.str(j['title']), J.str(j['text']), J.time(j['date']));
}

class InstructorDashboard {
  final int courses, active, draft, students, newStudents, lessons;
  final double balance;
  final String balanceText;
  final double totalPayout;
  final List<String> months;
  final List<double> thisYear, lastYear;
  final String yearTotalText;
  final List<String> viewLabels;
  final List<double> viewsThisWeek, viewsLastWeek;
  final double rating;
  final int reviews;
  final List<(int, int)> breakdown; // (stars, percent)
  final List<String> trendLabels;
  final List<double> trend;
  final List<DashboardActivity> activities;

  const InstructorDashboard({
    this.courses = 0,
    this.active = 0,
    this.draft = 0,
    this.students = 0,
    this.newStudents = 0,
    this.lessons = 0,
    this.balance = 0,
    this.balanceText = '',
    this.totalPayout = 0,
    this.months = const [],
    this.thisYear = const [],
    this.lastYear = const [],
    this.yearTotalText = '',
    this.viewLabels = const [],
    this.viewsThisWeek = const [],
    this.viewsLastWeek = const [],
    this.rating = 0,
    this.reviews = 0,
    this.breakdown = const [],
    this.trendLabels = const [],
    this.trend = const [],
    this.activities = const [],
  });

  static List<double> _nums(dynamic v) => [for (final x in J.list(v)) J.dbl(x)];

  int get viewsWeek => viewsThisWeek.fold(0, (s, v) => s + v.round());
  int get viewsPrevious => viewsLastWeek.fold(0, (s, v) => s + v.round());

  factory InstructorDashboard.fromJson(Map<String, dynamic> j) {
    final s = J.map(j['stats']);
    final r = J.map(j['revenue']);
    final v = J.map(j['profile_views']);
    final rt = J.map(j['rating']);
    return InstructorDashboard(
      courses: J.integer(s['courses']),
      active: J.integer(s['active']),
      draft: J.integer(s['draft']),
      students: J.integer(s['students']),
      newStudents: J.integer(s['new_students']),
      lessons: J.integer(s['lessons']),
      balance: J.dbl(j['balance']),
      balanceText: J.str(j['balance_text']),
      totalPayout: J.dbl(j['total_payout']),
      months: J.strings(r['labels']),
      thisYear: _nums(r['this_year']),
      lastYear: _nums(r['last_year']),
      yearTotalText: J.str(r['total_text']),
      viewLabels: J.strings(v['labels']),
      viewsThisWeek: _nums(v['this_week']),
      viewsLastWeek: _nums(v['last_week']),
      rating: J.dbl(rt['overall']),
      reviews: J.integer(rt['reviews']),
      breakdown: [
        for (final b in J.list(rt['breakdown']))
          if (b is Map<String, dynamic>) (J.integer(b['stars']), J.integer(b['percent'])),
      ],
      trendLabels: J.strings(rt['trend_labels']),
      trend: _nums(rt['trend']),
      activities: J.objects(j['activities'], DashboardActivity.fromJson),
    );
  }
}

// ---------------------------------------------------------------- courses

/// One course on "My Courses" (I02).
class InstructorCourse {
  final int id;
  final String title;
  final String slug;
  final String thumbnail;
  final IdTitle? category;
  final String status; // active, pending, draft, private, upcoming, inactive
  final String statusLabel;
  final bool isPaid;
  final double price;
  final double? discountedPrice;
  final String priceText;
  final String? oldPriceText;
  final int students, lessons, sections;
  final double rating;
  final String url;

  const InstructorCourse({
    required this.id,
    required this.title,
    this.slug = '',
    this.thumbnail = '',
    this.category,
    this.status = 'draft',
    this.statusLabel = '',
    this.isPaid = false,
    this.price = 0,
    this.discountedPrice,
    this.priceText = '',
    this.oldPriceText,
    this.students = 0,
    this.lessons = 0,
    this.sections = 0,
    this.rating = 0,
    this.url = '',
  });

  factory InstructorCourse.fromJson(Map<String, dynamic> j) => InstructorCourse(
        id: J.integer(j['id']),
        title: J.str(j['title']),
        slug: J.str(j['slug']),
        thumbnail: J.str(j['thumbnail']),
        category: IdTitle.orNull(j['category']),
        status: J.str(j['status'], 'draft'),
        statusLabel: J.str(j['status_label'], J.title(J.str(j['status']))),
        isPaid: J.boolean(j['is_paid']),
        price: J.dbl(j['price']),
        discountedPrice: J.dblOrNull(j['discounted_price']),
        priceText: J.str(j['price_text']),
        oldPriceText: J.strOrNull(j['old_price_text']),
        students: J.integer(j['students']),
        lessons: J.integer(j['lessons']),
        sections: J.integer(j['sections']),
        rating: J.dbl(j['rating']),
        url: J.str(j['url']),
      );

  /// For the public course page (it loads the rest by slug).
  Map<String, dynamic> get catalogJson => {
        'id': id,
        'slug': slug,
        'title': title,
        'thumbnail': thumbnail,
        'category': {'id': category?.id, 'title': category?.title},
        'is_free': !isPaid,
      };
}

class CourseCounts {
  final Map<String, int> _m;
  const CourseCounts([this._m = const {}]);

  factory CourseCounts.fromJson(Map<String, dynamic> j) =>
      CourseCounts({for (final e in j.entries) e.key: J.integer(e.value)});

  int operator [](String key) => _m[key] ?? 0;
}

class CoursesPage {
  final Paged<InstructorCourse> page;
  final CourseCounts counts;
  const CoursesPage(this.page, this.counts);
}

class CategoryOption {
  final int id;
  final String title;
  final List<IdTitle> children;
  const CategoryOption(this.id, this.title, this.children);

  factory CategoryOption.fromJson(Map<String, dynamic> j) => CategoryOption(
      J.integer(j['id']), J.str(j['title']), J.objects(j['children'], IdTitle.fromJson));
}

/// Choices of the course form (GET course-form).
class CourseFormData {
  final List<CategoryOption> categories;
  final List<ValueLabel> languages;
  final List<ValueLabel> levels;
  final int thumbWidth, thumbHeight;
  final List<String> documentTypes;
  final int videoMaxMb;

  const CourseFormData({
    this.categories = const [],
    this.languages = const [],
    this.levels = const [],
    this.thumbWidth = 400,
    this.thumbHeight = 267,
    this.documentTypes = const ['pdf', 'doc', 'docx', 'ppt', 'pptx'],
    this.videoMaxMb = 1024,
  });

  /// Parents and their sub-categories in one list ("Parent › Child").
  List<IdTitle> get flatCategories => [
        for (final c in categories) ...[
          IdTitle(c.id, c.title),
          for (final s in c.children) IdTitle(s.id, '${c.title} › ${s.title}'),
        ],
      ];

  factory CourseFormData.fromJson(Map<String, dynamic> j) {
    final t = J.map(j['thumbnail']);
    final docs = J.strings(j['document_types']);
    return CourseFormData(
      categories: J.objects(j['categories'], CategoryOption.fromJson),
      languages: J.objects(j['languages'], ValueLabel.fromJson),
      levels: J.objects(j['levels'], ValueLabel.fromJson),
      thumbWidth: J.integer(t['width'], 400),
      thumbHeight: J.integer(t['height'], 267),
      documentTypes: docs.isEmpty ? const ['pdf', 'doc', 'docx', 'ppt', 'pptx'] : docs,
      videoMaxMb: J.integer(J.map(j['video'])['max_mb'], 1024),
    );
  }
}

/// Everything of one course for the wizard (GET courses/{id}).
class CourseDetail {
  final InstructorCourse row;
  final String subTitle;
  final String shortDescription;
  final String description;
  final int categoryId;
  final String level;
  final String language;
  final bool discount;
  final int? expiryMonths;
  final List<String> requirements, outcomes, audience, includes;
  final bool hasThumbnail;
  final String? banner;
  final String? preview;
  final String? previewType; // link / file
  final bool drip;
  final String dripRule; // percentage / duration
  final String minimumDuration;
  final int minimumPercentage;
  final String lockedMessage;
  final String metaTitle, metaDescription;

  const CourseDetail({
    required this.row,
    this.subTitle = '',
    this.shortDescription = '',
    this.description = '',
    this.categoryId = 0,
    this.level = '',
    this.language = '',
    this.discount = false,
    this.expiryMonths,
    this.requirements = const [],
    this.outcomes = const [],
    this.audience = const [],
    this.includes = const [],
    this.hasThumbnail = false,
    this.banner,
    this.preview,
    this.previewType,
    this.drip = false,
    this.dripRule = 'percentage',
    this.minimumDuration = '00:00:00',
    this.minimumPercentage = 0,
    this.lockedMessage = '',
    this.metaTitle = '',
    this.metaDescription = '',
  });

  int get id => row.id;

  factory CourseDetail.fromJson(Map<String, dynamic> j) {
    final d = J.map(j['drip']);
    return CourseDetail(
      row: InstructorCourse.fromJson(j),
      subTitle: J.str(j['sub_title']),
      shortDescription: J.str(j['short_description']),
      description: J.str(j['description']),
      categoryId: J.integer(j['category_id']),
      level: J.str(j['level']),
      language: J.str(j['language']),
      discount: J.boolean(j['discount_flag']),
      expiryMonths: J.integerOrNull(j['expiry_months']),
      requirements: J.strings(j['requirements']),
      outcomes: J.strings(j['outcomes']),
      audience: J.strings(j['who_this_course_is_for']),
      includes: J.strings(j['includes']),
      hasThumbnail: J.boolean(j['has_thumbnail']),
      banner: J.strOrNull(j['banner']),
      preview: J.strOrNull(j['preview']),
      previewType: J.strOrNull(j['preview_type']),
      drip: J.boolean(j['enable_drip_content']),
      dripRule: J.str(d['lesson_completion_role'], 'percentage'),
      minimumDuration: J.str(d['minimum_duration'], '00:00:00'),
      minimumPercentage: J.integer(d['minimum_percentage']),
      lockedMessage: J.str(d['locked_lesson_message']),
      metaTitle: J.str(j['meta_title']),
      metaDescription: J.str(j['meta_description']),
    );
  }
}

/// Fields of the course form (POST courses / courses/{id}).
class CourseDraft {
  String title = '';
  String subTitle = '';
  String shortDescription = '';
  String description = '';
  int? categoryId;
  String? level;
  String? language;
  bool paid = true;
  String price = '';
  bool discount = false;
  String discountedPrice = '';
  String expiryMonths = '';
  List<String> requirements = [];
  List<String> outcomes = [];
  List<String> audience = [];
  List<String> includes = [];
  String previewLink = '';
  bool drip = false;
  String dripRule = 'percentage';
  String minimumDuration = '00:00:00';
  String minimumPercentage = '0';
  String lockedMessage = '';
  String metaTitle = '';
  String metaDescription = '';

  /// multipart fields (lists as name[i])
  Map<String, String> fields() {
    final f = <String, String>{
      'title': title.trim(),
      'sub_title': subTitle.trim(),
      'short_description': shortDescription.trim(),
      'description': description.trim(),
      'category_id': '${categoryId ?? ''}',
      'level': level ?? '',
      'language': language ?? '',
      'is_paid': paid ? '1' : '0',
      if (paid) 'price': price.trim(),
      'discount_flag': paid && discount ? '1' : '0',
      if (paid && discount) 'discounted_price': discountedPrice.trim(),
      'expiry_months': expiryMonths.trim(),
      'preview_link': previewLink.trim(),
      'enable_drip_content': drip ? '1' : '0',
      'lesson_completion_role': dripRule,
      'minimum_duration': minimumDuration.trim().isEmpty ? '00:00:00' : minimumDuration.trim(),
      'minimum_percentage': minimumPercentage.trim().isEmpty ? '0' : minimumPercentage.trim(),
      'locked_lesson_message': lockedMessage.trim(),
      'meta_title': metaTitle.trim(),
      'meta_description': metaDescription.trim(),
    };
    void list(String name, List<String> items) {
      final clean = [for (final i in items) if (i.trim().isNotEmpty) i.trim()];
      for (var i = 0; i < clean.length; i++) {
        f['$name[$i]'] = clean[i];
      }
    }

    list('requirements', requirements);
    list('outcomes', outcomes);
    list('who_this_course_is_for', audience);
    list('includes', includes);
    return f;
  }

  static CourseDraft from(CourseDetail d) => CourseDraft()
    ..title = d.row.title
    ..subTitle = d.subTitle
    ..shortDescription = d.shortDescription
    ..description = d.description
    ..categoryId = d.categoryId == 0 ? null : d.categoryId
    ..level = d.level.isEmpty ? null : d.level
    ..language = d.language.isEmpty ? null : d.language
    ..paid = d.row.isPaid
    ..price = d.row.isPaid && d.row.price > 0 ? _num(d.row.price) : ''
    ..discount = d.discount
    ..discountedPrice = d.row.discountedPrice == null ? '' : _num(d.row.discountedPrice!)
    ..expiryMonths = d.expiryMonths == null ? '' : '${d.expiryMonths}'
    ..requirements = List.of(d.requirements)
    ..outcomes = List.of(d.outcomes)
    ..audience = List.of(d.audience)
    ..includes = List.of(d.includes)
    ..previewLink = d.previewType == 'link' ? (d.preview ?? '') : ''
    ..drip = d.drip
    ..dripRule = d.dripRule == 'duration' ? 'duration' : 'percentage'
    ..minimumDuration = d.minimumDuration
    ..minimumPercentage = '${d.minimumPercentage}'
    ..lockedMessage = d.lockedMessage
    ..metaTitle = d.metaTitle
    ..metaDescription = d.metaDescription;

  static String _num(double v) => v == v.roundToDouble() ? '${v.round()}' : '$v';
}

// ---------------------------------------------------------------- curriculum

class LessonFile {
  final String path;
  final String name;
  final String type;
  final String url;
  const LessonFile(this.path, this.name, this.type, this.url);

  factory LessonFile.fromJson(Map<String, dynamic> j) =>
      LessonFile(J.str(j['path']), J.str(j['name']), J.str(j['type']), J.str(j['url']));
}

class LessonQuizInfo {
  final int id;
  final String title;
  final int questions;
  const LessonQuizInfo(this.id, this.title, this.questions);
}

class CurriculumLesson {
  final int id;
  final int sectionId;
  final String title;
  final String type;
  final bool hasVideo;
  final String? videoLink;
  final String duration;
  final String description;
  final String summary;
  final List<LessonFile> files;
  final LessonQuizInfo? quiz;

  const CurriculumLesson({
    required this.id,
    required this.sectionId,
    required this.title,
    this.type = 'video',
    this.hasVideo = false,
    this.videoLink,
    this.duration = '',
    this.description = '',
    this.summary = '',
    this.files = const [],
    this.quiz,
  });

  bool get isDocument => !hasVideo && files.isNotEmpty;

  factory CurriculumLesson.fromJson(Map<String, dynamic> j) {
    final q = J.mapOrNull(j['quiz']);
    return CurriculumLesson(
      id: J.integer(j['id']),
      sectionId: J.integer(j['section_id']),
      title: J.str(j['title']),
      type: J.str(j['type'], 'video'),
      hasVideo: J.boolean(j['has_video']),
      videoLink: J.strOrNull(j['video_link']),
      duration: J.str(j['duration']),
      description: J.str(j['description']),
      summary: J.str(j['summary']),
      files: J.objects(j['files'], LessonFile.fromJson),
      quiz: q == null ? null : LessonQuizInfo(J.integer(q['id']), J.str(q['title']), J.integer(q['questions'])),
    );
  }
}

class CurriculumSection {
  final int id;
  final String title;
  final List<CurriculumLesson> lessons;
  const CurriculumSection(this.id, this.title, this.lessons);

  factory CurriculumSection.fromJson(Map<String, dynamic> j) => CurriculumSection(
      J.integer(j['id']), J.str(j['title']), J.objects(j['lessons'], CurriculumLesson.fromJson));
}

class Curriculum {
  final int courseId;
  final String courseTitle;
  final String status;
  final String statusLabel;
  final List<CurriculumSection> sections;
  final List<CurriculumLesson> looseLessons;

  const Curriculum({
    required this.courseId,
    this.courseTitle = '',
    this.status = '',
    this.statusLabel = '',
    this.sections = const [],
    this.looseLessons = const [],
  });

  int get lessonCount => sections.fold(0, (s, x) => s + x.lessons.length) + looseLessons.length;

  factory Curriculum.fromJson(Map<String, dynamic> j) {
    final c = J.map(j['course']);
    return Curriculum(
      courseId: J.integer(c['id']),
      courseTitle: J.str(c['title']),
      status: J.str(c['status']),
      statusLabel: J.str(c['status_label']),
      sections: J.objects(j['sections'], CurriculumSection.fromJson),
      looseLessons: J.objects(j['loose_lessons'], CurriculumLesson.fromJson),
    );
  }
}

// ---------------------------------------------------------------- quiz

class QuizSettings {
  final int id;
  final String title;
  final int totalMark, passMark, retake;
  final String duration;
  const QuizSettings({
    required this.id,
    required this.title,
    this.totalMark = 0,
    this.passMark = 0,
    this.retake = 1,
    this.duration = '00:00:00',
  });

  factory QuizSettings.fromJson(Map<String, dynamic> j) => QuizSettings(
        id: J.integer(j['id']),
        title: J.str(j['title']),
        totalMark: J.integer(j['total_mark']),
        passMark: J.integer(j['pass_mark']),
        retake: J.integer(j['retake'], 1),
        duration: J.str(j['duration'], '00:00:00'),
      );
}

/// mcq (one or more right options), fill_blanks, true_false.
class QuizQuestion {
  final int id;
  final String title;
  final String type;
  final List<String> options;
  final List<String> answers; // true_false: ['true'] / ['false']

  const QuizQuestion({
    required this.id,
    required this.title,
    required this.type,
    this.options = const [],
    this.answers = const [],
  });

  String get typeLabel => switch (type) {
        'mcq' => answers.length > 1 ? 'MCQ · many answers' : 'MCQ · one answer',
        'fill_blanks' => 'Fill in the blanks',
        'true_false' => 'True / False',
        _ => type,
      };

  factory QuizQuestion.fromJson(Map<String, dynamic> j) {
    final a = j['answer'];
    return QuizQuestion(
      id: J.integer(j['id']),
      title: J.str(j['title']),
      type: J.str(j['type'], 'mcq'),
      options: J.strings(j['options']),
      answers: a is List ? J.strings(a) : [J.str(a)],
    );
  }
}

class QuizAttempt {
  final int id;
  final int attempt;
  final int right, wrong;
  final double mark;
  final bool passed;
  final DateTime? date;
  const QuizAttempt(this.id, this.attempt, this.right, this.wrong, this.mark, this.passed, this.date);

  factory QuizAttempt.fromJson(Map<String, dynamic> j) => QuizAttempt(
        J.integer(j['id']),
        J.integer(j['attempt'], 1),
        J.integer(j['right']),
        J.integer(j['wrong']),
        J.dbl(j['mark']),
        J.boolean(j['passed']),
        J.time(j['date']),
      );
}

class QuizParticipant {
  final int id;
  final String name;
  final String email;
  final String photo;
  final List<QuizAttempt> attempts;
  const QuizParticipant(this.id, this.name, this.email, this.photo, this.attempts);

  double get best => attempts.fold(0.0, (m, a) => a.mark > m ? a.mark : m);

  factory QuizParticipant.fromJson(Map<String, dynamic> j) {
    final u = J.map(j['user']);
    return QuizParticipant(J.integer(u['id']), J.str(u['name']), J.str(u['email']), J.str(u['photo']),
        J.objects(j['attempts'], QuizAttempt.fromJson));
  }
}

/// GET lessons/{id}/quiz: quiz (null = none yet), questions, results.
class LessonQuiz {
  final int lessonId;
  final String lessonTitle;
  final QuizSettings? quiz;
  final List<QuizQuestion> questions;
  final List<QuizParticipant> results;

  const LessonQuiz({
    required this.lessonId,
    this.lessonTitle = '',
    this.quiz,
    this.questions = const [],
    this.results = const [],
  });

  factory LessonQuiz.fromJson(Map<String, dynamic> j) {
    final l = J.map(j['lesson']);
    final q = J.mapOrNull(j['quiz']);
    return LessonQuiz(
      lessonId: J.integer(l['id']),
      lessonTitle: J.str(l['title']),
      quiz: q == null ? null : QuizSettings.fromJson(q),
      questions: J.objects(j['questions'], QuizQuestion.fromJson),
      results: J.objects(j['results'], QuizParticipant.fromJson),
    );
  }
}

/// Route argument of the quiz screen.
class QuizManageArgs {
  final int lessonId;
  final String lessonTitle;
  final String courseTitle;
  const QuizManageArgs(this.lessonId, {this.lessonTitle = '', this.courseTitle = ''});
}

class AssessmentQuiz {
  final int id;
  final String title;
  final int lessonId;
  final String lessonTitle;
  final String section;
  final int questions, participants, totalMark, passMark;
  const AssessmentQuiz({
    required this.id,
    required this.title,
    required this.lessonId,
    this.lessonTitle = '',
    this.section = '',
    this.questions = 0,
    this.participants = 0,
    this.totalMark = 0,
    this.passMark = 0,
  });

  factory AssessmentQuiz.fromJson(Map<String, dynamic> j) {
    final l = J.map(j['lesson']);
    return AssessmentQuiz(
      id: J.integer(j['id']),
      title: J.str(j['title']),
      lessonId: J.integer(l['id']),
      lessonTitle: J.str(l['title']),
      section: J.str(j['section']),
      questions: J.integer(j['questions']),
      participants: J.integer(j['participants']),
      totalMark: J.integer(j['total_mark']),
      passMark: J.integer(j['pass_mark']),
    );
  }
}

class AssessmentCourse {
  final int id;
  final String title;
  final String thumbnail;
  final String status;
  final List<AssessmentQuiz> quizzes;
  const AssessmentCourse(this.id, this.title, this.thumbnail, this.status, this.quizzes);

  factory AssessmentCourse.fromJson(Map<String, dynamic> j) {
    final c = J.map(j['course']);
    return AssessmentCourse(J.integer(c['id']), J.str(c['title']), J.str(c['thumbnail']), J.str(c['status']),
        J.objects(j['quizzes'], AssessmentQuiz.fromJson));
  }
}

// ---------------------------------------------------------------- sales + payouts

class SaleItem {
  final int id;
  final String courseTitle;
  final String studentName;
  final String studentPhoto;
  final String amountText;
  final String revenueText;
  final String paymentType;
  final String invoice;
  final DateTime? date;

  const SaleItem({
    required this.id,
    this.courseTitle = '',
    this.studentName = '',
    this.studentPhoto = '',
    this.amountText = '',
    this.revenueText = '',
    this.paymentType = '',
    this.invoice = '',
    this.date,
  });

  factory SaleItem.fromJson(Map<String, dynamic> j) {
    final c = J.map(j['course']);
    final s = J.map(j['student']);
    return SaleItem(
      id: J.integer(j['id']),
      courseTitle: J.str(c['title']),
      studentName: J.str(s['name']),
      studentPhoto: J.str(s['photo']),
      amountText: J.str(j['amount_text']),
      revenueText: J.str(j['revenue_text']),
      paymentType: J.str(j['payment_type']),
      invoice: J.str(j['invoice']),
      date: J.time(j['date']),
    );
  }
}

class SalesTotals {
  final int sales;
  final String amountText;
  final String revenueText;
  const SalesTotals({this.sales = 0, this.amountText = '', this.revenueText = ''});

  factory SalesTotals.fromJson(Map<String, dynamic>? m) => SalesTotals(
      sales: J.integer(m?['sales']), amountText: J.str(m?['amount_text']), revenueText: J.str(m?['revenue_text']));
}

class SalesPage {
  final Paged<SaleItem> page;
  final SalesTotals totals;
  const SalesPage(this.page, this.totals);
}

class WalletType {
  final String key;
  final String name;
  final String network;
  final String label;
  final String color; // #RRGGBB
  final String example;
  final String pattern; // regex without the slashes

  const WalletType({
    required this.key,
    required this.label,
    this.name = '',
    this.network = '',
    this.color = '',
    this.example = '',
    this.pattern = '',
  });

  factory WalletType.fromJson(Map<String, dynamic> j) => WalletType(
        key: J.str(j['key']),
        name: J.str(j['name']),
        network: J.str(j['network']),
        label: J.str(j['label'], J.str(j['key'])),
        color: J.str(j['color']),
        example: J.str(j['example']),
        pattern: J.str(j['pattern']),
      );

  /// The address check the server does too (null = OK).
  String? check(String address) {
    final a = address.trim();
    if (a.isEmpty) return 'Please enter the wallet address.';
    if (pattern.isEmpty) return null;
    try {
      if (RegExp(pattern).hasMatch(a)) return null;
    } catch (_) {
      return null; // a pattern Dart cannot read: the server checks it
    }
    return 'This is not a valid address for $label.';
  }
}

class Wallet {
  final int id;
  final String type;
  final String label;
  final String address;
  final String shortAddress;
  const Wallet({required this.id, required this.type, this.label = '', this.address = '', this.shortAddress = ''});

  factory Wallet.fromJson(Map<String, dynamic> j) => Wallet(
        id: J.integer(j['id']),
        type: J.str(j['type']),
        label: J.str(j['label'], J.str(j['type'])),
        address: J.str(j['address']),
        shortAddress: J.str(j['short_address'], J.str(j['address'])),
      );
}

class WalletsData {
  final List<Wallet> wallets;
  final List<WalletType> types;
  const WalletsData(this.wallets, this.types);

  factory WalletsData.fromJson(Map<String, dynamic> j) =>
      WalletsData(J.objects(j['wallets'], Wallet.fromJson), J.objects(j['wallet_types'], WalletType.fromJson));
}

class Payout {
  final int id;
  final double amount;
  final String amountText;
  final String wallet;
  final String shortAddress;
  final String status; // pending / paid / rejected
  final String? transactionId;
  final String? txUrl;
  final String? adminNote;
  final bool canCancel;
  final DateTime? date;

  const Payout({
    required this.id,
    this.amount = 0,
    this.amountText = '',
    this.wallet = '',
    this.shortAddress = '',
    this.status = 'pending',
    this.transactionId,
    this.txUrl,
    this.adminNote,
    this.canCancel = false,
    this.date,
  });

  factory Payout.fromJson(Map<String, dynamic> j) => Payout(
        id: J.integer(j['id']),
        amount: J.dbl(j['amount']),
        amountText: J.str(j['amount_text']),
        wallet: J.str(j['wallet']),
        shortAddress: J.str(j['short_address']),
        status: J.str(j['status'], 'pending'),
        transactionId: J.strOrNull(j['transaction_id']),
        txUrl: J.strOrNull(j['tx_url']),
        adminNote: J.strOrNull(j['admin_note']),
        canCancel: J.boolean(j['can_cancel']),
        date: J.time(j['date']),
      );
}

class PayoutsPage {
  final Paged<Payout> page;
  final double balance;
  final String balanceText;
  final String totalRevenueText;
  final String totalPayoutText;
  final Payout? pending;
  final bool canRequest;
  final List<Wallet> wallets;
  final List<WalletType> walletTypes;

  const PayoutsPage({
    required this.page,
    this.balance = 0,
    this.balanceText = '',
    this.totalRevenueText = '',
    this.totalPayoutText = '',
    this.pending,
    this.canRequest = false,
    this.wallets = const [],
    this.walletTypes = const [],
  });

  factory PayoutsPage.from(List<dynamic> data, Map<String, dynamic>? meta) {
    final m = meta ?? const {};
    final p = J.mapOrNull(m['pending']);
    return PayoutsPage(
      page: Paged.from(data, meta, Payout.fromJson),
      balance: J.dbl(m['balance']),
      balanceText: J.str(m['balance_text']),
      totalRevenueText: J.str(m['total_revenue_text']),
      totalPayoutText: J.str(m['total_payout_text']),
      pending: p == null ? null : Payout.fromJson(p),
      canRequest: J.boolean(m['can_request']),
      wallets: J.objects(m['wallets'], Wallet.fromJson),
      walletTypes: J.objects(m['wallet_types'], WalletType.fromJson),
    );
  }
}

// ---------------------------------------------------------------- students

class EnrolledCourse {
  final int id;
  final String title;
  final DateTime? enrolledAt;
  const EnrolledCourse(this.id, this.title, this.enrolledAt);

  factory EnrolledCourse.fromJson(Map<String, dynamic> j) =>
      EnrolledCourse(J.integer(j['id']), J.str(j['title']), J.time(j['enrolled_at']));
}

class EnrolledStudent {
  final int id;
  final String name;
  final String email;
  final String phone;
  final String photo;
  final List<EnrolledCourse> courses;
  const EnrolledStudent({
    required this.id,
    required this.name,
    this.email = '',
    this.phone = '',
    this.photo = '',
    this.courses = const [],
  });

  factory EnrolledStudent.fromJson(Map<String, dynamic> j) => EnrolledStudent(
        id: J.integer(j['id']),
        name: J.str(j['name']),
        email: J.str(j['email']),
        phone: J.str(j['phone']),
        photo: J.str(j['photo']),
        courses: J.objects(j['courses'], EnrolledCourse.fromJson),
      );
}

class StudentsPage {
  final Paged<EnrolledStudent> page;
  final List<IdTitle> courses;
  const StudentsPage(this.page, this.courses);
}

// ---------------------------------------------------------------- live classes

class HostLiveClass {
  final int id;
  final String title;
  final String description;
  final IdTitle? category;
  final IdTitle? course;
  final String classDate; // Y-m-d
  final String startTime; // H:i
  final String dateText;
  final String timeText;
  final int duration;
  final double price;
  final String priceText;
  final String state; // upcoming / live / ended
  final int paidStudents;
  final bool hasMeeting;

  const HostLiveClass({
    required this.id,
    required this.title,
    this.description = '',
    this.category,
    this.course,
    this.classDate = '',
    this.startTime = '',
    this.dateText = '',
    this.timeText = '',
    this.duration = 60,
    this.price = 0,
    this.priceText = '',
    this.state = 'upcoming',
    this.paidStudents = 0,
    this.hasMeeting = false,
  });

  factory HostLiveClass.fromJson(Map<String, dynamic> j) => HostLiveClass(
        id: J.integer(j['id']),
        title: J.str(j['title']),
        description: J.str(j['description']),
        category: IdTitle.orNull(j['category']),
        course: IdTitle.orNull(j['course']),
        classDate: J.str(j['class_date']),
        startTime: J.str(j['start_time']),
        dateText: J.str(j['date_text']),
        timeText: J.str(j['time_text']),
        duration: J.integer(j['duration'], 60),
        price: J.dbl(j['price']),
        priceText: J.str(j['price_text']),
        state: J.str(j['state'], 'upcoming'),
        paidStudents: J.integer(j['paid_students']),
        hasMeeting: J.boolean(j['has_meeting']),
      );
}

class LivePage {
  final Paged<HostLiveClass> page;
  final List<IdTitle> categories;
  final List<IdTitle> courses;
  final bool zoomReady;
  const LivePage(this.page, {this.categories = const [], this.courses = const [], this.zoomReady = true});

  factory LivePage.from(List<dynamic> data, Map<String, dynamic>? meta) => LivePage(
        Paged.from(data, meta, HostLiveClass.fromJson),
        categories: J.objects(meta?['categories'], IdTitle.fromJson),
        courses: J.objects(meta?['courses'], IdTitle.fromJson),
        zoomReady: J.boolean(meta?['zoom_ready'], true),
      );
}

/// Route argument of the live class form (choices + the class when editing).
class LiveFormArgs {
  final HostLiveClass? liveClass;
  final List<IdTitle> categories;
  final List<IdTitle> courses;
  const LiveFormArgs({this.liveClass, this.categories = const [], this.courses = const []});
}

// ---------------------------------------------------------------- resume

class Education {
  final int index;
  final String title;
  final String institute;
  final String country;
  final String city;
  final String startDate;
  final String? endDate;
  final String status; // ongoing / completed
  final String description;

  const Education({
    required this.index,
    required this.title,
    this.institute = '',
    this.country = '',
    this.city = '',
    this.startDate = '',
    this.endDate,
    this.status = 'completed',
    this.description = '',
  });

  bool get ongoing => status == 'ongoing';

  String get years {
    final from = startDate.length >= 4 ? startDate.substring(0, 4) : startDate;
    final to = ongoing ? 'Present' : ((endDate ?? '').length >= 4 ? endDate!.substring(0, 4) : '');
    return [from, to].where((x) => x.isNotEmpty).join(' – ');
  }

  factory Education.fromJson(Map<String, dynamic> j) => Education(
        index: J.integer(j['index']),
        title: J.str(j['title']),
        institute: J.str(j['institute']),
        country: J.str(j['country']),
        city: J.str(j['city']),
        startDate: J.str(j['start_date']),
        endDate: J.strOrNull(j['end_date']),
        status: J.str(j['status'], 'completed'),
        description: J.str(j['description']),
      );
}

class ResumeData {
  final List<Education> educations;
  final String about;
  final String videoUrl;
  const ResumeData({this.educations = const [], this.about = '', this.videoUrl = ''});

  factory ResumeData.fromJson(Map<String, dynamic> j) => ResumeData(
        educations: J.objects(j['educations'], Education.fromJson),
        about: J.str(j['about']),
        videoUrl: J.str(j['video_url']),
      );
}

// ---------------------------------------------------------------- blogs

class InstructorBlog {
  final int id;
  final String title;
  final String slug;
  final IdTitle? category;
  final List<String> keywords;
  final String description;
  final String? thumbnail;
  final String? banner;
  final String status; // published / pending
  final int views;
  final String? url;
  final DateTime? date;

  const InstructorBlog({
    required this.id,
    required this.title,
    this.slug = '',
    this.category,
    this.keywords = const [],
    this.description = '',
    this.thumbnail,
    this.banner,
    this.status = 'pending',
    this.views = 0,
    this.url,
    this.date,
  });

  factory InstructorBlog.fromJson(Map<String, dynamic> j) => InstructorBlog(
        id: J.integer(j['id']),
        title: J.str(j['title']),
        slug: J.str(j['slug']),
        category: IdTitle.orNull(j['category']),
        keywords: J.strings(j['keywords']),
        description: J.str(j['description']),
        thumbnail: J.strOrNull(j['thumbnail']),
        banner: J.strOrNull(j['banner']),
        status: J.str(j['status'], 'pending'),
        views: J.integer(j['views']),
        url: J.strOrNull(j['url']),
        date: J.time(j['date']),
      );
}

class BlogsPage {
  final Paged<InstructorBlog> page;
  final List<IdTitle> categories;
  const BlogsPage(this.page, this.categories);
}

/// Route argument of the blog editor.
class BlogEditorArgs {
  final InstructorBlog? blog;
  final List<IdTitle> categories;
  const BlogEditorArgs({this.blog, this.categories = const []});
}
