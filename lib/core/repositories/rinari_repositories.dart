// ============================================================================
// RINARI REPOSITORIES BARREL EXPORT & DEPENDENCY CONTAINER (Step 3.4)
// Repository interfaces, Drift implementations, model mappers, and container
// ============================================================================

import 'package:drift/drift.dart';
import '../database/rinari_database.dart';

import 'interfaces/category_repository.dart';
import 'interfaces/journal_repository.dart';
import 'interfaces/wallet_repository.dart';
import 'interfaces/transaction_repository.dart';
import 'interfaces/exchange_rate_repository.dart';
import 'interfaces/quarantine_repository.dart';
import 'interfaces/audit_repository.dart';

import 'implementations/drift_category_repository.dart';
import 'implementations/drift_journal_repository.dart';
import 'implementations/drift_wallet_repository.dart';
import 'implementations/drift_transaction_repository.dart';
import 'implementations/drift_exchange_rate_repository.dart';
import 'implementations/drift_quarantine_repository.dart';
import 'implementations/drift_audit_repository.dart';

// Models
export '../models/category_item.dart';
export '../models/journal_context.dart';
export '../models/transaction_item.dart';
export '../models/wallet.dart';
export '../models/exchange_rate.dart';
export '../models/quarantined_transaction.dart';
export '../models/audit_event.dart';

// Mappers
export 'mappers/icon_codec.dart';
export 'mappers/category_mapper.dart';
export 'mappers/journal_mapper.dart';
export 'mappers/wallet_mapper.dart';
export 'mappers/transaction_mapper.dart';
export 'mappers/exchange_rate_mapper.dart';
export 'mappers/quarantine_mapper.dart';
export 'mappers/audit_mapper.dart';

// Interfaces
export 'interfaces/category_repository.dart';
export 'interfaces/journal_repository.dart';
export 'interfaces/wallet_repository.dart';
export 'interfaces/transaction_repository.dart';
export 'interfaces/exchange_rate_repository.dart';
export 'interfaces/quarantine_repository.dart';
export 'interfaces/audit_repository.dart';

// Implementations
export 'implementations/drift_category_repository.dart';
export 'implementations/drift_journal_repository.dart';
export 'implementations/drift_wallet_repository.dart';
export 'implementations/drift_transaction_repository.dart';
export 'implementations/drift_exchange_rate_repository.dart';
export 'implementations/drift_quarantine_repository.dart';
export 'implementations/drift_audit_repository.dart';

/// Centralized dependency container providing access to all 7 repositories
/// backed by a single consistent [RinariDatabase] instance.
class RinariRepositories {
  final RinariDatabase db;
  final bool _ownsDatabase;
  bool _isDisposed = false;

  final TransactionRepository transactions;
  final WalletRepository wallets;
  final JournalRepository journals;
  final CategoryRepository categories;
  final ExchangeRateRepository exchangeRates;
  final QuarantineRepository quarantine;
  final AuditRepository audit;

  RinariRepositories({
    required this.db,
    TransactionRepository? transactions,
    WalletRepository? wallets,
    JournalRepository? journals,
    CategoryRepository? categories,
    ExchangeRateRepository? exchangeRates,
    QuarantineRepository? quarantine,
    AuditRepository? audit,
    bool ownsDatabase = false,
  })  : _ownsDatabase = ownsDatabase,
        transactions = transactions ?? DriftTransactionRepository(db),
        wallets = wallets ?? DriftWalletRepository(db),
        journals = journals ?? DriftJournalRepository(db),
        categories = categories ?? DriftCategoryRepository(db),
        exchangeRates = exchangeRates ?? DriftExchangeRateRepository(db),
        quarantine = quarantine ?? DriftQuarantineRepository(db),
        audit = audit ?? DriftAuditRepository(db);

  /// List of 39 official mandatory triggers specified in Step 2.31, Step 3.3, and Step 3.5.6.
  static const Set<String> mandatoryTriggers = {
    // Group A: Transaction Financial Integrity (9)
    'trg_validate_tx_category_type_insert',
    'trg_validate_tx_category_type_update',
    'trg_validate_tx_currency_wallet_insert',
    'trg_validate_tx_currency_wallet_update',
    'trg_validate_reversal_insert',
    'trg_apply_reversal_atomic',
    'trg_block_system_adjustment_mutation',
    'trg_block_tx_physical_delete',
    'trg_block_tx_class_mutation',
    // Group B: Master Entity Protection & Lifecycle (11)
    'trg_block_category_type_change',
    'trg_protect_wallet_integrity',
    'trg_wallet_audit_insert',
    'trg_wallet_audit_update',
    'trg_journal_audit_insert',
    'trg_journal_audit_update',
    'trg_category_audit_insert',
    'trg_category_audit_update',
    'trg_exchange_rate_audit_insert',
    'trg_block_exchange_rate_update',
    'trg_block_exchange_rate_delete',
    // Group C: Audit Ledger Immutability (4)
    'trg_audit_tx_insert',
    'trg_audit_tx_update',
    'trg_block_audit_events_update',
    'trg_block_audit_events_delete',
    // Group D: Quarantine Protocol (5)
    'trg_quarantine_validate_insert',
    'trg_quarantine_enforce_lifecycle',
    'trg_quarantine_audit_insert',
    'trg_quarantine_audit_lifecycle',
    'trg_block_quarantine_physical_delete',
    // Group E: Multi-Device Sync Guard (1)
    'trg_enforce_tx_sync_status_pending',
    // Group F: Multi-Journal Isolation Guard (9)
    'trg_validate_wallet_journal_insert',
    'trg_validate_wallet_journal_update',
    'trg_validate_category_journal_insert',
    'trg_validate_category_journal_update',
    'trg_validate_tx_wallet_journal_insert',
    'trg_validate_tx_wallet_journal_update',
    'trg_validate_tx_category_journal_insert',
    'trg_validate_tx_category_journal_update',
    'trg_block_journal_delete_with_entities',
  };

  /// Asynchronous factory creating [RinariRepositories] with an internally managed [RinariDatabase],
  /// or wrapping an externally provided database.
  /// Guarantees that if instantiation fails:
  /// - An internally created database is safely closed and awaited before rethrowing.
  /// - An externally provided database is NEVER closed, preserving external ownership.
  static Future<RinariRepositories> createAsync({
    QueryExecutor? executor,
    RinariDatabase? database,
    RinariRepositories Function(RinariDatabase db)? repositoryFactory,
  }) async {
    if (executor != null && database != null) {
      throw ArgumentError(
        'Cannot provide both executor and database to createAsync',
      );
    }

    final isInternal = database == null;
    final db = database ?? RinariDatabase(executor);

    try {
      if (repositoryFactory != null) {
        return repositoryFactory(db);
      }

      return RinariRepositories(
        db: db,
        ownsDatabase: isInternal,
      );
    } catch (_) {
      if (isInternal) {
        await db.close();
      }
      rethrow;
    }
  }

  /// Synchronous factory creating [RinariRepositories] with an internally managed [RinariDatabase].
  /// Note: Prefer [createAsync] for production asynchronous initialization to guarantee awaited database closure upon failure.
  factory RinariRepositories.create({QueryExecutor? executor}) {
    final database = RinariDatabase(executor);
    try {
      return RinariRepositories(db: database, ownsDatabase: true);
    } catch (_) {
      database.close().ignore();
      rethrow;
    }
  }

  /// Factory wrapping an externally provided [RinariDatabase] instance.
  factory RinariRepositories.fromDatabase(RinariDatabase db) {
    return RinariRepositories(db: db, ownsDatabase: false);
  }

  /// Whether this container owns the lifecycle of [db].
  bool get ownsDatabase => _ownsDatabase;

  /// Whether this container has already been disposed.
  bool get isDisposed => _isDisposed;

  Future<void>? _disposeFuture;

  /// Safely closes the database if this container owns it.
  /// Fully idempotent and prevents false completion when called concurrently.
  Future<void> dispose() async {
    if (_disposeFuture != null) {
      return _disposeFuture!;
    }
    if (_isDisposed) return;
    _isDisposed = true;
    _disposeFuture = _performDispose();
    return _disposeFuture!;
  }

  Future<void> _performDispose() async {
    try {
      if (_ownsDatabase) {
        await db.close();
      }
    } finally {
      _disposeFuture = null;
    }
  }

  /// Explicitly validates that the underlying database conforms to schema version 3:
  /// - PRAGMA user_version == 3
  /// - PRAGMA foreign_keys == 1
  /// - All 7 domain tables exist
  /// - All 39 mandatory triggers are registered in sqlite_master
  Future<void> validateSchema() async {
    // 1. Verify schema version
    final uvRow = await db.customSelect('PRAGMA user_version;').getSingle();
    final userVersion = uvRow.data.values.first as int;
    if (userVersion != 3) {
      throw StateError('Schema version mismatch: expected 3, got $userVersion');
    }

    // 2. Verify PRAGMA foreign_keys
    final fkRow = await db.customSelect('PRAGMA foreign_keys;').getSingle();
    final fkEnabled = fkRow.data.values.first;
    if (fkEnabled != 1) {
      throw StateError('Foreign keys pragma is not enabled');
    }

    // 3. Verify all 7 core tables exist
    final tables = await db.customSelect("SELECT name FROM sqlite_master WHERE type='table';").get();
    final tableNames = tables.map((r) => r.read<String>('name')).toSet();
    const expectedTables = {
      'categories',
      'journal_contexts',
      'wallets',
      'transactions',
      'exchange_rates',
      'quarantined_transactions',
      'audit_events',
    };
    for (final expected in expectedTables) {
      if (!tableNames.contains(expected)) {
        throw StateError('Missing table in schema V2: $expected');
      }
    }

    // 4. Verify all 30 mandatory triggers exist by exact identity
    final trigRows = await db.customSelect("SELECT name FROM sqlite_master WHERE type='trigger';").get();
    final installedTriggers = trigRows.map((r) => r.read<String>('name')).toSet();
    final missingTriggers = mandatoryTriggers.difference(installedTriggers);
    if (missingTriggers.isNotEmpty) {
      throw StateError('Missing mandatory database trigger(s): ${missingTriggers.join(', ')}');
    }
  }
}
