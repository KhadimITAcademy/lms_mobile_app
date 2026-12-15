import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';
import '../../models/catalog_models.dart';
import '../../models/learning_models.dart';

/// API Phase 5.1: student dashboard, my courses, course player (curriculum,
/// video stream link, progress), quiz and certificates.
/// Laravel: Api/V1/LearningController.
class LearningRepository {
  LearningRepository._();
  static final LearningRepository instance = LearningRepository._();

  final _api = ApiClient.instance;

  Future<StudentDashboard> dashboard() async => StudentDashboard.fromJson(
    (await _api.v1Get(ApiEndpoints.studentDashboard)).map,
  );

  Future<Paged<MyCourse>> myCourses({
    int page = 1,
    String search = '',
    int? category,
    bool oldest = false,
  }) async {
    final res = await _api.v1Get(
      ApiEndpoints.myCourses,
      query: {
        'page': page,
        if (search.trim().isNotEmpty) 'search': search.trim(),
        'category': ?category,
        if (oldest) 'sort': 'oldest',
      },
    );
    return Paged.from(res.list, res.meta, MyCourse.fromJson);
  }

  /// The player page. Without [lessonId] the server opens the last watched one.
  Future<PlayerData> player(int courseId, {int? lessonId}) async =>
      PlayerData.fromJson(
        (await _api.v1Get(
          ApiEndpoints.player(courseId),
          query: {'lesson_id': ?lessonId},
        )).map,
      );

  /// Every 5 s while a video plays: the server completes the lesson at the end.
  Future<LessonProgress> progress(int lessonId, int current, int total) async {
    final res = await _api.v1Post(
      ApiEndpoints.lessonProgress(lessonId),
      body: {'current': current, 'total': total},
    );
    return LessonProgress.fromJson(res.map, res.message);
  }

  /// "Mark as complete" (a toggle, like the website).
  Future<LessonProgress> toggleComplete(int lessonId) async {
    final res = await _api.v1Post(ApiEndpoints.lessonComplete(lessonId));
    return LessonProgress.fromJson(res.map, res.message);
  }

  Future<QuizData> quiz(int quizId) async =>
      QuizData.fromJson((await _api.v1Get(ApiEndpoints.quiz(quizId))).map);

  /// [answers]: question id → chosen options / typed blanks, or "true" / "false".
  Future<QuizResult> submitQuiz(int quizId, Map<int, Object> answers) async {
    final res = await _api.v1Post(
      ApiEndpoints.quizSubmit(quizId),
      body: {
        'answers': {for (final e in answers.entries) '${e.key}': e.value},
      },
    );
    return QuizResult.fromJson(res.map, res.message);
  }

  Future<QuizResult> quizResult(int quizId, int submissionId) async =>
      QuizResult.fromJson(
        (await _api.v1Get(ApiEndpoints.quizResult(quizId, submissionId))).map,
      );

  Future<CertificatesData> certificates() async => CertificatesData.fromJson(
    (await _api.v1Get(ApiEndpoints.myCertificates)).map,
  );

  Future<String> requestCertificate(int courseId, {String note = ''}) async =>
      (await _api.v1Post(
        ApiEndpoints.certificateRequest(courseId),
        body: {if (note.trim().isNotEmpty) 'note': note.trim()},
      )).message;
}
