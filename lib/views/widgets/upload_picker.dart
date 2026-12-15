import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/api_client.dart';
import 'common_widgets.dart';

/// Picks one file for an upload (offline payment receipt, exam / NCTA booking
/// documents) and checks its type and size like the website does before it
/// is sent. The bytes are read into memory, so it works on every platform.
class UploadPicker {
  UploadPicker._();

  /// Tests: return a file without opening the system picker.
  @visibleForTesting
  static Future<UploadFile?> Function(List<String> types)? debugPick;

  static Future<UploadFile?> pick(
    BuildContext context, {
    required List<String> types,
    required int maxKb,
  }) async {
    final exts = [for (final t in types) t.toLowerCase()];
    UploadFile? file;
    try {
      if (debugPick != null) {
        file = await debugPick!(exts);
      } else {
        final picked = await FilePicker.pickFiles(
          type: FileType.custom,
          allowedExtensions: exts,
        );
        if (picked.isEmpty) return null;
        final f = picked.first;
        file = UploadFile(f.name, await f.readAsBytes());
      }
    } catch (_) {
      if (context.mounted) showSnack(context, 'The file could not be opened.');
      return null;
    }
    if (file == null) return null;

    if (!exts.contains(file.extension)) {
      if (context.mounted) {
        showSnack(context, 'Please choose a ${exts.map((e) => e.toUpperCase()).join(', ')} file.');
      }
      return null;
    }
    if (file.size > maxKb * 1024) {
      if (context.mounted) {
        showSnack(context, 'The file is too big (max ${_size(maxKb * 1024)}).');
      }
      return null;
    }
    return file;
  }

  /// Tests: return a big file without opening the system picker.
  @visibleForTesting
  static Future<UploadStream?> Function(List<String> types)? debugPickStream;

  /// Picks a big file (lesson video ≤ 1 GB) that is sent from disk in pieces
  /// ([UploadStream]), so it never has to fit in memory.
  static Future<UploadStream?> pickStream(
    BuildContext context, {
    required List<String> types,
    required int maxMb,
  }) async {
    final exts = [for (final t in types) t.toLowerCase()];
    UploadStream? file;
    try {
      if (debugPickStream != null) {
        file = await debugPickStream!(exts);
      } else {
        final picked = await FilePicker.pickFiles(
          type: FileType.custom,
          allowedExtensions: exts,
        );
        if (picked.isEmpty) return null;
        final f = picked.first;
        final length = await f.length() ?? 0;
        file = UploadStream(f.name, length, f.readAsByteStream);
      }
    } catch (_) {
      if (context.mounted) showSnack(context, 'The file could not be opened.');
      return null;
    }
    if (file == null) return null;

    if (!exts.contains(file.extension)) {
      if (context.mounted) {
        showSnack(context, 'Please choose a ${exts.map((e) => e.toUpperCase()).join(', ')} file.');
      }
      return null;
    }
    if (file.length <= 0) {
      if (context.mounted) showSnack(context, 'The file is empty.');
      return null;
    }
    if (file.length > maxMb * 1024 * 1024) {
      if (context.mounted) {
        showSnack(context, 'The file is too big (max ${_size(maxMb * 1024 * 1024)}).');
      }
      return null;
    }
    return file;
  }

  /// "lesson.mp4 · 420 MB" for an UploadBox.
  static String streamLabel(UploadStream f) => '${f.name} · ${_size(f.length)}';

  static String _size(int bytes) => bytes >= 1024 * 1024 * 1024
      ? '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB'
      : bytes >= 1024 * 1024
      ? '${(bytes / (1024 * 1024)).toStringAsFixed(bytes % (1024 * 1024) == 0 ? 0 : 1)} MB'
      : '${(bytes / 1024).round()} KB';

  /// "receipt.pdf · 240 KB" for an UploadBox.
  static String label(UploadFile f) => '${f.name} · ${_size(f.size)}';
}
