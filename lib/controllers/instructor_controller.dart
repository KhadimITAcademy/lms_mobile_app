import 'package:material_ui/material_ui.dart';

import '../core/network/api_client.dart';
import '../data/repositories/instructor_repository.dart';
import '../models/instructor_models.dart';

/// One lesson video on its way to the server (I04). The server sends it on to
/// Google Drive, so after the last byte there is a wait ([processing]) before
/// the answer. A failed upload can be tried again; the file is read from disk
/// again, not kept in memory.
class LessonUpload extends ChangeNotifier {
  final int courseId;
  final String lessonTitle;
  final String fileName;
  final int total;
  final Future<void> Function(LessonUpload u) _run;

  int sent = 0;
  bool done = false;
  String? error;
  String? message;

  LessonUpload._(this.courseId, this.lessonTitle, this.fileName, this.total, this._run);

  double get progress => total <= 0 ? 0 : (sent / total).clamp(0, 1).toDouble();

  /// all bytes sent, the server is putting the video on Google Drive
  bool get processing => !done && error == null && total > 0 && sent >= total;

  bool get running => !done && error == null;

  void _progress(int s, int t) {
    sent = s;
    notifyListeners();
  }

  Future<void> _start() async {
    sent = 0;
    error = null;
    notifyListeners();
    try {
      await _run(this);
      done = true;
    } on ApiException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'The video could not be uploaded. Please try again.';
    }
    notifyListeners();
  }

  void retry() {
    if (error != null) _start();
  }
}

/// Instructor panel state (I01–I17). The lists themselves come from the
/// server (InstructorRepository); this keeps the lesson video uploads, which go
/// on in the background after the lesson sheet is closed, and a [version]
/// that goes up after every change so open screens load again.
class InstructorController extends ChangeNotifier {
  InstructorController._();
  static final InstructorController instance = InstructorController._();

  final _repo = InstructorRepository.instance;

  /// Goes up after a save / delete somewhere in the panel.
  int version = 0;

  void changed() {
    version++;
    notifyListeners();
  }

  // ---------------- lesson video uploads ----------------

  final List<LessonUpload> uploads = [];

  List<LessonUpload> uploadsOf(int courseId) => [for (final u in uploads) if (u.courseId == courseId) u];

  /// New lesson ([lessonId] null, in [sectionId]) or a new video for a lesson.
  LessonUpload uploadLesson({
    required int courseId,
    int? sectionId,
    int? lessonId,
    required LessonDraft draft,
    required UploadStream video,
  }) {
    assert(sectionId != null || lessonId != null);
    late final LessonUpload u;
    u = LessonUpload._(courseId, draft.title.trim(), video.name, video.length, (u) async {
      if (lessonId == null) {
        await _repo.addLesson(sectionId!, draft, video: video, onProgress: u._progress);
        u.message = 'Lesson added';
      } else {
        await _repo.updateLesson(lessonId, draft, video: video, onProgress: u._progress);
        u.message = 'Lesson updated';
      }
      changed();
    });
    uploads.add(u);
    notifyListeners();
    u._start();
    return u;
  }

  void clearFinishedUploads() {
    for (final u in uploads.where((u) => u.done || u.error != null).toList()) {
      uploads.remove(u);
      u.dispose();
    }
    notifyListeners();
  }

  // ---------------- helpers ----------------

  /// "hh:mm:ss" check of quiz / lesson durations.
  static bool validDuration(String v) => RegExp(r'^\d{1,3}:[0-5]\d:[0-5]\d$').hasMatch(v.trim());

  /// The quiz form check before it goes to the server (returns a message or null).
  static String? checkQuiz(String title, int total, int pass, int retakes, String duration) {
    if (title.trim().isEmpty) return 'Please enter the quiz title.';
    if (total <= 0) return 'Total mark must be more than 0.';
    if (pass < 0 || pass > total) return 'Pass mark cannot be more than the total mark.';
    if (retakes < 1) return 'Retakes must be at least 1.';
    if (!RegExp(r'^\d{1,2}:[0-5]\d:[0-5]\d$').hasMatch(duration.trim())) return 'Duration must be hh:mm:ss.';
    return null;
  }

  /// Hex "#26A17B" → color (wallet types).
  static Color hexColor(String hex, [Color fallback = const Color(0xFF1E66F5)]) {
    final h = hex.replaceAll('#', '');
    final v = int.tryParse(h.length == 6 ? 'FF$h' : h, radix: 16);
    return v == null ? fallback : Color(v);
  }

  /// One wallet type by key (or a plain one when the server did not send it).
  static WalletType typeOf(List<WalletType> types, String key) =>
      types.firstWhere((t) => t.key == key, orElse: () => WalletType(key: key, label: key));
}
