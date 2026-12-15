import 'json.dart';

/// API Phase 5.1 – student learning: dashboard, my courses, course player,
/// quiz and certificates (GET/POST /v1/student/...).

class CourseRef {
  final int id;
  final String slug;
  final String title;
  final String thumbnail;
  final String instructor;
  final String? instructorPhoto;

  const CourseRef({
    required this.id,
    this.slug = '',
    this.title = '',
    this.thumbnail = '',
    this.instructor = '',
    this.instructorPhoto,
  });

  factory CourseRef.fromJson(Map<String, dynamic> j) {
    final t = J.map(j['instructor']);
    return CourseRef(
      id: J.integer(j['id']),
      slug: J.str(j['slug']),
      title: J.str(j['title']),
      thumbnail: J.str(j['thumbnail']),
      instructor: J.str(t['name']),
      instructorPhoto: J.strOrNull(t['photo']),
    );
  }
}

/// One enrolled course (My Courses, "Continue learning").
class MyCourse {
  final CourseRef course;
  final int totalLessons;
  final int doneLessons;
  final int progress; // 0–100
  final DateTime? expiresAt;
  final bool expired;
  final String? certificateUrl;

  const MyCourse({
    required this.course,
    this.totalLessons = 0,
    this.doneLessons = 0,
    this.progress = 0,
    this.expiresAt,
    this.expired = false,
    this.certificateUrl,
  });

  double get fraction => (progress / 100).clamp(0, 1).toDouble();

  factory MyCourse.fromJson(Map<String, dynamic> j) => MyCourse(
    course: CourseRef.fromJson(J.map(j['course'])),
    totalLessons: J.integer(j['total_lessons']),
    doneLessons: J.integer(j['done_lessons']),
    progress: J.integer(j['progress']),
    expiresAt: J.time(j['expires_at']),
    expired: J.boolean(j['expired']),
    certificateUrl: J.strOrNull(J.map(j['certificate'])['url']),
  );
}

class StudentDashboard {
  final String name;
  final int enrolled;
  final int active;
  final int completed;
  final int instructors;
  final List<MyCourse> continueLearning;
  final int wishlist;
  final int certificates;
  final int vouchers;
  final int openTickets;
  final int upcomingLive;
  final List<(int, String)> categories;

  const StudentDashboard({
    this.name = '',
    this.enrolled = 0,
    this.active = 0,
    this.completed = 0,
    this.instructors = 0,
    this.continueLearning = const [],
    this.wishlist = 0,
    this.certificates = 0,
    this.vouchers = 0,
    this.openTickets = 0,
    this.upcomingLive = 0,
    this.categories = const [],
  });

  factory StudentDashboard.fromJson(Map<String, dynamic> j) {
    final s = J.map(j['stats']);
    final c = J.map(j['counts']);
    return StudentDashboard(
      name: J.str(j['name']),
      enrolled: J.integer(s['enrolled']),
      active: J.integer(s['active']),
      completed: J.integer(s['completed']),
      instructors: J.integer(s['instructors']),
      continueLearning: J.objects(j['continue_learning'], MyCourse.fromJson),
      wishlist: J.integer(c['wishlist']),
      certificates: J.integer(c['certificates']),
      vouchers: J.integer(c['vouchers']),
      openTickets: J.integer(c['open_tickets']),
      upcomingLive: J.integer(c['upcoming_live_classes']),
      categories: [
        for (final x in J.list(j['categories']))
          if (x is Map<String, dynamic>)
            (J.integer(x['id']), J.str(x['title'])),
      ],
    );
  }
}

// ---------------------------------------------------------------- player

class FileLink {
  final String url;
  final String name;
  final String ext;
  const FileLink(this.url, this.name, this.ext);

  factory FileLink.fromJson(Map<String, dynamic> j) =>
      FileLink(J.str(j['url']), J.str(j['name']), J.str(j['ext'], 'file'));
}

class LessonRow {
  final int id;
  final String title;
  final String type;
  final bool isVideo;
  final String duration;
  final bool done;
  final bool locked;
  final int? quizId;
  final int files;

  const LessonRow({
    required this.id,
    this.title = '',
    this.type = 'video',
    this.isVideo = true,
    this.duration = '',
    this.done = false,
    this.locked = false,
    this.quizId,
    this.files = 0,
  });

  factory LessonRow.fromJson(Map<String, dynamic> j) => LessonRow(
    id: J.integer(j['id']),
    title: J.str(j['title']),
    type: J.str(j['type'], 'video'),
    isVideo: J.boolean(j['is_video'], true),
    duration: J.str(j['duration']),
    done: J.boolean(j['done']),
    locked: J.boolean(j['locked']),
    quizId: J.integerOrNull(j['quiz_id']),
    files: J.integer(j['files']),
  );
}

class CourseModule {
  final int id;
  final String title;
  final int done;
  final List<LessonRow> lessons;
  const CourseModule({
    required this.id,
    this.title = '',
    this.done = 0,
    this.lessons = const [],
  });

  factory CourseModule.fromJson(Map<String, dynamic> j) => CourseModule(
    id: J.integer(j['id']),
    title: J.str(j['title']),
    done: J.integer(j['done']),
    lessons: J.objects(j['lessons'], LessonRow.fromJson),
  );
}

class LessonDetail {
  final int id;
  final String title;
  final String type;
  final bool isVideo;
  final String module;
  final bool done;
  final bool locked;
  final String? lockedMessage;
  final int durationSeconds;
  final int resumeAt;
  final String summary;
  final List<String> points;
  final String notesHtml;
  final List<FileLink> files;
  final int? quizId;
  final int? prevId;
  final int? nextId;
  final bool nextLocked;
  final String? streamUrl;

  const LessonDetail({
    required this.id,
    this.title = '',
    this.type = 'video',
    this.isVideo = true,
    this.module = '',
    this.done = false,
    this.locked = false,
    this.lockedMessage,
    this.durationSeconds = 0,
    this.resumeAt = 0,
    this.summary = '',
    this.points = const [],
    this.notesHtml = '',
    this.files = const [],
    this.quizId,
    this.prevId,
    this.nextId,
    this.nextLocked = false,
    this.streamUrl,
  });

  factory LessonDetail.fromJson(Map<String, dynamic> j) => LessonDetail(
    id: J.integer(j['id']),
    title: J.str(j['title']),
    type: J.str(j['type'], 'video'),
    isVideo: J.boolean(j['is_video'], true),
    module: J.str(j['module']),
    done: J.boolean(j['done']),
    locked: J.boolean(j['locked']),
    lockedMessage: J.strOrNull(j['locked_message']),
    durationSeconds: J.integer(j['duration_seconds']),
    resumeAt: J.integer(j['resume_at']),
    summary: J.str(j['summary']),
    points: J.strings(j['points']),
    notesHtml: J.str(j['notes_html']),
    files: J.objects(j['files'], FileLink.fromJson),
    quizId: J.integerOrNull(j['quiz_id']),
    prevId: J.integerOrNull(j['prev_id']),
    nextId: J.integerOrNull(j['next_id']),
    nextLocked: J.boolean(j['next_locked']),
    streamUrl: J.strOrNull(j['stream_url']),
  );

  LessonDetail copyWith({bool? done}) => LessonDetail(
    id: id,
    title: title,
    type: type,
    isVideo: isVideo,
    module: module,
    done: done ?? this.done,
    locked: locked,
    lockedMessage: lockedMessage,
    durationSeconds: durationSeconds,
    resumeAt: resumeAt,
    summary: summary,
    points: points,
    notesHtml: notesHtml,
    files: files,
    quizId: quizId,
    prevId: prevId,
    nextId: nextId,
    nextLocked: nextLocked,
    streamUrl: streamUrl,
  );
}

class PlayerWatermark {
  final bool enabled;
  final int speed;
  final String name;
  final String email;
  const PlayerWatermark({
    this.enabled = false,
    this.speed = 0,
    this.name = '',
    this.email = '',
  });

  factory PlayerWatermark.fromJson(Map<String, dynamic> j) => PlayerWatermark(
    enabled: J.boolean(j['enabled']),
    speed: J.integer(j['speed']),
    name: J.str(j['name']),
    email: J.str(j['email']),
  );
}

class CertificateState {
  final bool quizPassed;
  final bool eligible;
  final String? requestStatus; // null / pending / approved / rejected
  final String? identifier;
  final String? url;
  const CertificateState({
    this.quizPassed = false,
    this.eligible = false,
    this.requestStatus,
    this.identifier,
    this.url,
  });

  factory CertificateState.fromJson(Map<String, dynamic> j) => CertificateState(
    quizPassed: J.boolean(j['quiz_passed']),
    eligible: J.boolean(j['eligible']),
    requestStatus: J.strOrNull(j['request_status']),
    identifier: J.strOrNull(j['identifier']),
    url: J.strOrNull(j['url']),
  );
}

class PlayerData {
  final CourseRef course;
  final String? dumpsUrl;
  final bool drip;
  final int progress;
  final int doneLessons;
  final int totalLessons;
  final List<CourseModule> modules;
  final LessonDetail? lesson;
  final List<(String, List<FileLink>)> otherFiles; // lesson title → files
  final PlayerWatermark watermark;
  final CertificateState certificate;

  const PlayerData({
    required this.course,
    this.dumpsUrl,
    this.drip = false,
    this.progress = 0,
    this.doneLessons = 0,
    this.totalLessons = 0,
    this.modules = const [],
    this.lesson,
    this.otherFiles = const [],
    this.watermark = const PlayerWatermark(),
    this.certificate = const CertificateState(),
  });

  factory PlayerData.fromJson(Map<String, dynamic> j) {
    final c = J.map(j['course']);
    final l = J.mapOrNull(j['lesson']);
    return PlayerData(
      course: CourseRef.fromJson(c),
      dumpsUrl: J.strOrNull(c['dumps_url']),
      drip: J.boolean(c['drip']),
      progress: J.integer(j['progress']),
      doneLessons: J.integer(j['done_lessons']),
      totalLessons: J.integer(j['total_lessons']),
      modules: J.objects(j['modules'], CourseModule.fromJson),
      lesson: l == null ? null : LessonDetail.fromJson(l),
      otherFiles: [
        for (final o in J.list(j['other_files']))
          if (o is Map<String, dynamic>)
            (J.str(o['lesson']), J.objects(o['files'], FileLink.fromJson)),
      ],
      watermark: PlayerWatermark.fromJson(J.map(j['watermark'])),
      certificate: CertificateState.fromJson(J.map(j['certificate'])),
    );
  }

  List<LessonRow> get lessons => [for (final m in modules) ...m.lessons];
}

/// POST lessons/{id}/progress and /complete.
class LessonProgress {
  final int lessonId;
  final bool done;
  final bool justCompleted;
  final int progress;
  final String message;
  const LessonProgress(
    this.lessonId, {
    this.done = false,
    this.justCompleted = false,
    this.progress = 0,
    this.message = '',
  });

  factory LessonProgress.fromJson(
    Map<String, dynamic> j, [
    String message = '',
  ]) => LessonProgress(
    J.integer(j['lesson_id']),
    done: J.boolean(j['done']),
    justCompleted: J.boolean(j['just_completed']),
    progress: J.integer(j['progress']),
    message: message,
  );
}

// ---------------------------------------------------------------- quiz

class QuizQuestion {
  final int id;
  final String type; // mcq / fill_blanks / true_false
  final String title;
  final List<String> options;
  final int answerCount;

  const QuizQuestion({
    required this.id,
    this.type = 'mcq',
    this.title = '',
    this.options = const [],
    this.answerCount = 1,
  });

  bool get isMcq => type == 'mcq';
  bool get isTrueFalse => type == 'true_false';
  bool get isBlanks => type == 'fill_blanks';

  factory QuizQuestion.fromJson(Map<String, dynamic> j) => QuizQuestion(
    id: J.integer(j['id']),
    type: J.str(j['type'], 'mcq'),
    title: J.str(j['title']),
    options: J.strings(j['options']),
    answerCount: J.integer(j['answer_count'], 1),
  );
}

class QuizAttempt {
  final int id;
  final int number;
  final int correct;
  final int wrong;
  final double marks;
  final bool passed;
  final DateTime? submittedAt;

  const QuizAttempt({
    required this.id,
    this.number = 1,
    this.correct = 0,
    this.wrong = 0,
    this.marks = 0,
    this.passed = false,
    this.submittedAt,
  });

  factory QuizAttempt.fromJson(Map<String, dynamic> j) => QuizAttempt(
    id: J.integer(j['id']),
    number: J.integer(j['number'], 1),
    correct: J.integer(j['correct']),
    wrong: J.integer(j['wrong']),
    marks: J.dbl(j['marks']),
    passed: J.boolean(j['passed']),
    submittedAt: J.time(j['submitted_at']),
  );
}

class QuizData {
  final int id;
  final int lessonId;
  final String title;
  final String summary;
  final int durationSeconds;
  final double totalMark;
  final double passMark;
  final int retake;
  final bool canStart;
  final List<QuizQuestion> questions;
  final List<QuizAttempt> attempts;

  const QuizData({
    required this.id,
    this.lessonId = 0,
    this.title = '',
    this.summary = '',
    this.durationSeconds = 0,
    this.totalMark = 0,
    this.passMark = 0,
    this.retake = 1,
    this.canStart = true,
    this.questions = const [],
    this.attempts = const [],
  });

  int get attemptsLeft => (retake - attempts.length).clamp(0, 99);

  factory QuizData.fromJson(Map<String, dynamic> j) => QuizData(
    id: J.integer(j['id']),
    lessonId: J.integer(j['lesson_id']),
    title: J.str(j['title']),
    summary: J.str(j['summary']),
    durationSeconds: J.integer(j['duration_seconds']),
    totalMark: J.dbl(j['total_mark']),
    passMark: J.dbl(j['pass_mark']),
    retake: J.integer(j['retake'], 1),
    canStart: J.boolean(j['can_start'], true),
    questions: J.objects(j['questions'], QuizQuestion.fromJson),
    attempts: J.objects(j['attempts'], QuizAttempt.fromJson),
  );
}

class ResultQuestion {
  final QuizQuestion question;
  final List<String> rightAnswer;
  final List<String> yourAnswer;
  final bool isRight;
  const ResultQuestion(
    this.question,
    this.rightAnswer,
    this.yourAnswer,
    this.isRight,
  );

  factory ResultQuestion.fromJson(Map<String, dynamic> j) => ResultQuestion(
    QuizQuestion.fromJson(j),
    J.strings(j['right_answer']),
    J.strings(j['your_answer']),
    J.boolean(j['is_right']),
  );
}

class QuizResult {
  final QuizAttempt attempt;
  final double totalMark;
  final double passMark;
  final bool canRetake;
  final List<ResultQuestion> questions;
  final String message;

  const QuizResult({
    required this.attempt,
    this.totalMark = 0,
    this.passMark = 0,
    this.canRetake = false,
    this.questions = const [],
    this.message = '',
  });

  factory QuizResult.fromJson(Map<String, dynamic> j, [String message = '']) =>
      QuizResult(
        attempt: QuizAttempt.fromJson(j),
        totalMark: J.dbl(j['total_mark']),
        passMark: J.dbl(j['pass_mark']),
        canRetake: J.boolean(j['can_retake']),
        questions: J.objects(j['questions'], ResultQuestion.fromJson),
        message: message,
      );
}

// ---------------------------------------------------------------- certificates

class MyCertificate {
  final String identifier;
  final String course;
  final int? courseId;
  final String instructor;
  final DateTime? issuedAt;
  final String url;
  const MyCertificate({
    required this.identifier,
    this.course = '',
    this.courseId,
    this.instructor = '',
    this.issuedAt,
    this.url = '',
  });

  factory MyCertificate.fromJson(Map<String, dynamic> j) {
    final c = J.map(j['course']);
    return MyCertificate(
      identifier: J.str(j['identifier']),
      course: J.str(c['title']),
      courseId: J.integerOrNull(c['id']),
      instructor: J.str(j['instructor']),
      issuedAt: J.time(j['issued_at']),
      url: J.str(j['url']),
    );
  }
}

class CertificateRequestItem {
  final int id;
  final String course;
  final String status;
  final DateTime? requestedAt;
  const CertificateRequestItem({
    required this.id,
    this.course = '',
    this.status = 'pending',
    this.requestedAt,
  });

  factory CertificateRequestItem.fromJson(Map<String, dynamic> j) =>
      CertificateRequestItem(
        id: J.integer(j['id']),
        course: J.str(J.map(j['course'])['title']),
        status: J.str(j['status'], 'pending'),
        requestedAt: J.time(j['requested_at']),
      );
}

class CertificatesData {
  final List<MyCertificate> certificates;
  final List<CertificateRequestItem> requests;
  const CertificatesData({
    this.certificates = const [],
    this.requests = const [],
  });

  factory CertificatesData.fromJson(Map<String, dynamic> j) => CertificatesData(
    certificates: J.objects(j['certificates'], MyCertificate.fromJson),
    requests: J.objects(j['requests'], CertificateRequestItem.fromJson),
  );
}
