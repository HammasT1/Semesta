import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:share_plus/share_plus.dart';
import 'package:taxila_one/core/errors/app_failure.dart';

part 'backup_files.g.dart';

/// Moving backup files in and out of the app. The student chooses where
/// a backup goes (Drive, Files, a chat) through the system share sheet,
/// so the app needs no storage permission.
abstract interface class BackupFiles {
  /// Offers [contents] as a file named [fileName].
  Future<void> share({
    required String fileName,
    required String contents,
    required String subject,
  });

  /// Lets the student pick a file. Returns its text, or `null` if they
  /// cancelled.
  Future<String?> pick();
}

@Riverpod(keepAlive: true)
BackupFiles backupFiles(Ref ref) => const PlatformBackupFiles();

class PlatformBackupFiles implements BackupFiles {
  const PlatformBackupFiles();

  /// Far above any real backup; protects against picking a video.
  static const int maxBytes = 20 * 1024 * 1024;

  @override
  Future<void> share({
    required String fileName,
    required String contents,
    required String subject,
  }) async {
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$fileName');
      await file.writeAsString(contents, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/json')],
          subject: subject,
        ),
      );
    } on Exception catch (e) {
      throw BackupFailure('could not share backup', cause: e);
    }
  }

  @override
  Future<String?> pick() async {
    final List<PlatformFile> picked;
    try {
      // Any type: share targets often save JSON without a JSON MIME type.
      picked = await FilePicker.pickFiles();
    } on Exception catch (e) {
      throw BackupFailure('could not open file picker', cause: e);
    }
    if (picked.isEmpty) return null;
    final file = picked.single;
    try {
      final size = await file.length();
      if (size != null && size > maxBytes) {
        throw BackupFailure('file too large: $size bytes');
      }
      return utf8.decode(await file.readAsBytes());
    } on FormatException catch (e) {
      throw BackupFailure('not text', cause: e);
    } on BackupFailure {
      rethrow;
    } on Exception catch (e) {
      throw BackupFailure('could not read file', cause: e);
    }
  }
}
