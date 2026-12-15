import 'json.dart';

/// API Phase 5.3 models (student account): reviews, teachers, live classes,
/// messages, support tickets, instructor application. Every reader has a safe
/// default (see [J]).

/// "5 min ago", "3 h ago", "Yesterday", "08 Dec 2026" for chat lists.
String timeAgo(DateTime? t, {DateTime? now}) {
  if (t == null) return '';
  final d = (now ?? DateTime.now()).difference(t);
  if (d.inMinutes < 1) return 'now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours} h ago';
  if (d.inDays == 1) return 'Yesterday';
  return J.date(t.toIso8601String());
}

/// "10:42 AM" of a local time.
String clockTime(DateTime? t) {
  if (t == null) return '';
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '$h:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'AM' : 'PM'}';
}

// ---------------------------------------------------------------- reviews

class MyReview {
  final int id;
  final int courseId;
  final int rating;
  final String text;
  final String date;

  const MyReview({
    required this.id,
    required this.courseId,
    required this.rating,
    required this.text,
    this.date = '',
  });

  factory MyReview.fromJson(Map<String, dynamic> j) => MyReview(
        id: J.integer(j['id']),
        courseId: J.integer(j['course_id']),
        rating: J.integer(j['rating']).clamp(0, 5),
        text: J.str(j['review']),
        date: J.date(j['date']),
      );
}

/// One enrolled course on "My Reviews" with my review (or none yet).
class ReviewCourse {
  final int courseId;
  final String title;
  final String slug;
  final String thumbnail;
  final double rating;
  final MyReview? review;

  const ReviewCourse({
    required this.courseId,
    required this.title,
    this.slug = '',
    this.thumbnail = '',
    this.rating = 0,
    this.review,
  });

  factory ReviewCourse.fromJson(Map<String, dynamic> j) {
    final c = J.map(j['course']);
    final r = J.mapOrNull(j['review']);
    return ReviewCourse(
      courseId: J.integer(c['id']),
      title: J.str(c['title']),
      slug: J.str(c['slug']),
      thumbnail: J.str(c['thumbnail']),
      rating: J.dbl(c['rating']),
      review: r == null ? null : MyReview.fromJson(r),
    );
  }
}

// ---------------------------------------------------------------- teachers

class IdTitle {
  final int id;
  final String title;
  const IdTitle(this.id, this.title);

  factory IdTitle.fromJson(Map<String, dynamic> j) => IdTitle(J.integer(j['id']), J.str(j['title']));

  static IdTitle? orNull(dynamic v) {
    final m = J.mapOrNull(v);
    return m == null ? null : IdTitle.fromJson(m);
  }

  @override
  bool operator ==(Object other) => other is IdTitle && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

class TeacherItem {
  final int id;
  final String name;
  final String? photo;
  final String title;
  final List<String> skills;
  final int students;
  final int courses;

  const TeacherItem({
    required this.id,
    required this.name,
    this.photo,
    this.title = 'Instructor',
    this.skills = const [],
    this.students = 0,
    this.courses = 0,
  });

  factory TeacherItem.fromJson(Map<String, dynamic> j) => TeacherItem(
        id: J.integer(j['id']),
        name: J.str(j['name']),
        photo: J.strOrNull(j['photo']),
        title: J.str(j['title'], 'Instructor'),
        skills: J.strings(j['skills']),
        students: J.integer(j['students']),
        courses: J.integer(j['courses']),
      );
}

class TeachersData {
  final List<TeacherItem> teachers;
  final List<IdTitle> categories;
  final List<String> specializations;

  const TeachersData({
    this.teachers = const [],
    this.categories = const [],
    this.specializations = const [],
  });

  factory TeachersData.fromJson(Map<String, dynamic> j) => TeachersData(
        teachers: J.objects(j['teachers'], TeacherItem.fromJson),
        categories: J.objects(
            j['categories'], (c) => IdTitle(J.integer(c['id']), J.str(c['title']))),
        specializations: J.strings(j['specializations']),
      );
}

// ---------------------------------------------------------------- live classes

class LiveClassItem {
  final int id;
  final String title;
  final String description;
  final String thumbnail;
  final String? courseTitle;
  final String instructor;
  final String? instructorPhoto;
  final DateTime? startsAt;
  final String dateText;
  final String timeText;
  final int duration;
  final String state; // upcoming / live / ended
  final String priceText;
  final bool isFree;
  final bool enrolled;
  final bool paid;
  final String action; // join / pay / enroll / ended

  const LiveClassItem({
    required this.id,
    required this.title,
    this.description = '',
    this.thumbnail = '',
    this.courseTitle,
    this.instructor = '',
    this.instructorPhoto,
    this.startsAt,
    this.dateText = '',
    this.timeText = '',
    this.duration = 0,
    this.state = 'upcoming',
    this.priceText = '',
    this.isFree = false,
    this.enrolled = false,
    this.paid = false,
    this.action = 'enroll',
  });

  factory LiveClassItem.fromJson(Map<String, dynamic> j) {
    final i = J.map(j['instructor']);
    final c = J.mapOrNull(j['course']);
    return LiveClassItem(
      id: J.integer(j['id']),
      title: J.str(j['title']),
      description: J.str(j['description']),
      thumbnail: J.str(j['thumbnail']),
      courseTitle: c == null ? null : J.strOrNull(c['title']),
      instructor: J.str(i['name'], 'Instructor'),
      instructorPhoto: J.strOrNull(i['photo']),
      startsAt: J.time(j['starts_at']),
      dateText: J.str(j['date_text']),
      timeText: J.str(j['time_text']),
      duration: J.integer(j['duration']),
      state: J.str(j['state'], 'upcoming'),
      priceText: J.str(j['price_text']),
      isFree: J.boolean(j['is_free']),
      enrolled: J.boolean(j['enrolled']),
      paid: J.boolean(j['paid']),
      action: J.str(j['action'], 'enroll'),
    );
  }

  bool get isLive => state == 'live';
  bool get ended => state == 'ended';
}

class LiveClassesPage {
  final List<LiveClassItem> items;
  final int page;
  final int lastPage;
  final int upcoming;

  const LiveClassesPage(this.items, {this.page = 1, this.lastPage = 1, this.upcoming = 0});

  bool get hasMore => page < lastPage;

  factory LiveClassesPage.from(List<dynamic> data, Map<String, dynamic>? meta) => LiveClassesPage(
        J.objects(data, LiveClassItem.fromJson),
        page: J.integer(meta?['current_page'], 1),
        lastPage: J.integer(meta?['last_page'], 1),
        upcoming: J.integer(meta?['upcoming']),
      );
}

// ---------------------------------------------------------------- messages

class ChatThread {
  final int id;
  final int userId;
  final String name;
  final String? photo;
  final String role;
  final String lastMessage;
  final bool lastMine;
  final DateTime? lastAt;
  final int unread;

  const ChatThread({
    required this.id,
    required this.userId,
    required this.name,
    this.photo,
    this.role = '',
    this.lastMessage = '',
    this.lastMine = false,
    this.lastAt,
    this.unread = 0,
  });

  factory ChatThread.fromJson(Map<String, dynamic> j) {
    final u = J.map(j['user']);
    return ChatThread(
      id: J.integer(j['id']),
      userId: J.integer(u['id']),
      name: J.str(u['name'], 'User'),
      photo: J.strOrNull(u['photo']),
      role: J.str(u['role']),
      lastMessage: J.str(j['last_message']),
      lastMine: J.boolean(j['last_mine']),
      lastAt: J.time(j['last_at']),
      unread: J.integer(j['unread']),
    );
  }

  String get roleLabel => switch (role) {
        'instructor' => 'Instructor',
        'admin' => 'Admin',
        'student' => 'Student',
        _ => '',
      };
}

class ChatContact {
  final int id;
  final String name;
  final String? photo;
  final String title;
  final int? threadId;

  const ChatContact({required this.id, required this.name, this.photo, this.title = '', this.threadId});

  factory ChatContact.fromJson(Map<String, dynamic> j) => ChatContact(
        id: J.integer(j['id']),
        name: J.str(j['name']),
        photo: J.strOrNull(j['photo']),
        title: J.str(j['title']),
        threadId: J.integerOrNull(j['thread_id']),
      );
}

class ChatFile {
  final String type; // image / video
  final String url;
  const ChatFile(this.type, this.url);

  bool get isVideo => type == 'video';
}

class ChatMsg {
  final int id;
  final bool mine;
  final String text;
  final List<ChatFile> files;
  final DateTime? date;

  const ChatMsg({required this.id, required this.mine, this.text = '', this.files = const [], this.date});

  factory ChatMsg.fromJson(Map<String, dynamic> j) => ChatMsg(
        id: J.integer(j['id']),
        mine: J.boolean(j['mine']),
        text: J.str(j['text']),
        files: J.objects(j['files'], (f) => ChatFile(J.str(f['type'], 'image'), J.str(f['url']))),
        date: J.time(j['date']),
      );
}

/// One page of a chat (newest first) and the chat itself.
class ChatPage {
  final List<ChatMsg> messages;
  final int page;
  final int lastPage;
  final ChatThread? thread;

  const ChatPage(this.messages, {this.page = 1, this.lastPage = 1, this.thread});

  bool get hasMore => page < lastPage;

  factory ChatPage.from(List<dynamic> data, Map<String, dynamic>? meta) {
    final t = J.mapOrNull(meta?['thread']);
    return ChatPage(
      J.objects(data, ChatMsg.fromJson),
      page: J.integer(meta?['current_page'], 1),
      lastPage: J.integer(meta?['last_page'], 1),
      thread: t == null ? null : ChatThread.fromJson(t),
    );
  }
}

/// What the chat screen opens: a chat I already have, or a person to start one with.
class ChatTarget {
  final int? threadId;
  final int? userId;
  final String name;
  final String? photo;

  const ChatTarget({this.threadId, this.userId, this.name = '', this.photo});

  factory ChatTarget.thread(ChatThread t) =>
      ChatTarget(threadId: t.id, userId: t.userId, name: t.name, photo: t.photo);
}

// ---------------------------------------------------------------- support tickets

class TicketCategory {
  final int id;
  final String name;
  final String description;
  const TicketCategory(this.id, this.name, [this.description = '']);
}

class TicketItem {
  final int id;
  final String number;
  final String subject;
  final String category;
  final String priority;
  final String status; // open / pending / resolved / closed
  final bool canReply;
  final int messages;
  final int unread;
  final DateTime? lastReplyAt;
  final DateTime? createdAt;

  const TicketItem({
    required this.id,
    required this.number,
    required this.subject,
    this.category = '',
    this.priority = 'medium',
    this.status = 'open',
    this.canReply = true,
    this.messages = 0,
    this.unread = 0,
    this.lastReplyAt,
    this.createdAt,
  });

  factory TicketItem.fromJson(Map<String, dynamic> j) => TicketItem(
        id: J.integer(j['id']),
        number: J.str(j['ticket_no']),
        subject: J.str(j['subject']),
        category: J.str(J.map(j['category'])['name']),
        priority: J.str(j['priority'], 'medium'),
        status: J.str(j['status'], 'open'),
        canReply: J.boolean(j['can_reply'], true),
        messages: J.integer(j['messages']),
        unread: J.integer(j['unread']),
        lastReplyAt: J.time(j['last_reply_at']),
        createdAt: J.time(j['created_at']),
      );
}

class TicketsData {
  final List<TicketItem> tickets;
  final Map<String, int> counts;
  final List<TicketCategory> categories;

  const TicketsData({this.tickets = const [], this.counts = const {}, this.categories = const []});

  factory TicketsData.fromJson(Map<String, dynamic> j) {
    final c = J.map(j['counts']);
    return TicketsData(
      tickets: J.objects(j['tickets'], TicketItem.fromJson),
      counts: {for (final e in c.entries) e.key: J.integer(e.value)},
      categories: J.objects(
          j['categories'], (c) => TicketCategory(J.integer(c['id']), J.str(c['name']), J.str(c['description']))),
    );
  }

  int count(String status) => counts[status] ?? 0;
}

class TicketMsg {
  final int id;
  final bool mine;
  final bool isAdmin;
  final String name;
  final String text;
  final DateTime? date;

  const TicketMsg({required this.id, required this.mine, this.isAdmin = false, this.name = '', this.text = '', this.date});

  factory TicketMsg.fromJson(Map<String, dynamic> j) => TicketMsg(
        id: J.integer(j['id']),
        mine: J.boolean(j['mine']),
        isAdmin: J.boolean(j['is_admin']),
        name: J.str(J.map(j['user'])['name']),
        text: J.str(j['text']),
        date: J.time(j['date']),
      );
}

class TicketDetail {
  final TicketItem ticket;
  final List<TicketMsg> messages;
  const TicketDetail(this.ticket, this.messages);

  factory TicketDetail.fromJson(Map<String, dynamic> j) =>
      TicketDetail(TicketItem.fromJson(j), J.objects(j['message_list'], TicketMsg.fromJson));
}

// ---------------------------------------------------------------- become an instructor

class InstructorApplicationInfo {
  final bool allowed;
  final String status; // none / pending / approved / rejected
  final bool canApply;
  final String phone;
  final String? lastDescription;
  final String lastDate;
  final List<String> documentTypes;
  final int documentMaxKb;

  const InstructorApplicationInfo({
    this.allowed = true,
    this.status = 'none',
    this.canApply = true,
    this.phone = '',
    this.lastDescription,
    this.lastDate = '',
    this.documentTypes = const ['pdf', 'doc', 'docx', 'txt', 'png', 'jpg', 'jpeg'],
    this.documentMaxKb = 5120,
  });

  factory InstructorApplicationInfo.fromJson(Map<String, dynamic> j) {
    final a = J.mapOrNull(j['application']);
    final types = J.strings(j['document_types']);
    return InstructorApplicationInfo(
      allowed: J.boolean(j['allowed'], true),
      status: J.str(j['status'], 'none'),
      canApply: J.boolean(j['can_apply'], true),
      phone: J.str(j['phone']),
      lastDescription: a == null ? null : J.strOrNull(a['description']),
      lastDate: a == null ? '' : J.date(a['date']),
      documentTypes: types.isEmpty ? const ['pdf', 'doc', 'docx', 'txt', 'png', 'jpg', 'jpeg'] : types,
      documentMaxKb: J.integer(j['document_max_kb'], 5120),
    );
  }
}

/// The Profile Settings form (POST /v1/student/profile).
class ProfileDraft {
  final String name;
  final String phone;
  final String website;
  final String facebook;
  final String twitter;
  final String linkedin;
  final List<String> skills;
  final String biography;

  const ProfileDraft({
    required this.name,
    this.phone = '',
    this.website = '',
    this.facebook = '',
    this.twitter = '',
    this.linkedin = '',
    this.skills = const [],
    this.biography = '',
  });

  Map<String, String> fields() => {
        'name': name.trim(),
        'phone': phone.trim(),
        'website': website.trim(),
        'facebook': facebook.trim(),
        'twitter': twitter.trim(),
        'linkedin': linkedin.trim(),
        'biography': biography.trim(),
        for (var i = 0; i < skills.length; i++) 'skills[$i]': skills[i],
      };
}
