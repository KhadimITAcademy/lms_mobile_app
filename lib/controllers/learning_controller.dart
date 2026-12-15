import 'package:material_ui/material_ui.dart';

import '../data/static_data.dart';
import '../models/content_models.dart';
import '../models/course_model.dart';

/// Student learning: enrolled courses, course player progress and quiz (S02–S05).
class LearningController extends ChangeNotifier {
  LearningController._();
  static final LearningController instance = LearningController._();

  final List<EnrolledCourse> myCourses = [
    EnrolledCourse(course: StaticData.courses[0], completedLessons: 18),
    EnrolledCourse(
        course: StaticData.courses[2],
        completedLessons: 52,
        expiry: '30 Jun 2027'),
    EnrolledCourse(course: StaticData.courses[6], completedLessons: 36),
    EnrolledCourse(
        course: StaticData.courses[9],
        completedLessons: 6,
        expiry: '01 Dec 2026',
        expired: true),
  ];

  // ---------- Course player ----------
  final Set<int> completedLessons = {1, 2, 3, 4};
  int currentLessonId = 5;

  List<LessonModel> get allLessons =>
      StaticData.sections.expand((s) => s.lessons).toList();

  LessonModel get currentLesson =>
      allLessons.firstWhere((l) => l.id == currentLessonId);

  double get playerProgress => completedLessons.length / allLessons.length;

  void openLesson(int id) {
    currentLessonId = id;
    notifyListeners();
  }

  void toggleComplete(int id) {
    completedLessons.contains(id)
        ? completedLessons.remove(id)
        : completedLessons.add(id);
    notifyListeners();
  }

  void next() {
    final list = allLessons;
    final i = list.indexWhere((l) => l.id == currentLessonId);
    if (i < list.length - 1 && !list[i + 1].isLocked) {
      currentLessonId = list[i + 1].id;
      notifyListeners();
    }
  }

  void previous() {
    final list = allLessons;
    final i = list.indexWhere((l) => l.id == currentLessonId);
    if (i > 0) {
      currentLessonId = list[i - 1].id;
      notifyListeners();
    }
  }

  // ---------- Quiz ----------
  QuizModel get quiz => StaticData.quiz;
  int questionIndex = 0;
  final Map<int, Set<int>> answers = {};
  final Map<int, String> textAnswers = {};
  bool submitted = false;

  void startQuiz() {
    questionIndex = 0;
    answers.clear();
    textAnswers.clear();
    submitted = false;
    notifyListeners();
  }

  void select(int option) {
    final q = quiz.questions[questionIndex];
    final set = answers.putIfAbsent(questionIndex, () => {});
    if (q.type == QuestionType.multi) {
      set.contains(option) ? set.remove(option) : set.add(option);
    } else {
      set
        ..clear()
        ..add(option);
    }
    notifyListeners();
  }

  void setText(String v) => textAnswers[questionIndex] = v;

  void goTo(int i) {
    questionIndex = i;
    notifyListeners();
  }

  void submit() {
    submitted = true;
    notifyListeners();
  }

  bool isCorrect(int i) {
    final q = quiz.questions[i];
    if (q.type == QuestionType.fillBlank) {
      return (textAnswers[i] ?? '').trim().toLowerCase() ==
          q.options.first.toLowerCase();
    }
    final a = answers[i] ?? {};
    return a.length == q.correct.length && a.containsAll(q.correct);
  }

  int get correctCount =>
      List.generate(quiz.questions.length, isCorrect).where((e) => e).length;

  int get score =>
      (correctCount / quiz.questions.length * quiz.totalMarks).round();

  bool get passed => score >= quiz.passMark;
}
