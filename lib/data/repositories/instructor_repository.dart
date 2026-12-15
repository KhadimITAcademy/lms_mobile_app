import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';
import '../../models/catalog_models.dart';
import '../../models/instructor_models.dart';
import '../../models/json.dart';

/// Fields of a lesson (add / edit). [video] is sent from disk in pieces.
class LessonDraft {
  final String title;
  final int? sectionId; // edit: move to this section
  final String duration; // hh:mm:ss or ''
  final String description;
  final String summary;
  final List<UploadFile> documents;
  final List<String> removeFiles; // paths of saved documents to delete

  const LessonDraft({
    required this.title,
    this.sectionId,
    this.duration = '',
    this.description = '',
    this.summary = '',
    this.documents = const [],
    this.removeFiles = const [],
  });

  Map<String, String> fields() => {
        'title': title.trim(),
        if (sectionId != null) 'section_id': '$sectionId',
        'duration': duration.trim(),
        'description': description.trim(),
        'summary': summary.trim(),
        for (var i = 0; i < removeFiles.length; i++) 'remove_files[$i]': removeFiles[i],
      };

  Map<String, UploadFile> uploads() => {for (var i = 0; i < documents.length; i++) 'documents[$i]': documents[i]};
}

/// API Phase 6: the instructor panel. Laravel: Api/V1/InstructorCourseController
/// (dashboard, courses, curriculum, quiz) + InstructorPanelController (sales,
/// payouts, wallets, students, live classes, resume, blogs). The server only
/// opens the instructor's own rows.
class InstructorRepository {
  InstructorRepository._();
  static final InstructorRepository instance = InstructorRepository._();

  final _api = ApiClient.instance;

  /// pictures / documents: more time than a normal call
  static const _uploadTimeout = Duration(minutes: 5);

  // ---------------- dashboard ----------------

  Future<InstructorDashboard> dashboard() async =>
      InstructorDashboard.fromJson((await _api.v1Get(ApiEndpoints.insDashboard)).map);

  // ---------------- courses ----------------

  Future<CoursesPage> courses({int page = 1, String? status, String? price, int? category, String? search}) async {
    final res = await _api.v1Get(ApiEndpoints.insCourses, query: {
      'page': page,
      'status': ?status,
      'price': ?price,
      'category': ?category,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
    });
    return CoursesPage(
        Paged.from(res.list, res.meta, InstructorCourse.fromJson), CourseCounts.fromJson(J.map(res.meta?['counts'])));
  }

  Future<CourseFormData> courseForm() async =>
      CourseFormData.fromJson((await _api.v1Get(ApiEndpoints.insCourseForm)).map);

  Future<CourseDetail> course(int id) async => CourseDetail.fromJson((await _api.v1Get(ApiEndpoints.insCourse(id))).map);

  /// New (id null, saved as a draft) or update. Returns the saved course + message.
  Future<(CourseDetail, String)> saveCourse(CourseDraft d,
      {int? id, UploadFile? thumbnail, UploadFile? banner}) async {
    final res = await _api.v1Upload(id == null ? ApiEndpoints.insCourses : ApiEndpoints.insCourse(id),
        fields: d.fields(),
        uploads: {'thumbnail': ?thumbnail, 'banner': ?banner},
        timeout: _uploadTimeout);
    return (CourseDetail.fromJson(res.map), res.message);
  }

  /// draft / pending (send for review) / private
  Future<String> setStatus(int id, String status) async =>
      (await _api.v1Post(ApiEndpoints.insCourseStatus(id), body: {'status': status})).message;

  Future<String> duplicate(int id) async => (await _api.v1Post(ApiEndpoints.insCourseDuplicate(id))).message;

  Future<String> deleteCourse(int id) async => (await _api.v1Delete(ApiEndpoints.insCourse(id))).message;

  // ---------------- curriculum ----------------

  Future<Curriculum> curriculum(int courseId) async =>
      Curriculum.fromJson((await _api.v1Get(ApiEndpoints.insCurriculum(courseId))).map);

  Future<String> addSection(int courseId, String title) async =>
      (await _api.v1Post(ApiEndpoints.insSections(courseId), body: {'title': title.trim()})).message;

  Future<String> renameSection(int id, String title) async =>
      (await _api.v1Put(ApiEndpoints.insSection(id), body: {'title': title.trim()})).message;

  Future<String> deleteSection(int id) async => (await _api.v1Delete(ApiEndpoints.insSection(id))).message;

  Future<void> sortSections(int courseId, List<int> ids) =>
      _api.v1Post(ApiEndpoints.insSectionsSort(courseId), body: {'ids': ids});

  /// Sorting into another section moves the lessons there.
  Future<void> sortLessons(int sectionId, List<int> ids) =>
      _api.v1Post(ApiEndpoints.insLessonsSort(sectionId), body: {'ids': ids});

  /// Adds a lesson with its MP4 (the server sends it on to Google Drive).
  Future<CurriculumLesson> addLesson(int sectionId, LessonDraft d,
      {required UploadStream video, void Function(int sent, int total)? onProgress}) async {
    final res = await _api.v1UploadStream(ApiEndpoints.insLessons(sectionId),
        fields: d.fields(), uploads: d.uploads(), streamField: 'video', stream: video, onProgress: onProgress);
    return CurriculumLesson.fromJson(res.map);
  }

  /// Edits a lesson; a new [video] replaces the old one.
  Future<CurriculumLesson> updateLesson(int id, LessonDraft d,
      {UploadStream? video, void Function(int sent, int total)? onProgress}) async {
    final res = video == null
        ? await _api.v1Upload(ApiEndpoints.insLesson(id), fields: d.fields(), uploads: d.uploads(), timeout: _uploadTimeout)
        : await _api.v1UploadStream(ApiEndpoints.insLesson(id),
            fields: d.fields(), uploads: d.uploads(), streamField: 'video', stream: video, onProgress: onProgress);
    return CurriculumLesson.fromJson(res.map);
  }

  Future<String> deleteLesson(int id) async => (await _api.v1Delete(ApiEndpoints.insLesson(id))).message;

  // ---------------- quiz ----------------

  Future<LessonQuiz> quiz(int lessonId) async => LessonQuiz.fromJson((await _api.v1Get(ApiEndpoints.insQuiz(lessonId))).map);

  Future<(LessonQuiz, String)> saveQuiz(int lessonId,
      {required String title,
      required int totalMark,
      required int passMark,
      required int retake,
      required String duration}) async {
    final res = await _api.v1Post(ApiEndpoints.insQuiz(lessonId), body: {
      'title': title.trim(),
      'total_mark': totalMark,
      'pass_mark': passMark,
      'retake': retake,
      'duration': duration.trim(),
    });
    return (LessonQuiz.fromJson(res.map), res.message);
  }

  static Map<String, dynamic> _question(String title, String type, List<String> options, List<String> answers) => {
        'title': title.trim(),
        'type': type,
        if (type == 'mcq') 'options': options,
        'answer': type == 'true_false' ? (answers.isEmpty ? 'true' : answers.first) : answers,
      };

  Future<QuizQuestion> addQuestion(int quizId,
          {required String title, required String type, List<String> options = const [], required List<String> answers}) async =>
      QuizQuestion.fromJson(
          (await _api.v1Post(ApiEndpoints.insQuestions(quizId), body: _question(title, type, options, answers))).map);

  Future<QuizQuestion> updateQuestion(int id,
          {required String title, required String type, List<String> options = const [], required List<String> answers}) async =>
      QuizQuestion.fromJson(
          (await _api.v1Put(ApiEndpoints.insQuestion(id), body: _question(title, type, options, answers))).map);

  Future<String> deleteQuestion(int id) async => (await _api.v1Delete(ApiEndpoints.insQuestion(id))).message;

  Future<void> sortQuestions(int quizId, List<int> ids) =>
      _api.v1Post(ApiEndpoints.insQuestionsSort(quizId), body: {'ids': ids});

  Future<List<AssessmentCourse>> assessments() async =>
      J.objects((await _api.v1Get(ApiEndpoints.insAssessments)).list, AssessmentCourse.fromJson);

  // ---------------- sales + payouts + wallets ----------------

  static String _day(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<SalesPage> sales({int page = 1, DateTime? from, DateTime? to}) async {
    final res = await _api.v1Get(ApiEndpoints.insSales, query: {
      'page': page,
      if (from != null) 'from': _day(from),
      if (to != null) 'to': _day(to),
    });
    return SalesPage(Paged.from(res.list, res.meta, SaleItem.fromJson), SalesTotals.fromJson(res.meta));
  }

  Future<PayoutsPage> payouts({int page = 1, DateTime? from, DateTime? to}) async {
    final res = await _api.v1Get(ApiEndpoints.insPayouts, query: {
      'page': page,
      if (from != null) 'from': _day(from),
      if (to != null) 'to': _day(to),
    });
    return PayoutsPage.from(res.list, res.meta);
  }

  /// To a saved wallet ([walletId]) or a new address ([walletType] + [address]).
  Future<String> requestPayout(double amount,
      {int? walletId, String? walletType, String? address, bool saveWallet = false}) async =>
      (await _api.v1Post(ApiEndpoints.insPayouts, body: {
        'amount': amount,
        'wallet_id': ?walletId,
        if (walletId == null) ...{
          'wallet_type': walletType,
          'wallet_address': address?.trim(),
          'save_wallet': saveWallet,
        },
      }))
          .message;

  Future<String> cancelPayout(int id) async => (await _api.v1Delete(ApiEndpoints.insPayout(id))).message;

  Future<WalletsData> wallets() async => WalletsData.fromJson((await _api.v1Get(ApiEndpoints.insWallets)).map);

  /// One address per type: saving a type again replaces its address.
  Future<String> saveWallet(String type, String address) async =>
      (await _api.v1Post(ApiEndpoints.insWallets, body: {'wallet_type': type, 'address': address.trim()})).message;

  Future<String> deleteWallet(int id) async => (await _api.v1Delete(ApiEndpoints.insWallet(id))).message;

  // ---------------- students ----------------

  Future<StudentsPage> students({int page = 1, int? course, String? search}) async {
    final res = await _api.v1Get(ApiEndpoints.insStudents, query: {
      'page': page,
      'course': ?course,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
    });
    return StudentsPage(
        Paged.from(res.list, res.meta, EnrolledStudent.fromJson), J.objects(res.meta?['courses'], IdTitle.fromJson));
  }

  // ---------------- live classes ----------------

  Future<LivePage> liveClasses({int page = 1, bool archive = false, String? search}) async {
    final res = await _api.v1Get(ApiEndpoints.insLive, query: {
      'page': page,
      'tab': archive ? 'archive' : 'upcoming',
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
    });
    return LivePage.from(res.list, res.meta);
  }

  static Map<String, dynamic> _live(String title, int categoryId, int? courseId, DateTime date, int hour, int minute,
          int duration, double price, String description) =>
      {
        'title': title.trim(),
        'category_id': categoryId,
        'course_id': ?courseId,
        'class_date': _day(date),
        'start_time': '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}',
        'duration': duration,
        'price': price,
        'description': description.trim(),
      };

  /// The server makes the Zoom meeting.
  Future<String> saveLive({
    int? id,
    required String title,
    required int categoryId,
    int? courseId,
    required DateTime date,
    required int hour,
    required int minute,
    required int duration,
    required double price,
    String description = '',
  }) async {
    final body = _live(title, categoryId, courseId, date, hour, minute, duration, price, description);
    final res = id == null
        ? await _api.v1Post(ApiEndpoints.insLive, body: body)
        : await _api.v1Put(ApiEndpoints.insLiveClass(id), body: body);
    return res.message;
  }

  Future<String> deleteLive(int id) async => (await _api.v1Delete(ApiEndpoints.insLiveClass(id))).message;

  /// The host's Zoom start link.
  Future<String> startLive(int id) async => J.str((await _api.v1Post(ApiEndpoints.insLiveStart(id))).map['start_url']);

  // ---------------- resume + about ----------------

  Future<ResumeData> resume() async => ResumeData.fromJson((await _api.v1Get(ApiEndpoints.insResume)).map);

  static Map<String, dynamic> _education(String title, String institute, String country, String city,
          DateTime start, DateTime? end, bool ongoing, String description) =>
      {
        'title': title.trim(),
        'institute': institute.trim(),
        'country': country.trim(),
        'city': city.trim(),
        'start_date': _day(start),
        if (!ongoing && end != null) 'end_date': _day(end),
        'status': ongoing ? 'ongoing' : 'completed',
        'description': description.trim(),
      };

  /// [index] null = add.
  Future<String> saveEducation({
    int? index,
    required String title,
    required String institute,
    required String country,
    required String city,
    required DateTime start,
    DateTime? end,
    bool ongoing = false,
    String description = '',
  }) async {
    final body = _education(title, institute, country, city, start, end, ongoing, description);
    final res = index == null
        ? await _api.v1Post(ApiEndpoints.insEducation, body: body)
        : await _api.v1Put(ApiEndpoints.insEducationAt(index), body: body);
    return res.message;
  }

  Future<String> deleteEducation(int index) async => (await _api.v1Delete(ApiEndpoints.insEducationAt(index))).message;

  Future<String> saveAbout(String about, String videoUrl) async =>
      (await _api.v1Post(ApiEndpoints.insAbout, body: {'about': about.trim(), 'video_url': videoUrl.trim()})).message;

  // ---------------- blogs ----------------

  /// 403 code `blogs_off` when the admin has turned instructor blogs off.
  Future<BlogsPage> blogs({int page = 1, String? status}) async {
    final res = await _api.v1Get(ApiEndpoints.insBlogs, query: {'page': page, 'status': ?status});
    return BlogsPage(
        Paged.from(res.list, res.meta, InstructorBlog.fromJson), J.objects(res.meta?['categories'], IdTitle.fromJson));
  }

  /// New posts (and edits) wait for the admin.
  Future<String> saveBlog({
    int? id,
    required String title,
    required int categoryId,
    required String description,
    List<String> keywords = const [],
    String metaTitle = '',
    String metaDescription = '',
    UploadFile? thumbnail,
    UploadFile? banner,
  }) async =>
      (await _api.v1Upload(id == null ? ApiEndpoints.insBlogs : ApiEndpoints.insBlog(id),
              fields: {
                'title': title.trim(),
                'category_id': '$categoryId',
                'description': description.trim(),
                'keywords': keywords.join(', '),
                'meta_title': metaTitle.trim(),
                'meta_description': metaDescription.trim(),
              },
              uploads: {'thumbnail': ?thumbnail, 'banner': ?banner},
              timeout: _uploadTimeout))
          .message;

  Future<String> deleteBlog(int id) async => (await _api.v1Delete(ApiEndpoints.insBlog(id))).message;
}
