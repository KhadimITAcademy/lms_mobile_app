import 'course_model.dart';
import 'json.dart';

/// Route argument of the course list: open it filtered by one category.
class CategoryArg {
  final String slug;
  final String name;
  const CategoryArg(this.slug, this.name);
}

/// One page of a list answer ({data: [...], meta: {...}}).
class Paged<T> {
  final List<T> items;
  final int page;
  final int lastPage;
  final int total;

  const Paged(this.items, {this.page = 1, this.lastPage = 1, this.total = 0});

  bool get hasMore => page < lastPage;

  static Paged<T> from<T>(List<dynamic> data, Map<String, dynamic>? meta,
      T Function(Map<String, dynamic>) f) {
    final items = J.objects(data, f);
    return Paged(
      items,
      page: J.integer(meta?['current_page'], 1),
      lastPage: J.integer(meta?['last_page'], 1),
      total: J.integer(meta?['total'], items.length),
    );
  }
}

/// Counters of the home / about / course list pages.
class SiteStats {
  final int courses;
  final int students;
  final int instructors;
  const SiteStats({this.courses = 0, this.students = 0, this.instructors = 0});

  factory SiteStats.fromJson(Map<String, dynamic> j) => SiteStats(
        courses: J.integer(j['courses']),
        students: J.integer(j['students']),
        instructors: J.integer(j['instructors']),
      );

  /// 1234 → "1.2k+", 12 → "12+" (as the website).
  static String label(int n) {
    if (n >= 1000) {
      final s = (n / 1000).toStringAsFixed(1);
      return '${s.endsWith('.0') ? s.substring(0, s.length - 2) : s}k+';
    }
    return '$n+';
  }
}

class Testimonial {
  final String quote;
  final String name;
  final String role;
  final String? photo;
  final int rating;
  const Testimonial(this.quote, this.name, this.role, this.photo, this.rating);

  factory Testimonial.fromJson(Map<String, dynamic> j) => Testimonial(
        J.str(j['quote']),
        J.str(j['name']),
        J.str(j['role']),
        J.strOrNull(j['photo']),
        J.integer(j['rating'], 5),
      );
}

/// Admin > System Settings > Latest News (the home page popup / strip).
class LatestNews {
  final String key;
  final String title;
  final String description;
  final String? image;
  final String buttonText;
  final String buttonLink;
  const LatestNews(this.key, this.title, this.description, this.image,
      this.buttonText, this.buttonLink);

  static LatestNews? fromJson(Map<String, dynamic>? j) => j == null
      ? null
      : LatestNews(
          J.str(j['key']),
          J.str(j['title']),
          J.str(j['description']),
          J.strOrNull(j['image']),
          J.str(j['button_text']),
          J.str(j['button_link']),
        );
}

/// GET /v1/home
class HomeData {
  final SiteStats stats;
  final bool examBooking;
  final bool ncta;
  final String nctaLabel;
  final List<CategoryModel> categories;
  final List<CourseModel> featured;
  final List<Testimonial> testimonials;
  final LatestNews? news;

  /// "Popular Courses" (GET /v1/courses?sort=trending), loaded with the home.
  final List<CourseModel> popular;

  const HomeData({
    this.stats = const SiteStats(),
    this.examBooking = true,
    this.ncta = true,
    this.nctaLabel = 'NCTA',
    this.categories = const [],
    this.featured = const [],
    this.testimonials = const [],
    this.news,
    this.popular = const [],
  });

  factory HomeData.fromJson(Map<String, dynamic> j,
      {List<CourseModel> popular = const []}) {
    final buttons = J.map(j['buttons']);
    return HomeData(
      stats: SiteStats.fromJson(J.map(j['stats'])),
      examBooking: J.boolean(buttons['exam_booking'], true),
      ncta: J.boolean(buttons['ncta'], true),
      nctaLabel: J.str(buttons['ncta_label'], 'NCTA'),
      categories: J.objects(j['categories'], CategoryModel.fromJson),
      featured: J.objects(j['featured_courses'], CourseModel.fromJson),
      testimonials: J.objects(j['testimonials'], Testimonial.fromJson),
      news: LatestNews.fromJson(J.mapOrNull(j['latest_news'])),
      popular: popular,
    );
  }
}

/// One option of the Filter sheet (GET /v1/courses/filters).
class FilterOption {
  final String value;
  final String title;
  final int count;
  const FilterOption(this.value, this.title, [this.count = 0]);
}

class CourseFilters {
  final List<FilterOption> categories;
  final List<FilterOption> languages;
  final List<FilterOption> levels;
  final double maxPrice;
  final SiteStats stats;

  const CourseFilters({
    this.categories = const [],
    this.languages = const [],
    this.levels = const [
      FilterOption('beginner', 'Beginner'),
      FilterOption('intermediate', 'Intermediate'),
      FilterOption('advanced', 'Advanced'),
    ],
    this.maxPrice = 0,
    this.stats = const SiteStats(),
  });

  factory CourseFilters.fromJson(Map<String, dynamic> j) {
    FilterOption opt(Map<String, dynamic> o, String key) =>
        FilterOption(J.str(o[key]), J.str(o['title']), J.integer(o['count']));
    return CourseFilters(
      categories: J.objects(j['categories'], (o) => opt(o, 'slug')),
      languages: J.objects(j['languages'], (o) => opt(o, 'value')),
      levels: J.objects(j['levels'], (o) => opt(o, 'value')),
      maxPrice: J.dbl(J.map(j['price_bounds'])['max']),
      stats: SiteStats.fromJson(J.map(j['stats'])),
    );
  }
}

/// Search box suggestion (GET /v1/courses/suggestions).
class CourseSuggestion {
  final int id;
  final String slug;
  final String title;
  final String thumbnail;
  const CourseSuggestion(this.id, this.slug, this.title, this.thumbnail);

  factory CourseSuggestion.fromJson(Map<String, dynamic> j) => CourseSuggestion(
      J.integer(j['id']), J.str(j['slug']), J.str(j['title']), J.str(j['thumbnail']));
}

/// A 1-on-1 "Schedule" choice of a training format.
class ScheduleChoice {
  final String label;
  final List<int> days;
  final String daysLabel;
  const ScheduleChoice(this.label, this.days, this.daysLabel);
}

/// A Public Batch date of a training format.
class BatchInfo {
  final int id;
  final String startDate;
  final String dateLabel;
  final String timeLabel;
  final int? seatsLeft;
  final bool isFull;
  const BatchInfo(this.id, this.startDate, this.dateLabel, this.timeLabel,
      this.seatsLeft, this.isFull);

  factory BatchInfo.fromJson(Map<String, dynamic> j) => BatchInfo(
        J.integer(j['id']),
        J.str(j['start_date']),
        J.str(j['date_label']),
        J.str(j['time_label']),
        j['seats_left'] == null ? null : J.integer(j['seats_left']),
        J.boolean(j['is_full']),
      );
}

/// "Training Formats & Pricing" of a course (1-on-1 / Public Batch / Self-paced).
class TrainingFormatInfo {
  final int id;
  final String format; // one_on_one | public | self_paced
  final String name;
  final String title;
  final String badge;
  final String mode;
  final String duration;
  final double price;
  final String priceText;
  final String? oldPriceText;
  final String priceNote;
  final List<String> description;
  final List<String> features;
  final List<String> points;
  final List<String> durationChoices;
  final List<ScheduleChoice> scheduleChoices;
  final List<BatchInfo> batches;
  final double? courseFee;
  final String? courseFeeText;

  const TrainingFormatInfo({
    required this.id,
    required this.format,
    required this.name,
    this.title = '',
    this.badge = '',
    this.mode = '',
    this.duration = '',
    this.price = 0,
    this.priceText = '',
    this.oldPriceText,
    this.priceNote = '',
    this.description = const [],
    this.features = const [],
    this.points = const [],
    this.durationChoices = const [],
    this.scheduleChoices = const [],
    this.batches = const [],
    this.courseFee,
    this.courseFeeText,
  });

  factory TrainingFormatInfo.fromJson(Map<String, dynamic> j) =>
      TrainingFormatInfo(
        id: J.integer(j['id']),
        format: J.str(j['format']),
        name: J.str(j['name']),
        title: J.str(j['title']),
        badge: J.str(j['badge']),
        mode: J.str(j['mode']),
        duration: J.str(j['duration']),
        price: J.dbl(j['price']),
        priceText: J.str(j['price_text']),
        oldPriceText: J.strOrNull(j['old_price_text']),
        priceNote: J.str(j['price_note']),
        description: J.strings(j['description']),
        features: J.strings(j['features']),
        points: J.strings(j['points']),
        durationChoices: J.strings(j['duration_choices']),
        scheduleChoices: J.objects(
            j['schedule_choices'],
            (s) => ScheduleChoice(
                J.str(s['label']),
                [for (final d in J.list(s['days'])) J.integer(d)],
                J.str(s['days_label']))),
        batches: J.objects(j['batches'], BatchInfo.fromJson),
        courseFee: J.dblOrNull(j['course_fee']),
        courseFeeText: J.strOrNull(j['course_fee_text']),
      );
}

/// The course's instructor box on the course page.
class InstructorBrief {
  final int id;
  final String name;
  final String? photo;
  final String biography;
  final List<String> skills;
  final int courses;
  final int students;
  final double rating;
  const InstructorBrief({
    required this.id,
    required this.name,
    this.photo,
    this.biography = '',
    this.skills = const [],
    this.courses = 0,
    this.students = 0,
    this.rating = 0,
  });

  factory InstructorBrief.fromJson(Map<String, dynamic> j) => InstructorBrief(
        id: J.integer(j['id']),
        name: J.str(j['name']),
        photo: J.strOrNull(j['photo']),
        biography: J.str(j['biography']),
        skills: J.strings(j['skills']),
        courses: J.integer(j['courses']),
        students: J.integer(j['students']),
        rating: J.dbl(j['rating']),
      );
}

/// "Course Voucher Offer": the exam voucher at a discount for this course's students.
class VoucherOffer {
  final int voucherId;
  final String voucherName;
  final String vendor;
  final int? vendorId;
  final String discountLabel;
  final String priceText;
  final String offerPriceText;
  final String savingText;
  const VoucherOffer(this.voucherId, this.voucherName, this.vendor, this.vendorId,
      this.discountLabel, this.priceText, this.offerPriceText, this.savingText);

  static VoucherOffer? fromJson(Map<String, dynamic>? j) => j == null
      ? null
      : VoucherOffer(
          J.integer(j['voucher_id']),
          J.str(j['voucher_name']),
          J.str(j['vendor']),
          j['vendor_id'] == null ? null : J.integer(j['vendor_id']),
          J.str(j['discount_label']),
          J.str(j['price_text']),
          J.str(j['offer_price_text']),
          J.str(j['saving_text']),
        );
}

/// GET /v1/courses/{slug}
class CourseDetails {
  final CourseModel course;
  final String shortDescription;

  /// Editor HTML.
  final String description;
  final String? banner;
  final String? previewVideo;
  final String outlineUrl;
  final String access;
  final List<String> outcomes;
  final List<String> includes;
  final List<String> requirements;
  final List<String> audiences;
  final List<FaqModel> faqs;
  final List<SectionModel> sections;
  final double reviewAverage;
  final int reviewTotal;

  /// star (5..1) → number of reviews.
  final Map<int, int> stars;
  final List<ReviewModel> reviews;
  final InstructorBrief? instructor;
  final List<TrainingFormatInfo> trainingFormats;
  final VoucherOffer? voucherOffer;
  final List<CourseModel> related;
  final bool isEnrolled;

  const CourseDetails({
    required this.course,
    this.shortDescription = '',
    this.description = '',
    this.banner,
    this.previewVideo,
    this.outlineUrl = '',
    this.access = '',
    this.outcomes = const [],
    this.includes = const [],
    this.requirements = const [],
    this.audiences = const [],
    this.faqs = const [],
    this.sections = const [],
    this.reviewAverage = 0,
    this.reviewTotal = 0,
    this.stars = const {},
    this.reviews = const [],
    this.instructor,
    this.trainingFormats = const [],
    this.voucherOffer,
    this.related = const [],
    this.isEnrolled = false,
  });

  int get lessonCount => sections.fold(0, (s, e) => s + e.lessons.length);

  factory CourseDetails.fromJson(Map<String, dynamic> j) {
    final lists = J.map(j['lists']);
    final summary = J.map(j['reviews_summary']);
    final stars = J.map(summary['stars']);
    final instructor = J.mapOrNull(j['instructor_details']);
    return CourseDetails(
      course: CourseModel.fromJson(j),
      shortDescription: J.str(j['short_description']),
      description: J.str(j['description']),
      banner: J.strOrNull(j['banner']),
      previewVideo: J.strOrNull(j['preview_video']),
      outlineUrl: J.str(j['outline_url']),
      access: J.str(j['access']),
      outcomes: J.strings(lists['outcomes']),
      includes: J.strings(lists['includes']),
      requirements: J.strings(lists['requirements']),
      audiences: J.strings(lists['audiences']),
      faqs: J.objects(j['faqs'],
          (f) => FaqModel(J.str(f['question']), J.str(f['answer']))),
      sections: J.objects(
        j['sections'],
        (s) => SectionModel(
          id: J.integer(s['id']),
          title: J.str(s['title']),
          lessons: J.objects(
            s['lessons'],
            (l) => LessonModel(
              id: J.integer(l['id']),
              title: J.str(l['title']),
              duration: lessonLength(J.integer(l['duration_seconds'])),
              isPreview: J.boolean(l['is_free']),
              hasQuiz: J.str(l['type']) == 'quiz',
              isDocument: const ['text', 'document_type', 'image', 'iframe', 'pdf']
                  .contains(J.str(l['type'])),
            ),
          ),
        ),
      ),
      reviewAverage: J.dbl(summary['average']),
      reviewTotal: J.integer(summary['total']),
      stars: {for (final s in [5, 4, 3, 2, 1]) s: J.integer(stars['$s'])},
      reviews: J.objects(j['reviews'], reviewFromJson),
      instructor: instructor == null ? null : InstructorBrief.fromJson(instructor),
      trainingFormats: J.objects(j['training_formats'], TrainingFormatInfo.fromJson),
      voucherOffer: VoucherOffer.fromJson(J.mapOrNull(j['voucher_offer'])),
      related: J.objects(j['related_courses'], CourseModel.fromJson),
      isEnrolled: J.boolean(j['is_enrolled']),
    );
  }

  /// 754 s → "12:34", 3725 s → "1:02:05", 0 → "".
  static String lessonLength(int seconds) {
    if (seconds <= 0) return '';
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    final s = seconds % 60;
    String two(int n) => n.toString().padLeft(2, '0');
    return h > 0 ? '$h:${two(m)}:${two(s)}' : '$m:${two(s)}';
  }

  static ReviewModel reviewFromJson(Map<String, dynamic> r) => ReviewModel(
        user: J.str(J.map(r['user'])['name'], 'Student'),
        rating: J.dbl(r['rating']),
        text: J.str(r['review']),
        date: J.date(r['date']),
      );
}
