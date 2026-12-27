import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart' as raw_sqlite;

import '../database/rinari_database.dart';
import '../repositories/rinari_repositories.dart';

enum BackupErrorCode {
  invalidPassphrase,
  inMemoryDatabaseUnsupported,
  invalidBackupFormat,
  decryptionOrTamperFailed,
  checksumMismatch,
  invalidSqlitePayload,
  restoreConfirmationRequired,
  restoreSwapFailed,
  restoreRecoveryFailed,
}

enum RestoreJournalStage {
  prepared,
  sidecarsCleared,
  swapping,
  swapped,
  verified,
}

enum RestoreCrashPoint {
  afterSafetyCopyCreated,
  afterMarkerCreated,
  afterSidecarsHandled,
  afterActiveDbReplaced,
  beforeVerificationCompletes,
  afterVerifiedBeforeCleanup,
}

class SimulatedRestoreCrashError extends Error {
  final RestoreCrashPoint crashPoint;
  SimulatedRestoreCrashError(this.crashPoint);

  @override
  String toString() => 'SimulatedRestoreCrashError(${crashPoint.name})';
}

enum StartupRecoveryOutcome {
  noneNeeded,
  cleanedOrphanArtifacts,
  rolledBackToOriginal,
  completedPendingRestore,
}

class StartupRecoveryResult {
  final StartupRecoveryOutcome outcome;
  final String message;

  const StartupRecoveryResult({
    required this.outcome,
    required this.message,
  });
}

class RestoreJournal {
  static const int kJournalVersion = 1;

  final int version;
  final String restoreId;
  final RestoreJournalStage stage;
  final String activeDbPath;
  final String rollbackDirPath;
  final bool activeExisted;
  final String rollbackDbFileName;
  final String? rollbackDbSha256;
  final bool rollbackWalPresent;
  final String? rollbackWalSha256;
  final bool rollbackShmPresent;
  final String? rollbackShmSha256;
  final String candidateDbFileName;
  final String candidateSha256;
  final DateTime createdAtUtc;

  const RestoreJournal({
    this.version = kJournalVersion,
    required this.restoreId,
    required this.stage,
    required this.activeDbPath,
    required this.rollbackDirPath,
    required this.activeExisted,
    required this.rollbackDbFileName,
    this.rollbackDbSha256,
    this.rollbackWalPresent = false,
    this.rollbackWalSha256,
    this.rollbackShmPresent = false,
    this.rollbackShmSha256,
    required this.candidateDbFileName,
    required this.candidateSha256,
    required this.createdAtUtc,
  });

  RestoreJournal copyWith({RestoreJournalStage? stage}) {
    return RestoreJournal(
      version: version,
      restoreId: restoreId,
      stage: stage ?? this.stage,
      activeDbPath: activeDbPath,
      rollbackDirPath: rollbackDirPath,
      activeExisted: activeExisted,
      rollbackDbFileName: rollbackDbFileName,
      rollbackDbSha256: rollbackDbSha256,
      rollbackWalPresent: rollbackWalPresent,
      rollbackWalSha256: rollbackWalSha256,
      rollbackShmPresent: rollbackShmPresent,
      rollbackShmSha256: rollbackShmSha256,
      candidateDbFileName: candidateDbFileName,
      candidateSha256: candidateSha256,
      createdAtUtc: createdAtUtc,
    );
  }

  Map<String, dynamic> toJson() => {
        'version': version,
        'restoreId': restoreId,
        'stage': stage.name,
        'activeDbPath': activeDbPath,
        'rollbackDirPath': rollbackDirPath,
        'activeExisted': activeExisted,
        'rollbackDbFileName': rollbackDbFileName,
        'rollbackDbSha256': rollbackDbSha256,
        'rollbackWalPresent': rollbackWalPresent,
        'rollbackWalSha256': rollbackWalSha256,
        'rollbackShmPresent': rollbackShmPresent,
        'rollbackShmSha256': rollbackShmSha256,
        'candidateDbFileName': candidateDbFileName,
        'candidateSha256': candidateSha256,
        'createdAtUtc': createdAtUtc.toUtc().toIso8601String(),
      };

  factory RestoreJournal.fromJson(Map<String, dynamic> json) {
    final version = json['version'];
    final restoreId = json['restoreId'];
    final stageName = json['stage'];
    final activeDbPath = json['activeDbPath'];
    final rollbackDirPath = json['rollbackDirPath'];
    final activeExisted = json['activeExisted'];
    final rollbackDbFileName = json['rollbackDbFileName'];
    final rollbackDbSha256 = json['rollbackDbSha256'];
    final rollbackWalPresent = json['rollbackWalPresent'];
    final rollbackWalSha256 = json['rollbackWalSha256'];
    final rollbackShmPresent = json['rollbackShmPresent'];
    final rollbackShmSha256 = json['rollbackShmSha256'];
    final candidateDbFileName = json['candidateDbFileName'];
    final candidateSha256 = json['candidateSha256'];
    final createdAtStr = json['createdAtUtc'];

    if (version != kJournalVersion ||
        restoreId is! String ||
        restoreId.isEmpty ||
        stageName is! String ||
        activeDbPath is! String ||
        activeDbPath.isEmpty ||
        rollbackDirPath is! String ||
        rollbackDirPath.isEmpty ||
        activeExisted is! bool ||
        rollbackDbFileName is! String ||
        rollbackDbFileName.isEmpty ||
        rollbackWalPresent is! bool ||
        rollbackShmPresent is! bool ||
        candidateDbFileName is! String ||
        candidateDbFileName.isEmpty ||
        candidateSha256 is! String ||
        candidateSha256.isEmpty ||
        createdAtStr is! String) {
      throw const BackupRestoreException(
        BackupErrorCode.restoreRecoveryFailed,
        'Restore journal marker tidak lengkap atau tidak valid.',
      );
    }

    if (activeExisted &&
        (rollbackDbSha256 is! String || rollbackDbSha256.isEmpty)) {
      throw const BackupRestoreException(
        BackupErrorCode.restoreRecoveryFailed,
        'Checksum safety copy tidak ditemukan pada restore journal marker.',
      );
    }

    final parsedStage = RestoreJournalStage.values
        .where((s) => s.name == stageName)
        .firstOrNull;
    final parsedCreatedAt = DateTime.tryParse(createdAtStr)?.toUtc();
    if (parsedStage == null || parsedCreatedAt == null) {
      throw const BackupRestoreException(
        BackupErrorCode.restoreRecoveryFailed,
        'Tahapan atau timestamp pada restore journal marker tidak valid.',
      );
    }

    return RestoreJournal(
      version: version as int,
      restoreId: restoreId,
      stage: parsedStage,
      activeDbPath: activeDbPath,
      rollbackDirPath: rollbackDirPath,
      activeExisted: activeExisted,
      rollbackDbFileName: rollbackDbFileName,
      rollbackDbSha256: rollbackDbSha256 as String?,
      rollbackWalPresent: rollbackWalPresent,
      rollbackWalSha256: rollbackWalSha256 as String?,
      rollbackShmPresent: rollbackShmPresent,
      rollbackShmSha256: rollbackShmSha256 as String?,
      candidateDbFileName: candidateDbFileName,
      candidateSha256: candidateSha256,
      createdAtUtc: parsedCreatedAt,
    );
  }
}

class BackupRestoreException implements Exception {
  final BackupErrorCode code;
  final String message;
  final Object? cause;

  const BackupRestoreException(this.code, this.message, [this.cause]);

  @override
  String toString() => 'BackupRestoreException(${code.name}): $message';
}

class BackupMetadata {
  final int formatVersion;
  final String kdf;
  final int kdfIterations;
  final String saltB64;
  final String cipher;
  final String nonceB64;
  final String payloadSha256;
  final int schemaVersion;
  final DateTime createdAtUtc;
  final int journalCount;
  final int walletCount;
  final int transactionCount;

  const BackupMetadata({
    required this.formatVersion,
    required this.kdf,
    required this.kdfIterations,
    required this.saltB64,
    required this.cipher,
    required this.nonceB64,
    required this.payloadSha256,
    required this.schemaVersion,
    required this.createdAtUtc,
    required this.journalCount,
    required this.walletCount,
    required this.transactionCount,
  });

  Map<String, dynamic> toJson() => {
        'formatVersion': formatVersion,
        'kdf': kdf,
        'kdfIterations': kdfIterations,
        'saltB64': saltB64,
        'cipher': cipher,
        'nonceB64': nonceB64,
        'payloadSha256': payloadSha256,
        'schemaVersion': schemaVersion,
        'createdAtUtc': createdAtUtc.toUtc().toIso8601String(),
        'journalCount': journalCount,
        'walletCount': walletCount,
        'transactionCount': transactionCount,
      };

  factory BackupMetadata.fromJson(Map<String, dynamic> json) {
    final formatVersion = json['formatVersion'];
    final kdf = json['kdf'];
    final kdfIterations = json['kdfIterations'];
    final saltB64 = json['saltB64'];
    final cipher = json['cipher'];
    final nonceB64 = json['nonceB64'];
    final payloadSha256 = json['payloadSha256'];
    final schemaVersion = json['schemaVersion'];
    final createdAtStr = json['createdAtUtc'];
    final journalCount = json['journalCount'];
    final walletCount = json['walletCount'];
    final transactionCount = json['transactionCount'];

    if (formatVersion is! int ||
        kdf is! String ||
        kdfIterations is! int ||
        saltB64 is! String ||
        cipher is! String ||
        nonceB64 is! String ||
        payloadSha256 is! String ||
        schemaVersion is! int ||
        createdAtStr is! String ||
        journalCount is! int ||
        walletCount is! int ||
        transactionCount is! int) {
      throw const BackupRestoreException(
        BackupErrorCode.invalidBackupFormat,
        'Metadata header cadangan tidak lengkap atau bertipe tidak valid.',
      );
    }

    final parsedCreatedAt = DateTime.tryParse(createdAtStr)?.toUtc();
    if (parsedCreatedAt == null) {
      throw const BackupRestoreException(
        BackupErrorCode.invalidBackupFormat,
        'Format waktu pembuatan cadangan tidak valid.',
      );
    }

    return BackupMetadata(
      formatVersion: formatVersion,
      kdf: kdf,
      kdfIterations: kdfIterations,
      saltB64: saltB64,
      cipher: cipher,
      nonceB64: nonceB64,
      payloadSha256: payloadSha256,
      schemaVersion: schemaVersion,
      createdAtUtc: parsedCreatedAt,
      journalCount: journalCount,
      walletCount: walletCount,
      transactionCount: transactionCount,
    );
  }
}

class BackupCreationResult {
  final File backupFile;
  final String payloadSha256;
  final DateTime createdAtUtc;
  final int schemaVersion;
  final int journalCount;
  final int walletCount;
  final int transactionCount;
  final int encryptedByteLength;

  const BackupCreationResult({
    required this.backupFile,
    required this.payloadSha256,
    required this.createdAtUtc,
    required this.schemaVersion,
    required this.journalCount,
    required this.walletCount,
    required this.transactionCount,
    required this.encryptedByteLength,
  });
}

class BackupInspectionResult {
  final String sourceFilePath;
  final File stagingDbFile;
  final Directory stagingDirectory;
  final String payloadSha256;
  final DateTime createdAtUtc;
  final int schemaVersion;
  final int journalCount;
  final int walletCount;
  final int transactionCount;

  const BackupInspectionResult({
    required this.sourceFilePath,
    required this.stagingDbFile,
    required this.stagingDirectory,
    required this.payloadSha256,
    required this.createdAtUtc,
    required this.schemaVersion,
    required this.journalCount,
    required this.walletCount,
    required this.transactionCount,
  });

  Future<void> disposeStaging() async {
    try {
      if (stagingDirectory.existsSync()) {
        await stagingDirectory.delete(recursive: true);
      }
    } catch (_) {}
  }
}

class _SqliteValidationCounts {
  final int schemaVersion;
  final int journalCount;
  final int walletCount;
  final int transactionCount;

  const _SqliteValidationCounts({
    required this.schemaVersion,
    required this.journalCount,
    required this.walletCount,
    required this.transactionCount,
  });
}

class BackupRestoreService {
  static const String kMagic = 'RINARIBAK001';
  static const int kFormatVersion = 1;
  static const String kKdfAlgorithm = 'PBKDF2-HMAC-SHA256';
  static const String kCipherAlgorithm = 'AES-256-GCM';
  static const int kDefaultKdfIterations = 100000;
  static const int kMinKdfIterations = 100000;
  static const int kMaxKdfIterations = 600000;
  static const int kSaltLength = 16;
  static const int kNonceLength = 12;
  static const int kMacLength = 16;
  static const int kMinPassphraseLength = 12;
  static const int kMaxHeaderLength = 65536;
  static const int kMaxBackupFileBytes = 64 * 1024 * 1024;
  static const int kMinBackupFileBytes = 12 + 4 + 2 + kMacLength + 1;
  static const String kSqliteMagicPrefix = 'SQLite format 3\u0000';
  static final RegExp _sha256HexRegex = RegExp(r'^[0-9a-fA-F]{64}$');

  static final Set<String> _expectedTables = {
    'categories',
    'journal_contexts',
    'wallets',
    'transactions',
    'exchange_rates',
    'quarantined_transactions',
    'audit_events',
  };

  final Random _secureRandom;

  BackupRestoreService({Random? secureRandom})
      : _secureRandom = secureRandom ?? Random.secure();

  static String? validatePassphraseError(String passphrase) {
    if (passphrase.isEmpty || passphrase.trim().isEmpty) {
      return 'Passphrase cadangan tidak boleh kosong atau hanya berisi spasi.';
    }
    if (passphrase != passphrase.trim()) {
      return 'Passphrase cadangan tidak boleh diawali atau diakhiri spasi.';
    }
    if (passphrase.length < kMinPassphraseLength) {
      return 'Passphrase cadangan wajib diisi minimal $kMinPassphraseLength karakter.';
    }
    if (passphrase.runes.toSet().length < 2) {
      return 'Passphrase cadangan terlalu lemah dan tidak boleh memakai satu karakter berulang.';
    }
    return null;
  }

  static void validatePassphrase(String passphrase) {
    final error = validatePassphraseError(passphrase);
    if (error != null) {
      throw BackupRestoreException(
        BackupErrorCode.invalidPassphrase,
        error,
      );
    }
  }

  static File journalFileForDatabase(File activeDbFile) =>
      File('${activeDbFile.path}.restore_journal.json');

  static Future<File> defaultProductionDatabaseFile() async {
    final docsDir = await getApplicationDocumentsDirectory();
    return File(p.join(docsDir.path, 'rinari_app_db.sqlite'));
  }

  /// Resolves the physical SQLite main database file path from an open [RinariDatabase].
  /// Returns null when the database is purely in-memory (`:memory:`).
  Future<File?> resolveActiveDatabaseFile(RinariDatabase db) async {
    final rows = await db.customSelect('PRAGMA database_list;').get();
    for (final row in rows) {
      final name = row.data['name']?.toString();
      final filePath = row.data['file']?.toString() ?? '';
      if (name == 'main' && filePath.trim().isNotEmpty) {
        return File(filePath);
      }
    }
    return null;
  }

  /// Creates an encrypted, checksum-verified, WAL-consistent full SQLite backup at [outputFile].
  Future<BackupCreationResult> createEncryptedBackup({
    required RinariDatabase db,
    required File outputFile,
    required String passphrase,
    Directory? workingRootDir,
    int? kdfIterations,
  }) async {
    validatePassphrase(passphrase);

    final activeFile = await resolveActiveDatabaseFile(db);
    if (activeFile == null) {
      throw const BackupRestoreException(
        BackupErrorCode.inMemoryDatabaseUnsupported,
        'Cadangan file hanya didukung untuk basis data SQLite persisten pada disk.',
      );
    }

    final root = workingRootDir ?? Directory.systemTemp;
    final tempDir = await Directory(
      p.join(root.path, 'rinari_backup_${DateTime.now().microsecondsSinceEpoch}'),
    ).create(recursive: true);

    try {
      // 1. Flush WAL frames to main DB before creating an isolated VACUUM INTO snapshot
      await db.customSelect('PRAGMA wal_checkpoint(TRUNCATE);').get();

      final snapshotFile = File(p.join(tempDir.path, 'rinari_snapshot.sqlite'));
      final escapedPath = snapshotFile.path.replaceAll("'", "''");
      await db.customStatement("VACUUM INTO '$escapedPath';");

      if (!snapshotFile.existsSync()) {
        throw const BackupRestoreException(
          BackupErrorCode.invalidSqlitePayload,
          'Snapshot SQLite gagal dibuat oleh VACUUM INTO.',
        );
      }

      // 2. Validate snapshot integrity, foreign keys, tables, and triggers before encryption
      final counts = _validateRawSqliteFile(snapshotFile);
      final rawBytes = await snapshotFile.readAsBytes();
      final payloadSha256 = await computeSha256Hex(rawBytes);
      final createdAtUtc = DateTime.now().toUtc();

      // 3. Encrypt snapshot with PBKDF2-HMAC-SHA256 + AES-256-GCM (zero hardcoded secrets)
      final encryptedBytes = await encryptSnapshotBytes(
        sqliteBytes: rawBytes,
        passphrase: passphrase,
        payloadSha256: payloadSha256,
        schemaVersion: counts.schemaVersion,
        createdAtUtc: createdAtUtc,
        journalCount: counts.journalCount,
        walletCount: counts.walletCount,
        transactionCount: counts.transactionCount,
        kdfIterations: kdfIterations ?? kDefaultKdfIterations,
      );

      // 4. Write encrypted backup atomically to destination
      if (!outputFile.parent.existsSync()) {
        await outputFile.parent.create(recursive: true);
      }
      final tmpOutput = File('${outputFile.path}.tmp_${DateTime.now().microsecondsSinceEpoch}');
      try {
        await tmpOutput.writeAsBytes(encryptedBytes, flush: true);
        if (outputFile.existsSync()) {
          await outputFile.delete();
        }
        await tmpOutput.rename(outputFile.path);
      } catch (_) {
        try {
          if (tmpOutput.existsSync()) {
            await tmpOutput.delete();
          }
        } catch (_) {}
        rethrow;
      }

      return BackupCreationResult(
        backupFile: outputFile,
        payloadSha256: payloadSha256,
        createdAtUtc: createdAtUtc,
        schemaVersion: counts.schemaVersion,
        journalCount: counts.journalCount,
        walletCount: counts.walletCount,
        transactionCount: counts.transactionCount,
        encryptedByteLength: encryptedBytes.length,
      );
    } finally {
      try {
        if (tempDir.existsSync()) {
          await tempDir.delete(recursive: true);
        }
      } catch (_) {}
    }
  }

  /// Decrypts, verifies MAC and SHA-256 checksum, writes to an isolated staging file,
  /// and validates SQLite integrity + schema + triggers WITHOUT touching the active DB.
  Future<BackupInspectionResult> inspectBackupFile({
    required File backupFile,
    required String passphrase,
    Directory? workingRootDir,
  }) async {
    validatePassphrase(passphrase);

    if (!backupFile.existsSync()) {
      throw const BackupRestoreException(
        BackupErrorCode.invalidBackupFormat,
        'File cadangan tidak ditemukan.',
      );
    }

    final encryptedBytes = await _readAndPrevalidateBackupFile(backupFile);
    final decrypted = await decryptBackupBytes(
      encryptedBytes: encryptedBytes,
      passphrase: passphrase,
    );

    _assertSqliteMagic(decrypted.sqliteBytes);

    final root = workingRootDir ?? Directory.systemTemp;
    final stagingDir = await Directory(
      p.join(root.path, 'rinari_restore_stage_${DateTime.now().microsecondsSinceEpoch}'),
    ).create(recursive: true);

    try {
      final stagingDbFile = File(p.join(stagingDir.path, 'rinari_staging.sqlite'));
      await stagingDbFile.writeAsBytes(decrypted.sqliteBytes, flush: true);

      final counts = _validateRawSqliteFile(stagingDbFile);

      return BackupInspectionResult(
        sourceFilePath: backupFile.path,
        stagingDbFile: stagingDbFile,
        stagingDirectory: stagingDir,
        payloadSha256: decrypted.metadata.payloadSha256,
        createdAtUtc: decrypted.metadata.createdAtUtc,
        schemaVersion: counts.schemaVersion,
        journalCount: counts.journalCount,
        walletCount: counts.walletCount,
        transactionCount: counts.transactionCount,
      );
    } catch (_) {
      try {
        if (stagingDir.existsSync()) {
          await stagingDir.delete(recursive: true);
        }
      } catch (_) {}
      rethrow;
    }
  }

  /// Re-verifies that [inspection.stagingDbFile] still exists and matches [inspection.payloadSha256].
  Future<Uint8List> verifyStagingIntegrity(BackupInspectionResult inspection) async {
    if (!inspection.stagingDbFile.existsSync()) {
      throw const BackupRestoreException(
        BackupErrorCode.invalidSqlitePayload,
        'File staging cadangan tidak tersedia untuk proses pemulihan.',
      );
    }

    final stagingBytes = await inspection.stagingDbFile.readAsBytes();
    final actualSha = await computeSha256Hex(stagingBytes);
    if (!_constantTimeAsciiEquals(actualSha, inspection.payloadSha256)) {
      throw const BackupRestoreException(
        BackupErrorCode.checksumMismatch,
        'Checksum staging cadangan tidak cocok sebelum penggantian basis data.',
      );
    }
    return stagingBytes;
  }

  /// Performs a crash-consistent, persistent-journal-backed file replacement from
  /// [inspection.stagingDbFile] onto [activeDbFile], keeping safety rollback copies and
  /// explicit journal stage transitions so either in-process rollback OR cold-boot startup
  /// recovery restores a consistent database.
  ///
  /// Caller MUST have closed all active DB connections referencing [activeDbFile] before invoking.
  Future<void> performVerifiedAtomicFileSwap({
    required File activeDbFile,
    required BackupInspectionResult inspection,
    required Future<void> Function() reopenAndValidate,
    required Future<void> Function() closeFailedAttempt,
    required Future<void> Function() reopenAfterRollback,
    Future<void> Function()? beforeSwapCommit,
    Future<void> Function()? afterSwapBeforeVerify,
    RestoreCrashPoint? simulateCrashAt,
    Future<void> Function(RestoreCrashPoint point)? beforeSimulatedCrash,
  }) async {
    final restoreId = DateTime.now().microsecondsSinceEpoch.toString();
    final rollbackDir = await Directory(
      p.join(activeDbFile.parent.path, '.rinari_rollback_$restoreId'),
    ).create(recursive: true);
    final journalFile = journalFileForDatabase(activeDbFile);

    const rollbackDbFileName = 'rollback.sqlite';
    const candidateDbFileName = 'candidate.sqlite';
    final rollbackDbFile = File(p.join(rollbackDir.path, rollbackDbFileName));
    final rollbackWalFile = File(p.join(rollbackDir.path, '$rollbackDbFileName-wal'));
    final rollbackShmFile = File(p.join(rollbackDir.path, '$rollbackDbFileName-shm'));
    final candidateFile = File(p.join(rollbackDir.path, candidateDbFileName));
    final swapTempFile = File('${activeDbFile.path}.swap_$restoreId');

    final activeExisted = activeDbFile.existsSync();
    var touchedActiveDb = false;
    var simulatedCrashOccurred = false;
    var preserveRecoveryArtifacts = false;

    Future<void> maybeCrash(RestoreCrashPoint point) async {
      if (simulateCrashAt == point) {
        if (beforeSimulatedCrash != null) {
          await beforeSimulatedCrash(point);
        }
        simulatedCrashOccurred = true;
        preserveRecoveryArtifacts = true;
        throw SimulatedRestoreCrashError(point);
      }
    }

    try {
      // 1. Preserve verified safety copy of current active DB and WAL/SHM sidecars + candidate copy
      String? rollbackDbSha256;
      if (activeExisted) {
        await activeDbFile.copy(rollbackDbFile.path);
        final rollbackBytes = await rollbackDbFile.readAsBytes();
        final activeBytesLen = activeDbFile.lengthSync();
        if (rollbackBytes.length != activeBytesLen) {
          throw const BackupRestoreException(
            BackupErrorCode.restoreSwapFailed,
            'Salinan pengaman basis data aktif tidak lengkap.',
          );
        }
        rollbackDbSha256 = await computeSha256Hex(rollbackBytes);
      }

      final walFile = File('${activeDbFile.path}-wal');
      final shmFile = File('${activeDbFile.path}-shm');
      bool rollbackWalPresent = false;
      String? rollbackWalSha256;
      bool rollbackShmPresent = false;
      String? rollbackShmSha256;

      if (walFile.existsSync()) {
        await walFile.copy(rollbackWalFile.path);
        rollbackWalPresent = true;
        rollbackWalSha256 = await computeSha256Hex(await rollbackWalFile.readAsBytes());
      }
      if (shmFile.existsSync()) {
        await shmFile.copy(rollbackShmFile.path);
        rollbackShmPresent = true;
        rollbackShmSha256 = await computeSha256Hex(await rollbackShmFile.readAsBytes());
      }

      // 2. Re-verify staging checksum and persist candidate inside rollbackDir before touching active DB
      final stagingBytes = await verifyStagingIntegrity(inspection);
      await candidateFile.writeAsBytes(stagingBytes, flush: true);
      final candidateVerifySha = await computeSha256Hex(await candidateFile.readAsBytes());
      if (!_constantTimeAsciiEquals(candidateVerifySha, inspection.payloadSha256)) {
        throw const BackupRestoreException(
          BackupErrorCode.checksumMismatch,
          'Verifikasi checksum salinan kandidat sebelum swap gagal.',
        );
      }

      await maybeCrash(RestoreCrashPoint.afterSafetyCopyCreated);

      // 3. Persist restore journal marker BEFORE touching sidecars or active DB
      var journal = RestoreJournal(
        restoreId: restoreId,
        stage: RestoreJournalStage.prepared,
        activeDbPath: activeDbFile.path,
        rollbackDirPath: rollbackDir.path,
        activeExisted: activeExisted,
        rollbackDbFileName: rollbackDbFileName,
        rollbackDbSha256: rollbackDbSha256,
        rollbackWalPresent: rollbackWalPresent,
        rollbackWalSha256: rollbackWalSha256,
        rollbackShmPresent: rollbackShmPresent,
        rollbackShmSha256: rollbackShmSha256,
        candidateDbFileName: candidateDbFileName,
        candidateSha256: inspection.payloadSha256,
        createdAtUtc: DateTime.now().toUtc(),
      );
      await _writeRestoreJournalAtomic(journalFile, journal);

      await maybeCrash(RestoreCrashPoint.afterMarkerCreated);

      // 4. Advance marker to sidecarsCleared and delete stale sidecars
      journal = journal.copyWith(stage: RestoreJournalStage.sidecarsCleared);
      await _writeRestoreJournalAtomic(journalFile, journal);
      _deleteSidecarFiles(activeDbFile);

      await maybeCrash(RestoreCrashPoint.afterSidecarsHandled);

      // 5. Advance marker to swapping and replace active DB atomically
      journal = journal.copyWith(stage: RestoreJournalStage.swapping);
      await _writeRestoreJournalAtomic(journalFile, journal);

      if (beforeSwapCommit != null) {
        await beforeSwapCommit();
      }

      touchedActiveDb = true;

      if (!activeDbFile.parent.existsSync()) {
        await activeDbFile.parent.create(recursive: true);
      }
      await swapTempFile.writeAsBytes(stagingBytes, flush: true);
      if (activeDbFile.existsSync()) {
        await activeDbFile.delete();
      }
      await swapTempFile.rename(activeDbFile.path);

      journal = journal.copyWith(stage: RestoreJournalStage.swapped);
      await _writeRestoreJournalAtomic(journalFile, journal);

      await maybeCrash(RestoreCrashPoint.afterActiveDbReplaced);

      if (afterSwapBeforeVerify != null) {
        await afterSwapBeforeVerify();
      }

      await maybeCrash(RestoreCrashPoint.beforeVerificationCompletes);

      // 6. Reopen repositories and verify schema + integrity + foreign keys + RAM hydration
      await reopenAndValidate();

      // 7. Advance marker to verified BEFORE removing rollback & marker artifacts
      journal = journal.copyWith(stage: RestoreJournalStage.verified);
      await _writeRestoreJournalAtomic(journalFile, journal);

      await maybeCrash(RestoreCrashPoint.afterVerifiedBeforeCleanup);
    } on SimulatedRestoreCrashError {
      rethrow;
    } catch (swapError) {
      // Rollback to pre-restore active DB cleanly
      Object? rollbackError;
      try {
        await closeFailedAttempt();
      } catch (_) {}

      try {
        _deleteSidecarFiles(activeDbFile);
        if (activeDbFile.existsSync()) {
          await activeDbFile.delete();
        }
        if (activeExisted && rollbackDbFile.existsSync()) {
          await rollbackDbFile.copy(activeDbFile.path);
        }
        if (rollbackWalFile.existsSync()) {
          await rollbackWalFile.copy('${activeDbFile.path}-wal');
        }
        if (rollbackShmFile.existsSync()) {
          await rollbackShmFile.copy('${activeDbFile.path}-shm');
        }
        await reopenAfterRollback();
      } catch (rbErr) {
        rollbackError = rbErr;
      }

      if (rollbackError != null) {
        // Keep recovery marker & rollbackDir intact so startup recovery can still run on reboot
        preserveRecoveryArtifacts = true;
        throw BackupRestoreException(
          BackupErrorCode.restoreSwapFailed,
          'Pemulihan gagal dan proses rollback mengalami gangguan.',
          (swapError: swapError, rollbackError: rollbackError),
        );
      }
      if (!touchedActiveDb && swapError is BackupRestoreException) {
        rethrow;
      }
      throw BackupRestoreException(
        BackupErrorCode.restoreSwapFailed,
        'Pemulihan gagal dan basis data dikembalikan ke kondisi sebelum restore.',
        swapError,
      );
    } finally {
      if (!simulatedCrashOccurred && !preserveRecoveryArtifacts) {
        try {
          if (swapTempFile.existsSync()) {
            await swapTempFile.delete();
          }
        } catch (_) {}
        try {
          if (journalFile.existsSync()) {
            await journalFile.delete();
          }
        } catch (_) {}
        try {
          if (rollbackDir.existsSync()) {
            await rollbackDir.delete(recursive: true);
          }
        } catch (_) {}
        _cleanOrphanTempFiles(activeDbFile);
      }
    }
  }

  /// Executed at cold-boot startup BEFORE Drift opens [activeDbFile].
  /// Ensures any interrupted restore reaches one of two safe outcomes:
  /// - Original DB restored and validated intact, OR
  /// - Verified restored DB completed and validated intact.
  /// Idempotent across repeated calls.
  Future<StartupRecoveryResult> recoverPendingRestoreIfNeeded(File activeDbFile) async {
    final journalFile = journalFileForDatabase(activeDbFile);
    final parentDir = activeDbFile.parent;

    if (!journalFile.existsSync()) {
      final hasOrphans = _hasOrphanRecoveryOrTempFiles(activeDbFile);
      if (!hasOrphans) {
        return const StartupRecoveryResult(
          outcome: StartupRecoveryOutcome.noneNeeded,
          message: 'Tidak ada proses restore tertunda.',
        );
      }
      // Only remove orphan rollback/temp artifacts if activeDbFile is healthy or absent
      final bool activeHealthy =
          !activeDbFile.existsSync() || _tryValidateSqliteFile(activeDbFile, allowWalReplay: true);
      if (activeHealthy) {
        _cleanOrphanRollbackDirs(parentDir);
        _cleanOrphanTempFiles(activeDbFile);
        return const StartupRecoveryResult(
          outcome: StartupRecoveryOutcome.cleanedOrphanArtifacts,
          message: 'Membersihkan sisa artefak sementara restore tanpa menyentuh database aktif.',
        );
      }
      return const StartupRecoveryResult(
        outcome: StartupRecoveryOutcome.noneNeeded,
        message: 'Database aktif tidak sehat tanpa marker restore; artefak rollback dipertahankan.',
      );
    }

    RestoreJournal? journal;
    try {
      final rawJson = await journalFile.readAsString();
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) {
        throw const BackupRestoreException(
          BackupErrorCode.restoreRecoveryFailed,
          'Format JSON restore journal marker bukan objek.',
        );
      }
      journal = RestoreJournal.fromJson(decoded);
    } catch (_) {
      journal = null;
    }

    // Handle corrupt or incomplete marker safely without destroying evidence blindly
    if (journal == null) {
      final fallbackRollbackDir = _findMostRecentValidRollbackDir(parentDir);
      if (!activeDbFile.existsSync() ||
          !_tryValidateSqliteFile(activeDbFile, allowWalReplay: true)) {
        if (fallbackRollbackDir != null) {
          final fallbackDb = File(p.join(fallbackRollbackDir.path, 'rollback.sqlite'));
          final fallbackWal = File(p.join(fallbackRollbackDir.path, 'rollback.sqlite-wal'));
          final fallbackShm = File(p.join(fallbackRollbackDir.path, 'rollback.sqlite-shm'));
          await _copyVerifiedRecoveryTarget(
            targetFile: activeDbFile,
            sourceDb: fallbackDb,
            sourceWal: fallbackWal.existsSync() ? fallbackWal : null,
            sourceShm: fallbackShm.existsSync() ? fallbackShm : null,
          );
          _validateRawSqliteFile(activeDbFile, allowWalReplay: true);
          await _cleanupJournalAndRollback(
            activeDbFile: activeDbFile,
            journalFile: journalFile,
            rollbackDir: fallbackRollbackDir,
          );
          return const StartupRecoveryResult(
            outcome: StartupRecoveryOutcome.rolledBackToOriginal,
            message: 'Marker restore rusak; database asli dipulihkan dan divalidasi dari safety copy.',
          );
        }
        throw const BackupRestoreException(
          BackupErrorCode.restoreRecoveryFailed,
          'Marker restore rusak dan database aktif maupun safety copy tidak valid.',
        );
      }

      // Active DB itself is completely valid -> safe to clear corrupt marker & leftover temps
      await _cleanupJournalAndRollback(
        activeDbFile: activeDbFile,
        journalFile: journalFile,
        rollbackDir: null,
      );
      _cleanOrphanRollbackDirs(parentDir);
      return const StartupRecoveryResult(
        outcome: StartupRecoveryOutcome.completedPendingRestore,
        message: 'Marker restore tidak lengkap, tetapi database aktif tervalidasi utuh.',
      );
    }

    final rollbackDir = Directory(journal.rollbackDirPath);

    switch (journal.stage) {
      case RestoreJournalStage.prepared:
      case RestoreJournalStage.sidecarsCleared:
      case RestoreJournalStage.swapping:
        await _rollbackUsingJournal(journal, activeDbFile);
        await _cleanupJournalAndRollback(
          activeDbFile: activeDbFile,
          journalFile: journalFile,
          rollbackDir: rollbackDir,
        );
        return const StartupRecoveryResult(
          outcome: StartupRecoveryOutcome.rolledBackToOriginal,
          message: 'Restore belum selesai sebelum swap selesai; database lama dikembalikan utuh.',
        );

      case RestoreJournalStage.swapped:
        if (await _matchesExpectedSha256(activeDbFile, journal.candidateSha256) &&
            _tryValidateSqliteFile(activeDbFile, allowWalReplay: true)) {
          await _writeRestoreJournalAtomic(
            journalFile,
            journal.copyWith(stage: RestoreJournalStage.verified),
          );
          await _cleanupJournalAndRollback(
            activeDbFile: activeDbFile,
            journalFile: journalFile,
            rollbackDir: rollbackDir,
          );
          return const StartupRecoveryResult(
            outcome: StartupRecoveryOutcome.completedPendingRestore,
            message: 'Restore pasca-swap divalidasi dan diselesaikan cleanly pada startup.',
          );
        }
        await _rollbackUsingJournal(journal, activeDbFile);
        await _cleanupJournalAndRollback(
          activeDbFile: activeDbFile,
          journalFile: journalFile,
          rollbackDir: rollbackDir,
        );
        return const StartupRecoveryResult(
          outcome: StartupRecoveryOutcome.rolledBackToOriginal,
          message: 'Database hasil swap gagal validasi saat startup; database lama dikembalikan utuh.',
        );

      case RestoreJournalStage.verified:
        if (activeDbFile.existsSync() &&
            await _matchesExpectedSha256(activeDbFile, journal.candidateSha256) &&
            _tryValidateSqliteFile(activeDbFile, allowWalReplay: true)) {
          await _cleanupJournalAndRollback(
            activeDbFile: activeDbFile,
            journalFile: journalFile,
            rollbackDir: rollbackDir,
          );
          return const StartupRecoveryResult(
            outcome: StartupRecoveryOutcome.completedPendingRestore,
            message: 'Restore yang sudah terverifikasi dirapikan kembali pada startup.',
          );
        }
        await _rollbackUsingJournal(journal, activeDbFile);
        await _cleanupJournalAndRollback(
          activeDbFile: activeDbFile,
          journalFile: journalFile,
          rollbackDir: rollbackDir,
        );
        return const StartupRecoveryResult(
          outcome: StartupRecoveryOutcome.rolledBackToOriginal,
          message: 'Database pasca-verifikasi tidak konsisten; database lama dikembalikan utuh.',
        );
    }
  }

  Future<void> _rollbackUsingJournal(
    RestoreJournal journal,
    File activeDbFile,
  ) async {
    final rollbackDir = Directory(journal.rollbackDirPath);
    if (!rollbackDir.existsSync()) {
      // Last-chance check: if active DB is still intact and valid, preserve it instead of failing
      if (activeDbFile.existsSync() &&
          _tryValidateSqliteFile(activeDbFile, allowWalReplay: true)) {
        return;
      }
      throw const BackupRestoreException(
        BackupErrorCode.restoreRecoveryFailed,
        'Direktori safety copy rollback tidak ditemukan.',
      );
    }

    _deleteSidecarFiles(activeDbFile);

    if (!journal.activeExisted) {
      if (activeDbFile.existsSync()) {
        await activeDbFile.delete();
      }
      return;
    }

    final rollbackDb = File(p.join(rollbackDir.path, journal.rollbackDbFileName));
    if (!rollbackDb.existsSync()) {
      throw const BackupRestoreException(
        BackupErrorCode.restoreRecoveryFailed,
        'File safety copy database lama tidak ditemukan.',
      );
    }
    if (journal.rollbackDbSha256 != null &&
        !(await _matchesExpectedSha256(rollbackDb, journal.rollbackDbSha256!))) {
      throw const BackupRestoreException(
        BackupErrorCode.checksumMismatch,
        'Checksum safety copy database lama tidak cocok.',
      );
    }
    _validateRawSqliteFile(rollbackDb, allowWalReplay: false);

    File? rollbackWal;
    if (journal.rollbackWalPresent) {
      final candidateWal = File(p.join(rollbackDir.path, '${journal.rollbackDbFileName}-wal'));
      if (!candidateWal.existsSync()) {
        throw const BackupRestoreException(
          BackupErrorCode.restoreRecoveryFailed,
          'File safety copy WAL tidak ditemukan.',
        );
      }
      if (journal.rollbackWalSha256 != null &&
          !(await _matchesExpectedSha256(candidateWal, journal.rollbackWalSha256!))) {
        throw const BackupRestoreException(
          BackupErrorCode.checksumMismatch,
          'Checksum safety copy WAL tidak cocok.',
        );
      }
      rollbackWal = candidateWal;
    }

    File? rollbackShm;
    if (journal.rollbackShmPresent) {
      final candidateShm = File(p.join(rollbackDir.path, '${journal.rollbackDbFileName}-shm'));
      if (!candidateShm.existsSync()) {
        throw const BackupRestoreException(
          BackupErrorCode.restoreRecoveryFailed,
          'File safety copy SHM tidak ditemukan.',
        );
      }
      if (journal.rollbackShmSha256 != null &&
          !(await _matchesExpectedSha256(candidateShm, journal.rollbackShmSha256!))) {
        throw const BackupRestoreException(
          BackupErrorCode.checksumMismatch,
          'Checksum safety copy SHM tidak cocok.',
        );
      }
      rollbackShm = candidateShm;
    }

    await _copyVerifiedRecoveryTarget(
      targetFile: activeDbFile,
      sourceDb: rollbackDb,
      sourceWal: rollbackWal,
      sourceShm: rollbackShm,
    );
    _validateRawSqliteFile(activeDbFile, allowWalReplay: true);
  }

  Future<void> _copyVerifiedRecoveryTarget({
    required File targetFile,
    required File sourceDb,
    File? sourceWal,
    File? sourceShm,
  }) async {
    if (!targetFile.parent.existsSync()) {
      await targetFile.parent.create(recursive: true);
    }
    _deleteSidecarFiles(targetFile);
    final recTemp = File('${targetFile.path}.swap_rec_${DateTime.now().microsecondsSinceEpoch}');
    try {
      await recTemp.writeAsBytes(await sourceDb.readAsBytes(), flush: true);
      if (targetFile.existsSync()) {
        await targetFile.delete();
      }
      await recTemp.rename(targetFile.path);
    } catch (_) {
      try {
        if (recTemp.existsSync()) {
          await recTemp.delete();
        }
      } catch (_) {}
      rethrow;
    }
    if (sourceWal != null && sourceWal.existsSync()) {
      await sourceWal.copy('${targetFile.path}-wal');
    }
    if (sourceShm != null && sourceShm.existsSync()) {
      await sourceShm.copy('${targetFile.path}-shm');
    }
  }

  Future<void> _cleanupJournalAndRollback({
    required File activeDbFile,
    required File journalFile,
    Directory? rollbackDir,
  }) async {
    _cleanOrphanTempFiles(activeDbFile);
    try {
      if (journalFile.existsSync()) {
        await journalFile.delete();
      }
    } catch (_) {}
    if (rollbackDir != null) {
      try {
        if (rollbackDir.existsSync()) {
          await rollbackDir.delete(recursive: true);
        }
      } catch (_) {}
    }
  }

  static Future<void> _writeRestoreJournalAtomic(
    File journalFile,
    RestoreJournal journal,
  ) async {
    if (!journalFile.parent.existsSync()) {
      await journalFile.parent.create(recursive: true);
    }
    final tmpFile = File('${journalFile.path}.jtmp_${DateTime.now().microsecondsSinceEpoch}');
    try {
      await tmpFile.writeAsString(jsonEncode(journal.toJson()), flush: true);
      await tmpFile.rename(journalFile.path);
    } catch (_) {
      try {
        if (tmpFile.existsSync()) {
          await tmpFile.delete();
        }
      } catch (_) {}
      rethrow;
    }
  }

  Future<bool> _matchesExpectedSha256(File file, String expectedSha256) async {
    if (!file.existsSync()) return false;
    final bytes = await file.readAsBytes();
    final actualSha = await computeSha256Hex(bytes);
    return _constantTimeAsciiEquals(actualSha, expectedSha256);
  }

  bool _tryValidateSqliteFile(File file, {bool allowWalReplay = false}) {
    try {
      final bytes = file.readAsBytesSync();
      _assertSqliteMagic(bytes);
      _validateRawSqliteFile(file, allowWalReplay: allowWalReplay);
      return true;
    } catch (_) {
      return false;
    }
  }

  Directory? _findMostRecentValidRollbackDir(Directory parentDir) {
    if (!parentDir.existsSync()) return null;
    final dirs = parentDir
        .listSync(followLinks: false)
        .whereType<Directory>()
        .where((d) => p.basename(d.path).startsWith('.rinari_rollback_'))
        .toList()
      ..sort((a, b) => b.path.compareTo(a.path));

    for (final dir in dirs) {
      final dbFile = File(p.join(dir.path, 'rollback.sqlite'));
      if (dbFile.existsSync() && _tryValidateSqliteFile(dbFile, allowWalReplay: false)) {
        return dir;
      }
    }
    return null;
  }

  bool _hasOrphanRecoveryOrTempFiles(File activeDbFile) {
    final parentDir = activeDbFile.parent;
    if (!parentDir.existsSync()) return false;
    final dbName = p.basename(activeDbFile.path);
    for (final entity in parentDir.listSync(followLinks: false)) {
      final name = p.basename(entity.path);
      if (entity is Directory && name.startsWith('.rinari_rollback_')) {
        return true;
      }
      if (entity is File &&
          (name.startsWith('$dbName.swap_') ||
              name.startsWith('$dbName.tmp_') ||
              name.startsWith('$dbName.restore_journal.json.jtmp_'))) {
        return true;
      }
    }
    return false;
  }

  void _cleanOrphanRollbackDirs(Directory parentDir) {
    if (!parentDir.existsSync()) return;
    for (final entity in parentDir.listSync(followLinks: false)) {
      if (entity is Directory &&
          p.basename(entity.path).startsWith('.rinari_rollback_')) {
        try {
          entity.deleteSync(recursive: true);
        } catch (_) {}
      }
    }
  }

  void _cleanOrphanTempFiles(File activeDbFile) {
    final parentDir = activeDbFile.parent;
    if (!parentDir.existsSync()) return;
    final dbName = p.basename(activeDbFile.path);
    for (final entity in parentDir.listSync(followLinks: false)) {
      if (entity is File) {
        final name = p.basename(entity.path);
        if (name.startsWith('$dbName.swap_') ||
            name.startsWith('$dbName.tmp_') ||
            name.startsWith('$dbName.restore_journal.json.jtmp_')) {
          try {
            entity.deleteSync();
          } catch (_) {}
        }
      }
    }
  }

  Future<Uint8List> encryptSnapshotBytes({
    required Uint8List sqliteBytes,
    required String passphrase,
    required String payloadSha256,
    required int schemaVersion,
    required DateTime createdAtUtc,
    required int journalCount,
    required int walletCount,
    required int transactionCount,
    int kdfIterations = kDefaultKdfIterations,
  }) async {
    validatePassphrase(passphrase);
    if (kdfIterations < kMinKdfIterations || kdfIterations > kMaxKdfIterations) {
      throw const BackupRestoreException(
        BackupErrorCode.invalidBackupFormat,
        'Iterasi KDF berada di luar batas aman yang diizinkan.',
      );
    }
    if (sqliteBytes.length > kMaxBackupFileBytes - kMaxHeaderLength - 64) {
      throw const BackupRestoreException(
        BackupErrorCode.invalidBackupFormat,
        'Ukuran basis data melebihi batas maksimum cadangan.',
      );
    }

    final salt = _randomBytes(kSaltLength);
    final nonce = _randomBytes(kNonceLength);

    final meta = BackupMetadata(
      formatVersion: kFormatVersion,
      kdf: kKdfAlgorithm,
      kdfIterations: kdfIterations,
      saltB64: base64Encode(salt),
      cipher: kCipherAlgorithm,
      nonceB64: base64Encode(nonce),
      payloadSha256: payloadSha256,
      schemaVersion: schemaVersion,
      createdAtUtc: createdAtUtc.toUtc(),
      journalCount: journalCount,
      walletCount: walletCount,
      transactionCount: transactionCount,
    );

    final headerBytes = Uint8List.fromList(utf8.encode(jsonEncode(meta.toJson())));
    if (headerBytes.length > kMaxHeaderLength) {
      throw const BackupRestoreException(
        BackupErrorCode.invalidBackupFormat,
        'Ukuran header cadangan melebihi batas maksimum.',
      );
    }

    final magicBytes = Uint8List.fromList(utf8.encode(kMagic));
    final headerLenBytes = ByteData(4)..setUint32(0, headerBytes.length, Endian.big);

    final aad = BytesBuilder(copy: false)
      ..add(magicBytes)
      ..add(headerLenBytes.buffer.asUint8List())
      ..add(headerBytes);
    final aadBytes = aad.toBytes();

    final secretKey = await _deriveKey(
      passphrase: passphrase,
      salt: salt,
      iterations: kdfIterations,
    );

    final aesGcm = AesGcm.with256bits();
    final box = await aesGcm.encrypt(
      sqliteBytes,
      secretKey: secretKey,
      nonce: nonce,
      aad: aadBytes,
    );

    final out = BytesBuilder(copy: false)
      ..add(aadBytes)
      ..add(box.cipherText)
      ..add(box.mac.bytes);
    return out.toBytes();
  }

  Future<Uint8List> _readAndPrevalidateBackupFile(File backupFile) async {
    final raf = await backupFile.open(mode: FileMode.read);
    try {
      final fileLength = await raf.length();
      if (fileLength < kMinBackupFileBytes) {
        throw const BackupRestoreException(
          BackupErrorCode.invalidBackupFormat,
          'Ukuran file cadangan kosong, terlalu kecil, atau terpotong.',
        );
      }
      if (fileLength > kMaxBackupFileBytes) {
        throw const BackupRestoreException(
          BackupErrorCode.invalidBackupFormat,
          'Ukuran file cadangan melebihi batas aman maksimum.',
        );
      }

      final magicBytes = utf8.encode(kMagic);
      final prefixLen = magicBytes.length + 4;
      final prefix = await raf.read(prefixLen);
      if (prefix.length != prefixLen) {
        throw const BackupRestoreException(
          BackupErrorCode.invalidBackupFormat,
          'Header file cadangan tidak lengkap.',
        );
      }
      for (int i = 0; i < magicBytes.length; i++) {
        if (prefix[i] != magicBytes[i]) {
          throw const BackupRestoreException(
            BackupErrorCode.invalidBackupFormat,
            'Header file bukan cadangan terenkripsi RINARI yang valid.',
          );
        }
      }

      final headerLen = ByteData.sublistView(
        prefix,
        magicBytes.length,
        prefixLen,
      ).getUint32(0, Endian.big);

      final maxAllowedHeader = fileLength - prefixLen - kMacLength - 1;
      if (headerLen <= 0 ||
          headerLen > kMaxHeaderLength ||
          headerLen > maxAllowedHeader) {
        throw const BackupRestoreException(
          BackupErrorCode.invalidBackupFormat,
          'Panjang header cadangan tidak valid, melebihi batas, atau payload terpotong.',
        );
      }

      final headerBytes = await raf.read(headerLen);
      if (headerBytes.length != headerLen) {
        throw const BackupRestoreException(
          BackupErrorCode.invalidBackupFormat,
          'Metadata header cadangan terpotong.',
        );
      }

      // Validate metadata & KDF bounds BEFORE allocating or reading full ciphertext payload
      _parseAndValidateHeader(headerBytes);

      final remainingLen = fileLength - prefixLen - headerLen;
      final remainingBytes = await raf.read(remainingLen);
      if (remainingBytes.length != remainingLen) {
        throw const BackupRestoreException(
          BackupErrorCode.invalidBackupFormat,
          'Payload file cadangan terpotong saat pembacaan.',
        );
      }

      final out = BytesBuilder(copy: false)
        ..add(prefix)
        ..add(headerBytes)
        ..add(remainingBytes);
      return out.toBytes();
    } finally {
      await raf.close();
    }
  }

  ({BackupMetadata metadata, List<int> salt, List<int> nonce}) _parseAndValidateHeader(
    Uint8List headerBytes,
  ) {
    final BackupMetadata metadata;
    try {
      final decoded = jsonDecode(utf8.decode(headerBytes));
      if (decoded is! Map<String, dynamic>) {
        throw const BackupRestoreException(
          BackupErrorCode.invalidBackupFormat,
          'Struktur header JSON cadangan tidak valid.',
        );
      }
      metadata = BackupMetadata.fromJson(decoded);
    } on BackupRestoreException {
      rethrow;
    } catch (e) {
      throw BackupRestoreException(
        BackupErrorCode.invalidBackupFormat,
        'Gagal membaca header cadangan karena format metadata tidak valid.',
        e,
      );
    }

    if (metadata.formatVersion != kFormatVersion ||
        metadata.kdf != kKdfAlgorithm ||
        metadata.cipher != kCipherAlgorithm ||
        metadata.kdfIterations < kMinKdfIterations ||
        metadata.kdfIterations > kMaxKdfIterations ||
        metadata.schemaVersion != 3 ||
        metadata.journalCount < 0 ||
        metadata.walletCount < 0 ||
        metadata.transactionCount < 0 ||
        !_sha256HexRegex.hasMatch(metadata.payloadSha256)) {
      throw const BackupRestoreException(
        BackupErrorCode.invalidBackupFormat,
        'Versi format, parameter KDF, algoritma, atau metadata skema cadangan tidak valid/didukung.',
      );
    }

    final List<int> salt;
    final List<int> nonce;
    try {
      salt = base64Decode(metadata.saltB64);
      nonce = base64Decode(metadata.nonceB64);
    } catch (e) {
      throw BackupRestoreException(
        BackupErrorCode.invalidBackupFormat,
        'Parameter salt/nonce cadangan rusak.',
        e,
      );
    }
    if (salt.length != kSaltLength || nonce.length != kNonceLength) {
      throw const BackupRestoreException(
        BackupErrorCode.invalidBackupFormat,
        'Panjang salt atau nonce cadangan tidak valid.',
      );
    }

    return (metadata: metadata, salt: salt, nonce: nonce);
  }

  Future<({BackupMetadata metadata, Uint8List sqliteBytes})> decryptBackupBytes({
    required Uint8List encryptedBytes,
    required String passphrase,
  }) async {
    validatePassphrase(passphrase);

    final magicBytes = utf8.encode(kMagic);
    if (encryptedBytes.length < kMinBackupFileBytes ||
        encryptedBytes.length > kMaxBackupFileBytes) {
      throw const BackupRestoreException(
        BackupErrorCode.invalidBackupFormat,
        'Ukuran file cadangan tidak valid, terlalu kecil, atau melebihi batas aman.',
      );
    }

    for (int i = 0; i < magicBytes.length; i++) {
      if (encryptedBytes[i] != magicBytes[i]) {
        throw const BackupRestoreException(
          BackupErrorCode.invalidBackupFormat,
          'Header file bukan cadangan terenkripsi RINARI yang valid.',
        );
      }
    }

    final lenOffset = magicBytes.length;
    final headerLen = ByteData.sublistView(
      encryptedBytes,
      lenOffset,
      lenOffset + 4,
    ).getUint32(0, Endian.big);

    final prefixLen = lenOffset + 4;
    final maxAllowedHeader = encryptedBytes.length - prefixLen - kMacLength - 1;
    if (headerLen <= 0 ||
        headerLen > kMaxHeaderLength ||
        headerLen > maxAllowedHeader) {
      throw const BackupRestoreException(
        BackupErrorCode.invalidBackupFormat,
        'Panjang header cadangan tidak valid atau terpotong.',
      );
    }

    final payloadOffset = prefixLen + headerLen;
    final headerBytes = encryptedBytes.sublist(prefixLen, payloadOffset);
    final parsedHeader = _parseAndValidateHeader(headerBytes);
    final metadata = parsedHeader.metadata;
    final salt = parsedHeader.salt;
    final nonce = parsedHeader.nonce;

    final aadBytes = encryptedBytes.sublist(0, payloadOffset);
    final cipherText = encryptedBytes.sublist(
      payloadOffset,
      encryptedBytes.length - kMacLength,
    );
    final macBytes = encryptedBytes.sublist(encryptedBytes.length - kMacLength);

    final secretKey = await _deriveKey(
      passphrase: passphrase,
      salt: salt,
      iterations: metadata.kdfIterations,
    );

    final aesGcm = AesGcm.with256bits();
    final List<int> plainList;
    try {
      plainList = await aesGcm.decrypt(
        SecretBox(cipherText, nonce: nonce, mac: Mac(macBytes)),
        secretKey: secretKey,
        aad: aadBytes,
      );
    } catch (e) {
      throw BackupRestoreException(
        BackupErrorCode.decryptionOrTamperFailed,
        'Passphrase salah atau file cadangan telah dimodifikasi/rusak.',
        e,
      );
    }

    final plainBytes = Uint8List.fromList(plainList);
    final actualSha = await computeSha256Hex(plainBytes);
    if (!_constantTimeAsciiEquals(actualSha, metadata.payloadSha256)) {
      throw const BackupRestoreException(
        BackupErrorCode.checksumMismatch,
        'Checksum SHA-256 payload SQLite tidak cocok; data cadangan mungkin rusak.',
      );
    }

    return (metadata: metadata, sqliteBytes: plainBytes);
  }

  Future<String> computeSha256Hex(List<int> bytes) async {
    final digest = await Sha256().hash(bytes);
    return digest.bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  Future<SecretKey> _deriveKey({
    required String passphrase,
    required List<int> salt,
    required int iterations,
  }) async {
    final secretBytes = Uint8List.fromList(utf8.encode(passphrase));
    final saltCopy = Uint8List.fromList(salt);
    final derivedBytes = await Isolate.run(() async {
      final pbkdf2 = Pbkdf2(
        macAlgorithm: Hmac.sha256(),
        iterations: iterations,
        bits: 256,
      );
      final key = await pbkdf2.deriveKey(
        secretKey: SecretKey(secretBytes),
        nonce: saltCopy,
      );
      return Uint8List.fromList(await key.extractBytes());
    });
    return SecretKey(derivedBytes);
  }

  Uint8List _randomBytes(int length) {
    final bytes = Uint8List(length);
    for (int i = 0; i < length; i++) {
      bytes[i] = _secureRandom.nextInt(256);
    }
    return bytes;
  }

  static void _assertSqliteMagic(Uint8List bytes) {
    final magic = utf8.encode(kSqliteMagicPrefix);
    if (bytes.length < magic.length) {
      throw const BackupRestoreException(
        BackupErrorCode.invalidSqlitePayload,
        'Payload cadangan terlalu pendek untuk berkas SQLite.',
      );
    }
    for (int i = 0; i < magic.length; i++) {
      if (bytes[i] != magic[i]) {
        throw const BackupRestoreException(
          BackupErrorCode.invalidSqlitePayload,
          'Payload hasil dekripsi bukan file basis data SQLite 3 yang valid.',
        );
      }
    }
  }

  _SqliteValidationCounts _validateRawSqliteFile(
    File sqliteFile, {
    bool allowWalReplay = false,
  }) {
    final raw_sqlite.Database db;
    try {
      db = raw_sqlite.sqlite3.open(
        sqliteFile.path,
        mode: allowWalReplay
            ? raw_sqlite.OpenMode.readWrite
            : raw_sqlite.OpenMode.readOnly,
      );
    } catch (e) {
      throw BackupRestoreException(
        BackupErrorCode.invalidSqlitePayload,
        'Gagal membuka file basis data SQLite untuk validasi integritas.',
        e,
      );
    }

    try {
      if (allowWalReplay) {
        db.select('PRAGMA wal_checkpoint(TRUNCATE);');
      }
      db.execute('PRAGMA foreign_keys = ON;');

      final userVersionRows = db.select('PRAGMA user_version;');
      final userVersion = (userVersionRows.first.values.first as int?) ?? 0;
      if (userVersion != 3) {
        throw BackupRestoreException(
          BackupErrorCode.invalidSqlitePayload,
          'Versi skema SQLite tidak sesuai: diharapkan 3, ditemukan $userVersion.',
        );
      }

      final integrityRows = db.select('PRAGMA integrity_check;');
      final integrityResults =
          integrityRows.map((r) => r.values.first?.toString() ?? '').toList();
      if (integrityResults.length != 1 || integrityResults.first.toLowerCase() != 'ok') {
        throw BackupRestoreException(
          BackupErrorCode.invalidSqlitePayload,
          'PRAGMA integrity_check gagal: ${integrityResults.join("; ")}',
        );
      }

      final fkRows = db.select('PRAGMA foreign_key_check;');
      if (fkRows.isNotEmpty) {
        throw BackupRestoreException(
          BackupErrorCode.invalidSqlitePayload,
          'PRAGMA foreign_key_check menemukan ${fkRows.length} pelanggaran relasi.',
        );
      }

      final tableRows = db.select("SELECT name FROM sqlite_master WHERE type='table';");
      final tableNames = tableRows.map((r) => r['name'] as String).toSet();
      final missingTables = _expectedTables.difference(tableNames);
      if (missingTables.isNotEmpty) {
        throw BackupRestoreException(
          BackupErrorCode.invalidSqlitePayload,
          'Tabel wajib tidak lengkap pada cadangan: ${missingTables.join(", ")}',
        );
      }

      final triggerRows = db.select("SELECT name FROM sqlite_master WHERE type='trigger';");
      final triggerNames = triggerRows.map((r) => r['name'] as String).toSet();
      final missingTriggers = RinariRepositories.mandatoryTriggers.difference(triggerNames);
      if (missingTriggers.isNotEmpty) {
        throw BackupRestoreException(
          BackupErrorCode.invalidSqlitePayload,
          'Trigger integritas basis data hilang: ${missingTriggers.join(", ")}',
        );
      }

      final journalCount = (db
              .select('SELECT COUNT(*) AS c FROM journal_contexts WHERE is_archived = 0;')
              .first['c'] as int?) ??
          0;
      final walletCount = (db
              .select('SELECT COUNT(*) AS c FROM wallets WHERE is_archived = 0;')
              .first['c'] as int?) ??
          0;
      final transactionCount = (db
              .select('SELECT COUNT(*) AS c FROM transactions WHERE is_deleted = 0;')
              .first['c'] as int?) ??
          0;

      return _SqliteValidationCounts(
        schemaVersion: userVersion,
        journalCount: journalCount,
        walletCount: walletCount,
        transactionCount: transactionCount,
      );
    } finally {
      db.dispose();
    }
  }

  static void _deleteSidecarFiles(File dbFile) {
    for (final suffix in const ['-wal', '-shm', '-journal']) {
      final f = File('${dbFile.path}$suffix');
      if (f.existsSync()) {
        try {
          f.deleteSync();
        } catch (_) {}
      }
    }
  }

  static bool _constantTimeAsciiEquals(String a, String b) {
    if (a.length != b.length) return false;
    int diff = 0;
    for (int i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}
