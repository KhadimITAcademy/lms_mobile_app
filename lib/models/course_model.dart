import 'package:material_ui/material_ui.dart';

import 'json.dart';

class CategoryModel {
  final int id;
  final String name;
  final IconData icon;
  final Color color;
  final int courseCount;
  final List<String> subCategories;

  /// From the server (null / '' for the old static list).
  final String slug;
  final String? image;
  final String initials;
  final List<CategoryModel> children;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.courseCount,
    this.subCategories = const [],
    this.slug = '',
    this.image,
    this.initials = '',
    this.children = const [],
  });

  static const _palette = [
    Color(0xFFE11D48),
    Color(0xFFF59E0B),
    Color(0xFF0EA5E9),
    Color(0xFF7C3AED),
    Color(0xFF0891B2),
    Color(0xFFDC2626),
    Color(0xFF16A34A),
    Color(0xFF0D9488),
  ];

  /// GET /v1/categories, /v1/home → categories[]
  factory CategoryModel.fromJson(Map<String, dynamic> j) {
    final id = J.integer(j['id']);
    final name = J.str(j['title']);
    final children = J.objects(j['children'], CategoryModel.fromJson);
    return CategoryModel(
      id: id,
      name: name,
      slug: J.str(j['slug']),
      image: J.strOrNull(j['image']),
      initials: J.str(j['initials'], name.length > 1 ? name.substring(0, 2).toUpperCase() : name),
      icon: Icons.workspace_premium_rounded,
      color: _palette[id.abs() % _palette.length],
      courseCount: J.integer(j['course_count']),
      children: children,
      subCategories: [for (final c in children) c.name],
    );
  }
}

class LessonModel {
  final int id;
  final String title;
  final String duration;
  final bool isPreview;
  final bool hasQuiz;
  final bool isLocked;
  final bool isDocument;

  const LessonModel({
    required this.id,
    required this.title,
    required this.duration,
    this.isPreview = false,
    this.hasQuiz = false,
    this.isLocked = false,
    this.isDocument = false,
  });
}

class SectionModel {
  final int id;
  final String title;
  final List<LessonModel> lessons;

  const SectionModel(
      {required this.id, required this.title, required this.lessons});
}

class ReviewModel {
  final String user;
  final double rating;
  final String text;
  final String date;
  final int likes;

  const ReviewModel({
    required this.user,
    required this.rating,
    required this.text,
    required this.date,
    this.likes = 0,
  });
}

class FaqModel {
  final String question;
  final String answer;
  const FaqModel(this.question, this.answer);
}

class TrainingFormat {
  final String name; // 1-on-1 / Public Batch / Self-paced
  final String price;
  final String badge;
  final String note;
  const TrainingFormat(this.name, this.price, this.badge, this.note);
}

enum CourseStatus { active, pending, draft, private, upcoming, inactive }

class CourseModel {
  final int id;
  final String slug;
  final String title;
  final String subtitle;
  final String thumbnail;
  final String category;
  final int instructorId;
  final String instructor;
  final double rating;
  final int reviewCount;
  final int lessons;
  final String hours;
  final String price;
  final String? oldPrice;
  final bool isFree;
  final bool isFeatured;
  final bool isNew;
  final String level;
  final String language;
  final int students;
  final String lastUpdated;
  final CourseStatus status;
  final String vendor;

  // ---- from the server (defaults for the old static list) ----
  final String categorySlug;
  final String? instructorPhoto;

  /// Price as a number (system currency), for sorting / totals; [price] is the
  /// text the website shows.
  final double priceValue;
  final double? oldPriceValue;
  final int durationSeconds;

  /// "Exam voucher X% off" badge; null = no offer.
  final double? voucherOfferPercent;
  final bool inWishlist;
  final String url;

  const CourseModel({
    required this.id,
    required this.slug,
    required this.title,
    required this.subtitle,
    required this.thumbnail,
    required this.category,
    required this.instructorId,
    required this.instructor,
    required this.rating,
    required this.reviewCount,
    required this.lessons,
    required this.hours,
    required this.price,
    this.oldPrice,
    this.isFree = false,
    this.isFeatured = false,
    this.isNew = false,
    this.level = 'Beginner',
    this.language = 'English',
    this.students = 0,
    this.lastUpdated = 'Nov 2026',
    this.status = CourseStatus.active,
    this.vendor = 'CompTIA',
    this.categorySlug = '',
    this.instructorPhoto,
    this.priceValue = 0,
    this.oldPriceValue,
    this.durationSeconds = 0,
    this.voucherOfferPercent,
    this.inWishlist = false,
    this.url = '',
  });

  /// A course card from /v1/home, /v1/courses, related courses ...
  factory CourseModel.fromJson(Map<String, dynamic> j) {
    final category = J.map(j['category']);
    final instructor = J.map(j['instructor']);
    final free = J.boolean(j['is_free']);
    final updated = DateTime.tryParse(J.str(j['updated_at']));
    return CourseModel(
      id: J.integer(j['id']),
      slug: J.str(j['slug']),
      title: J.str(j['title']),
      subtitle: J.str(j['subtitle']),
      thumbnail: J.str(j['thumbnail']),
      category: J.str(category['title']),
      categorySlug: J.str(category['slug']),
      vendor: J.str(category['title']),
      instructorId: J.integer(instructor['id']),
      instructor: J.str(instructor['name']),
      instructorPhoto: J.strOrNull(instructor['photo']),
      rating: J.dbl(j['rating']),
      reviewCount: J.integer(j['review_count']),
      lessons: J.integer(j['lessons']),
      hours: J.str(j['hours_label'], '0h'),
      durationSeconds: J.integer(j['duration_seconds']),
      isFree: free,
      price: free ? 'Free' : J.str(j['price_text']),
      oldPrice: J.strOrNull(j['old_price_text']),
      priceValue: J.dbl(j['price']),
      oldPriceValue: J.dblOrNull(j['old_price']),
      isFeatured: J.boolean(j['is_featured']),
      // the website's cards say "New" when a course is not featured
      isNew: updated != null &&
          DateTime.now().difference(updated).inDays <= 30 &&
          !J.boolean(j['is_featured']),
      level: J.title(J.str(j['level'])),
      language: J.title(J.str(j['language'])),
      students: J.integer(j['students']),
      lastUpdated: J.monthYear(j['updated_at']),
      voucherOfferPercent: J.dblOrNull(j['voucher_offer_percent']),
      inWishlist: J.boolean(j['in_wishlist']),
      url: J.str(j['url']),
    );
  }
}

/// A course the logged-in student is enrolled in.
class EnrolledCourse {
  final CourseModel course;
  final int completedLessons;
  final String? expiry;
  final bool expired;

  const EnrolledCourse({
    required this.course,
    required this.completedLessons,
    this.expiry,
    this.expired = false,
  });

  double get progress =>
      course.lessons == 0 ? 0 : completedLessons / course.lessons;
}
