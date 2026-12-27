import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../services/backup_restore_service.dart';

/// Shared security helper for CSV formula neutralization, safe temp-file cleanup,
/// debug-only logging, and UI error sanitization.
class SecuritySanitizer {
  SecuritySanitizer._();

  static const Duration defaultShareTempMaxAge = Duration(hours: 1);

  @visibleForTesting
  static bool? debugModeOverride;

  static final RegExp _csvFormulaLeadRegex = RegExp(
    r'^(?:[\t\r]|[\s\u00A0]*[=+\-@])',
  );
  static final RegExp _shareTempNameRegex = RegExp(
    r'^rinari_.*\.csv$|^rinari_backup_.*\.rinari$',
  );
  static final RegExp _windowsPathRegex = RegExp(
    r'[A-Za-z]:\\(?:[^\s\x22\x27\)\],;<>]+\\)*[^\s\x22\x27\)\],;<>]*',
  );
  static final RegExp _unixPrivatePathRegex = RegExp(
    r'(?:file://)?/(?:data|storage|sdcard|var|private|Users|home|tmp|app|mnt)(?:/[^\s\x22\x27\)\],;<>]*)*',
  );
  static final RegExp _rawSqlRegex = RegExp(
    r'\b(?:SELECT\s+.+\s+FROM|INSERT\s+INTO|UPDATE\s+\w+\s+SET|DELETE\s+FROM|PRAGMA\s+\w+|CREATE\s+(?:TABLE|INDEX|TRIGGER)|DROP\s+(?:TABLE|INDEX|TRIGGER))\b',
    caseSensitive: false,
  );

  /// Emits [message] via [debugPrint] only when running in debug mode
  /// (and never in profile/release mode or when [debugModeOverride] is false).
  static void logDebugOnly(String message) {
    final bool isDebug = debugModeOverride ?? kDebugMode;
    if (!isDebug) return;
    debugPrint(message);
  }

  /// Neutralizes spreadsheet formula injection triggers (`=`, `+`, `-`, `@`, `\t`, `\r`,
  /// including leading whitespace before triggers) while preserving RFC 4180 CSV quoting.
  static String sanitizeCsvCell(String rawValue) {
    final bool needsPrefix =
        rawValue.isNotEmpty && _csvFormulaLeadRegex.hasMatch(rawValue);
    final String neutralized = needsPrefix ? "'$rawValue" : rawValue;
    final String escaped = neutralized.replaceAll('"', '""');
    return '"$escaped"';
  }

  /// Scrubs private filesystem paths, stack traces, raw OS storage exceptions,
  /// and internal SQL fragments before displaying errors in UI widgets.
  static String sanitizeUiError(
    Object error, {
    String fallback = 'Terjadi kesalahan operasi. Silakan coba lagi.',
  }) {
    if (error is FileSystemException) {
      return 'Gagal mengakses penyimpanan lokal. Pastikan izin dan ruang penyimpanan tersedia.';
    }

    String raw;
    if (error is BackupRestoreException) {
      // Never expose internal `cause` or raw exception class stack to UI
      raw = error.message;
    } else {
      raw = error.toString();
    }

    raw = raw.trim();
    if (raw.isEmpty) return fallback;

    // Strip stack trace lines if accidentally included
    final stackStart = raw.indexOf(RegExp(r'\r?\n\s*(?:#0\s|package:|dart:)'));
    if (stackStart > 0) {
      raw = raw.substring(0, stackStart).trim();
    }

    if (raw.startsWith('FileSystemException') ||
        raw.startsWith('PathAccessException') ||
        raw.startsWith('PathNotFoundException')) {
      return 'Gagal mengakses penyimpanan lokal. Pastikan izin dan ruang penyimpanan tersedia.';
    }

    if (raw.contains('SqliteException') || _rawSqlRegex.hasMatch(raw)) {
      return 'Terjadi kesalahan basis data lokal. Data Anda tetap aman.';
    }

    raw = raw
        .replaceAll(_windowsPathRegex, '[path]')
        .replaceAll(_unixPrivatePathRegex, '[path]')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (raw.isEmpty) return fallback;
    return raw;
  }

  /// Removes stale temporary CSV exports (`rinari_*.csv`) and encrypted backup
  /// temp files (`rinari_backup_*.rinari`) strictly older than [maxAge].
  ///
  /// Never removes recent files or [excludeFilePath] that may still be held by
  /// Android Share Sheet / FileProvider, and swallows cleanup failures safely so
  /// export and backup flows never fail due to temp cleanup.
  static Future<int> cleanupStaleShareTempFiles(
    Directory tempDir, {
    Duration maxAge = defaultShareTempMaxAge,
    DateTime? now,
    String? excludeFilePath,
  }) async {
    int deletedCount = 0;
    try {
      if (!tempDir.existsSync()) return 0;
      final effectiveNow = now ?? DateTime.now();
      final excludedNormalized = excludeFilePath != null
          ? p.normalize(excludeFilePath)
          : null;

      final entities = await tempDir.list(followLinks: false).toList();
      for (final entity in entities) {
        if (entity is! File) continue;
        final name = p.basename(entity.path);
        if (!_shareTempNameRegex.hasMatch(name)) continue;
        if (excludedNormalized != null &&
            p.normalize(entity.path) == excludedNormalized) {
          continue;
        }
        try {
          final stat = await entity.stat();
          final age = effectiveNow.difference(stat.modified);
          if (age >= maxAge) {
            await entity.delete();
            deletedCount++;
          }
        } catch (_) {
          // Best-effort cleanup: ignore locked/inaccessible files
        }
      }
    } catch (_) {
      // Never block export/backup if temp listing fails
    }
    return deletedCount;
  }
}
