import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/open_link.dart';
import '../../data/repositories/learning_repository.dart';
import '../../models/learning_models.dart';

/// The lesson video (S03): the website's Google Drive stream through the
/// signed link from the player data. Like the website player it sends the
/// position every 5 s while playing; the server completes the lesson at the
/// end ([onProgress] gets the answer). Starts where the student stopped.
/// Platforms without a video plugin (Windows, Linux) open the link in the
/// browser instead.
class LessonVideo extends StatefulWidget {
  final LessonDetail lesson;
  final PlayerWatermark watermark;
  final ValueChanged<LessonProgress>? onProgress;

  const LessonVideo({
    super.key,
    required this.lesson,
    required this.watermark,
    this.onProgress,
  });

  /// Test hook: false = always show the "open in browser" box.
  @visibleForTesting
  static bool? debugCanPlay;

  static bool get canPlay =>
      debugCanPlay ??
      (kIsWeb ||
          defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  @override
  State<LessonVideo> createState() => _LessonVideoState();
}

class _LessonVideoState extends State<LessonVideo> {
  VideoPlayerController? _video;
  Timer? _tick;
  Timer? _mark;
  bool _failed = false;
  bool _sending = false;
  double _speed = 1;
  Alignment _markAt = Alignment.topLeft;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final url = widget.lesson.streamUrl;
    if (url == null || !LessonVideo.canPlay) return;
    final v = VideoPlayerController.networkUrl(Uri.parse(url));
    _video = v;
    try {
      await v.initialize();
      final total = v.value.duration.inSeconds;
      final resume = widget.lesson.resumeAt;
      if (resume > 0 && (total == 0 || resume < total - 10)) {
        await v.seekTo(Duration(seconds: resume));
      }
      v.addListener(_changed);
    } catch (_) {
      _failed = true;
    }
    if (!mounted) return;
    setState(() {});
    _tick = Timer.periodic(const Duration(seconds: 5), (_) => _send());
    if (widget.watermark.enabled) {
      // the website moves its watermark around the video
      _mark = Timer.periodic(const Duration(seconds: 4), (_) {
        if (!mounted) return;
        setState(
          () => _markAt = switch (_markAt) {
            Alignment.topLeft => Alignment.bottomRight,
            Alignment.bottomRight => Alignment.topRight,
            Alignment.topRight => Alignment.bottomLeft,
            _ => Alignment.topLeft,
          },
        );
      });
    }
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  /// The website's tracker: position + length every 5 s while playing.
  Future<void> _send({bool force = false}) async {
    final v = _video;
    if (v == null || !v.value.isInitialized || _sending) return;
    if (!force && !v.value.isPlaying) return;
    final total = v.value.duration.inSeconds;
    if (total <= 0) return;
    _sending = true;
    try {
      final p = await LearningRepository.instance.progress(
        widget.lesson.id,
        v.value.position.inSeconds,
        total,
      );
      widget.onProgress?.call(p);
    } catch (_) {
      // offline for a moment: the next tick tries again
    } finally {
      _sending = false;
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    _mark?.cancel();
    final v = _video;
    if (v != null && v.value.isInitialized && v.value.position.inSeconds > 0) {
      _send(force: true);
    }
    v?.removeListener(_changed);
    v?.dispose();
    super.dispose();
  }

  static String _time(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Container(
        color: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _body(context),
            if (widget.watermark.enabled && _video != null && !_failed)
              IgnorePointer(
                child: AnimatedAlign(
                  duration: const Duration(seconds: 2),
                  alignment: _markAt,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      '${widget.watermark.name}\n${widget.watermark.email}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.4),
                        fontSize: 10.5,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _message(
    IconData icon,
    String text, {
    String? action,
    VoidCallback? onAction,
  }) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white70, size: 40),
          const SizedBox(height: 8),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
          if (action != null) ...[
            const SizedBox(height: 10),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white54),
              ),
              onPressed: onAction,
              child: Text(action),
            ),
          ],
        ],
      ),
    ),
  );

  Widget _body(BuildContext context) {
    final url = widget.lesson.streamUrl;
    if (url == null) {
      return _message(
        Icons.ondemand_video_rounded,
        'This lesson has no video. See the notes below.',
      );
    }
    if (!LessonVideo.canPlay || _failed) {
      return _message(
        Icons.open_in_new_rounded,
        _failed
            ? 'The video could not be played here.'
            : 'Videos open in your browser on this device.',
        action: 'Open video',
        onAction: () => openLink(context, url),
      );
    }
    final v = _video;
    if (v == null || !v.value.isInitialized) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        Center(
          child: AspectRatio(
            aspectRatio: v.value.aspectRatio,
            child: VideoPlayer(v),
          ),
        ),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => v.value.isPlaying ? v.pause() : v.play(),
          child: AnimatedOpacity(
            opacity: v.value.isPlaying ? 0 : 1,
            duration: const Duration(milliseconds: 200),
            child: const Center(
              child: Icon(
                Icons.play_circle_fill_rounded,
                size: 64,
                color: Colors.white,
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            color: Colors.black54,
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                VideoProgressIndicator(
                  v,
                  allowScrubbing: true,
                  padding: const EdgeInsets.symmetric(
                    vertical: 6,
                    horizontal: 6,
                  ),
                  colors: const VideoProgressColors(
                    playedColor: AppColors.primary,
                    bufferedColor: Colors.white38,
                  ),
                ),
                Row(
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      color: Colors.white,
                      icon: Icon(
                        v.value.isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                      ),
                      onPressed: () => v.value.isPlaying ? v.pause() : v.play(),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      color: Colors.white,
                      tooltip: 'Back 10 s',
                      icon: const Icon(Icons.replay_10_rounded),
                      onPressed: () => v.seekTo(
                        v.value.position - const Duration(seconds: 10),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        '${_time(v.value.position)} / ${_time(v.value.duration)}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                    PopupMenuButton<double>(
                      tooltip: 'Speed',
                      initialValue: _speed,
                      onSelected: (s) {
                        setState(() => _speed = s);
                        v.setPlaybackSpeed(s);
                      },
                      itemBuilder: (_) => [
                        for (final s in const [0.75, 1.0, 1.25, 1.5, 2.0])
                          PopupMenuItem(value: s, child: Text('${s}x')),
                      ],
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          '${_speed}x',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
