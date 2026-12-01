import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'rinari_triggers.dart';

part 'rinari_database.g.dart';

// ============================================================================
// 1. TABEL KONTEKS JURNAL (journal_contexts)
// ============================================================================
@DataClassName('JournalContextEntry')
class JournalContextEntries extends Table {
  @override
  String get tableName => 'journal_contexts';

  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get iconCode => text().named('icon_code').withDefault(const Constant('book'))();
  IntColumn get colorValue => integer().named('color_value').withDefault(const Constant(4282548848))();
  IntColumn get isDefault => integer().named('is_default').withDefault(const Constant(0))();
  IntColumn get isArchived => integer().named('is_archived').withDefault(const Constant(0))();
  IntColumn get archivedAt => integer().named('archived_at').nullable()();
  IntColumn get createdAt => integer().named('created_at')();
  IntColumn get updatedAt => integer().named('updated_at')();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'CONSTRAINT chk_journal_id_nonempty CHECK (length(trim(id)) > 0)',
    'CONSTRAINT chk_journal_name_nonempty CHECK (length(trim(name)) > 0)',
    'CONSTRAINT chk_journal_is_default CHECK (is_default IN (0, 1))',
    'CONSTRAINT chk_journal_is_archived CHECK (is_archived IN (0, 1))',
    'CONSTRAINT chk_journal_archive_consistency CHECK ((is_archived = 0 AND archived_at IS NULL) OR (is_archived = 1 AND archived_at IS NOT NULL AND archived_at >= created_at))',
    'CONSTRAINT chk_journal_created_at_epoch CHECK (typeof(created_at) = \'integer\' AND created_at >= 1704067200000 AND created_at <= 2524608000000)',
    'CONSTRAINT chk_journal_updated_at_epoch CHECK (typeof(updated_at) = \'integer\' AND updated_at >= created_at AND updated_at <= 2524608000000)',
  ];
}

// ============================================================================
// 2. TABEL KATEGORI (categories)
// ============================================================================
@DataClassName('CategoryEntry')
class CategoryEntries extends Table {
  @override
  String get tableName => 'categories';

  TextColumn get id => text()();
  TextColumn get journalId => text().named('journal_id')();
  TextColumn get name => text()();
  TextColumn get type => text()(); // 'INCOME', 'EXPENSE', 'NOTE'
  TextColumn get iconCode => text().named('icon_code').withDefault(const Constant('category'))();
  IntColumn get colorValue => integer().named('color_value').withDefault(const Constant(4282548848))();
  IntColumn get isDefault => integer().named('is_default').withDefault(const Constant(0))();
  IntColumn get createdAt => integer().named('created_at')();
  IntColumn get updatedAt => integer().named('updated_at')();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'FOREIGN KEY (journal_id) REFERENCES journal_contexts(id) ON DELETE RESTRICT',
    'CONSTRAINT chk_cat_id_nonempty CHECK (length(trim(id)) > 0)',
    'CONSTRAINT chk_cat_journal_id_nonempty CHECK (length(trim(journal_id)) > 0)',
    'CONSTRAINT chk_cat_name_nonempty CHECK (length(trim(name)) > 0)',
    'CONSTRAINT chk_cat_type CHECK (type IN (\'INCOME\', \'EXPENSE\', \'NOTE\'))',
    'CONSTRAINT chk_cat_is_default CHECK (is_default IN (0, 1))',
    'CONSTRAINT chk_cat_created_at_epoch CHECK (typeof(created_at) = \'integer\' AND created_at >= 1704067200000 AND created_at <= 2524608000000)',
    'CONSTRAINT chk_cat_updated_at_epoch CHECK (typeof(updated_at) = \'integer\' AND updated_at >= created_at AND updated_at <= 2524608000000)',
  ];
}

// ============================================================================
// 3. TABEL DOMPET BERSAMA (wallets)
// ============================================================================
@DataClassName('WalletEntry')
class WalletEntries extends Table {
  @override
  String get tableName => 'wallets';

  TextColumn get id => text()();
  TextColumn get journalId => text().named('journal_id')();
  TextColumn get name => text()();
  TextColumn get type => text()(); // 'CASH', 'BANK', 'EWALLET', 'SAVINGS'
  TextColumn get currencyCode => text().named('currency_code')();
  IntColumn get initialBalance => integer().named('initial_balance').withDefault(const Constant(0))();
  TextColumn get iconCode => text().named('icon_code').withDefault(const Constant('account_balance_wallet'))();
  IntColumn get colorValue => integer().named('color_value').withDefault(const Constant(4282548848))();
  TextColumn get reconciliationStatus => text().named('reconciliation_status').withDefault(const Constant('RESOLVED'))();
  IntColumn get isArchived => integer().named('is_archived').withDefault(const Constant(0))();
  IntColumn get archivedAt => integer().named('archived_at').nullable()();
  IntColumn get createdAt => integer().named('created_at')();
  IntColumn get updatedAt => integer().named('updated_at')();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'FOREIGN KEY (journal_id) REFERENCES journal_contexts(id) ON DELETE RESTRICT',
    'CONSTRAINT chk_wallet_id_nonempty CHECK (length(trim(id)) > 0)',
    'CONSTRAINT chk_wallet_journal_id_nonempty CHECK (length(trim(journal_id)) > 0)',
    'CONSTRAINT chk_wallet_name_nonempty CHECK (length(trim(name)) > 0)',
    'CONSTRAINT chk_wallet_type CHECK (type IN (\'CASH\', \'BANK\', \'EWALLET\', \'SAVINGS\'))',
    'CONSTRAINT chk_wallet_currency CHECK (length(currency_code) = 3 AND currency_code = upper(currency_code))',
    'CONSTRAINT chk_wallet_balance_type CHECK (typeof(initial_balance) = \'integer\')',
    'CONSTRAINT chk_wallet_reconciliation_status CHECK (reconciliation_status IN (\'RESOLVED\', \'PENDING_USER_RESOLUTION\'))',
    'CONSTRAINT chk_wallet_is_archived CHECK (is_archived IN (0, 1))',
    'CONSTRAINT chk_wallet_archive_consistency CHECK ((is_archived = 0 AND archived_at IS NULL) OR (is_archived = 1 AND archived_at IS NOT NULL AND archived_at >= created_at))',
    'CONSTRAINT chk_wallet_created_at_epoch CHECK (typeof(created_at) = \'integer\' AND created_at >= 1704067200000 AND created_at <= 2524608000000)',
    'CONSTRAINT chk_wallet_updated_at_epoch CHECK (typeof(updated_at) = \'integer\' AND updated_at >= created_at AND updated_at <= 2524608000000)',
  ];
}

// ============================================================================
// 4. TABEL KURS MATA UANG (exchange_rates)
// ============================================================================
@DataClassName('ExchangeRateEntry')
class ExchangeRateEntries extends Table {
  @override
  String get tableName => 'exchange_rates';

  TextColumn get id => text()();
  TextColumn get baseCurrency => text().named('base_currency')();
  TextColumn get targetCurrency => text().named('target_currency')();
  IntColumn get rateScaled => integer().named('rate_scaled')();
  IntColumn get effectiveDate => integer().named('effective_date')();
  IntColumn get createdAt => integer().named('created_at')();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'CONSTRAINT chk_rate_base_currency CHECK (length(base_currency) = 3 AND base_currency = upper(base_currency))',
    'CONSTRAINT chk_rate_target_currency CHECK (length(target_currency) = 3 AND target_currency = upper(target_currency))',
    'CONSTRAINT chk_rate_currencies_distinct CHECK (base_currency != target_currency)',
    'CONSTRAINT chk_rate_scaled_val CHECK (typeof(rate_scaled) = \'integer\' AND rate_scaled > 0)',
    'CONSTRAINT chk_rate_effective_date_epoch CHECK (typeof(effective_date) = \'integer\' AND effective_date >= 1704067200000 AND effective_date <= 2524608000000)',
    'CONSTRAINT chk_rate_created_at_epoch CHECK (typeof(created_at) = \'integer\' AND created_at >= 1704067200000 AND created_at <= 2524608000000)',
  ];
}

// ============================================================================
// 5. TABEL TRANSAKSI UTAMA (transactions)
// ============================================================================
@DataClassName('TransactionEntry')
class TransactionEntries extends Table {
  @override
  String get tableName => 'transactions';

  TextColumn get id => text()();
  TextColumn get walletId => text().named('wallet_id').nullable()();
  TextColumn get journalId => text().named('journal_id')();
  TextColumn get categoryId => text().named('category_id').nullable()();
  TextColumn get type => text()(); // 'INCOME', 'EXPENSE', 'NOTE'
  IntColumn get amount => integer()();
  IntColumn get convertedAmount => integer().named('converted_amount')();
  TextColumn get originalCurrencyCode => text().named('original_currency_code')();
  TextColumn get convertedCurrencyCode => text().named('converted_currency_code')();
  IntColumn get exchangeRateScaled => integer().named('exchange_rate_scaled')();
  IntColumn get timestamp => integer()();
  TextColumn get timezoneName => text().named('timezone_name').withDefault(const Constant('Asia/Jakarta'))();
  IntColumn get timezoneOffsetMinutes => integer().named('timezone_offset_minutes').withDefault(const Constant(420))();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get rawInputText => text().named('raw_input_text').nullable()();
  TextColumn get syncStatus => text().named('sync_status').withDefault(const Constant('PENDING'))();
  IntColumn get isNote => integer().named('is_note').withDefault(const Constant(0))();
  IntColumn get isSystemAdjustment => integer().named('is_system_adjustment').withDefault(const Constant(0))();
  IntColumn get isReversal => integer().named('is_reversal').withDefault(const Constant(0))();
  TextColumn get reversalOfTransactionId => text().named('reversal_of_transaction_id').nullable()();
  IntColumn get isReversed => integer().named('is_reversed').withDefault(const Constant(0))();
  IntColumn get isDeleted => integer().named('is_deleted').withDefault(const Constant(0))();
  IntColumn get deletedAt => integer().named('deleted_at').nullable()();
  IntColumn get createdAt => integer().named('created_at')();
  IntColumn get updatedAt => integer().named('updated_at')();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'FOREIGN KEY (wallet_id) REFERENCES wallets(id) ON DELETE RESTRICT',
    'FOREIGN KEY (journal_id) REFERENCES journal_contexts(id) ON DELETE RESTRICT',
    'FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE RESTRICT',
    'FOREIGN KEY (reversal_of_transaction_id) REFERENCES transactions(id) ON DELETE RESTRICT',
    'CONSTRAINT chk_tx_type CHECK (type IN (\'INCOME\', \'EXPENSE\', \'NOTE\'))',
    'CONSTRAINT chk_tx_orig_currency CHECK (length(original_currency_code) = 3 AND original_currency_code = upper(original_currency_code))',
    'CONSTRAINT chk_tx_conv_currency CHECK (length(converted_currency_code) = 3 AND converted_currency_code = upper(converted_currency_code))',
    'CONSTRAINT chk_tx_sync_status CHECK (sync_status IN (\'PENDING\', \'SYNCED\'))',
    'CONSTRAINT chk_tx_is_note CHECK (is_note IN (0, 1))',
    'CONSTRAINT chk_tx_is_system_adj CHECK (is_system_adjustment IN (0, 1))',
    'CONSTRAINT chk_tx_is_reversal CHECK (is_reversal IN (0, 1))',
    'CONSTRAINT chk_tx_is_reversed CHECK (is_reversed IN (0, 1))',
    'CONSTRAINT chk_tx_is_deleted CHECK (is_deleted IN (0, 1))',
    'CONSTRAINT chk_tx_amount_type CHECK (typeof(amount) = \'integer\')',
    'CONSTRAINT chk_tx_converted_amount_type CHECK (typeof(converted_amount) = \'integer\')',
    'CONSTRAINT chk_tx_rate_scaled_type CHECK (typeof(exchange_rate_scaled) = \'integer\')',
    'CONSTRAINT chk_tx_timestamp_type CHECK (typeof(timestamp) = \'integer\')',
    'CONSTRAINT chk_tx_created_at_type CHECK (typeof(created_at) = \'integer\')',
    'CONSTRAINT chk_tx_updated_at_type CHECK (typeof(updated_at) = \'integer\')',
    'CONSTRAINT chk_tx_category_wallet_nullability CHECK ((type = \'NOTE\' AND is_note = 1 AND amount = 0 AND converted_amount = 0 AND exchange_rate_scaled = 100000000) OR (type IN (\'INCOME\', \'EXPENSE\') AND is_note = 0 AND wallet_id IS NOT NULL AND category_id IS NOT NULL AND amount > 0 AND converted_amount > 0 AND exchange_rate_scaled > 0))',
    'CONSTRAINT chk_tx_note_currency_contract CHECK ((is_note = 0) OR (is_note = 1 AND type = \'NOTE\' AND amount = 0 AND converted_amount = 0 AND exchange_rate_scaled = 100000000 AND original_currency_code = converted_currency_code))',
    'CONSTRAINT chk_tx_identical_currency_rate CHECK ((original_currency_code != converted_currency_code) OR (original_currency_code = converted_currency_code AND exchange_rate_scaled = 100000000 AND amount = converted_amount))',
    'CONSTRAINT chk_tx_flags_integrity CHECK ((is_system_adjustment = 0 AND is_reversal = 0 AND reversal_of_transaction_id IS NULL AND is_reversed = 0) OR (is_system_adjustment = 1 AND is_reversal = 0 AND reversal_of_transaction_id IS NULL AND is_note = 0 AND is_reversed = 0) OR (is_system_adjustment = 1 AND is_reversal = 0 AND reversal_of_transaction_id IS NULL AND is_note = 0 AND is_reversed = 1) OR (is_system_adjustment = 0 AND is_reversal = 1 AND reversal_of_transaction_id IS NOT NULL AND is_note = 0 AND is_reversed = 0))',
    'CONSTRAINT chk_tx_soft_delete_consistency CHECK ((is_deleted = 0 AND deleted_at IS NULL) OR (is_deleted = 1 AND deleted_at IS NOT NULL AND deleted_at >= created_at))',
    'CONSTRAINT chk_tx_timestamp_epoch CHECK (timestamp >= 1704067200000 AND timestamp <= 2524608000000)',
    'CONSTRAINT chk_tx_created_at_epoch CHECK (created_at >= 1704067200000 AND created_at <= 2524608000000)',
    'CONSTRAINT chk_tx_updated_at_epoch CHECK (updated_at >= created_at AND updated_at <= 2524608000000)',
    'CONSTRAINT chk_tx_timezone_offset_bounds CHECK (timezone_offset_minutes >= -720 AND timezone_offset_minutes <= 840)',
  ];
}

// ============================================================================
// 6. TABEL KARANTINA DATA HISTORIS (quarantined_transactions)
// ============================================================================
@DataClassName('QuarantinedTransactionEntry')
class QuarantinedTransactionEntries extends Table {
  @override
  String get tableName => 'quarantined_transactions';

  TextColumn get id => text()();
  TextColumn get legacyTransactionId => text().named('legacy_transaction_id')();
  TextColumn get walletId => text().named('wallet_id').nullable()();
  TextColumn get journalId => text().named('journal_id')();
  TextColumn get categoryId => text().named('category_id').nullable()();
  TextColumn get type => text()(); // 'INCOME', 'EXPENSE', 'NOTE'
  IntColumn get amount => integer()();
  TextColumn get originalCurrencyCode => text().named('original_currency_code')();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get rawInputText => text().named('raw_input_text').nullable()();
  TextColumn get quarantineReason => text().named('quarantine_reason')();
  IntColumn get quarantinedAt => integer().named('quarantined_at')();
  TextColumn get status => text().withDefault(const Constant('QUARANTINED'))();
  TextColumn get resolvedTransactionId => text().named('resolved_transaction_id').nullable()();
  TextColumn get resolvedBy => text().named('resolved_by').nullable()();
  IntColumn get resolvedAt => integer().named('resolved_at').nullable()();
  IntColumn get resolvedTimestamp => integer().named('resolved_timestamp').nullable()();
  TextColumn get resolvedTimezoneName => text().named('resolved_timezone_name').nullable()();
  IntColumn get resolvedTimezoneOffsetMinutes => integer().named('resolved_timezone_offset_minutes').nullable()();
  IntColumn get resolvedConvertedAmount => integer().named('resolved_converted_amount').nullable()();
  IntColumn get resolvedExchangeRateScaled => integer().named('resolved_exchange_rate_scaled').nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'FOREIGN KEY (wallet_id) REFERENCES wallets(id) ON DELETE RESTRICT',
    'FOREIGN KEY (journal_id) REFERENCES journal_contexts(id) ON DELETE RESTRICT',
    'FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE RESTRICT',
    'FOREIGN KEY (resolved_transaction_id) REFERENCES transactions(id) ON DELETE RESTRICT',
    'CONSTRAINT chk_quarantine_type CHECK (type IN (\'INCOME\', \'EXPENSE\', \'NOTE\'))',
    'CONSTRAINT chk_quarantine_amount CHECK (typeof(amount) = \'integer\' AND amount >= 0)',
    'CONSTRAINT chk_quarantine_currency CHECK (length(original_currency_code) = 3 AND original_currency_code = upper(original_currency_code))',
    'CONSTRAINT chk_quarantine_status CHECK (status IN (\'QUARANTINED\', \'RECOVERED\', \'DISCARDED\'))',
    'CONSTRAINT chk_quarantine_created_at_epoch CHECK (typeof(quarantined_at) = \'integer\' AND quarantined_at >= 1704067200000 AND quarantined_at <= 2524608000000)',
    'CONSTRAINT chk_quarantine_lifecycle_state CHECK ((status = \'QUARANTINED\' AND resolved_transaction_id IS NULL AND resolved_by IS NULL AND resolved_at IS NULL AND resolved_timestamp IS NULL AND resolved_timezone_name IS NULL AND resolved_timezone_offset_minutes IS NULL AND resolved_converted_amount IS NULL AND resolved_exchange_rate_scaled IS NULL) OR (status = \'RECOVERED\' AND resolved_transaction_id IS NOT NULL AND resolved_by IS NOT NULL AND length(trim(resolved_by)) > 0 AND resolved_at IS NOT NULL AND resolved_at >= quarantined_at AND resolved_timestamp IS NOT NULL AND resolved_timezone_name IS NOT NULL AND resolved_timezone_offset_minutes IS NOT NULL AND resolved_converted_amount IS NOT NULL AND resolved_converted_amount >= 0 AND resolved_exchange_rate_scaled IS NOT NULL AND resolved_exchange_rate_scaled > 0) OR (status = \'DISCARDED\' AND resolved_transaction_id IS NULL AND resolved_by IS NOT NULL AND length(trim(resolved_by)) > 0 AND resolved_at IS NOT NULL AND resolved_at >= quarantined_at AND resolved_timestamp IS NULL AND resolved_timezone_name IS NULL AND resolved_timezone_offset_minutes IS NULL AND resolved_converted_amount IS NULL AND resolved_exchange_rate_scaled IS NULL))',
  ];
}

// ============================================================================
// 7. TABEL AUDIT LEDGER APPEND-ONLY (audit_events)
// ============================================================================
@DataClassName('AuditEventEntry')
class AuditEventEntries extends Table {
  @override
  String get tableName => 'audit_events';

  TextColumn get id => text()();
  TextColumn get entityType => text().named('entity_type')();
  TextColumn get entityId => text().named('entity_id')();
  TextColumn get action => text()();
  TextColumn get transactionId => text().named('transaction_id').nullable()();
  TextColumn get walletId => text().named('wallet_id').nullable()();
  TextColumn get journalId => text().named('journal_id').nullable()();
  TextColumn get quarantineId => text().named('quarantine_id').nullable()();
  TextColumn get categoryId => text().named('category_id').nullable()();
  TextColumn get exchangeRateId => text().named('exchange_rate_id').nullable()();
  TextColumn get payloadJson => text().named('payload_json')();
  IntColumn get createdAt => integer().named('created_at')();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'FOREIGN KEY (transaction_id) REFERENCES transactions(id) ON DELETE RESTRICT',
    'FOREIGN KEY (wallet_id) REFERENCES wallets(id) ON DELETE RESTRICT',
    'FOREIGN KEY (journal_id) REFERENCES journal_contexts(id) ON DELETE RESTRICT',
    'FOREIGN KEY (quarantine_id) REFERENCES quarantined_transactions(id) ON DELETE RESTRICT',
    'FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE RESTRICT',
    'FOREIGN KEY (exchange_rate_id) REFERENCES exchange_rates(id) ON DELETE RESTRICT',
    'CONSTRAINT chk_audit_entity_type CHECK (entity_type IN (\'TRANSACTION\', \'WALLET\', \'JOURNAL\', \'QUARANTINE\', \'CATEGORY\', \'EXCHANGE_RATE\'))',
    'CONSTRAINT chk_audit_action CHECK ("action" IN (\'INSERT\', \'UPDATE\', \'SOFT_DELETE\', \'RESTORE\', \'REVERSAL\', \'QUARANTINE_RECOVERY\', \'QUARANTINE_DISCARD\', \'ARCHIVE\', \'UNARCHIVE\'))',
    'CONSTRAINT chk_audit_created_at_epoch CHECK (typeof(created_at) = \'integer\' AND created_at >= 1704067200000 AND created_at <= 2524608000000)',
    'CONSTRAINT chk_audit_entity_fk CHECK ((entity_type = \'TRANSACTION\' AND transaction_id IS NOT NULL AND transaction_id = entity_id AND wallet_id IS NULL AND journal_id IS NULL AND quarantine_id IS NULL AND category_id IS NULL AND exchange_rate_id IS NULL) OR (entity_type = \'WALLET\' AND wallet_id IS NOT NULL AND wallet_id = entity_id AND transaction_id IS NULL AND journal_id IS NULL AND quarantine_id IS NULL AND category_id IS NULL AND exchange_rate_id IS NULL) OR (entity_type = \'JOURNAL\' AND journal_id IS NOT NULL AND journal_id = entity_id AND transaction_id IS NULL AND wallet_id IS NULL AND quarantine_id IS NULL AND category_id IS NULL AND exchange_rate_id IS NULL) OR (entity_type = \'QUARANTINE\' AND quarantine_id IS NOT NULL AND quarantine_id = entity_id AND transaction_id IS NULL AND wallet_id IS NULL AND journal_id IS NULL AND category_id IS NULL AND exchange_rate_id IS NULL) OR (entity_type = \'CATEGORY\' AND category_id IS NOT NULL AND category_id = entity_id AND transaction_id IS NULL AND wallet_id IS NULL AND journal_id IS NULL AND quarantine_id IS NULL AND exchange_rate_id IS NULL) OR (entity_type = \'EXCHANGE_RATE\' AND exchange_rate_id IS NOT NULL AND exchange_rate_id = entity_id AND transaction_id IS NULL AND wallet_id IS NULL AND journal_id IS NULL AND quarantine_id IS NULL AND category_id IS NULL))',
  ];
}

// ============================================================================
// DRIFT MASTER DATABASE CLASS (rinari_database.dart)
// ============================================================================
@DriftDatabase(tables: [
  JournalContextEntries,
  CategoryEntries,
  WalletEntries,
  ExchangeRateEntries,
  TransactionEntries,
  QuarantinedTransactionEntries,
  AuditEventEntries,
])
class RinariDatabase extends _$RinariDatabase {
  RinariDatabase([QueryExecutor? e]) : super(e ?? driftDatabase(name: 'rinari_app_db'));

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (details) async {
      // Wajib diaktifkan per koneksi sesi SQLite
      await customStatement('PRAGMA foreign_keys = ON;');
      // Backfill idempoten untuk jurnal aktif lama yang belum memiliki kategori
      if (details.versionNow >= 3) {
        await backfillMissingDefaultCategories();
      }
    },
    onCreate: (m) async {
      // 1. Eksekusi pembuatan 7 tabel sesuai urutan dependensi
      await m.createAll();

      // 2. Eksekusi pembuatan indeks performa dan unique constraints
      await customStatement('CREATE UNIQUE INDEX IF NOT EXISTS idx_journal_single_default ON journal_contexts(is_default) WHERE is_default = 1;');
      await customStatement('CREATE INDEX IF NOT EXISTS idx_categories_type ON categories(type);');
      await customStatement('CREATE INDEX IF NOT EXISTS idx_categories_journal_id ON categories(journal_id, type);');
      await customStatement('CREATE UNIQUE INDEX IF NOT EXISTS idx_categories_journal_name_type ON categories(journal_id, name, type);');
      await customStatement('CREATE INDEX IF NOT EXISTS idx_wallets_archived ON wallets(is_archived);');
      await customStatement('CREATE INDEX IF NOT EXISTS idx_wallets_journal_id ON wallets(journal_id, is_archived);');
      await customStatement('CREATE UNIQUE INDEX IF NOT EXISTS idx_exchange_rates_lookup ON exchange_rates(base_currency, target_currency, effective_date DESC);');
      await customStatement('CREATE INDEX IF NOT EXISTS idx_tx_journal_time ON transactions(journal_id, timestamp DESC) WHERE is_deleted = 0;');
      await customStatement('CREATE INDEX IF NOT EXISTS idx_tx_wallet_time ON transactions(wallet_id, timestamp DESC) WHERE is_deleted = 0;');
      await customStatement('CREATE INDEX IF NOT EXISTS idx_tx_sync_status ON transactions(sync_status) WHERE sync_status = \'PENDING\';');
      await customStatement('CREATE UNIQUE INDEX IF NOT EXISTS idx_tx_reversal_unique ON transactions(reversal_of_transaction_id) WHERE is_reversal = 1;');
      await customStatement('CREATE INDEX IF NOT EXISTS idx_audit_entity ON audit_events(entity_type, entity_id, created_at DESC);');
      await customStatement('CREATE INDEX IF NOT EXISTS idx_quarantine_status ON quarantined_transactions(status);');

      // 3. Penyemaian Jurnal Default Bersih: 'Personal' (Step 3.5.6)
      await _seedDefaultJournal();

      // 4. Penyemaian Kategori Default untuk Jurnal Default (Step 3.5.6)
      await _seedDefaultCategories(journalId: 'journal_default');

      // 5. Pemasangan seluruh 39 Database Triggers (Step 3.5.6)
      await installDatabaseTriggers(customStatement);
    },
    onUpgrade: (m, from, to) async {
      await transaction(() async {
        if (from < 2) {
          // Upgrade dari Skema Versi 1 ke 2: Pasang seluruh 30 database triggers
          await installDatabaseTriggers(customStatement);
        }
        if (from < 3) {
          final nowEpoch = DateTime.now().toUtc().millisecondsSinceEpoch;

          // 1. Lepas sementara triggers mutasi dan audit agar penyesuaian struktural data historis
          // tidak mencatat audit palsu di audit_events dan tidak diblokir oleh trigger validasi
          await customStatement('DROP TRIGGER IF EXISTS trg_audit_tx_update;');
          await customStatement('DROP TRIGGER IF EXISTS trg_audit_tx_insert;');
          await customStatement('DROP TRIGGER IF EXISTS trg_journal_audit_insert;');
          await customStatement('DROP TRIGGER IF EXISTS trg_journal_audit_update;');
          await customStatement('DROP TRIGGER IF EXISTS trg_category_audit_insert;');
          await customStatement('DROP TRIGGER IF EXISTS trg_category_audit_update;');
          await customStatement('DROP TRIGGER IF EXISTS trg_wallet_audit_insert;');
          await customStatement('DROP TRIGGER IF EXISTS trg_wallet_audit_update;');
          await customStatement('DROP TRIGGER IF EXISTS trg_enforce_tx_sync_status_pending;');
          await customStatement('DROP TRIGGER IF EXISTS trg_validate_tx_currency_wallet_update;');
          await customStatement('DROP TRIGGER IF EXISTS trg_block_tx_class_mutation;');

          // 2. Tambahkan kolom baru pada journal_contexts, wallets, dan categories (idempoten)
          await _addColumnIfNotExists('journal_contexts', 'is_archived', "INTEGER NOT NULL DEFAULT 0");
          await _addColumnIfNotExists('journal_contexts', 'archived_at', "INTEGER");
          await _addColumnIfNotExists('wallets', 'journal_id', "TEXT NOT NULL DEFAULT 'journal_default'");
          await _addColumnIfNotExists('wallets', 'reconciliation_status', "TEXT NOT NULL DEFAULT 'RESOLVED'");
          await _addColumnIfNotExists('categories', 'journal_id', "TEXT NOT NULL DEFAULT 'journal_default'");

          // 3. Pastikan Jurnal Default 'journal_default' tersedia secara idempoten
          // Tangani kompatibilitas legacy journal_id 'personal' -> 'journal_default' (WARNING-1)
          final legacyPersonal = await customSelect("SELECT * FROM journal_contexts WHERE id = 'personal' LIMIT 1;").get();
          if (legacyPersonal.isNotEmpty) {
            final pRow = legacyPersonal.first;
            final pName = pRow.read<String>('name');
            final pDesc = pRow.read<String>('description');
            final pIcon = pRow.read<String>('icon_code');
            final pColor = pRow.read<int>('color_value');
            final pCreatedAt = pRow.read<int>('created_at');

            // Unset is_default pada personal terlebih dahulu untuk mencegah pelanggaran unique index idx_journal_single_default
            await customStatement("UPDATE journal_contexts SET is_default = 0 WHERE id = 'personal';");

            await customStatement('''
              INSERT OR IGNORE INTO journal_contexts (id, name, description, icon_code, color_value, is_default, is_archived, archived_at, created_at, updated_at)
              VALUES ('journal_default', ?, ?, ?, ?, 1, 0, NULL, ?, ?);
            ''', [pName, pDesc, pIcon, pColor, pCreatedAt, nowEpoch]);

            // Jika journal_default sudah ada sebelumnya, perbarui dengan metadata kustom jika ada
            await customStatement('''
              UPDATE journal_contexts 
              SET name = ?, description = ?, icon_code = ?, color_value = ?, is_default = 1, updated_at = ?
              WHERE id = 'journal_default';
            ''', [pName, pDesc, pIcon, pColor, nowEpoch]);
          } else {
            await _seedDefaultJournal();
          }

          // Remap seluruh referensi legacy 'personal' ke 'journal_default' secara konsisten dan idempoten
          await customStatement("UPDATE transactions SET journal_id = 'journal_default' WHERE journal_id = 'personal';");
          await customStatement("UPDATE wallets SET journal_id = 'journal_default' WHERE journal_id = 'personal';");
          await customStatement("UPDATE categories SET journal_id = 'journal_default' WHERE journal_id = 'personal';");

          // Arsipkan entri legacy 'personal' jika ada, agar tidak muncul pada jurnal aktif
          // dan menjaga keutuhan relasi Foreign Key pada entri historis audit_events
          await customStatement('''
            UPDATE journal_contexts 
            SET is_default = 0, is_archived = 1, archived_at = ?, updated_at = ?
            WHERE id = 'personal';
          ''', [nowEpoch, nowEpoch]);

          // 4. Pastikan kategori default tersedia untuk journal_default
          await _seedDefaultCategories(journalId: 'journal_default');

          // 5. Asosiasikan dompet yang secara eksklusif hanya digunakan oleh 1 jurnal
          await customStatement('''
            UPDATE wallets 
            SET journal_id = (
              SELECT MIN(journal_id) 
              FROM transactions 
              WHERE transactions.wallet_id = wallets.id
            ),
            reconciliation_status = 'RESOLVED'
            WHERE id IN (
              SELECT wallet_id 
              FROM transactions 
              WHERE wallet_id IS NOT NULL 
              GROUP BY wallet_id 
              HAVING COUNT(DISTINCT journal_id) = 1
            );
          ''');

          // 6. Identifikasi dompet ambigu (digunakan oleh lebih dari 1 jurnal)
          await customStatement('''
            UPDATE wallets 
            SET reconciliation_status = 'PENDING_USER_RESOLUTION'
            WHERE id IN (
              SELECT wallet_id 
              FROM transactions 
              WHERE wallet_id IS NOT NULL 
              GROUP BY wallet_id 
              HAVING COUNT(DISTINCT journal_id) > 1
            );
          ''');

          // 7. Migrasi Kategori Terisolasi untuk Transaksi Jurnal Sekunder (misal Business)
          final secondaryRows = await customSelect('''
            SELECT DISTINCT t.journal_id, c.id as cat_id, c.name, c.type, c.icon_code, c.color_value
            FROM transactions t
            JOIN categories c ON t.category_id = c.id
            WHERE t.journal_id != 'journal_default'
          ''').get();

          for (final row in secondaryRows) {
            final jId = row.read<String>('journal_id');
            final cId = row.read<String>('cat_id');
            final name = row.read<String>('name');
            final type = row.read<String>('type');
            final icon = row.read<String>('icon_code');
            final color = row.read<int>('color_value');
            final newCatId = 'cat_${jId}_$cId';

            await customStatement('''
              INSERT OR IGNORE INTO categories (id, journal_id, name, type, icon_code, color_value, is_default, created_at, updated_at)
              VALUES (?, ?, ?, ?, ?, ?, 0, ?, ?);
            ''', [newCatId, jId, name, type, icon, color, nowEpoch, nowEpoch]);

            await customStatement('''
              UPDATE transactions
              SET category_id = ?
              WHERE journal_id = ? AND category_id = ?;
            ''', [newCatId, jId, cId]);
          }

          // 8. Buat Indeks Komposit Baru
          await customStatement('CREATE INDEX IF NOT EXISTS idx_wallets_journal_id ON wallets(journal_id, is_archived);');
          await customStatement('CREATE INDEX IF NOT EXISTS idx_categories_journal_id ON categories(journal_id, type);');
          await customStatement('CREATE UNIQUE INDEX IF NOT EXISTS idx_categories_journal_name_type ON categories(journal_id, name, type);');

          // 9. Pasang kembali seluruh triggers (30 triggers lama + 9 triggers baru = 39 triggers)
          await installDatabaseTriggers(customStatement);

          // 10. Verifikasi Foreign Key
          final fkCheck = await customSelect('PRAGMA foreign_key_check;').get();
          if (fkCheck.isNotEmpty) {
            final violations = fkCheck.map((r) => r.data).toList();
            throw StateError('MIGRATION_V3_FAILED: Terdeteksi pelanggaran foreign key pasca migrasi: $violations');
          }
        }
      });
    },
  );

  /// Helper untuk menambahkan kolom baru secara idempoten jika belum ada
  Future<void> _addColumnIfNotExists(String tableName, String columnName, String columnDef) async {
    final pragmaRows = await customSelect("PRAGMA table_info($tableName);").get();
    final existingCols = pragmaRows.map((r) => r.read<String>('name')).toSet();
    if (!existingCols.contains(columnName)) {
      await customStatement('ALTER TABLE $tableName ADD COLUMN $columnName $columnDef;');
    }
  }

  /// Penyemaian Jurnal Default Tunggal 'Personal' (Step 3.5.6)
  Future<void> _seedDefaultJournal() async {
    final nowEpoch = DateTime.now().toUtc().millisecondsSinceEpoch;
    await customStatement('''
      INSERT OR IGNORE INTO journal_contexts (id, name, description, icon_code, color_value, is_default, is_archived, archived_at, created_at, updated_at)
      VALUES ('journal_default', 'Personal', 'Jurnal Keuangan Pribadi', 'person_outline', 4282548848, 1, 0, NULL, ?, ?);
    ''', [nowEpoch, nowEpoch]);
  }

  /// Daftar kanonik 14 kategori sistem bawaan untuk setiap jurnal
  static const List<(String idKey, String name, String type, String iconCode, int colorValue)> canonicalDefaultCategories = [
    // Kategori Pengeluaran
    ('food', 'Makanan & Minuman', 'EXPENSE', 'restaurant', 4293998370),
    ('transport', 'Transportasi', 'EXPENSE', 'directions_car', 4280191205),
    ('bills', 'Tagihan & Utilitas', 'EXPENSE', 'receipt_long', 4294198070),
    ('shopping', 'Belanja Harian', 'EXPENSE', 'shopping_bag', 4290772948),
    ('entertainment', 'Hiburan', 'EXPENSE', 'movie', 4287349182),
    ('health', 'Kesehatan', 'EXPENSE', 'medical_services', 4293467747),
    ('education', 'Edukasi & Buku', 'EXPENSE', 'school', 4282548848),
    ('other_expense', 'Lain-lain', 'EXPENSE', 'more_horiz', 4286611584),
    // Kategori Pemasukan
    ('salary', 'Gaji Bulanan', 'INCOME', 'payments', 4281240400),
    ('freelance', 'Proyek Lepas', 'INCOME', 'laptop_mac', 4280793540),
    ('investment', 'Investasi & Dividen', 'INCOME', 'trending_up', 4283533420),
    ('gift', 'Hadiah & Bonus', 'INCOME', 'card_giftcard', 4294348630),
    ('other_income', 'Pemasukan Lain', 'INCOME', 'attach_money', 4284984180),
    // Kategori Reflektif
    ('thought', 'Refleksi Pikiran', 'NOTE', 'edit_note', 4282548848),
  ];

  /// Penyemaian kategori standar bawaan secara idempoten untuk suatu jurnal
  Future<void> _seedDefaultCategories({String journalId = 'journal_default'}) async {
    await seedDefaultCategoriesForJournal(journalId);
  }

  /// Menambahkan kategori default secara idempoten untuk suatu jurnal tertentu.
  /// Aman dijalankan di dalam transaksi pemanggil tanpa menduplikasi data.
  Future<void> seedDefaultCategoriesForJournal(String journalId, {int? epochMs}) async {
    final nowEpoch = epochMs ?? DateTime.now().toUtc().millisecondsSinceEpoch;
    for (final cat in canonicalDefaultCategories) {
      final catId = journalId == 'journal_default' ? cat.$1 : 'cat_${journalId}_${cat.$1}';
      await customStatement('''
        INSERT OR IGNORE INTO categories (id, journal_id, name, type, icon_code, color_value, is_default, created_at, updated_at)
        VALUES (?, ?, ?, ?, ?, ?, 1, ?, ?);
      ''', [catId, journalId, cat.$2, cat.$3, cat.$4, cat.$5, nowEpoch, nowEpoch]);
    }
  }

  /// Backfill idempoten dan transaksional bagi jurnal aktif yang belum memiliki kategori.
  Future<void> backfillMissingDefaultCategories() async {
    final missingJournals = await customSelect('''
      SELECT j.id
      FROM journal_contexts j
      WHERE j.is_archived = 0
        AND NOT EXISTS (
          SELECT 1 FROM categories c WHERE c.journal_id = j.id
        );
    ''').get();

    if (missingJournals.isEmpty) return;

    await transaction(() async {
      final nowEpoch = DateTime.now().toUtc().millisecondsSinceEpoch;
      for (final row in missingJournals) {
        final jId = row.read<String>('id');
        await seedDefaultCategoriesForJournal(jId, epochMs: nowEpoch);
      }
    });
  }

  /// Menghapus seluruh data finansial dan ledger audit dari SQLite secara atomik
  /// dalam satu database transaction, mematuhi urutan Foreign Key,
  /// lalu menyemai ulang jurnal default bersih ('Personal') beserta 14 kategori bawaan
  /// dan memasang kembali seluruh 39 trigger proteksi basis data.
  Future<void> resetAllFinancialData({
    Future<void> Function()? beforeReseedHook,
  }) async {
    await transaction(() async {
      // 1. Lepas sementara trigger proteksi penghapusan fisik & trigger audit ledger
      // agar penghapusan terstruktur seluruh tabel tidak memicu blokir trigger atau log palsu.
      const tempDropTriggers = [
        'trg_block_audit_events_delete',
        'trg_block_audit_events_update',
        'trg_block_quarantine_physical_delete',
        'trg_block_tx_physical_delete',
        'trg_block_exchange_rate_delete',
        'trg_block_journal_delete_with_entities',
        'trg_audit_tx_insert',
        'trg_audit_tx_update',
        'trg_wallet_audit_insert',
        'trg_wallet_audit_update',
        'trg_journal_audit_insert',
        'trg_journal_audit_update',
        'trg_category_audit_insert',
        'trg_category_audit_update',
        'trg_exchange_rate_audit_insert',
        'trg_quarantine_audit_insert',
        'trg_quarantine_audit_lifecycle',
      ];
      for (final trg in tempDropTriggers) {
        await customStatement('DROP TRIGGER IF EXISTS $trg;');
      }

      // 2. Bersihkan tabel sesuai urutan dependensi Foreign Key (anak -> induk).
      await customStatement('DELETE FROM audit_events;');
      await customStatement('DELETE FROM quarantined_transactions;');
      // Hapus transaksi reversal terlebih dahulu untuk memenuhi self-FK reversal_of_transaction_id.
      await customStatement('DELETE FROM transactions WHERE is_reversal = 1;');
      await customStatement('DELETE FROM transactions;');
      await customStatement('DELETE FROM wallets;');
      await customStatement('DELETE FROM categories;');
      await customStatement('DELETE FROM exchange_rates;');
      await customStatement('DELETE FROM journal_contexts;');

      // Hook khusus pengujian untuk memverifikasi rollback transaksi atomik saat kegagalan terjadi.
      if (beforeReseedHook != null) {
        await beforeReseedHook();
      }

      // 3. Semai ulang kondisi awal aplikasi yang bersih (tanpa transaksi/dompet fiktif).
      await _seedDefaultJournal();
      await seedDefaultCategoriesForJournal('journal_default');

      // 4. Pasang kembali seluruh 39 trigger integritas & audit trail.
      await installDatabaseTriggers(customStatement);

      // 5. Pastikan tidak ada pelanggaran foreign key setelah reset.
      final fkCheck = await customSelect('PRAGMA foreign_key_check;').get();
      if (fkCheck.isNotEmpty) {
        final violations = fkCheck.map((r) => r.data).toList();
        throw StateError('RESET_FK_VIOLATION: Terdeteksi pelanggaran foreign key setelah reset: $violations');
      }
    });
  }
}
