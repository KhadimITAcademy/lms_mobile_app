import 'course_model.dart';
import 'json.dart';

class InstructorModel {
  final int id;
  final String name;
  final String title;
  final List<String> skills;
  final double rating;
  final int courses;
  final int students;
  final int reviews;
  final String bio;

  /// Photo URL from the server (null for the old static list).
  final String? photo;

  const InstructorModel({
    required this.id,
    required this.name,
    required this.title,
    required this.skills,
    required this.rating,
    required this.courses,
    required this.students,
    required this.reviews,
    required this.bio,
    this.photo,
  });

  /// GET /v1/instructors, /v1/instructors/top, /v1/instructors/{id} (card part).
  factory InstructorModel.fromJson(Map<String, dynamic> j) => InstructorModel(
        id: J.integer(j['id']),
        name: J.str(j['name']),
        title: J.str(j['title'], 'Instructor'),
        skills: J.strings(j['skills']),
        rating: J.dbl(j['rating']),
        courses: J.integer(j['courses']),
        students: J.integer(j['students']),
        reviews: J.integer(j['reviews']),
        bio: J.str(j['short_bio']),
        photo: J.strOrNull(j['photo']),
      );

  String get initials {
    final p = name.split(' ');
    return p.length > 1 ? '${p[0][0]}${p[1][0]}' : name[0];
  }
}

class EducationModel {
  final String degree;
  final String institute;
  final String years;
  final String description;
  const EducationModel(this.degree, this.institute, this.years,
      [this.description = '']);

  /// /v1/instructors/{id} → educations[]
  factory EducationModel.fromJson(Map<String, dynamic> j) {
    final start = J.str(j['start']);
    final end = J.str(j['status']) == 'ongoing' ? 'Present' : J.str(j['end']);
    final place = [J.str(j['institute']), J.str(j['city']), J.str(j['country'])]
        .where((x) => x.isNotEmpty)
        .join(', ');
    return EducationModel(
      J.str(j['degree']),
      place,
      [start, end].where((x) => x.isNotEmpty).join(' – '),
      J.str(j['description']),
    );
  }
}

/// The public instructor profile (GET /v1/instructors/{id}).
class InstructorProfile {
  final InstructorModel card;
  final String biography; // editor HTML
  final String website;
  final Map<String, String> social; // facebook / twitter / linkedin → URL
  final List<EducationModel> educations;
  final List<CourseModel> courses; // first page
  final int courseTotal;
  final int courseLastPage;
  final List<ProfileReview> reviews;
  final String url;

  const InstructorProfile({
    required this.card,
    this.biography = '',
    this.website = '',
    this.social = const {},
    this.educations = const [],
    this.courses = const [],
    this.courseTotal = 0,
    this.courseLastPage = 1,
    this.reviews = const [],
    this.url = '',
  });

  factory InstructorProfile.fromJson(Map<String, dynamic> j) {
    final list = J.map(j['courses_list']);
    final meta = J.map(list['meta']);
    final social = J.map(j['social']);
    final courses = J.objects(list['data'], CourseModel.fromJson);
    return InstructorProfile(
      card: InstructorModel.fromJson(j),
      biography: J.str(j['biography']),
      website: J.str(j['website']),
      social: {
        for (final k in const ['facebook', 'twitter', 'linkedin'])
          if (J.str(social[k]).isNotEmpty) k: J.str(social[k]),
      },
      educations: J.objects(j['educations'], EducationModel.fromJson),
      courses: courses,
      courseTotal: J.integer(meta['total'], courses.length),
      courseLastPage: J.integer(meta['last_page'], 1),
      reviews: J.objects(j['latest_reviews'], ProfileReview.fromJson),
      url: J.str(j['url']),
    );
  }
}

/// A review on the instructor profile (with the course it is about).
class ProfileReview {
  final String user;
  final String? photo;
  final double rating;
  final String text;
  final String date;
  final String course;

  const ProfileReview(
      this.user, this.photo, this.rating, this.text, this.date, this.course);

  factory ProfileReview.fromJson(Map<String, dynamic> j) {
    final u = J.map(j['user']);
    return ProfileReview(J.str(u['name']), J.strOrNull(u['photo']),
        J.dbl(j['rating']), J.str(j['review']), J.date(j['date']),
        J.str(j['course_title']));
  }
}

class BlogModel {
  final int id;
  final String title;
  final String category;
  final String author;
  final String date;
  final int views;
  final int likes;
  final String excerpt;
  final String thumbnail;

  // ---- from the server (defaults for the instructor's own static list) ----
  final String slug;
  final String? authorPhoto;
  final int comments;
  final int readMinutes;
  final String url;

  const BlogModel({
    required this.id,
    required this.title,
    required this.category,
    required this.author,
    required this.date,
    required this.views,
    required this.likes,
    required this.excerpt,
    required this.thumbnail,
    this.slug = '',
    this.authorPhoto,
    this.comments = 0,
    this.readMinutes = 0,
    this.url = '',
  });

  /// GET /v1/blogs, /v1/home → blogs[], related posts.
  factory BlogModel.fromJson(Map<String, dynamic> j) {
    final author = J.map(j['author']);
    return BlogModel(
      id: J.integer(j['id']),
      slug: J.str(j['slug']),
      title: J.str(j['title']),
      category: J.str(J.map(j['category'])['title']),
      author: J.str(author['name']),
      authorPhoto: J.strOrNull(author['photo']),
      date: J.date(j['date']),
      views: J.integer(j['views']),
      likes: J.integer(j['likes']),
      comments: J.integer(j['comments']),
      readMinutes: J.integer(j['read_minutes']),
      excerpt: J.str(j['excerpt']),
      thumbnail: J.str(j['thumbnail']),
      url: J.str(j['url']),
    );
  }
}

/// GET /v1/blogs/{slug}
class BlogDetails {
  final BlogModel blog;
  final String? banner;
  final String content; // editor HTML
  final List<String> gallery;
  final List<String> keywords;
  final bool liked;
  final List<CommentModel> comments;
  final List<BlogModel> related;

  const BlogDetails({
    required this.blog,
    this.banner,
    this.content = '',
    this.gallery = const [],
    this.keywords = const [],
    this.liked = false,
    this.comments = const [],
    this.related = const [],
  });

  factory BlogDetails.fromJson(Map<String, dynamic> j) => BlogDetails(
        blog: BlogModel.fromJson(j),
        banner: J.strOrNull(j['banner']),
        content: J.str(j['content']),
        gallery: J.strings(j['gallery']),
        keywords: J.strings(j['keywords']),
        liked: J.boolean(j['liked']),
        comments: J.objects(j['comment_list'], CommentModel.fromJson),
        related: J.objects(j['related'], BlogModel.fromJson),
      );
}

/// A blog category with its number of published posts (GET /v1/blogs/categories).
class BlogCategory {
  final String title;
  final String slug;
  final int count;
  const BlogCategory(this.title, this.slug, this.count);

  factory BlogCategory.fromJson(Map<String, dynamic> j) =>
      BlogCategory(J.str(j['title']), J.str(j['slug']), J.integer(j['count']));
}

class CommentModel {
  final String user;
  final String text;
  final String date;
  final List<CommentModel> replies;
  final String? photo;

  /// Server id (0 for demo data) and "written by me" (edit / delete allowed).
  final int id;
  final bool mine;
  const CommentModel(this.user, this.text, this.date,
      [this.replies = const [], this.photo, this.id = 0, this.mine = false]);

  factory CommentModel.fromJson(Map<String, dynamic> j) {
    final u = J.map(j['user']);
    return CommentModel(
      J.str(u['name']),
      J.str(j['comment']),
      J.date(j['date']),
      J.objects(j['replies'], CommentModel.fromJson),
      J.strOrNull(u['photo']),
      J.integer(j['id']),
      J.boolean(j['mine']),
    );
  }

  CommentModel copyWith({String? text, List<CommentModel>? replies}) =>
      CommentModel(user, text ?? this.text, date, replies ?? this.replies, photo, id, mine);
}

class LiveClassModel {
  final int id;
  final String title;
  final String instructor;
  final String category;
  final String date;
  final String time;
  final String duration;
  final String price;
  final String status; // upcoming / live / ended
  final bool paid;
  final int studentsPaid;
  const LiveClassModel({
    required this.id,
    required this.title,
    required this.instructor,
    required this.category,
    required this.date,
    required this.time,
    required this.duration,
    required this.price,
    required this.status,
    this.paid = false,
    this.studentsPaid = 0,
  });
}

class TicketModel {
  final String number;
  final String subject;
  final String category;
  final String status; // open / pending / closed
  final String lastReply;
  const TicketModel(
      this.number, this.subject, this.category, this.status, this.lastReply);
}

class ChatMessage {
  final String text;
  final bool fromMe;
  final String time;
  final bool read;
  const ChatMessage(this.text, this.fromMe, this.time, {this.read = true});
}

class ConversationModel {
  final String name;
  final String lastMessage;
  final String time;
  final int unread;
  const ConversationModel(this.name, this.lastMessage, this.time, this.unread);
}

enum QuestionType { mcq, multi, fillBlank, trueFalse }

class QuestionModel {
  final String text;
  final QuestionType type;
  final List<String> options;
  final List<int> correct;
  const QuestionModel(this.text, this.type, this.options, this.correct);
}

class QuizModel {
  final String title;
  final int totalMarks;
  final int passMark;
  final String duration;
  final int attemptsLeft;
  final List<QuestionModel> questions;
  const QuizModel({
    required this.title,
    required this.totalMarks,
    required this.passMark,
    required this.duration,
    required this.attemptsLeft,
    required this.questions,
  });
}

class CertificateModel {
  final String id;
  final String course;
  final String date;
  final String student;
  const CertificateModel(this.id, this.course, this.date, this.student);
}

class PayoutModel {
  final String amount;
  final String wallet;
  final String status; // pending / paid / rejected
  final String date;
  final String? txHash;
  final String? note;
  const PayoutModel(this.amount, this.wallet, this.status, this.date,
      {this.txHash, this.note});
}

class WalletModel {
  final String type; // USDT, USDC, Bitcoin, Ethereum, BNB
  final String address;
  const WalletModel(this.type, this.address);
}

class SaleModel {
  final String invoice;
  final String course;
  final String student;
  final String amount;
  final String revenue;
  final String date;
  const SaleModel(this.invoice, this.course, this.student, this.amount,
      this.revenue, this.date);
}

class StudentModel {
  final String name;
  final String email;
  final String course;
  final String enrolled;
  final double progress;
  const StudentModel(
      this.name, this.email, this.course, this.enrolled, this.progress);
}

class JobModel {
  final String title;
  final String type;
  final String location;
  final String posted;

  // ---- from the server ----
  final int id;
  final String hours;
  final int vacancies;
  final String salary;
  final String deadline;

  const JobModel(this.title, this.type, this.location, this.posted,
      {this.id = 0,
      this.hours = '',
      this.vacancies = 0,
      this.salary = '',
      this.deadline = ''});

  /// GET /v1/careers → []
  factory JobModel.fromJson(Map<String, dynamic> j) => JobModel(
        J.str(j['title']),
        J.str(j['type']),
        J.str(j['location']),
        J.date(j['posted_at']),
        id: J.integer(j['id']),
        hours: J.str(j['hours']),
        vacancies: J.integer(j['vacancies']),
        salary: J.str(j['salary']),
        deadline: J.date(j['deadline']),
      );
}

/// GET /v1/careers/{id}
class JobDetails {
  final JobModel job;
  final bool isOpen;
  final String description; // editor HTML
  final String requirements;
  final String benefits;

  const JobDetails(this.job,
      {this.isOpen = true,
      this.description = '',
      this.requirements = '',
      this.benefits = ''});

  factory JobDetails.fromJson(Map<String, dynamic> j) => JobDetails(
        JobModel.fromJson(j),
        isOpen: J.boolean(j['is_open'], true),
        description: J.str(j['description']),
        requirements: J.str(j['requirements']),
        benefits: J.str(j['benefits']),
      );
}
