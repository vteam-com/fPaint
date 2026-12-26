import 'dart:io';

import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/log_helper.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/security_scoped_file_service.dart';
import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;

final Logger _log = Logger(logNameSaveBackup);

const String _backupFileNameMarker = '_back-';
const String _temporarySaveFileNamePrefix = 'fpaint-save-';
typedef BackupFileAction = Future<File> Function(File targetFile);

/// Saves [filePath] through its security-scoped bookmark and records it as the
/// most recent file.
///
/// Reuses the bookmark [preferences] already holds for the path, creating one
/// (macOS) only when there is none, and hands that same bookmark to the recent
/// files list so it is never created twice. Shared by Save and Export.
Future<void> saveToPathWithFileAccess({
  required String filePath,
  required AppPreferences? preferences,
  required Future<void> Function(String) saveAction,
}) async {
  final String? bookmark =
      preferences?.getBookmark(filePath) ?? await SecurityScopedFileService.createBookmark(filePath);

  await saveWithOptionalBackupAndResolvedFileAccess(
    filePath: filePath,
    bookmarkBase64: bookmark,
    preferences: preferences,
    saveAction: saveAction,
  );
  await preferences?.addRecentFile(filePath, bookmark: bookmark);
}

/// Resolves sandboxed file access before saving with optional backup rotation.
Future<void> saveWithOptionalBackupAndResolvedFileAccess({
  required String filePath,
  required String? bookmarkBase64,
  required AppPreferences? preferences,
  required Future<void> Function(String) saveAction,
}) async {
  // An iOS document opened in place lives in a File Provider (iCloud Drive,
  // Synology Drive, …). Only a coordinated write makes the provider sync it,
  // and its single-file grant does not allow sibling backup files.
  final bool isInPlaceDocument = SecurityScopedFileService.supportsInPlaceDocuments && bookmarkBase64 != null;
  await SecurityScopedFileService.withResolvedBookmark<void>(
    bookmarkBase64: bookmarkBase64,
    fallbackPath: filePath,
    action: (String resolvedFilePath) => isInPlaceDocument
        ? _saveInPlaceDocument(filePath: resolvedFilePath, saveAction: saveAction)
        : saveWithOptionalBackup(
            filePath: resolvedFilePath,
            preferences: preferences,
            saveAction: saveAction,
          ),
  );
}

/// Renders into a temporary file, then copies it over the in-place document
/// at [filePath] through a coordinated write.
Future<void> _saveInPlaceDocument({
  required String filePath,
  required Future<void> Function(String) saveAction,
}) async {
  final File temporaryFile = _buildTemporarySaveFile(File(filePath), DateTime.now());
  try {
    await saveAction(temporaryFile.path);
    await SecurityScopedFileService.writeFileCoordinated(
      targetPath: filePath,
      sourcePath: temporaryFile.path,
    );
  } finally {
    await _deleteTemporarySaveFileIfPresent(temporaryFile);
  }
}

/// Saves [filePath], optionally rotating the existing file into a backup first.
Future<void> saveWithOptionalBackup({
  required String filePath,
  required AppPreferences? preferences,
  required Future<void> Function(String) saveAction,
  BackupFileAction backupAction = _renameCurrentFileToBackup,
}) async {
  final File targetFile = File(filePath);
  final bool keepSaveBackups = preferences?.keepSaveBackups ?? AppDefaults.keepSaveBackups;
  final bool targetExists = await targetFile.exists();
  File? backupFile;

  if (keepSaveBackups && targetExists) {
    final bool replacedWithBackup = await _trySaveWithSecurityScopedBackupReplacement(
      targetFile: targetFile,
      saveAction: saveAction,
    );
    if (replacedWithBackup) {
      await _pruneOldBackups(targetFile);
      return;
    }

    try {
      backupFile = await backupAction(targetFile);
    } on FileSystemException {
      // Some sandboxed paths allow overwriting the selected file but reject sibling backups.
      backupFile = null;
    }
  }

  try {
    await saveAction(filePath);
  } catch (e, stackTrace) {
    _log.warning('Save failed; restoring backup if available', e, stackTrace);
    if (backupFile != null) {
      await _restoreBackupFile(
        targetFile: targetFile,
        backupFile: backupFile,
      );
    }
    rethrow;
  }

  if (backupFile != null) {
    await _pruneOldBackups(targetFile);
  }
}

/// Tries the macOS native replace flow that keeps a sibling backup file.
Future<bool> _trySaveWithSecurityScopedBackupReplacement({
  required File targetFile,
  required Future<void> Function(String) saveAction,
}) async {
  if (!SecurityScopedFileService.supportsReplaceFileWithBackup) {
    return false;
  }

  final DateTime timestamp = DateTime.now();
  final File temporaryFile = _buildTemporarySaveFile(targetFile, timestamp);
  try {
    await saveAction(temporaryFile.path);
    return await SecurityScopedFileService.replaceFileWithBackup(
      targetPath: targetFile.path,
      replacementPath: temporaryFile.path,
      backupFileName: _buildBackupFileName(targetFile, timestamp),
    );
  } finally {
    await _deleteTemporarySaveFileIfPresent(temporaryFile);
  }
}

/// Best-effort cleanup for temporary save files consumed by native replace.
Future<void> _deleteTemporarySaveFileIfPresent(File temporaryFile) async {
  try {
    if (await temporaryFile.exists()) {
      await temporaryFile.delete();
    }
  } on FileSystemException {
    // Native replacement can move or remove the temp file before Dart cleanup runs.
  }
}

/// Renames the current [targetFile] into a timestamped backup file.
Future<File> _renameCurrentFileToBackup(File targetFile) {
  final String backupPath = _buildBackupPath(
    targetFile,
    DateTime.now(),
  );
  return targetFile.rename(backupPath);
}

/// Restores [backupFile] back into [targetFile] after a failed save attempt.
Future<void> _restoreBackupFile({
  required File targetFile,
  required File backupFile,
}) async {
  if (!await backupFile.exists()) {
    return;
  }

  if (await targetFile.exists()) {
    await targetFile.delete();
  }

  await backupFile.rename(targetFile.path);
}

/// Removes older backups once the backup count exceeds the configured limit.
Future<void> _pruneOldBackups(File targetFile) async {
  final List<File> backupFiles = await _listBackupFiles(targetFile);
  if (backupFiles.length <= AppLimits.maxSaveFileBackups) {
    return;
  }

  final List<({File file, DateTime modified})> orderedBackups = <({File file, DateTime modified})>[];
  for (final File file in backupFiles) {
    orderedBackups.add((file: file, modified: await file.lastModified()));
  }

  orderedBackups.sort(
    (({File file, DateTime modified}) a, ({File file, DateTime modified}) b) => a.modified.compareTo(b.modified),
  );

  final int backupsToDelete = orderedBackups.length - AppLimits.maxSaveFileBackups;
  for (final ({File file, DateTime modified}) entry in orderedBackups.take(backupsToDelete)) {
    await entry.file.delete();
  }
}

/// Returns all backup files that belong to [targetFile].
Future<List<File>> _listBackupFiles(File targetFile) async {
  final ({String extension, String stem}) nameParts = _splitFileName(targetFile);
  final String extension = nameParts.extension;
  final String stem = nameParts.stem;
  final String backupPrefix = '$stem$_backupFileNameMarker';
  final List<File> backupFiles = <File>[];

  await for (final FileSystemEntity entity in targetFile.parent.list()) {
    if (entity is! File) {
      continue;
    }

    final String candidateName = p.basename(entity.path);
    if (candidateName.startsWith(backupPrefix) && candidateName.endsWith(extension)) {
      backupFiles.add(entity);
    }
  }

  return backupFiles;
}

/// Builds the backup file path for [targetFile] using [timestamp].
String _buildBackupPath(
  File targetFile,
  DateTime timestamp,
) {
  final String backupFileName = _buildBackupFileName(targetFile, timestamp);
  return p.join(targetFile.parent.path, backupFileName);
}

/// Builds the sibling backup file name for [targetFile] using [timestamp].
String _buildBackupFileName(
  File targetFile,
  DateTime timestamp,
) {
  final ({String extension, String stem}) nameParts = _splitFileName(targetFile);
  return '${nameParts.stem}$_backupFileNameMarker${_formatBackupTimestamp(timestamp)}${nameParts.extension}';
}

/// Builds a temporary output file that preserves [targetFile]'s extension.
File _buildTemporarySaveFile(
  File targetFile,
  DateTime timestamp,
) {
  final ({String extension, String stem}) nameParts = _splitFileName(targetFile);
  final String temporaryFileName =
      '$_temporarySaveFileNamePrefix${nameParts.stem}-${_formatBackupTimestamp(timestamp)}${nameParts.extension}';
  return File(p.join(Directory.systemTemp.path, temporaryFileName));
}

/// Formats [timestamp] for deterministic, sortable backup file names.
String _formatBackupTimestamp(DateTime timestamp) {
  final String year = timestamp.year.toString().padLeft(AppMath.four, '0');
  final String month = timestamp.month.toString().padLeft(AppMath.pair, '0');
  final String day = timestamp.day.toString().padLeft(AppMath.pair, '0');
  final String hour = timestamp.hour.toString().padLeft(AppMath.pair, '0');
  final String minute = timestamp.minute.toString().padLeft(AppMath.pair, '0');
  final String second = timestamp.second.toString().padLeft(AppMath.pair, '0');
  final String millisecond = timestamp.millisecond.toString().padLeft(AppMath.triple, '0');
  final String microsecond = timestamp.microsecond.toString().padLeft(AppMath.triple, '0');
  return '$year$month$day-$hour$minute$second-$millisecond$microsecond';
}

/// Splits [entity]'s file name into a stem and extension (with its dot).
({String extension, String stem}) _splitFileName(FileSystemEntity entity) {
  return (extension: p.extension(entity.path), stem: p.basenameWithoutExtension(entity.path));
}
