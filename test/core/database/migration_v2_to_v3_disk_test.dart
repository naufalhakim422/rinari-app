import 'dart:io';
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:rinari_app/core/database/rinari_database.dart';
import 'package:rinari_app/core/database/rinari_triggers.dart';
import 'package:sqlite3/sqlite3.dart' as raw_sqlite;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('RINARI Step 3.5.6.3.2: Disk-Based SQLite Migration & Rollback Suite', () {
    late Directory tempDir;
    late File dbFile;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('rinari_migration_test_');
      dbFile = File(p.join(tempDir.path, 'rinari_v2_to_v3.db'));
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        try {
          tempDir.deleteSync(recursive: true);
        } catch (_) {}
      }
    });

    /// Helper untuk membangun skema V2 murni dengan raw SQLite dan menyemai data historis realistis
    void createV2DatabaseFixture(File targetFile) {
      final db = raw_sqlite.sqlite3.open(targetFile.path);

      try {
        db.execute('PRAGMA foreign_keys = ON;');
        db.execute('PRAGMA user_version = 2;');

        // 1. Tabel V2: journal_contexts (tanpa is_archived dan archived_at)
        db.execute('''
          CREATE TABLE journal_contexts (
            id TEXT NOT NULL PRIMARY KEY,
            name TEXT NOT NULL,
            description TEXT NOT NULL DEFAULT '',
            icon_code TEXT NOT NULL DEFAULT 'book',
            color_value INTEGER NOT NULL DEFAULT 4282548848,
            is_default INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            CONSTRAINT chk_journal_id_nonempty CHECK (length(trim(id)) > 0),
            CONSTRAINT chk_journal_name_nonempty CHECK (length(trim(name)) > 0),
            CONSTRAINT chk_journal_is_default CHECK (is_default IN (0, 1)),
            CONSTRAINT chk_journal_created_at_epoch CHECK (typeof(created_at) = 'integer' AND created_at >= 1704067200000 AND created_at <= 2524608000000),
            CONSTRAINT chk_journal_updated_at_epoch CHECK (typeof(updated_at) = 'integer' AND updated_at >= created_at AND updated_at <= 2524608000000)
          );
        ''');

        // 2. Tabel V2: categories (tanpa journal_id)
        db.execute('''
          CREATE TABLE categories (
            id TEXT NOT NULL PRIMARY KEY,
            name TEXT NOT NULL,
            type TEXT NOT NULL,
            icon_code TEXT NOT NULL DEFAULT 'category',
            color_value INTEGER NOT NULL DEFAULT 4282548848,
            is_default INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            CONSTRAINT chk_cat_id_nonempty CHECK (length(trim(id)) > 0),
            CONSTRAINT chk_cat_name_nonempty CHECK (length(trim(name)) > 0),
            CONSTRAINT chk_cat_type CHECK (type IN ('INCOME', 'EXPENSE', 'NOTE')),
            CONSTRAINT chk_cat_is_default CHECK (is_default IN (0, 1)),
            CONSTRAINT chk_cat_created_at_epoch CHECK (typeof(created_at) = 'integer' AND created_at >= 1704067200000 AND created_at <= 2524608000000),
            CONSTRAINT chk_cat_updated_at_epoch CHECK (typeof(updated_at) = 'integer' AND updated_at >= created_at AND updated_at <= 2524608000000)
          );
        ''');

        // 3. Tabel V2: wallets (tanpa journal_id dan reconciliation_status)
        db.execute('''
          CREATE TABLE wallets (
            id TEXT NOT NULL PRIMARY KEY,
            name TEXT NOT NULL,
            type TEXT NOT NULL,
            currency_code TEXT NOT NULL,
            initial_balance INTEGER NOT NULL DEFAULT 0,
            icon_code TEXT NOT NULL DEFAULT 'account_balance_wallet',
            color_value INTEGER NOT NULL DEFAULT 4282548848,
            is_archived INTEGER NOT NULL DEFAULT 0,
            archived_at INTEGER,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            CONSTRAINT chk_wallet_id_nonempty CHECK (length(trim(id)) > 0),
            CONSTRAINT chk_wallet_name_nonempty CHECK (length(trim(name)) > 0),
            CONSTRAINT chk_wallet_type CHECK (type IN ('CASH', 'BANK', 'EWALLET', 'SAVINGS')),
            CONSTRAINT chk_wallet_currency CHECK (length(currency_code) = 3 AND currency_code = upper(currency_code)),
            CONSTRAINT chk_wallet_balance_type CHECK (typeof(initial_balance) = 'integer'),
            CONSTRAINT chk_wallet_is_archived CHECK (is_archived IN (0, 1)),
            CONSTRAINT chk_wallet_archive_consistency CHECK ((is_archived = 0 AND archived_at IS NULL) OR (is_archived = 1 AND archived_at IS NOT NULL AND archived_at >= created_at)),
            CONSTRAINT chk_wallet_created_at_epoch CHECK (typeof(created_at) = 'integer' AND created_at >= 1704067200000 AND created_at <= 2524608000000),
            CONSTRAINT chk_wallet_updated_at_epoch CHECK (typeof(updated_at) = 'integer' AND updated_at >= created_at AND updated_at <= 2524608000000)
          );
        ''');

        // 4. Tabel V2: exchange_rates
        db.execute('''
          CREATE TABLE exchange_rates (
            id TEXT NOT NULL PRIMARY KEY,
            base_currency TEXT NOT NULL,
            target_currency TEXT NOT NULL,
            rate_scaled INTEGER NOT NULL,
            effective_date INTEGER NOT NULL,
            created_at INTEGER NOT NULL,
            CONSTRAINT chk_rate_base_currency CHECK (length(base_currency) = 3 AND base_currency = upper(base_currency)),
            CONSTRAINT chk_rate_target_currency CHECK (length(target_currency) = 3 AND target_currency = upper(target_currency)),
            CONSTRAINT chk_rate_currencies_distinct CHECK (base_currency != target_currency),
            CONSTRAINT chk_rate_scaled_val CHECK (typeof(rate_scaled) = 'integer' AND rate_scaled > 0),
            CONSTRAINT chk_rate_effective_date_epoch CHECK (typeof(effective_date) = 'integer' AND effective_date >= 1704067200000 AND effective_date <= 2524608000000),
            CONSTRAINT chk_rate_created_at_epoch CHECK (typeof(created_at) = 'integer' AND created_at >= 1704067200000 AND created_at <= 2524608000000)
          );
        ''');

        // 5. Tabel V2: transactions
        db.execute('''
          CREATE TABLE transactions (
            id TEXT NOT NULL PRIMARY KEY,
            wallet_id TEXT,
            journal_id TEXT NOT NULL,
            category_id TEXT,
            type TEXT NOT NULL,
            amount INTEGER NOT NULL,
            converted_amount INTEGER NOT NULL,
            original_currency_code TEXT NOT NULL,
            converted_currency_code TEXT NOT NULL,
            exchange_rate_scaled INTEGER NOT NULL,
            timestamp INTEGER NOT NULL,
            timezone_name TEXT NOT NULL DEFAULT 'Asia/Jakarta',
            timezone_offset_minutes INTEGER NOT NULL DEFAULT 420,
            description TEXT NOT NULL DEFAULT '',
            raw_input_text TEXT,
            sync_status TEXT NOT NULL DEFAULT 'PENDING',
            is_note INTEGER NOT NULL DEFAULT 0,
            is_system_adjustment INTEGER NOT NULL DEFAULT 0,
            is_reversal INTEGER NOT NULL DEFAULT 0,
            reversal_of_transaction_id TEXT,
            is_reversed INTEGER NOT NULL DEFAULT 0,
            is_deleted INTEGER NOT NULL DEFAULT 0,
            deleted_at INTEGER,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            FOREIGN KEY (wallet_id) REFERENCES wallets(id) ON DELETE RESTRICT,
            FOREIGN KEY (journal_id) REFERENCES journal_contexts(id) ON DELETE RESTRICT,
            FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE RESTRICT,
            FOREIGN KEY (reversal_of_transaction_id) REFERENCES transactions(id) ON DELETE RESTRICT,
            CONSTRAINT chk_tx_type CHECK (type IN ('INCOME', 'EXPENSE', 'NOTE')),
            CONSTRAINT chk_tx_orig_currency CHECK (length(original_currency_code) = 3 AND original_currency_code = upper(original_currency_code)),
            CONSTRAINT chk_tx_conv_currency CHECK (length(converted_currency_code) = 3 AND converted_currency_code = upper(converted_currency_code)),
            CONSTRAINT chk_tx_sync_status CHECK (sync_status IN ('PENDING', 'SYNCED')),
            CONSTRAINT chk_tx_is_note CHECK (is_note IN (0, 1)),
            CONSTRAINT chk_tx_is_system_adj CHECK (is_system_adjustment IN (0, 1)),
            CONSTRAINT chk_tx_is_reversal CHECK (is_reversal IN (0, 1)),
            CONSTRAINT chk_tx_is_reversed CHECK (is_reversed IN (0, 1)),
            CONSTRAINT chk_tx_is_deleted CHECK (is_deleted IN (0, 1)),
            CONSTRAINT chk_tx_amount_type CHECK (typeof(amount) = 'integer'),
            CONSTRAINT chk_tx_converted_amount_type CHECK (typeof(converted_amount) = 'integer'),
            CONSTRAINT chk_tx_rate_scaled_type CHECK (typeof(exchange_rate_scaled) = 'integer'),
            CONSTRAINT chk_tx_timestamp_type CHECK (typeof(timestamp) = 'integer'),
            CONSTRAINT chk_tx_created_at_type CHECK (typeof(created_at) = 'integer'),
            CONSTRAINT chk_tx_updated_at_type CHECK (typeof(updated_at) = 'integer'),
            CONSTRAINT chk_tx_category_wallet_nullability CHECK ((type = 'NOTE' AND is_note = 1 AND amount = 0 AND converted_amount = 0 AND exchange_rate_scaled = 100000000) OR (type IN ('INCOME', 'EXPENSE') AND is_note = 0 AND wallet_id IS NOT NULL AND category_id IS NOT NULL AND amount > 0 AND converted_amount > 0 AND exchange_rate_scaled > 0)),
            CONSTRAINT chk_tx_note_currency_contract CHECK ((is_note = 0) OR (is_note = 1 AND type = 'NOTE' AND amount = 0 AND converted_amount = 0 AND exchange_rate_scaled = 100000000 AND original_currency_code = converted_currency_code)),
            CONSTRAINT chk_tx_identical_currency_rate CHECK ((original_currency_code != converted_currency_code) OR (original_currency_code = converted_currency_code AND exchange_rate_scaled = 100000000 AND amount = converted_amount)),
            CONSTRAINT chk_tx_flags_integrity CHECK ((is_system_adjustment = 0 AND is_reversal = 0 AND reversal_of_transaction_id IS NULL AND is_reversed = 0) OR (is_system_adjustment = 1 AND is_reversal = 0 AND reversal_of_transaction_id IS NULL AND is_note = 0 AND is_reversed = 0) OR (is_system_adjustment = 1 AND is_reversal = 0 AND reversal_of_transaction_id IS NULL AND is_note = 0 AND is_reversed = 1) OR (is_system_adjustment = 0 AND is_reversal = 1 AND reversal_of_transaction_id IS NOT NULL AND is_note = 0 AND is_reversed = 0)),
            CONSTRAINT chk_tx_soft_delete_consistency CHECK ((is_deleted = 0 AND deleted_at IS NULL) OR (is_deleted = 1 AND deleted_at IS NOT NULL AND deleted_at >= created_at)),
            CONSTRAINT chk_tx_timestamp_epoch CHECK (timestamp >= 1704067200000 AND timestamp <= 2524608000000),
            CONSTRAINT chk_tx_created_at_epoch CHECK (created_at >= 1704067200000 AND created_at <= 2524608000000),
            CONSTRAINT chk_tx_updated_at_epoch CHECK (updated_at >= created_at AND updated_at <= 2524608000000),
            CONSTRAINT chk_tx_timezone_offset_bounds CHECK (timezone_offset_minutes >= -720 AND timezone_offset_minutes <= 840)
          );
        ''');

        // 6. Tabel V2: quarantined_transactions
        db.execute('''
          CREATE TABLE quarantined_transactions (
            id TEXT NOT NULL PRIMARY KEY,
            legacy_transaction_id TEXT NOT NULL,
            wallet_id TEXT,
            journal_id TEXT NOT NULL,
            category_id TEXT,
            type TEXT NOT NULL,
            amount INTEGER NOT NULL,
            original_currency_code TEXT NOT NULL,
            description TEXT NOT NULL DEFAULT '',
            raw_input_text TEXT,
            quarantine_reason TEXT NOT NULL,
            quarantined_at INTEGER NOT NULL,
            status TEXT NOT NULL DEFAULT 'QUARANTINED',
            resolved_transaction_id TEXT,
            resolved_by TEXT,
            resolved_at INTEGER,
            resolved_timestamp INTEGER,
            resolved_timezone_name TEXT,
            resolved_timezone_offset_minutes INTEGER,
            resolved_converted_amount INTEGER,
            resolved_exchange_rate_scaled INTEGER,
            FOREIGN KEY (wallet_id) REFERENCES wallets(id) ON DELETE RESTRICT,
            FOREIGN KEY (journal_id) REFERENCES journal_contexts(id) ON DELETE RESTRICT,
            FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE RESTRICT,
            FOREIGN KEY (resolved_transaction_id) REFERENCES transactions(id) ON DELETE RESTRICT,
            CONSTRAINT chk_quarantine_type CHECK (type IN ('INCOME', 'EXPENSE', 'NOTE')),
            CONSTRAINT chk_quarantine_amount CHECK (typeof(amount) = 'integer' AND amount >= 0),
            CONSTRAINT chk_quarantine_currency CHECK (length(original_currency_code) = 3 AND original_currency_code = upper(original_currency_code)),
            CONSTRAINT chk_quarantine_status CHECK (status IN ('QUARANTINED', 'RECOVERED', 'DISCARDED')),
            CONSTRAINT chk_quarantine_created_at_epoch CHECK (typeof(quarantined_at) = 'integer' AND quarantined_at >= 1704067200000 AND quarantined_at <= 2524608000000),
            CONSTRAINT chk_quarantine_lifecycle_state CHECK ((status = 'QUARANTINED' AND resolved_transaction_id IS NULL AND resolved_by IS NULL AND resolved_at IS NULL AND resolved_timestamp IS NULL AND resolved_timezone_name IS NULL AND resolved_timezone_offset_minutes IS NULL AND resolved_converted_amount IS NULL AND resolved_exchange_rate_scaled IS NULL) OR (status = 'RECOVERED' AND resolved_transaction_id IS NOT NULL AND resolved_by IS NOT NULL AND length(trim(resolved_by)) > 0 AND resolved_at IS NOT NULL AND resolved_at >= quarantined_at AND resolved_timestamp IS NOT NULL AND resolved_timezone_name IS NOT NULL AND resolved_timezone_offset_minutes IS NOT NULL AND resolved_converted_amount IS NOT NULL AND resolved_converted_amount >= 0 AND resolved_exchange_rate_scaled IS NOT NULL AND resolved_exchange_rate_scaled > 0) OR (status = 'DISCARDED' AND resolved_transaction_id IS NULL AND resolved_by IS NOT NULL AND length(trim(resolved_by)) > 0 AND resolved_at IS NOT NULL AND resolved_at >= quarantined_at AND resolved_timestamp IS NULL AND resolved_timezone_name IS NULL AND resolved_timezone_offset_minutes IS NULL AND resolved_converted_amount IS NULL AND resolved_exchange_rate_scaled IS NULL))
          );
        ''');

        // 7. Tabel V2: audit_events
        db.execute('''
          CREATE TABLE audit_events (
            id TEXT NOT NULL PRIMARY KEY,
            entity_type TEXT NOT NULL,
            entity_id TEXT NOT NULL,
            action TEXT NOT NULL,
            transaction_id TEXT,
            wallet_id TEXT,
            journal_id TEXT,
            quarantine_id TEXT,
            category_id TEXT,
            exchange_rate_id TEXT,
            payload_json TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            FOREIGN KEY (transaction_id) REFERENCES transactions(id) ON DELETE RESTRICT,
            FOREIGN KEY (wallet_id) REFERENCES wallets(id) ON DELETE RESTRICT,
            FOREIGN KEY (journal_id) REFERENCES journal_contexts(id) ON DELETE RESTRICT,
            FOREIGN KEY (quarantine_id) REFERENCES quarantined_transactions(id) ON DELETE RESTRICT,
            FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE RESTRICT,
            FOREIGN KEY (exchange_rate_id) REFERENCES exchange_rates(id) ON DELETE RESTRICT,
            CONSTRAINT chk_audit_entity_type CHECK (entity_type IN ('TRANSACTION', 'WALLET', 'JOURNAL', 'QUARANTINE', 'CATEGORY', 'EXCHANGE_RATE')),
            CONSTRAINT chk_audit_action CHECK ("action" IN ('INSERT', 'UPDATE', 'SOFT_DELETE', 'RESTORE', 'REVERSAL', 'QUARANTINE_RECOVERY', 'QUARANTINE_DISCARD', 'ARCHIVE', 'UNARCHIVE')),
            CONSTRAINT chk_audit_created_at_epoch CHECK (typeof(created_at) = 'integer' AND created_at >= 1704067200000 AND created_at <= 2524608000000),
            CONSTRAINT chk_audit_entity_fk CHECK ((entity_type = 'TRANSACTION' AND transaction_id IS NOT NULL AND transaction_id = entity_id AND wallet_id IS NULL AND journal_id IS NULL AND quarantine_id IS NULL AND category_id IS NULL AND exchange_rate_id IS NULL) OR (entity_type = 'WALLET' AND wallet_id IS NOT NULL AND wallet_id = entity_id AND transaction_id IS NULL AND journal_id IS NULL AND quarantine_id IS NULL AND category_id IS NULL AND exchange_rate_id IS NULL) OR (entity_type = 'JOURNAL' AND journal_id IS NOT NULL AND journal_id = entity_id AND transaction_id IS NULL AND wallet_id IS NULL AND quarantine_id IS NULL AND category_id IS NULL AND exchange_rate_id IS NULL) OR (entity_type = 'QUARANTINE' AND quarantine_id IS NOT NULL AND quarantine_id = entity_id AND transaction_id IS NULL AND wallet_id IS NULL AND journal_id IS NULL AND category_id IS NULL AND exchange_rate_id IS NULL) OR (entity_type = 'CATEGORY' AND category_id IS NOT NULL AND category_id = entity_id AND transaction_id IS NULL AND wallet_id IS NULL AND journal_id IS NULL AND quarantine_id IS NULL AND exchange_rate_id IS NULL) OR (entity_type = 'EXCHANGE_RATE' AND exchange_rate_id IS NOT NULL AND exchange_rate_id = entity_id AND transaction_id IS NULL AND wallet_id IS NULL AND journal_id IS NULL AND quarantine_id IS NULL AND category_id IS NULL))
          );
        ''');

        // 8. 10 Indeks V2
        db.execute('CREATE UNIQUE INDEX idx_journal_single_default ON journal_contexts(is_default) WHERE is_default = 1;');
        db.execute('CREATE INDEX idx_categories_type ON categories(type);');
        db.execute('CREATE INDEX idx_wallets_archived ON wallets(is_archived);');
        db.execute('CREATE UNIQUE INDEX idx_exchange_rates_lookup ON exchange_rates(base_currency, target_currency, effective_date DESC);');
        db.execute("CREATE INDEX idx_tx_journal_time ON transactions(journal_id, timestamp DESC) WHERE is_deleted = 0;");
        db.execute("CREATE INDEX idx_tx_wallet_time ON transactions(wallet_id, timestamp DESC) WHERE is_deleted = 0;");
        db.execute("CREATE INDEX idx_tx_sync_status ON transactions(sync_status) WHERE sync_status = 'PENDING';");
        db.execute('CREATE UNIQUE INDEX idx_tx_reversal_unique ON transactions(reversal_of_transaction_id) WHERE is_reversal = 1;');
        db.execute('CREATE INDEX idx_audit_entity ON audit_events(entity_type, entity_id, created_at DESC);');
        db.execute('CREATE INDEX idx_quarantine_status ON quarantined_transactions(status);');

        // 9. Pasang 30 Triggers V2 (Group A - E)
        final v2Triggers = [
          ...groupATriggers,
          ...groupBTriggers,
          ...groupCTriggers,
          ...groupDTriggers,
          ...groupETriggers,
        ];
        for (final triggerSql in v2Triggers) {
          db.execute(triggerSql);
        }

        // 10. Isi Data Historis V2 yang Realistis
        const nowEpoch = 1716000000000; // Epoch valid 2024

        // Jurnal legacy 'personal' (dengan nama & deskripsi kustom) dan jurnal 'business'
        db.execute('''
          INSERT INTO journal_contexts (id, name, description, icon_code, color_value, is_default, created_at, updated_at)
          VALUES 
            ('personal', 'Tabungan Pribadiku', 'Jurnal Khusus Tabungan dan Pengeluaran Harian', 'person', 4282548848, 1, $nowEpoch, $nowEpoch),
            ('business', 'Bisnis Freelance', 'Operasional Usaha dan Proyek Klien', 'business_center', 4280793540, 0, $nowEpoch, $nowEpoch);
        ''');

        // Kategori V2 (masih global tanpa journal_id)
        db.execute('''
          INSERT INTO categories (id, name, type, icon_code, color_value, is_default, created_at, updated_at)
          VALUES 
            ('food', 'Makanan & Minuman', 'EXPENSE', 'restaurant', 4293998370, 1, $nowEpoch, $nowEpoch),
            ('transport', 'Transportasi', 'EXPENSE', 'directions_car', 4280191205, 1, $nowEpoch, $nowEpoch),
            ('salary', 'Gaji Pokok', 'INCOME', 'payments', 4281240400, 1, $nowEpoch, $nowEpoch),
            ('freelance', 'Proyek Lepas', 'INCOME', 'laptop_mac', 4280793540, 1, $nowEpoch, $nowEpoch);
        ''');

        // Dompet V2 (masih global tanpa journal_id)
        db.execute('''
          INSERT INTO wallets (id, name, type, currency_code, initial_balance, icon_code, color_value, is_archived, archived_at, created_at, updated_at)
          VALUES 
            ('w_cash_personal', 'Dompet Tunai Pribadi', 'CASH', 'IDR', 500000, 'payments', 4282548848, 0, NULL, $nowEpoch, $nowEpoch),
            ('w_bank_business', 'Rekening Bisnis', 'BANK', 'IDR', 2500000, 'account_balance', 4280793540, 0, NULL, $nowEpoch, $nowEpoch),
            ('w_ambiguous_shared', 'E-Wallet Bersama', 'EWALLET', 'IDR', 1000000, 'wallet', 4294198070, 0, NULL, $nowEpoch, $nowEpoch),
            ('w_unconnected', 'Celengan Darurat', 'SAVINGS', 'IDR', 300000, 'savings', 4283533420, 0, NULL, $nowEpoch, $nowEpoch);
        ''');

        // Transaksi V2
        // tx1: Personal eksklusif pada w_cash_personal
        // tx2: Personal pada w_ambiguous_shared
        // tx3: Business eksklusif pada w_bank_business
        // tx4: Business pada w_ambiguous_shared
        db.execute('''
          INSERT INTO transactions (
            id, wallet_id, journal_id, category_id, type, amount, converted_amount,
            original_currency_code, converted_currency_code, exchange_rate_scaled,
            timestamp, timezone_name, timezone_offset_minutes, description, raw_input_text,
            sync_status, is_note, is_system_adjustment, is_reversal, reversal_of_transaction_id,
            is_reversed, is_deleted, deleted_at, created_at, updated_at
          ) VALUES 
            ('tx_p1', 'w_cash_personal', 'personal', 'food', 'EXPENSE', 25000, 25000, 'IDR', 'IDR', 100000000, $nowEpoch + 1000, 'Asia/Jakarta', 420, 'Makan siang', 'Makan siang 25k', 'PENDING', 0, 0, 0, NULL, 0, 0, NULL, $nowEpoch + 1000, $nowEpoch + 1000),
            ('tx_p2', 'w_ambiguous_shared', 'personal', 'salary', 'INCOME', 5000000, 5000000, 'IDR', 'IDR', 100000000, $nowEpoch + 2000, 'Asia/Jakarta', 420, 'Gaji bulanan', 'Gaji 5jt', 'PENDING', 0, 0, 0, NULL, 0, 0, NULL, $nowEpoch + 2000, $nowEpoch + 2000),
            ('tx_b1', 'w_bank_business', 'business', 'freelance', 'INCOME', 15000000, 15000000, 'IDR', 'IDR', 100000000, $nowEpoch + 3000, 'Asia/Jakarta', 420, 'Pembayaran proyek web', 'Proyek web 15jt', 'PENDING', 0, 0, 0, NULL, 0, 0, NULL, $nowEpoch + 3000, $nowEpoch + 3000),
            ('tx_b2', 'w_ambiguous_shared', 'business', 'transport', 'EXPENSE', 45000, 45000, 'IDR', 'IDR', 100000000, $nowEpoch + 4000, 'Asia/Jakarta', 420, 'Taksi dinas', 'Taksi 45k', 'PENDING', 0, 0, 0, NULL, 0, 0, NULL, $nowEpoch + 4000, $nowEpoch + 4000);
        ''');
      } finally {
        db.dispose();
      }
    }

    test('1. Disk-Based Migration: Berhasil upgrade file fisik SQLite V2 -> V3 secara utuh', () async {
      // 1. Buat database V2 fisik pada disk
      createV2DatabaseFixture(dbFile);
      expect(dbFile.existsSync(), isTrue, reason: 'File database fisik wajib terbentuk di disk');

      // Ambil snapshot awal dengan raw connection sebelum migrasi
      final preCheckDb = raw_sqlite.sqlite3.open(dbFile.path);
      final preVersion = preCheckDb.select('PRAGMA user_version;').first['user_version'];
      final preTxCount = preCheckDb.select('SELECT count(*) as cnt FROM transactions;').first['cnt'];
      final preAuditCount = preCheckDb.select('SELECT count(*) as cnt FROM audit_events;').first['cnt'];

      // Snapshot saldo dompet sebelum migrasi (initial_balance & calculated balance)
      final preWallets = preCheckDb.select('SELECT id, initial_balance FROM wallets;');
      final preWalletBalances = {for (final row in preWallets) row['id'] as String: row['initial_balance'] as int};
      final preCashCalculatedBalance = preWalletBalances['w_cash_personal']! - 25000; // 500000 - 25000 = 475000
      final preBizCalculatedBalance = preWalletBalances['w_bank_business']! + 15000000; // 2500000 + 15000000 = 17500000
      preCheckDb.dispose();

      expect(preVersion, equals(2), reason: 'Versi sebelum upgrade wajib bernilai 2');
      expect(preTxCount, equals(4), reason: 'Jumlah transaksi awal adalah 4');
      expect(preAuditCount, greaterThan(0), reason: 'Audit awal mencatat 14 event pembuatan V2');

      // 2. Buka database fisik dengan RinariDatabase (Memicu onUpgrade Drift V2 -> V3)
      final rinariDb = RinariDatabase(NativeDatabase(dbFile));
      
      // Query sederhana untuk mengeksekusi onUpgrade
      final versionResult = await rinariDb.customSelect('PRAGMA user_version;').getSingle();
      final postVersion = versionResult.read<int>('user_version');
      expect(postVersion, equals(3), reason: 'PRAGMA user_version wajib berubah menjadi 3 setelah upgrade');

      // 3. Verifikasi Foreign Key Check pasca upgrade
      final fkViolations = await rinariDb.customSelect('PRAGMA foreign_key_check;').get();
      expect(fkViolations, isEmpty, reason: 'PRAGMA foreign_key_check wajib bersih tanpa pelanggaran');

      // 4. Verifikasi Migrasi Jurnal & Metadata Legacy 'personal' -> 'journal_default' (WARNING-1)
      final legacyPersonalActiveRows = await rinariDb.customSelect("SELECT * FROM journal_contexts WHERE id = 'personal' AND is_archived = 0;").get();
      expect(legacyPersonalActiveRows, isEmpty, reason: "Jurnal legacy 'personal' tidak boleh aktif lagi");

      final legacyPersonalRow = await rinariDb.customSelect("SELECT * FROM journal_contexts WHERE id = 'personal';").getSingle();
      expect(legacyPersonalRow.read<int>('is_archived'), equals(1), reason: "Jurnal legacy 'personal' wajib berstatus diarsipkan untuk preservasi audit trail");
      expect(legacyPersonalRow.read<int>('is_default'), equals(0), reason: "Jurnal legacy 'personal' tidak boleh default lagi");

      final defaultJournalRow = await rinariDb.customSelect("SELECT * FROM journal_contexts WHERE id = 'journal_default';").getSingle();
      expect(defaultJournalRow.read<String>('id'), equals('journal_default'));
      expect(defaultJournalRow.read<String>('name'), equals('Tabungan Pribadiku'), reason: 'Nama kustom dari personal wajib dipreservasi');
      expect(defaultJournalRow.read<String>('description'), equals('Jurnal Khusus Tabungan dan Pengeluaran Harian'), reason: 'Deskripsi kustom wajib dipreservasi');
      expect(defaultJournalRow.read<int>('is_default'), equals(1), reason: 'journal_default wajib menjadi default journal tunggal');

      final businessJournalRow = await rinariDb.customSelect("SELECT * FROM journal_contexts WHERE id = 'business';").getSingle();
      expect(businessJournalRow.read<String>('name'), equals('Bisnis Freelance'));
      expect(businessJournalRow.read<int>('is_default'), equals(0));

      // 5. Verifikasi Klasifikasi Dompet (Single vs Ambiguous)
      // w_cash_personal -> RESOLVED, journal_default
      final wCash = await rinariDb.customSelect("SELECT * FROM wallets WHERE id = 'w_cash_personal';").getSingle();
      expect(wCash.read<String>('journal_id'), equals('journal_default'));
      expect(wCash.read<String>('reconciliation_status'), equals('RESOLVED'));

      // w_bank_business -> RESOLVED, business
      final wBiz = await rinariDb.customSelect("SELECT * FROM wallets WHERE id = 'w_bank_business';").getSingle();
      expect(wBiz.read<String>('journal_id'), equals('business'));
      expect(wBiz.read<String>('reconciliation_status'), equals('RESOLVED'));

      // w_ambiguous_shared -> PENDING_USER_RESOLUTION
      final wAmbiguous = await rinariDb.customSelect("SELECT * FROM wallets WHERE id = 'w_ambiguous_shared';").getSingle();
      expect(wAmbiguous.read<String>('journal_id'), equals('journal_default'));
      expect(wAmbiguous.read<String>('reconciliation_status'), equals('PENDING_USER_RESOLUTION'), reason: 'Dompet multi-journal wajib berstatus PENDING_USER_RESOLUTION');

      // w_unconnected -> RESOLVED, journal_default
      final wUnconnected = await rinariDb.customSelect("SELECT * FROM wallets WHERE id = 'w_unconnected';").getSingle();
      expect(wUnconnected.read<String>('journal_id'), equals('journal_default'));
      expect(wUnconnected.read<String>('reconciliation_status'), equals('RESOLVED'));

      // 6. Verifikasi Kategori Terisolasi & Terkloning
      // Kategori bawaan pada journal_default
      final defaultCats = await rinariDb.customSelect("SELECT id, name FROM categories WHERE journal_id = 'journal_default';").get();
      final defaultCatIds = defaultCats.map((r) => r.read<String>('id')).toSet();
      expect(defaultCatIds.contains('food'), isTrue);
      expect(defaultCatIds.contains('transport'), isTrue);
      expect(defaultCatIds.contains('salary'), isTrue);
      expect(defaultCatIds.contains('freelance'), isTrue);

      // Kategori terkloning untuk business: cat_business_freelance & cat_business_transport
      final businessCats = await rinariDb.customSelect("SELECT id, name FROM categories WHERE journal_id = 'business';").get();
      final businessCatIds = businessCats.map((r) => r.read<String>('id')).toSet();
      expect(businessCatIds.contains('cat_business_freelance'), isTrue, reason: 'Kategori freelance wajib dikloning untuk business');
      expect(businessCatIds.contains('cat_business_transport'), isTrue, reason: 'Kategori transport wajib dikloning untuk business');
      expect(businessCatIds.contains('cat_business_food'), isFalse, reason: 'Kategori yang tidak digunakan oleh transaksi business dilarang dikloning');

      // 7. Verifikasi Immutabilitas Transaksi Historis
      final postTxRows = await rinariDb.customSelect('SELECT id, journal_id, wallet_id, category_id, amount, timestamp FROM transactions ORDER BY id;').get();
      expect(postTxRows.length, equals(4));

      // tx_b1: journal 'business', wallet 'w_bank_business', category 'cat_business_freelance', amount 15000000
      final txB1 = postTxRows.firstWhere((r) => r.read<String>('id') == 'tx_b1');
      expect(txB1.read<String>('journal_id'), equals('business'));
      expect(txB1.read<String>('category_id'), equals('cat_business_freelance'), reason: 'Kategori transaksi bisnis wajib diarahkan ke kategori terkloning');
      expect(txB1.read<int>('amount'), equals(15000000), reason: 'Nominal transaksi dilarang berubah');

      // tx_b2: journal 'business', wallet 'w_ambiguous_shared', category 'cat_business_transport', amount 45000
      final txB2 = postTxRows.firstWhere((r) => r.read<String>('id') == 'tx_b2');
      expect(txB2.read<String>('journal_id'), equals('business'));
      expect(txB2.read<String>('category_id'), equals('cat_business_transport'));
      expect(txB2.read<int>('amount'), equals(45000));

      // tx_p1: journal 'journal_default', wallet 'w_cash_personal', category 'food', amount 25000
      final txP1 = postTxRows.firstWhere((r) => r.read<String>('id') == 'tx_p1');
      expect(txP1.read<String>('journal_id'), equals('journal_default'), reason: "Journal ID legacy 'personal' wajib dimigrasi ke 'journal_default'");
      expect(txP1.read<String>('category_id'), equals('food'));
      expect(txP1.read<int>('amount'), equals(25000));

      // tx_p2: journal 'journal_default', wallet 'w_ambiguous_shared', category 'salary', amount 5000000
      final txP2 = postTxRows.firstWhere((r) => r.read<String>('id') == 'tx_p2');
      expect(txP2.read<String>('journal_id'), equals('journal_default'));
      expect(txP2.read<String>('category_id'), equals('salary'));
      expect(txP2.read<int>('amount'), equals(5000000));

      // 8. Verifikasi Konsistensi Saldo Dompet Sebelum vs Sesudah Migrasi
      final postWallets = await rinariDb.customSelect('SELECT id, initial_balance FROM wallets;').get();
      for (final pw in postWallets) {
        final wId = pw.read<String>('id');
        final initBal = pw.read<int>('initial_balance');
        expect(initBal, equals(preWalletBalances[wId]), reason: 'initial_balance dompet $wId dilarang berubah');
      }

      final postCashRow = await rinariDb.customSelect('''
        SELECT w.initial_balance - COALESCE(SUM(t.amount), 0) as net_balance
        FROM wallets w
        LEFT JOIN transactions t ON t.wallet_id = w.id AND t.type = 'EXPENSE'
        WHERE w.id = 'w_cash_personal'
        GROUP BY w.id;
      ''').getSingle();
      expect(postCashRow.read<int>('net_balance'), equals(preCashCalculatedBalance), reason: 'Saldo terhitung dompet personal wajib identik sebelum dan sesudah migrasi');

      final postBizRow = await rinariDb.customSelect('''
        SELECT w.initial_balance + COALESCE(SUM(t.amount), 0) as net_balance
        FROM wallets w
        LEFT JOIN transactions t ON t.wallet_id = w.id AND t.type = 'INCOME'
        WHERE w.id = 'w_bank_business'
        GROUP BY w.id;
      ''').getSingle();
      expect(postBizRow.read<int>('net_balance'), equals(preBizCalculatedBalance), reason: 'Saldo terhitung dompet business wajib identik sebelum dan sesudah migrasi');

      // 9. Verifikasi Zero False Audit Events Selama Migrasi
      final postAuditCount = await rinariDb.customSelect('SELECT count(*) as cnt FROM audit_events;').getSingle();
      expect(postAuditCount.read<int>('cnt'), equals(preAuditCount), reason: 'Migrasi dilarang mencatat audit palsu pada audit_events');

      // 10. Verifikasi Keberadaan Seluruh 39 Triggers
      final triggerRows = await rinariDb.customSelect("SELECT name FROM sqlite_master WHERE type = 'trigger';").get();
      expect(triggerRows.length, equals(39), reason: 'Tepat 39 triggers wajib aktif di basis data');

      // 11. Verifikasi Keberadaan Seluruh 13 Indeks Performa
      final indexRows = await rinariDb.customSelect("SELECT name FROM sqlite_master WHERE type = 'index' AND name NOT LIKE 'sqlite_%';").get();
      expect(indexRows.length, equals(13), reason: 'Tepat 13 indeks performa dan unique constraints wajib terpasang');

      // 12. Tutup database pertama
      await rinariDb.close();

      // 12. Uji Persistensi Disk: Buka kembali database dari file disk yang sama
      final reopenedDb = RinariDatabase(NativeDatabase(dbFile));
      try {
        final recheckVersion = await reopenedDb.customSelect('PRAGMA user_version;').getSingle();
        expect(recheckVersion.read<int>('user_version'), equals(3), reason: 'Versi database tetap 3 setelah reopen');

        final recheckFk = await reopenedDb.customSelect('PRAGMA foreign_key_check;').get();
        expect(recheckFk, isEmpty);

        final recheckTriggers = await reopenedDb.customSelect("SELECT count(*) as cnt FROM sqlite_master WHERE type = 'trigger';").getSingle();
        expect(recheckTriggers.read<int>('cnt'), equals(39));

        // 13. Uji Penegakan Trigger Isolasi Jurnal pada Database Fisik yang Baru Direopen
        const now = 1716000050000;

        // INSERT transaksi sah pada jurnal business dengan dompet dan kategori business -> WAJIB BERHASIL
        await reopenedDb.customStatement('''
          INSERT INTO transactions (
            id, wallet_id, journal_id, category_id, type, amount, converted_amount,
            original_currency_code, converted_currency_code, exchange_rate_scaled,
            timestamp, timezone_name, timezone_offset_minutes, description, raw_input_text,
            sync_status, is_note, is_system_adjustment, is_reversal, reversal_of_transaction_id,
            is_reversed, is_deleted, deleted_at, created_at, updated_at
          ) VALUES (
            'tx_b_new', 'w_bank_business', 'business', 'cat_business_freelance', 'INCOME', 100000, 100000,
            'IDR', 'IDR', 100000000, $now, 'Asia/Jakarta', 420, 'Income Baru', NULL,
            'PENDING', 0, 0, 0, NULL, 0, 0, NULL, $now, $now
          );
        ''');

        // INSERT transaksi ilegal lintas-jurnal (Dompet journal_default dipakai pada transaksi business) -> WAJIB DITOLAK Trigger 35
        expect(
          () => reopenedDb.customStatement('''
            INSERT INTO transactions (
              id, wallet_id, journal_id, category_id, type, amount, converted_amount,
              original_currency_code, converted_currency_code, exchange_rate_scaled,
              timestamp, timezone_name, timezone_offset_minutes, description, raw_input_text,
              sync_status, is_note, is_system_adjustment, is_reversal, reversal_of_transaction_id,
              is_reversed, is_deleted, deleted_at, created_at, updated_at
            ) VALUES (
              'tx_illegal', 'w_cash_personal', 'business', 'cat_business_freelance', 'EXPENSE', 50000, 50000,
              'IDR', 'IDR', 100000000, $now, 'Asia/Jakarta', 420, 'Illegal cross journal', NULL,
              'PENDING', 0, 0, 0, NULL, 0, 0, NULL, $now, $now
            );
          '''),
          throwsA(predicate((e) => e.toString().contains('TX_WALLET_JOURNAL_MISMATCH'))),
          reason: 'Trigger 35 wajib menolak transaksi lintas jurnal dompet',
        );

        // 14. Uji Penegakan Relasi Foreign Key Native SQLite vs Trigger
        // A. Native SQLite Foreign Key: Menolak referensi journal_id yang tidak ada pada tabel journal_contexts
        expect(
          () => reopenedDb.customStatement('''
            INSERT INTO categories (id, journal_id, name, type, icon_code, color_value, is_default, created_at, updated_at)
            VALUES ('cat_orphan', 'non_existent_journal_id', 'Orphan Category', 'EXPENSE', 'category', 4282548848, 0, $now, $now);
          '''),
          throwsA(predicate((e) => e.toString().contains('FOREIGN KEY') || e.toString().contains('foreign key') || e.toString().contains('CATEGORY_JOURNAL_NOT_FOUND'))),
          reason: 'Native SQLite Foreign Key / Trigger 33 wajib menolak insert kategori dengan journal_id yang tidak ada',
        );

        // B. Trigger 32 (WALLET_JOURNAL_LOCKED): Menolak perpindahan journal_id dompet yang sudah memiliki riwayat transaksi
        expect(
          () => reopenedDb.customStatement('''
            UPDATE wallets SET journal_id = 'business' WHERE id = 'w_cash_personal';
          '''),
          throwsA(predicate((e) => e.toString().contains('WALLET_JOURNAL_LOCKED'))),
          reason: 'Trigger 32 wajib mengunci journal_id dompet yang memiliki transaksi',
        );

        // C. Trigger 37 (TX_CATEGORY_JOURNAL_MISMATCH): Menolak transaksi dengan kategori milik jurnal berbeda
        expect(
          () => reopenedDb.customStatement('''
            INSERT INTO transactions (
              id, wallet_id, journal_id, category_id, type, amount, converted_amount,
              original_currency_code, converted_currency_code, exchange_rate_scaled,
              timestamp, timezone_name, timezone_offset_minutes, description, raw_input_text,
              sync_status, is_note, is_system_adjustment, is_reversal, reversal_of_transaction_id,
              is_reversed, is_deleted, deleted_at, created_at, updated_at
            ) VALUES (
              'tx_mismatch_cat', 'w_bank_business', 'business', 'food', 'EXPENSE', 10000, 10000,
              'IDR', 'IDR', 100000000, $now, 'Asia/Jakarta', 420, 'Kategori Mismatch', NULL,
              'PENDING', 0, 0, 0, NULL, 0, 0, NULL, $now, $now
            );
          '''),
          throwsA(predicate((e) => e.toString().contains('TX_CATEGORY_JOURNAL_MISMATCH'))),
          reason: 'Trigger 37 wajib menolak kategori yang tidak se-jurnal dengan transaksi',
        );

        // D. Trigger 39 (JOURNAL_DELETE_RESTRICT): Menolak penghapusan jurnal yang masih memiliki entitas
        expect(
          () => reopenedDb.customStatement("DELETE FROM journal_contexts WHERE id = 'business';"),
          throwsA(predicate((e) => e.toString().contains('JOURNAL_DELETE_RESTRICT'))),
          reason: 'Trigger 39 wajib menolak penghapusan jurnal yang memiliki dompet/transaksi',
        );
      } finally {
        await reopenedDb.close();
      }
    });

    test('2. Rollback Verification: Kegagalan di tengah onUpgrade memicu rollback utuh tanpa merusak V2', () async {
      // 1. Buat database V2 fisik
      createV2DatabaseFixture(dbFile);

      // Verifikasi kondisi awal V2
      final rawDbBefore = raw_sqlite.sqlite3.open(dbFile.path);
      expect(rawDbBefore.select('PRAGMA user_version;').first['user_version'], equals(2));
      final preTxCount = rawDbBefore.select('SELECT count(*) as cnt FROM transactions;').first['cnt'];
      final preAuditCount = rawDbBefore.select('SELECT count(*) as cnt FROM audit_events;').first['cnt'];
      rawDbBefore.dispose();

      // 2. Buat instance database dengan migrasi yang sengaja menginjeksikan kegagalan transaksional
      final failingDb = FailingUpgradeRinariDatabase(NativeDatabase(dbFile));

      // Upayakan migrasi - wajib melempar Exception yang diinjeksikan
      expect(
        () => failingDb.customSelect('PRAGMA user_version;').getSingle(),
        throwsA(predicate((e) => e.toString().contains('SIMULATED_MIGRATION_FAILURE'))),
        reason: 'Migrasi wajib gagal dan melempar exception kegagalan yang disimulasikan',
      );

      await failingDb.close();

      // 3. Verifikasi Keadaan Basis Data Pasca Rollback Menggunakan Raw SQLite
      final rawDbAfter = raw_sqlite.sqlite3.open(dbFile.path);
      try {
        // user_version wajib tetap 2 (tidak terupgrade parsial)
        final versionAfter = rawDbAfter.select('PRAGMA user_version;').first['user_version'];
        expect(versionAfter, equals(2), reason: 'Versi database wajib tetap 2 akibat rollback transaksi');

        // Kolom baru seperti is_archived pada journal_contexts dilarang ada (rolled back)
        final journalColumns = rawDbAfter.select("PRAGMA table_info('journal_contexts');").map((r) => r['name'] as String).toSet();
        expect(journalColumns.contains('is_archived'), isFalse, reason: 'Perubahan skema DDL wajib ter-rollback');
        expect(journalColumns.contains('archived_at'), isFalse);

        // Kolom baru journal_id pada wallets dilarang ada (rolled back)
        final walletColumns = rawDbAfter.select("PRAGMA table_info('wallets');").map((r) => r['name'] as String).toSet();
        expect(walletColumns.contains('journal_id'), isFalse, reason: 'Perubahan skema wallets wajib ter-rollback');

        // Jurnal legacy 'personal' tetap utuh dalam kondisi V2
        final personalRows = rawDbAfter.select("SELECT * FROM journal_contexts WHERE id = 'personal';");
        expect(personalRows.length, equals(1));
        expect(personalRows.first['name'], equals('Tabungan Pribadiku'));

        // Seluruh 4 transaksi tetap utuh dengan nominal dan metadata V2
        final txRows = rawDbAfter.select("SELECT * FROM transactions;");
        expect(txRows.length, equals(preTxCount));

        // Nol audit events palsu tambahan akibat kegagalan
        final auditRows = rawDbAfter.select("SELECT * FROM audit_events;");
        expect(auditRows.length, equals(preAuditCount));
      } finally {
        rawDbAfter.dispose();
      }

      // 4. Verifikasi Pemulihan (Remigration): Setelah kegagalan teratasi, migrasi normal dapat berjalan bersih
      final recoveryDb = RinariDatabase(NativeDatabase(dbFile));
      try {
        final version = await recoveryDb.customSelect('PRAGMA user_version;').getSingle();
        expect(version.read<int>('user_version'), equals(3), reason: 'Basis data yang sempat di-rollback dapat dimigrasi bersih ke V3');

        final fkCheck = await recoveryDb.customSelect('PRAGMA foreign_key_check;').get();
        expect(fkCheck, isEmpty);

        final triggers = await recoveryDb.customSelect("SELECT count(*) as cnt FROM sqlite_master WHERE type = 'trigger';").getSingle();
        expect(triggers.read<int>('cnt'), equals(39));
      } finally {
        await recoveryDb.close();
      }
    });
  });
}

/// Subclass RinariDatabase yang mensimulasikan kegagalan fatal di tengah onUpgrade
class FailingUpgradeRinariDatabase extends RinariDatabase {
  FailingUpgradeRinariDatabase(super.e);

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON;');
    },
    onCreate: (m) async {
      await m.createAll();
    },
    onUpgrade: (m, from, to) async {
      await transaction(() async {
        if (from < 3) {
          // Lakukan beberapa aksi mutasi DDL terlebih dahulu
          await customStatement("ALTER TABLE journal_contexts ADD COLUMN is_archived INTEGER NOT NULL DEFAULT 0;");
          await customStatement("ALTER TABLE wallets ADD COLUMN journal_id TEXT NOT NULL DEFAULT 'journal_default';");

          // Injeksi kegagalan fatal di tengah transaksi migrasi
          throw StateError('SIMULATED_MIGRATION_FAILURE: Terjadi kegagalan disk/I/O fatal saat proses upgrade migrasi.');
        }
      });
    },
  );
}
