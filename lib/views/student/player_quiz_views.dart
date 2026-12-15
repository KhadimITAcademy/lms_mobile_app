import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/network/api_client.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/html_text.dart';
import '../../core/utils/open_link.dart';
import '../../data/repositories/learning_repository.dart';
import '../../models/learning_models.dart';
import '../widgets/async_views.dart';
import '../widgets/common_widgets.dart';
import 'lesson_video.dart';

/// Which course (and lesson) the player opens: route argument of
/// [AppRoutes.player]. A plain course id works too.
class PlayerArgs {
  final int courseId;
  final int? lessonId;
  const PlayerArgs(this.courseId, {this.lessonId});

  static PlayerArgs? from(Object? a) =>
      a is PlayerArgs ? a : (a is int ? PlayerArgs(a) : null);
}

/// S03 – Course player (GET /v1/student/courses/{id}/player): the website's
/// player in the app – video (signed stream), curriculum with the drip lock,
/// mark as complete, lesson notes, resources, the lesson quiz and the
/// certificate request.
class CoursePlayerView extends StatefulWidget {
  final PlayerArgs? args;
  const CoursePlayerView({super.key, this.args});

  @override
  State<CoursePlayerView> createState() => _CoursePlayerViewState();
}

class _CoursePlayerViewState extends State<CoursePlayerView> {
  final _repo = LearningRepository.instance;
  PlayerData? _data;
  Object? _error;
  bool _loading = false;
  bool _toggling = false;

  @override
  void initState() {
    super.initState();
    final a = widget.args;
    if (a != null) _open(a.lessonId);
  }

  Future<void> _open(int? lessonId) async {
    final a = widget.args;
    if (a == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final d = await _repo.player(a.courseId, lessonId: lessonId);
      if (mounted) setState(() => _data = d);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// The video reached its end (server completed the lesson): reload the
  /// curriculum so the tick, progress and the next lesson's lock change.
  void _onProgress(LessonProgress p) {
    final d = _data;
    if (d == null || !p.justCompleted || d.lesson?.id != p.lessonId) return;
    showSnack(context, 'Lesson completed.');
    _open(p.lessonId);
  }

  Future<void> _toggleComplete(LessonDetail l) async {
    setState(() => _toggling = true);
    try {
      final p = await _repo.toggleComplete(l.id);
      if (!mounted) return;
      showSnack(
        context,
        p.message.isNotEmpty
            ? p.message
            : (p.done ? 'Lesson completed.' : 'Marked as not completed.'),
      );
      await _open(l.id);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    } finally {
      if (mounted) setState(() => _toggling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    if (widget.args == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Course player')),
        body: EmptyState(
          icon: Icons.play_circle_outline_rounded,
          title: 'Choose a course',
          message: 'Open a course from My Learning to start watching.',
          action: 'My Learning',
          onAction: () => context.go(AppRoutes.myCourses),
        ),
      );
    }
    if (d == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Course player')),
        body: _error != null
            ? ErrorView(
                message: _errorText(_error!),
                onRetry: () => _open(widget.args!.lessonId),
              )
            : const LoadingView(),
      );
    }
    final l = d.lesson;
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        backgroundColor: Colors.white,
        endDrawer: _curriculum(d),
        appBar: AppBar(
          backgroundColor: AppColors.dark,
          foregroundColor: Colors.white,
          title: Text(
            d.course.title,
            style: const TextStyle(color: Colors.white, fontSize: 15),
          ),
          bottom: _loading
              ? const PreferredSize(
                  preferredSize: Size.fromHeight(2),
                  child: LinearProgressIndicator(minHeight: 2),
                )
              : null,
          actions: [
            Builder(
              builder: (ctx) => IconButton(
                tooltip: 'Curriculum',
                icon: const Icon(Icons.list_alt_rounded),
                onPressed: () => Scaffold.of(ctx).openEndDrawer(),
              ),
            ),
          ],
        ),
        body: l == null
            ? const EmptyState(
                icon: Icons.video_library_outlined,
                title: 'No lessons yet',
                message:
                    'The instructor has not added lessons to this course yet.',
              )
            : LayoutBuilder(
                builder: (context, box) {
                  final video = l.locked
                      ? _lockedBox(l)
                      : LessonVideo(
                          key: ValueKey('video-${l.id}'),
                          lesson: l,
                          watermark: d.watermark,
                          onProgress: _onProgress,
                        );
                  final wide =
                      box.maxWidth > box.maxHeight && box.maxWidth >= 640;
                  if (wide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: SingleChildScrollView(
                            child: Column(children: [video, _lessonBar(d, l)]),
                          ),
                        ),
                        Expanded(flex: 2, child: _tabs(d, l)),
                      ],
                    );
                  }
                  return NestedScrollView(
                    headerSliverBuilder: (_, _) => [
                      SliverToBoxAdapter(
                        child: Column(children: [video, _lessonBar(d, l)]),
                      ),
                    ],
                    body: _tabs(d, l),
                  );
                },
              ),
      ),
    );
  }

  static String _errorText(Object e) =>
      e is ApiException ? e.message : 'Something went wrong. Please try again.';

  Widget _lockedBox(LessonDetail l) => AspectRatio(
    aspectRatio: 16 / 9,
    child: Container(
      color: AppColors.dark,
      padding: const EdgeInsets.all(16),
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_rounded, color: Colors.white70, size: 40),
              const SizedBox(height: 8),
              Text(
                l.lockedMessage ??
                    'Complete the previous lesson to unlock this one.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _lessonBar(PlayerData d, LessonDetail l) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.module,
          style: const TextStyle(fontSize: 12, color: AppColors.muted),
        ),
        const SizedBox(height: 2),
        Text(
          l.title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        ProgressLine(d.progress / 100),
        Text(
          '${d.doneLessons} of ${d.totalLessons} lessons completed',
          style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: l.prevId == null || _loading
                  ? null
                  : () => _open(l.prevId),
              icon: const Icon(Icons.chevron_left_rounded),
              label: const Text('Previous'),
            ),
            if (!l.locked)
              FilterChip(
                selected: l.done,
                onSelected: _toggling ? null : (_) => _toggleComplete(l),
                avatar: _toggling
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : null,
                label: Text(l.done ? 'Completed' : 'Mark as complete'),
              ),
            FilledButton.icon(
              onPressed: l.nextId == null || l.nextLocked || _loading
                  ? null
                  : () => _open(l.nextId),
              icon: Icon(
                l.nextLocked ? Icons.lock_rounded : Icons.chevron_right_rounded,
              ),
              label: const Text('Next'),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _tabs(PlayerData d, LessonDetail l) => Column(
    children: [
      const TabBar(
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        tabs: [
          Tab(text: 'Overview'),
          Tab(text: 'Resources'),
          Tab(text: 'Assessment'),
          Tab(text: 'Certificate'),
        ],
      ),
      Expanded(
        child: TabBarView(
          children: [
            _overview(l),
            _resources(d, l),
            _assessment(l),
            _certificate(d),
          ],
        ),
      ),
    ],
  );

  Widget _overview(LessonDetail l) {
    final notes = htmlToText(l.notesHtml);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (l.summary.isNotEmpty)
          Text(
            l.summary,
            style: const TextStyle(color: AppColors.text, height: 1.5),
          ),
        if (l.points.isNotEmpty) ...[
          const SizedBox(height: 14),
          const Text(
            "What you'll learn in this lesson",
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          for (final p in l.points)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 16,
                    color: AppColors.green,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(p)),
                ],
              ),
            ),
        ],
        if (notes.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            notes,
            style: const TextStyle(color: AppColors.text, height: 1.6),
          ),
        ],
        if (l.summary.isEmpty && l.points.isEmpty && notes.isEmpty)
          const Text(
            'No notes for this lesson.',
            style: TextStyle(color: AppColors.muted),
          ),
      ],
    );
  }

  Widget _fileTile(FileLink f) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(switch (f.ext) {
      'pdf' => Icons.picture_as_pdf_rounded,
      'png' || 'jpg' || 'jpeg' || 'gif' || 'webp' => Icons.image_rounded,
      'zip' || 'rar' || '7z' => Icons.folder_zip_rounded,
      _ => Icons.insert_drive_file_rounded,
    }, color: AppColors.primary),
    title: Text(f.name, maxLines: 1, overflow: TextOverflow.ellipsis),
    subtitle: Text(f.ext.toUpperCase(), style: const TextStyle(fontSize: 11)),
    trailing: const Icon(Icons.download_rounded),
    onTap: () => openLink(context, f.url),
  );

  Widget _resources(PlayerData d, LessonDetail l) {
    final empty = l.files.isEmpty && d.dumpsUrl == null && d.otherFiles.isEmpty;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (empty)
          const Text(
            'No downloadable resources for this course yet.',
            style: TextStyle(color: AppColors.muted),
          ),
        if (l.files.isNotEmpty) ...[
          const Text(
            'This lesson',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          for (final f in l.files) _fileTile(f),
        ],
        if (d.dumpsUrl != null) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => openLink(context, d.dumpsUrl!),
            icon: const Icon(Icons.download_rounded),
            label: const Text('View Dumps'),
          ),
        ],
        for (final o in d.otherFiles) ...[
          const SizedBox(height: 12),
          Text(o.$1, style: const TextStyle(fontWeight: FontWeight.w700)),
          for (final f in o.$2) _fileTile(f),
        ],
      ],
    );
  }

  Widget _assessment(LessonDetail l) {
    final quizId = l.quizId;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (quizId == null)
          const Text(
            'This lesson has no quiz.',
            style: TextStyle(color: AppColors.muted),
          )
        else
          AppCard(
            child: Row(
              children: [
                const Icon(
                  Icons.quiz_rounded,
                  color: AppColors.purple,
                  size: 32,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Test what you learned in this lesson.',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                FilledButton(
                  onPressed: () async {
                    await context.go(AppRoutes.quiz, quizId);
                    // the certificate tab needs the new quiz state
                    if (mounted) {
                      _open(l.id);
                    }
                  },
                  child: const Text('Open quiz'),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _certificate(PlayerData d) {
    final c = d.certificate;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ProgressLine(d.progress / 100),
        const SizedBox(height: 10),
        _check('Finish every lesson (${d.progress}%)', d.progress >= 100),
        _check('Pass every quiz with no wrong answer', c.quizPassed),
        const SizedBox(height: 12),
        if (c.url != null)
          FilledButton.icon(
            onPressed: () => openLink(context, c.url!),
            icon: const Icon(Icons.workspace_premium_rounded),
            label: const Text('View certificate'),
          )
        else if (c.requestStatus != null)
          AppCard(
            color: AppColors.lightBlue,
            child: Row(
              children: [
                StatusBadge(c.requestStatus!),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(switch (c.requestStatus) {
                    'approved' => 'Your certificate request was approved.',
                    'rejected' => 'Your certificate request was not approved.',
                    _ => 'Your certificate request is waiting for the admin.',
                  }),
                ),
              ],
            ),
          )
        else
          FilledButton.icon(
            onPressed: c.eligible ? () => _requestCertificate(d) : null,
            icon: const Icon(Icons.send_rounded),
            label: const Text('Request certificate'),
          ),
        if (c.url == null && c.requestStatus == null && !c.eligible)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'Complete the course and pass its quizzes to request your certificate.',
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ),
      ],
    );
  }

  Widget _check(String text, bool ok) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      children: [
        Icon(
          ok
              ? Icons.check_circle_rounded
              : Icons.radio_button_unchecked_rounded,
          size: 18,
          color: ok ? AppColors.green : AppColors.muted,
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
      ],
    ),
  );

  Future<void> _requestCertificate(PlayerData d) async {
    try {
      final msg = await _repo.requestCertificate(d.course.id);
      if (!mounted) return;
      showSnack(context, msg);
      _open(d.lesson?.id);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    }
  }

  Widget _curriculum(PlayerData d) => Drawer(
    child: SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Course content',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                ProgressLine(d.progress / 100),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              children: [
                for (final m in d.modules)
                  ExpansionTile(
                    initiallyExpanded: m.lessons.any(
                      (x) => x.id == d.lesson?.id,
                    ),
                    title: Text(
                      m.title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      '${m.done}/${m.lessons.length} done',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    children: [
                      for (final x in m.lessons)
                        ListTile(
                          dense: true,
                          selected: x.id == d.lesson?.id,
                          leading: Icon(
                            x.locked
                                ? Icons.lock_rounded
                                : x.done
                                ? Icons.check_circle_rounded
                                : (x.isVideo
                                      ? Icons.play_circle_outline_rounded
                                      : Icons.article_outlined),
                            color: x.done
                                ? AppColors.green
                                : (x.locked
                                      ? AppColors.muted
                                      : AppColors.primary),
                          ),
                          title: Text(
                            x.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Wrap(
                            spacing: 8,
                            children: [
                              if (x.duration.isNotEmpty) Text(x.duration),
                              if (x.quizId != null) const Text('Quiz'),
                              if (x.files > 0)
                                Text(
                                  '${x.files} file${x.files == 1 ? '' : 's'}',
                                ),
                            ],
                          ),
                          onTap: x.locked
                              ? () => showSnack(
                                  context,
                                  'Complete the previous lesson to unlock it.',
                                )
                              : () {
                                  Navigator.of(context).pop();
                                  _open(x.id);
                                },
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// S04 – Quiz (GET /v1/student/quizzes/{id}, POST …/submit): intro with the
/// attempts, the questions with the timer, then the result with the right
/// answers (the website's result page).
class QuizView extends StatefulWidget {
  final int? quizId;
  const QuizView({super.key, this.quizId});

  @override
  State<QuizView> createState() => _QuizViewState();
}

class _QuizViewState extends State<QuizView> {
  final _repo = LearningRepository.instance;
  QuizData? _quiz;
  QuizResult? _result;
  bool _taking = false;
  bool _sending = false;
  int _reloads = 0; // a new ApiLoader key: fresh attempts after a submit
  int _index = 0;
  int _left = 0;
  Timer? _timer;
  final Map<int, Set<String>> _picked = {};
  final Map<int, List<TextEditingController>> _blanks = {};
  final Map<int, String> _tf = {};

  @override
  void dispose() {
    _timer?.cancel();
    for (final list in _blanks.values) {
      for (final c in list) {
        c.dispose();
      }
    }
    super.dispose();
  }

  Future<QuizData> _load() async {
    final q = await _repo.quiz(widget.quizId!);
    _quiz = q;
    return q;
  }

  void _start(QuizData q) {
    _picked.clear();
    _tf.clear();
    for (final list in _blanks.values) {
      for (final c in list) {
        c.dispose();
      }
    }
    _blanks.clear();
    for (final x in q.questions.where((x) => x.isBlanks)) {
      _blanks[x.id] = [
        for (var i = 0; i < (x.answerCount < 1 ? 1 : x.answerCount); i++)
          TextEditingController(),
      ];
    }
    setState(() {
      _taking = true;
      _result = null;
      _index = 0;
      _left = q.durationSeconds;
    });
    _timer?.cancel();
    if (q.durationSeconds > 0) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _left--);
        if (_left <= 0) {
          _timer?.cancel();
          _submit(q, timeUp: true);
        }
      });
    }
  }

  bool _answered(QuizQuestion x) => x.isTrueFalse
      ? _tf.containsKey(x.id)
      : x.isBlanks
      ? (_blanks[x.id] ?? const []).every((c) => c.text.trim().isNotEmpty)
      : (_picked[x.id] ?? const {}).isNotEmpty;

  Future<void> _submit(QuizData q, {bool timeUp = false}) async {
    final missing = q.questions.where((x) => !_answered(x)).toList();
    if (missing.isNotEmpty && !timeUp) {
      setState(() => _index = q.questions.indexOf(missing.first));
      showSnack(context, 'Please answer every question.');
      return;
    }
    if (missing.isNotEmpty && timeUp) {
      // the website sends what was answered; the server needs every question, so empty ones count as wrong
      for (final x in missing) {
        if (x.isTrueFalse) {
          _tf[x.id] = 'false';
        } else if (x.isBlanks) {
          for (final c in _blanks[x.id]!) {
            if (c.text.trim().isEmpty) c.text = '-';
          }
        } else {
          _picked[x.id] = {'-'};
        }
      }
    }
    _timer?.cancel();
    setState(() => _sending = true);
    try {
      final r = await _repo.submitQuiz(q.id, {
        for (final x in q.questions)
          x.id: x.isTrueFalse
              ? _tf[x.id]!
              : x.isBlanks
              ? [for (final c in _blanks[x.id]!) c.text.trim()]
              : _picked[x.id]!.toList(),
      });
      if (!mounted) return;
      setState(() {
        _result = r;
        _taking = false;
      });
      if (timeUp) {
        showSnack(context, 'Time is up. Your answers were submitted.');
      }
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _showResult(QuizData q, QuizAttempt a) async {
    try {
      final r = await _repo.quizResult(q.id, a.id);
      if (mounted) setState(() => _result = r);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.quizId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Quiz')),
        body: const EmptyState(
          icon: Icons.quiz_outlined,
          title: 'No quiz chosen',
          message: 'Open a quiz from a lesson of your course.',
        ),
      );
    }
    return PopScope(
      canPop: !_taking,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final leave = await confirmDialog(
          context,
          'Leave the quiz?',
          'Your answers will not be submitted.',
        );
        if (!leave || !mounted) return;
        _timer?.cancel();
        setState(() => _taking = false);
        // after the rebuild PopScope lets the page close
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) Navigator.of(this.context).maybePop();
        });
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_quiz?.title ?? 'Quiz'),
          actions: [
            if (_taking && _left > 0)
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Text(
                    _clock(_left),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _left < 60 ? AppColors.red : null,
                    ),
                  ),
                ),
              ),
          ],
        ),
        body: ApiLoader<QuizData>(
          key: ValueKey(_reloads),
          load: _load,
          builder: (context, q) {
            if (_result != null) return _resultView(q, _result!);
            if (_taking) return _questionView(q);
            return _intro(q);
          },
        ),
      ),
    );
  }

  static String _clock(int s) {
    final m = (s ~/ 60).toString().padLeft(2, '0');
    final r = (s % 60).toString().padLeft(2, '0');
    return '$m:$r';
  }

  Widget _intro(QuizData q) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              q.title,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            if (q.summary.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(q.summary, style: const TextStyle(color: AppColors.text)),
            ],
            const Divider(height: 22),
            InfoRow('Questions', '${q.questions.length}'),
            if (q.durationSeconds > 0)
              InfoRow('Time', '${(q.durationSeconds / 60).round()} min'),
            InfoRow('Total marks', _num(q.totalMark)),
            InfoRow('Pass marks', _num(q.passMark)),
            InfoRow('Attempts left', '${q.attemptsLeft} of ${q.retake}'),
          ],
        ),
      ),
      if (q.attempts.isNotEmpty) ...[
        const SectionHeader(
          'Your attempts',
          padding: EdgeInsets.fromLTRB(0, 18, 0, 8),
        ),
        for (final a in q.attempts)
          AppCard(
            margin: const EdgeInsets.only(bottom: 10),
            onTap: () => _showResult(q, a),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Attempt ${a.number} · ${_num(a.marks)} / ${_num(q.totalMark)}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                StatusBadge(
                  a.passed ? 'Passed' : 'Failed',
                  color: a.passed ? AppColors.green : AppColors.red,
                ),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
      ],
      const SizedBox(height: 16),
      FilledButton(
        onPressed: q.canStart && q.questions.isNotEmpty
            ? () => _start(q)
            : null,
        child: Text(
          q.canStart
              ? (q.attempts.isEmpty ? 'Start quiz' : 'Retake quiz')
              : 'No attempts left',
        ),
      ),
    ],
  );

  static String _num(double v) =>
      v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);

  Widget _questionView(QuizData q) {
    final x = q.questions[_index];
    final last = _index == q.questions.length - 1;
    return Column(
      children: [
        LinearProgressIndicator(
          value: (_index + 1) / q.questions.length,
          minHeight: 4,
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Question ${_index + 1} of ${q.questions.length}',
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
              const SizedBox(height: 6),
              Text(
                x.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              if (x.isTrueFalse)
                for (final v in const ['true', 'false'])
                  _choice(
                    v == 'true' ? 'True' : 'False',
                    _tf[x.id] == v,
                    () => setState(() => _tf[x.id] = v),
                    radio: true,
                  )
              else if (x.isBlanks)
                for (var i = 0; i < _blanks[x.id]!.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TextField(
                      controller: _blanks[x.id]![i],
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(labelText: 'Blank ${i + 1}'),
                    ),
                  )
              else ...[
                if (x.answerCount > 1)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      'Choose ${x.answerCount} answers',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                for (final o in x.options)
                  _choice(o, (_picked[x.id] ?? const {}).contains(o), () {
                    setState(() {
                      final set = _picked.putIfAbsent(x.id, () => <String>{});
                      if (x.answerCount > 1) {
                        set.contains(o) ? set.remove(o) : set.add(o);
                      } else {
                        set
                          ..clear()
                          ..add(o);
                      }
                    });
                  }, radio: x.answerCount <= 1),
              ],
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Row(
              children: [
                if (_index > 0)
                  OutlinedButton(
                    onPressed: () => setState(() => _index--),
                    child: const Text('Back'),
                  ),
                const Spacer(),
                FilledButton(
                  onPressed: _sending
                      ? null
                      : (last
                            ? () => _submit(q)
                            : () => setState(() => _index++)),
                  child: _sending
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(last ? 'Submit' : 'Next'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _choice(
    String text,
    bool selected,
    VoidCallback onTap, {
    bool radio = true,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: AppCard(
      onTap: onTap,
      color: selected ? AppColors.lightBlue : null,
      child: Row(
        children: [
          Icon(
            radio
                ? (selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded)
                : (selected
                      ? Icons.check_box_rounded
                      : Icons.check_box_outline_blank_rounded),
            color: selected ? AppColors.primary : AppColors.muted,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    ),
  );

  Widget _resultView(QuizData q, QuizResult r) {
    final a = r.attempt;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        AppCard(
          color: a.passed ? AppColors.mint : const Color(0xFFFDECEC),
          child: Column(
            children: [
              Icon(
                a.passed
                    ? Icons.emoji_events_rounded
                    : Icons.sentiment_dissatisfied_rounded,
                size: 44,
                color: a.passed ? AppColors.green : AppColors.red,
              ),
              const SizedBox(height: 6),
              Text(
                a.passed ? 'Passed' : 'Not passed',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '${_num(a.marks)} / ${_num(r.totalMark)} marks · pass ${_num(r.passMark)}',
              ),
              Text(
                '${a.correct} right · ${a.wrong} wrong',
                style: const TextStyle(color: AppColors.text),
              ),
            ],
          ),
        ),
        const SectionHeader(
          'Answers',
          padding: EdgeInsets.fromLTRB(0, 18, 0, 8),
        ),
        for (var i = 0; i < r.questions.length; i++)
          AppCard(
            margin: const EdgeInsets.only(bottom: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      r.questions[i].isRight
                          ? Icons.check_circle_rounded
                          : Icons.cancel_rounded,
                      color: r.questions[i].isRight
                          ? AppColors.green
                          : AppColors.red,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${i + 1}. ${r.questions[i].question.title}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Your answer: ${r.questions[i].yourAnswer.isEmpty ? '-' : r.questions[i].yourAnswer.join(', ')}',
                  style: const TextStyle(fontSize: 12.5),
                ),
                Text(
                  'Right answer: ${r.questions[i].rightAnswer.join(', ')}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.green,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => setState(() {
                  _result = null;
                  _reloads++;
                }),
                child: const Text('Back to quiz'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
