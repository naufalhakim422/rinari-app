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
  IntColumn get createdAt => integer().named('created_at')();
  IntColumn get updatedAt => integer().named('updated_at')();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'CONSTRAINT chk_journal_id_nonempty CHECK (length(trim(id)) > 0)',
    'CONSTRAINT chk_journal_name_nonempty CHECK (length(trim(name)) > 0)',
    'CONSTRAINT chk_journal_is_default CHECK (is_default IN (0, 1))',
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
    'CONSTRAINT chk_cat_id_nonempty CHECK (length(trim(id)) > 0)',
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
  TextColumn get name => text()();
  TextColumn get type => text()(); // 'CASH', 'BANK', 'EWALLET', 'SAVINGS'
  TextColumn get currencyCode => text().named('currency_code')();
  IntColumn get initialBalance => integer().named('initial_balance').withDefault(const Constant(0))();
  TextColumn get iconCode => text().named('icon_code').withDefault(const Constant('account_balance_wallet'))();
  IntColumn get colorValue => integer().named('color_value').withDefault(const Constant(4282548848))();
  IntColumn get isArchived => integer().named('is_archived').withDefault(const Constant(0))();
  IntColumn get archivedAt => integer().named('archived_at').nullable()();
  IntColumn get createdAt => integer().named('created_at')();
  IntColumn get updatedAt => integer().named('updated_at')();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'CONSTRAINT chk_wallet_id_nonempty CHECK (length(trim(id)) > 0)',
    'CONSTRAINT chk_wallet_name_nonempty CHECK (length(trim(name)) > 0)',
    'CONSTRAINT chk_wallet_type CHECK (type IN (\'CASH\', \'BANK\', \'EWALLET\', \'SAVINGS\'))',
    'CONSTRAINT chk_wallet_currency CHECK (length(currency_code) = 3 AND currency_code = upper(currency_code))',
    'CONSTRAINT chk_wallet_balance_type CHECK (typeof(initial_balance) = \'integer\')',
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
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (details) async {
      // Wajib diaktifkan per koneksi sesi SQLite
      await customStatement('PRAGMA foreign_keys = ON;');
    },
    onCreate: (m) async {
      // 1. Eksekusi pembuatan 7 tabel sesuai urutan dependensi
      await m.createAll();

      // 2. Eksekusi pembuatan 10 indeks performa
      await customStatement('CREATE UNIQUE INDEX IF NOT EXISTS idx_journal_single_default ON journal_contexts(is_default) WHERE is_default = 1;');
      await customStatement('CREATE INDEX IF NOT EXISTS idx_categories_type ON categories(type);');
      await customStatement('CREATE INDEX IF NOT EXISTS idx_wallets_archived ON wallets(is_archived);');
      await customStatement('CREATE UNIQUE INDEX IF NOT EXISTS idx_exchange_rates_lookup ON exchange_rates(base_currency, target_currency, effective_date DESC);');
      await customStatement('CREATE INDEX IF NOT EXISTS idx_tx_journal_time ON transactions(journal_id, timestamp DESC) WHERE is_deleted = 0;');
      await customStatement('CREATE INDEX IF NOT EXISTS idx_tx_wallet_time ON transactions(wallet_id, timestamp DESC) WHERE is_deleted = 0;');
      await customStatement('CREATE INDEX IF NOT EXISTS idx_tx_sync_status ON transactions(sync_status) WHERE sync_status = \'PENDING\';');
      await customStatement('CREATE UNIQUE INDEX IF NOT EXISTS idx_tx_reversal_unique ON transactions(reversal_of_transaction_id) WHERE is_reversal = 1;');
      await customStatement('CREATE INDEX IF NOT EXISTS idx_audit_entity ON audit_events(entity_type, entity_id, created_at DESC);');
      await customStatement('CREATE INDEX IF NOT EXISTS idx_quarantine_status ON quarantined_transactions(status);');

      // 3. Penyemaian Data Default Bersih (Idempotent Default Categories)
      // Catatan: Tidak membuat dompet bawaan atau transaksi fiktif (Sesuai Ketentuan Step 3.2.C)
      await _seedDefaultCategories();

      // 4. Pemasangan 30 Database Triggers (Step 2.31 Final Design)
      await installDatabaseTriggers(customStatement);
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        // Upgrade dari Skema Versi 1 ke 2: Pasang seluruh 30 database triggers
        await installDatabaseTriggers(customStatement);
      }
    },
  );

  /// Penyemaian kategori standar bawaan secara idempoten
  Future<void> _seedDefaultCategories() async {
    final nowEpoch = DateTime.now().toUtc().millisecondsSinceEpoch;
    final defaultCategories = [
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
      ('salary', 'Gaji Pokok', 'INCOME', 'payments', 4281240400),
      ('freelance', 'Proyek Lepas', 'INCOME', 'laptop_mac', 4280793540),
      ('investment', 'Investasi & Dividen', 'INCOME', 'trending_up', 4283533420),
      ('gift', 'Hadiah & Bonus', 'INCOME', 'card_giftcard', 4294348630),
      ('other_income', 'Pemasukan Lain', 'INCOME', 'attach_money', 4284984180),
      // Kategori Reflektif
      ('thought', 'Refleksi Pikiran', 'NOTE', 'edit_note', 4282548848),
    ];

    for (final cat in defaultCategories) {
      await customStatement('''
        INSERT OR IGNORE INTO categories (id, name, type, icon_code, color_value, is_default, created_at, updated_at)
        VALUES (?, ?, ?, ?, ?, 1, ?, ?);
      ''', [cat.$1, cat.$2, cat.$3, cat.$4, cat.$5, nowEpoch, nowEpoch]);
    }
  }
}
