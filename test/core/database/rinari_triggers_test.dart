import 'dart:convert';
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rinari_app/core/database/rinari_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('RinariDatabase Triggers & 23 Invariants Test Suite (Step 3.3)', () {
    late RinariDatabase db;
    late String lastJournalId;
    const baseEpoch = 1715000000000; // Epoch in valid range (May 2024)

    setUp(() async {
      db = RinariDatabase(NativeDatabase.memory());
      lastJournalId = 'journal_default';
      // Warm up and verify foreign keys
      await db.customSelect('PRAGMA foreign_keys;').getSingle();
    });

    tearDown(() async {
      await db.close();
    });

    // ------------------------------------------------------------------------
    // Helper Methods
    // ------------------------------------------------------------------------

    Future<void> seedJournal(String id, String name) async {
      lastJournalId = id;
      await db.customStatement('''
        INSERT OR IGNORE INTO journal_contexts (id, name, created_at, updated_at)
        VALUES (?, ?, ?, ?);
      ''', [id, name, baseEpoch, baseEpoch]);
      await db.customStatement('''
        UPDATE categories SET journal_id = ?;
      ''', [id]);
    }

    Future<void> seedWallet(String id, String name, String currency, {int initialBalance = 0, String? journalId}) async {
      final jId = journalId ?? lastJournalId;
      await db.customStatement('''
        INSERT INTO wallets (id, journal_id, name, type, currency_code, initial_balance, created_at, updated_at)
        VALUES (?, ?, ?, 'CASH', ?, ?, ?, ?);
      ''', [id, jId, name, currency, initialBalance, baseEpoch, baseEpoch]);
    }

    Future<void> seedRate(String id, String base, String target, int rate) async {
      await db.customStatement('''
        INSERT INTO exchange_rates (id, base_currency, target_currency, rate_scaled, effective_date, created_at)
        VALUES (?, ?, ?, ?, ?, ?);
      ''', [id, base, target, rate, baseEpoch, baseEpoch]);
    }

    Future<void> insertTx({
      required String id,
      required String walletId,
      required String journalId,
      required String categoryId,
      required String type,
      required int amount,
      String originalCurrency = 'IDR',
      String convertedCurrency = 'IDR',
      int? convertedAmount,
      int rateScaled = 100000000,
      int? timestamp,
      String syncStatus = 'PENDING',
      int isNote = 0,
      int isSystemAdjustment = 0,
      int isReversal = 0,
      String? reversalOfTxId,
      int isReversed = 0,
      int isDeleted = 0,
      String description = 'Test Tx',
      String? rawInputText,
    }) async {
      final ts = timestamp ?? baseEpoch;
      final finalConvAmount = convertedAmount ?? amount;
      await db.customStatement('''
        INSERT INTO transactions (
          id, wallet_id, journal_id, category_id, type, amount, converted_amount,
          original_currency_code, converted_currency_code, exchange_rate_scaled,
          timestamp, timezone_name, timezone_offset_minutes, description, raw_input_text,
          sync_status, is_note, is_system_adjustment, is_reversal, reversal_of_transaction_id,
          is_reversed, is_deleted, deleted_at, created_at, updated_at
        ) VALUES (
          ?, ?, ?, ?, ?, ?, ?,
          ?, ?, ?,
          ?, 'Asia/Jakarta', 420, ?, ?,
          ?, ?, ?, ?, ?,
          ?, ?, NULL, ?, ?
        );
      ''', [
        id, walletId, journalId, categoryId, type, amount, finalConvAmount,
        originalCurrency, convertedCurrency, rateScaled,
        ts, description, rawInputText,
        syncStatus, isNote, isSystemAdjustment, isReversal, reversalOfTxId,
        isReversed, isDeleted, ts, ts,
      ]);
    }

    // ========================================================================
    // 1. TRIGGER INVENTORY VERIFICATION
    // ========================================================================
    test('1. Seluruh 39 database triggers wajib terdaftar di sqlite_master', () async {
      final rows = await db.customSelect(
        "SELECT name FROM sqlite_master WHERE type = 'trigger' ORDER BY name ASC;",
      ).get();

      final installedTriggerNames = rows.map((r) => r.read<String>('name')).toSet();
      expect(installedTriggerNames.length, equals(39),
          reason: 'Harus ada tepat 39 database trigger yang terdaftar');

      final expectedTriggerNames = [
        // Group A (9)
        'trg_validate_tx_category_type_insert',
        'trg_validate_tx_category_type_update',
        'trg_validate_tx_currency_wallet_insert',
        'trg_validate_tx_currency_wallet_update',
        'trg_validate_reversal_insert',
        'trg_apply_reversal_atomic',
        'trg_block_system_adjustment_mutation',
        'trg_block_tx_physical_delete',
        'trg_block_tx_class_mutation',
        // Group B (11)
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
        // Group C (4)
        'trg_audit_tx_insert',
        'trg_audit_tx_update',
        'trg_block_audit_events_update',
        'trg_block_audit_events_delete',
        // Group D (5)
        'trg_quarantine_validate_insert',
        'trg_quarantine_enforce_lifecycle',
        'trg_quarantine_audit_insert',
        'trg_quarantine_audit_lifecycle',
        'trg_block_quarantine_physical_delete',
        // Group E (1)
        'trg_enforce_tx_sync_status_pending',
        // Group F (Journal Isolation - 9)
        'trg_validate_wallet_journal_insert',
        'trg_validate_wallet_journal_update',
        'trg_validate_category_journal_insert',
        'trg_validate_category_journal_update',
        'trg_validate_tx_wallet_journal_insert',
        'trg_validate_tx_wallet_journal_update',
        'trg_validate_tx_category_journal_insert',
        'trg_validate_tx_category_journal_update',
        'trg_block_journal_delete_with_entities',
      ];

      for (final trg in expectedTriggerNames) {
        expect(installedTriggerNames.contains(trg), isTrue,
            reason: 'Trigger $trg wajib terpasang di sqlite_master');
      }
    });

    // ========================================================================
    // 2. GROUP A & TRANSACTION INVARIANTS
    // ========================================================================
    test('INV-01: trg_validate_tx_category_type_insert & update menegakkan kesesuaian tipe kategori', () async {
      await seedJournal('j_1', 'Jurnal 1');
      await seedWallet('w_1', 'Dompet 1', 'IDR');

      // Positif: Transaksi EXPENSE dengan Kategori EXPENSE ('food') -> Lolos
      await insertTx(
        id: 'tx_valid_cat',
        walletId: 'w_1',
        journalId: 'j_1',
        categoryId: 'food',
        type: 'EXPENSE',
        amount: 50000,
      );

      // Negatif INSERT: Transaksi EXPENSE dengan Kategori INCOME ('salary') -> Ditolak
      expect(
        () => insertTx(
          id: 'tx_bad_cat',
          walletId: 'w_1',
          journalId: 'j_1',
          categoryId: 'salary',
          type: 'EXPENSE',
          amount: 50000,
        ),
        throwsA(isA<SqliteException>().having((e) => e.message, 'message', contains('CATEGORY_TYPE_MISMATCH'))),
      );

      // Negatif UPDATE: Mengubah kategori transaksi normal ke tipe yang tidak cocok -> Ditolak
      expect(
        () => db.customStatement("UPDATE transactions SET category_id = 'salary' WHERE id = 'tx_valid_cat';"),
        throwsA(isA<SqliteException>().having((e) => e.message, 'message', contains('CATEGORY_TYPE_MISMATCH'))),
      );
    });

    test('INV-02: Reversal Category Inversion Rule ditegakkan', () async {
      await seedJournal('j_1', 'Jurnal 1');
      await seedWallet('w_1', 'Dompet 1', 'IDR');

      // Buat Transaksi Penyesuaian Sistem: Tipe INCOME, Kategori 'salary' (INCOME)
      await insertTx(
        id: 'adj_source_1',
        walletId: 'w_1',
        journalId: 'j_1',
        categoryId: 'salary',
        type: 'INCOME',
        amount: 100000,
        isSystemAdjustment: 1,
      );

      // Negatif: Reversal dengan kategori bertipe sama dengan transaksi reversal (EXPENSE 'food') -> Ditolak
      // Aturan Step 2.30/2.31: Reversal bertipe EXPENSE wajib menggunakan kategori asal yang bertipe kebalikan ('salary' yang bertipe INCOME)
      expect(
        () => insertTx(
          id: 'rev_bad_cat',
          walletId: 'w_1',
          journalId: 'j_1',
          categoryId: 'food', // EXPENSE category on EXPENSE reversal of INCOME adjustment -> Ditolak!
          type: 'EXPENSE',
          amount: 100000,
          isReversal: 1,
          reversalOfTxId: 'adj_source_1',
        ),
        throwsA(isA<SqliteException>().having((e) => e.message, 'message', anyOf(contains('REVERSAL_CATEGORY_TYPE_INVALID'), contains('REVERSAL_CATEGORY_MISMATCH')))),
      );

      // Positif: Reversal bertipe EXPENSE menggunakan kategori transaksi asal 'salary' (INCOME) -> Lolos
      await insertTx(
        id: 'rev_valid_cat',
        walletId: 'w_1',
        journalId: 'j_1',
        categoryId: 'salary',
        type: 'EXPENSE',
        amount: 100000,
        isReversal: 1,
        reversalOfTxId: 'adj_source_1',
      );
    });

    test('INV-04: trg_validate_tx_currency_wallet_insert & update menegakkan kecocokan mata uang dompet', () async {
      await seedJournal('j_1', 'Jurnal 1');
      await seedWallet('w_idr', 'Dompet IDR', 'IDR');
      await seedWallet('w_usd', 'Dompet USD', 'USD');

      // Positif: converted_currency_code cocok dengan wallet
      await insertTx(
        id: 'tx_cur_ok',
        walletId: 'w_idr',
        journalId: 'j_1',
        categoryId: 'food',
        type: 'EXPENSE',
        amount: 25000,
        convertedCurrency: 'IDR',
      );

      // Negatif INSERT: converted_currency_code tidak cocok dengan wallet
      expect(
        () => insertTx(
          id: 'tx_cur_bad',
          walletId: 'w_idr',
          journalId: 'j_1',
          categoryId: 'food',
          type: 'EXPENSE',
          amount: 25000,
          convertedCurrency: 'USD',
        ),
        throwsA(isA<SqliteException>().having((e) => e.message, 'message', contains('WALLET_CURRENCY_MISMATCH'))),
      );

      // Negatif UPDATE: Mengubah wallet_id ke dompet dengan mata uang berbeda -> Ditolak
      expect(
        () => db.customStatement("UPDATE transactions SET wallet_id = 'w_usd' WHERE id = 'tx_cur_ok';"),
        throwsA(isA<SqliteException>().having((e) => e.message, 'message', contains('WALLET_CURRENCY_MISMATCH'))),
      );
    });

    test('INV-08: trg_block_system_adjustment_mutation melindungi penyesuaian sistem pada 3 kondisi', () async {
      await seedJournal('j_1', 'Jurnal 1');
      await seedWallet('w_1', 'Dompet 1', 'IDR');

      await insertTx(
        id: 'adj_test_1',
        walletId: 'w_1',
        journalId: 'j_1',
        categoryId: 'salary',
        type: 'INCOME',
        amount: 200000,
        isSystemAdjustment: 1,
      );

      // Kondisi 3: Penyesuaian Aktif (is_reversed = 0, NEW.is_reversed = 0) -> Mutasi atribut bisnis ditolak
      expect(
        () => db.customStatement("UPDATE transactions SET amount = 300000 WHERE id = 'adj_test_1';"),
        throwsA(isA<SqliteException>().having((e) => e.message, 'message', contains('SYSTEM_ADJUSTMENT_IMMUTABLE'))),
      );
      expect(
        () => db.customStatement("UPDATE transactions SET description = 'Manipulated' WHERE id = 'adj_test_1';"),
        throwsA(isA<SqliteException>().having((e) => e.message, 'message', contains('SYSTEM_ADJUSTMENT_IMMUTABLE'))),
      );

      // Kondisi 2: Transisi 0 -> 1 tanpa bukti transaksi reversal di tabel transactions -> Ditolak
      expect(
        () => db.customStatement("UPDATE transactions SET is_reversed = 1 WHERE id = 'adj_test_1';"),
        throwsA(isA<SqliteException>().having((e) => e.message, 'message', anyOf(contains('REVERSAL_UNAUTHORIZED'), contains('SYSTEM_ADJUSTMENT_MUTATION_FORBIDDEN')))),
      );

      // Jalankan reversal sah (Trigger 9 akan otomatis membalikkan adj_test_1)
      await insertTx(
        id: 'rev_test_1',
        walletId: 'w_1',
        journalId: 'j_1',
        categoryId: 'salary',
        type: 'EXPENSE',
        amount: 200000,
        isReversal: 1,
        reversalOfTxId: 'adj_test_1',
      );

      // Kondisi 1: Penyesuaian Sudah Dibalikkan (is_reversed = 1, FROZEN) -> Mutasi atribut bisnis ditolak
      expect(
        () => db.customStatement("UPDATE transactions SET amount = 400000 WHERE id = 'adj_test_1';"),
        throwsA(isA<SqliteException>().having((e) => e.message, 'message', contains('SYSTEM_ADJUSTMENT_FROZEN'))),
      );
      expect(
        () => db.customStatement("UPDATE transactions SET description = 'Frozen edit' WHERE id = 'adj_test_1';"),
        throwsA(isA<SqliteException>().having((e) => e.message, 'message', contains('SYSTEM_ADJUSTMENT_FROZEN'))),
      );

      // Operasional cloud sync (sync_status) pada penyesuaian beku tetap diizinkan
      await db.customStatement("UPDATE transactions SET sync_status = 'SYNCED' WHERE id = 'adj_test_1';");
      final row = await db.customSelect("SELECT sync_status FROM transactions WHERE id = 'adj_test_1';").getSingle();
      expect(row.read<String>('sync_status'), equals('SYNCED'));
    });

    test('INV-09 & INV-10: trg_apply_reversal_atomic & idx_tx_reversal_unique menjamin atomicitas dan reversal tunggal', () async {
      await seedJournal('j_1', 'Jurnal 1');
      await seedWallet('w_1', 'Dompet 1', 'IDR');

      await insertTx(
        id: 'adj_single',
        walletId: 'w_1',
        journalId: 'j_1',
        categoryId: 'salary',
        type: 'INCOME',
        amount: 500000,
        isSystemAdjustment: 1,
        syncStatus: 'SYNCED',
      );

      // Pasang Reversal Pertama -> Atomik membalikkan adj_single
      await insertTx(
        id: 'rev_first',
        walletId: 'w_1',
        journalId: 'j_1',
        categoryId: 'salary',
        type: 'EXPENSE',
        amount: 500000,
        isReversal: 1,
        reversalOfTxId: 'adj_single',
      );

      final adjAfter = await db.customSelect("SELECT is_reversed, sync_status FROM transactions WHERE id = 'adj_single';").getSingle();
      expect(adjAfter.read<int>('is_reversed'), equals(1), reason: 'is_reversed wajib menjadi 1 secara atomik');
      expect(adjAfter.read<String>('sync_status'), equals('PENDING'), reason: 'sync_status wajib menjadi PENDING secara atomik');

      // Reversal Kedua untuk adjustment yang sama wajib ditolak
      expect(
        () => insertTx(
          id: 'rev_duplicate',
          walletId: 'w_1',
          journalId: 'j_1',
          categoryId: 'salary',
          type: 'EXPENSE',
          amount: 500000,
          isReversal: 1,
          reversalOfTxId: 'adj_single',
        ),
        throwsA(isA<SqliteException>()),
      );
    });

    test('INV-11: trg_block_tx_physical_delete menolak penghapusan fisik transaksi', () async {
      await seedJournal('j_1', 'Jurnal 1');
      await seedWallet('w_1', 'Dompet 1', 'IDR');

      await insertTx(
        id: 'tx_to_delete',
        walletId: 'w_1',
        journalId: 'j_1',
        categoryId: 'food',
        type: 'EXPENSE',
        amount: 30000,
      );

      expect(
        () => db.customStatement("DELETE FROM transactions WHERE id = 'tx_to_delete';"),
        throwsA(isA<SqliteException>().having((e) => e.message, 'message', contains('TRANSACTION_PHYSICAL_DELETE_FORBIDDEN'))),
      );
    });

    test('INV-17: trg_block_tx_class_mutation mengunci mutasi kelas transaksi', () async {
      await seedJournal('j_1', 'Jurnal 1');
      await seedWallet('w_1', 'Dompet 1', 'IDR');

      await insertTx(
        id: 'tx_normal_class',
        walletId: 'w_1',
        journalId: 'j_1',
        categoryId: 'food',
        type: 'EXPENSE',
        amount: 40000,
      );

      // Mengubah transaksi normal menjadi system adjustment -> Ditolak
      expect(
        () => db.customStatement("UPDATE transactions SET is_system_adjustment = 1 WHERE id = 'tx_normal_class';"),
        throwsA(isA<SqliteException>().having((e) => e.message, 'message', contains('TX_CLASS_MUTATION_FORBIDDEN'))),
      );

      // Mengubah transaksi normal menjadi reversal -> Ditolak
      expect(
        () => db.customStatement("UPDATE transactions SET is_reversal = 1 WHERE id = 'tx_normal_class';"),
        throwsA(isA<SqliteException>().having((e) => e.message, 'message', contains('TX_CLASS_MUTATION_FORBIDDEN'))),
      );
    });

    // ========================================================================
    // 3. GROUP B & WALLET/JOURNAL/CATEGORY INVARIANTS
    // ========================================================================
    test('INV-03: trg_block_category_type_change mengunci tipe kategori jika telah digunakan', () async {
      await seedJournal('j_1', 'Jurnal 1');
      await seedWallet('w_1', 'Dompet 1', 'IDR');

      await insertTx(
        id: 'tx_using_food',
        walletId: 'w_1',
        journalId: 'j_1',
        categoryId: 'food',
        type: 'EXPENSE',
        amount: 20000,
      );

      // Mengubah tipe kategori 'food' yang sedang digunakan transaksi -> Ditolak
      expect(
        () => db.customStatement("UPDATE categories SET type = 'INCOME' WHERE id = 'food';"),
        throwsA(isA<SqliteException>().having((e) => e.message, 'message', contains('CATEGORY_TYPE_LOCKED'))),
      );

      // Mengubah tipe kategori yang belum digunakan transaksi -> Diizinkan
      await db.customStatement("UPDATE categories SET type = 'INCOME' WHERE id = 'entertainment';");
      final cat = await db.customSelect("SELECT type FROM categories WHERE id = 'entertainment';").getSingle();
      expect(cat.read<String>('type'), equals('INCOME'));
    });

    test('INV-05: trg_protect_wallet_integrity melindungi mata uang dan saldo awal dompet yang memiliki transaksi', () async {
      await seedJournal('j_1', 'Jurnal 1');
      await seedWallet('w_locked', 'Dompet Terkunci', 'IDR', initialBalance: 100000);

      await insertTx(
        id: 'tx_on_w_locked',
        walletId: 'w_locked',
        journalId: 'j_1',
        categoryId: 'food',
        type: 'EXPENSE',
        amount: 15000,
      );

      // Mengubah currency_code dompet yang memiliki transaksi -> Ditolak
      expect(
        () => db.customStatement("UPDATE wallets SET currency_code = 'USD' WHERE id = 'w_locked';"),
        throwsA(isA<SqliteException>().having((e) => e.message, 'message', contains('WALLET_CURRENCY_LOCKED'))),
      );

      // Mengubah initial_balance dompet yang memiliki transaksi -> Ditolak
      expect(
        () => db.customStatement("UPDATE wallets SET initial_balance = 200000 WHERE id = 'w_locked';"),
        throwsA(isA<SqliteException>().having((e) => e.message, 'message', contains('WALLET_INITIAL_BALANCE_LOCKED'))),
      );

      // Mengubah nama, icon, atau warna dompet yang memiliki transaksi -> Diizinkan
      await db.customStatement("UPDATE wallets SET name = 'Dompet Baru Dinamai' WHERE id = 'w_locked';");
      final w = await db.customSelect("SELECT name FROM wallets WHERE id = 'w_locked';").getSingle();
      expect(w.read<String>('name'), equals('Dompet Baru Dinamai'));
    });

    test('INV-15 & INV-16: trg_block_exchange_rate_update & delete menegakkan append-only exchange rates', () async {
      await seedRate('rate_usd_idr_1', 'USD', 'IDR', 1600000000000);

      // UPDATE kurs historis dilarang
      expect(
        () => db.customStatement("UPDATE exchange_rates SET rate_scaled = 1650000000000 WHERE id = 'rate_usd_idr_1';"),
        throwsA(isA<SqliteException>().having((e) => e.message, 'message', contains('EXCHANGE_RATE_IMMUTABLE'))),
      );

      // DELETE kurs historis dilarang
      expect(
        () => db.customStatement("DELETE FROM exchange_rates WHERE id = 'rate_usd_idr_1';"),
        throwsA(isA<SqliteException>().having((e) => e.message, 'message', contains('EXCHANGE_RATE_IMMUTABLE'))),
      );
    });

    test('INV-19: trg_wallet_audit_insert & update mencatat snapshot 11 kolom lengkap', () async {
      await seedWallet('w_audited', 'Dompet Audit', 'IDR', initialBalance: 50000);

      // Cek audit event INSERT dompet
      final insertEvent = await db.customSelect(
        "SELECT * FROM audit_events WHERE entity_type = 'WALLET' AND entity_id = 'w_audited' AND action = 'INSERT';",
      ).getSingle();
      expect(insertEvent.read<String>('wallet_id'), equals('w_audited'));
      final insertPayload = jsonDecode(insertEvent.read<String>('payload_json')) as Map<String, dynamic>;
      final insertNew = insertPayload['new'] as Map<String, dynamic>;
      expect(insertNew['currency_code'], equals('IDR'));
      expect(insertNew['initial_balance'], equals(50000));

      // Lakukan UPDATE dompet
      await db.customStatement("UPDATE wallets SET name = 'Dompet Berganti Nama', color_value = 12345 WHERE id = 'w_audited';");

      // Cek audit event UPDATE dompet
      final updateEvent = await db.customSelect(
        "SELECT * FROM audit_events WHERE entity_type = 'WALLET' AND entity_id = 'w_audited' AND action = 'UPDATE';",
      ).getSingle();
      final updatePayload = jsonDecode(updateEvent.read<String>('payload_json')) as Map<String, dynamic>;
      expect(updatePayload.containsKey('old'), isTrue);
      expect(updatePayload.containsKey('new'), isTrue);

      final oldSnap = updatePayload['old'] as Map<String, dynamic>;
      final newSnap = updatePayload['new'] as Map<String, dynamic>;

      expect(oldSnap['name'], equals('Dompet Audit'));
      expect(newSnap['name'], equals('Dompet Berganti Nama'));
      expect(newSnap['color_value'], equals(12345));
      expect(oldSnap.keys.length, equals(11), reason: 'Snapshot dompet lama harus memiliki 11 kolom');
      expect(newSnap.keys.length, equals(11), reason: 'Snapshot dompet baru harus memiliki 11 kolom');
    });

    // ========================================================================
    // 4. GROUP C & AUDIT TRAIL INVARIANTS
    // ========================================================================
    test('INV-13 & INV-14: trg_block_audit_events_update & delete menjaga audit ledger append-only', () async {
      await seedJournal('j_aud', 'Jurnal Audit');

      final auditRow = await db.customSelect(
        "SELECT id FROM audit_events WHERE entity_type = 'JOURNAL' AND entity_id = 'j_aud';",
      ).getSingle();
      final auditId = auditRow.read<String>('id');

      // UPDATE audit event dilarang
      expect(
        () => db.customStatement("UPDATE audit_events SET payload_json = '{}' WHERE id = ?;", [auditId]),
        throwsA(isA<SqliteException>().having((e) => e.message, 'message', contains('AUDIT_LEDGER_IMMUTABLE'))),
      );

      // DELETE audit event dilarang
      expect(
        () => db.customStatement("DELETE FROM audit_events WHERE id = ?;", [auditId]),
        throwsA(isA<SqliteException>().having((e) => e.message, 'message', contains('AUDIT_LEDGER_IMMUTABLE'))),
      );
    });

    test('INV-18: trg_audit_tx_insert & update mencatat snapshot 25 kolom lengkap, soft-delete, dan restore', () async {
      await seedJournal('j_1', 'Jurnal 1');
      await seedWallet('w_1', 'Dompet 1', 'IDR');

      // 1. INSERT Transaksi
      await insertTx(
        id: 'tx_audit_flow',
        walletId: 'w_1',
        journalId: 'j_1',
        categoryId: 'food',
        type: 'EXPENSE',
        amount: 75000,
        description: 'Audit Flow Initial',
      );

      final insertAudit = await db.customSelect(
        "SELECT * FROM audit_events WHERE entity_type = 'TRANSACTION' AND entity_id = 'tx_audit_flow' AND action = 'INSERT';",
      ).getSingle();
      final insertPayload = jsonDecode(insertAudit.read<String>('payload_json')) as Map<String, dynamic>;
      final insertNew = insertPayload['new'] as Map<String, dynamic>;
      expect(insertNew['amount'], equals(75000));
      expect(insertNew.keys.length, equals(24), reason: 'Snapshot transaksi INSERT wajib memuat 24 kolom');

      // 2. UPDATE Transaksi (Business mutation)
      await db.customStatement("UPDATE transactions SET description = 'Audit Flow Modified' WHERE id = 'tx_audit_flow';");

      final updateAudit = await db.customSelect(
        "SELECT * FROM audit_events WHERE entity_type = 'TRANSACTION' AND entity_id = 'tx_audit_flow' AND action = 'UPDATE';",
      ).getSingle();
      final updatePayload = jsonDecode(updateAudit.read<String>('payload_json')) as Map<String, dynamic>;
      final oldSnap = updatePayload['old'] as Map<String, dynamic>;
      final newSnap = updatePayload['new'] as Map<String, dynamic>;
      expect(oldSnap['description'], equals('Audit Flow Initial'));
      expect(newSnap['description'], equals('Audit Flow Modified'));
      expect(oldSnap.keys.length, equals(25), reason: 'Snapshot lama wajib memuat 25 kolom');
      expect(newSnap.keys.length, equals(25), reason: 'Snapshot baru wajib memuat 25 kolom');

      // 3. SOFT_DELETE Transaksi
      await db.customStatement("UPDATE transactions SET is_deleted = 1, deleted_at = ? WHERE id = 'tx_audit_flow';", [baseEpoch + 5000]);

      final softDeleteAudit = await db.customSelect(
        "SELECT * FROM audit_events WHERE entity_type = 'TRANSACTION' AND entity_id = 'tx_audit_flow' AND action = 'SOFT_DELETE';",
      ).getSingle();
      final softDeletePayload = jsonDecode(softDeleteAudit.read<String>('payload_json')) as Map<String, dynamic>;
      expect(softDeletePayload['new']['is_deleted'], equals(1));

      // 4. RESTORE Transaksi
      await db.customStatement("UPDATE transactions SET is_deleted = 0, deleted_at = NULL WHERE id = 'tx_audit_flow';");

      final restoreAudit = await db.customSelect(
        "SELECT * FROM audit_events WHERE entity_type = 'TRANSACTION' AND entity_id = 'tx_audit_flow' AND action = 'RESTORE';",
      ).getSingle();
      final restorePayload = jsonDecode(restoreAudit.read<String>('payload_json')) as Map<String, dynamic>;
      expect(restorePayload['new']['is_deleted'], equals(0));
    });

    // ========================================================================
    // 5. GROUP D & QUARANTINE / RECOVERY INVARIANTS
    // ========================================================================
    test('INV-20 & INV-12: trg_quarantine_validate_insert & trg_block_quarantine_physical_delete', () async {
      await seedJournal('j_1', 'Jurnal 1');
      await seedWallet('w_1', 'Dompet 1', 'IDR');

      // Negatif INSERT: status bukan QUARANTINED -> Ditolak
      expect(
        () => db.customStatement('''
          INSERT INTO quarantined_transactions (
            id, legacy_transaction_id, wallet_id, journal_id, category_id, type, amount,
            original_currency_code, quarantine_reason, quarantined_at, status
          ) VALUES (
            'q_bad_init', 'leg_1', 'w_1', 'j_1', 'food', 'EXPENSE', 10000,
            'IDR', 'Testing bad status', ?, 'RECOVERED'
          );
        ''', [baseEpoch]),
        throwsA(isA<SqliteException>().having((e) => e.message, 'message', contains('QUARANTINE_INVALID_INITIAL_STATUS'))),
      );

      // Positif INSERT: status QUARANTINED
      await db.customStatement('''
        INSERT INTO quarantined_transactions (
          id, legacy_transaction_id, wallet_id, journal_id, category_id, type, amount,
          original_currency_code, quarantine_reason, quarantined_at, status
        ) VALUES (
          'q_valid_1', 'leg_1', 'w_1', 'j_1', 'food', 'EXPENSE', 10000,
          'IDR', 'Valid Quarantine Reason', ?, 'QUARANTINED'
        );
      ''', [baseEpoch]);

      // Negatif DELETE: Penghapusan fisik dilarang
      expect(
        () => db.customStatement("DELETE FROM quarantined_transactions WHERE id = 'q_valid_1';"),
        throwsA(isA<SqliteException>().having((e) => e.message, 'message', contains('QUARANTINE_PHYSICAL_DELETE_FORBIDDEN'))),
      );
    });

    test('INV-21 & INV-22: trg_quarantine_enforce_lifecycle menegakkan siklus hidup dan validasi provenans 100%', () async {
      await seedJournal('j_1', 'Jurnal 1');
      await seedWallet('w_1', 'Dompet 1', 'IDR');

      await db.customStatement('''
        INSERT INTO quarantined_transactions (
          id, legacy_transaction_id, wallet_id, journal_id, category_id, type, amount,
          original_currency_code, description, raw_input_text, quarantine_reason, quarantined_at, status
        ) VALUES (
          'q_rec_test', 'leg_rec', 'w_1', 'j_1', 'food', 'EXPENSE', 55000,
          'IDR', 'Makan Siang', 'makan siang 55k', 'Unknown Category initially', ?, 'QUARANTINED'
        );
      ''', [baseEpoch]);

      // Negatif: Mencoba mengubah kolom mentah historis (misal amount) -> Ditolak
      expect(
        () => db.customStatement("UPDATE quarantined_transactions SET amount = 60000 WHERE id = 'q_rec_test';"),
        throwsA(isA<SqliteException>().having((e) => e.message, 'message', contains('QUARANTINE_RAW_DATA_IMMUTABLE'))),
      );

      // Negatif: Transisi ke RECOVERED tanpa transaksi hasil pemulihan yang cocok di tabel transactions
      expect(
        () => db.customStatement('''
          UPDATE quarantined_transactions
          SET status = 'RECOVERED',
              resolved_transaction_id = 'tx_not_exist',
              resolved_by = 'user_admin',
              resolved_at = ?,
              resolved_timestamp = ?,
              resolved_timezone_name = 'Asia/Jakarta',
              resolved_timezone_offset_minutes = 420,
              resolved_converted_amount = 55000,
              resolved_exchange_rate_scaled = 100000000
          WHERE id = 'q_rec_test';
        ''', [baseEpoch + 1000, baseEpoch]),
        throwsA(isA<SqliteException>().having((e) => e.message, 'message', contains('QUARANTINE_RECOVERY_TX_NOT_FOUND'))),
      );

      // Buat transaksi pemulihan yang 100% cocok dengan data karantina
      await insertTx(
        id: 'tx_recovered_actual',
        walletId: 'w_1',
        journalId: 'j_1',
        categoryId: 'food',
        type: 'EXPENSE',
        amount: 55000,
        convertedAmount: 55000,
        originalCurrency: 'IDR',
        convertedCurrency: 'IDR',
        rateScaled: 100000000,
        timestamp: baseEpoch,
        description: 'Makan Siang',
        rawInputText: 'makan siang 55k',
      );

      // Positif: Transisi ke RECOVERED dengan seluruh provenans valid
      await db.customStatement('''
        UPDATE quarantined_transactions
        SET status = 'RECOVERED',
            resolved_transaction_id = 'tx_recovered_actual',
            resolved_by = 'user_admin',
            resolved_at = ?,
            resolved_timestamp = ?,
            resolved_timezone_name = 'Asia/Jakarta',
            resolved_timezone_offset_minutes = 420,
            resolved_converted_amount = 55000,
            resolved_exchange_rate_scaled = 100000000
        WHERE id = 'q_rec_test';
      ''', [baseEpoch + 1000, baseEpoch]);

      // Verifikasi audit event RECOVERY tercatat
      final recAudit = await db.customSelect(
        "SELECT * FROM audit_events WHERE entity_type = 'QUARANTINE' AND entity_id = 'q_rec_test' AND action = 'QUARANTINE_RECOVERY';",
      ).getSingle();
      expect(recAudit.read<String>('quarantine_id'), equals('q_rec_test'));

      // Negatif: Status terminal RECOVERED tidak boleh dimodifikasi kembali
      expect(
        () => db.customStatement("UPDATE quarantined_transactions SET resolved_by = 'other_user' WHERE id = 'q_rec_test';"),
        throwsA(isA<SqliteException>().having((e) => e.message, 'message', contains('QUARANTINE_LIFECYCLE_TERMINAL'))),
      );
    });

    // ========================================================================
    // 6. GROUP E & SYNC STATUS INVARIANTS
    // ========================================================================
    test('INV-06 & INV-07: trg_enforce_tx_sync_status_pending menegakkan siklus sync_status', () async {
      await seedJournal('j_1', 'Jurnal 1');
      await seedWallet('w_1', 'Dompet 1', 'IDR');

      // 1. Buat transaksi yang awalnya sudah tersinkronkan (SYNCED)
      await insertTx(
        id: 'tx_sync_test',
        walletId: 'w_1',
        journalId: 'j_1',
        categoryId: 'food',
        type: 'EXPENSE',
        amount: 50000,
        syncStatus: 'SYNCED',
      );

      // INV-07: Mengubah atribut bisnis pada transaksi SYNCED tanpa menyertakan sync_status = PENDING wajib DITOLAK
      expect(
        () => db.customStatement("UPDATE transactions SET amount = 65000, converted_amount = 65000 WHERE id = 'tx_sync_test';"),
        throwsA(isA<SqliteException>().having((e) => e.message, 'message', contains('MUTATION_REQUIRES_PENDING_SYNC'))),
      );

      // INV-07: Mengubah atribut bisnis dan secara eksplisit menyetel sync_status = 'SYNCED' wajib DITOLAK
      expect(
        () => db.customStatement("UPDATE transactions SET amount = 65000, converted_amount = 65000, sync_status = 'SYNCED' WHERE id = 'tx_sync_test';"),
        throwsA(isA<SqliteException>().having((e) => e.message, 'message', contains('MUTATION_REQUIRES_PENDING_SYNC'))),
      );

      // INV-06: Mengubah atribut bisnis dengan menyertakan sync_status = 'PENDING' DISETUJUI dan berhasil disimpan
      await db.customStatement("UPDATE transactions SET amount = 65000, converted_amount = 65000, sync_status = 'PENDING' WHERE id = 'tx_sync_test';");
      final txRow = await db.customSelect("SELECT amount, sync_status FROM transactions WHERE id = 'tx_sync_test';").getSingle();
      expect(txRow.read<int>('amount'), equals(65000));
      expect(txRow.read<String>('sync_status'), equals('PENDING'));

      // Operasi sinkronisasi murni (hanya mengubah sync_status: PENDING -> SYNCED tanpa ubah kolom bisnis) DISETUJUI
      await db.customStatement("UPDATE transactions SET sync_status = 'SYNCED' WHERE id = 'tx_sync_test';");
      final txSynced = await db.customSelect("SELECT sync_status FROM transactions WHERE id = 'tx_sync_test';").getSingle();
      expect(txSynced.read<String>('sync_status'), equals('SYNCED'));
    });

    // ========================================================================
    // 7. INV-23: CROSS-TRIGGER INTEROPERABILITY & RECURSION-FREE EXECUTION
    // ========================================================================
    test('INV-23: Operasi siklus hidup transaksi lengkap berjalan bebas konflik dan bebas rekursi lintas trigger', () async {
      await seedJournal('j_main', 'Jurnal Utama');
      await seedWallet('w_main', 'Dompet Utama', 'IDR', initialBalance: 1000000);

      // Tahap 1: Insert Transaksi Normal
      await insertTx(
        id: 'tx_flow_1',
        walletId: 'w_main',
        journalId: 'j_main',
        categoryId: 'food',
        type: 'EXPENSE',
        amount: 120000,
        description: 'Makan Malam Bersama',
      );

      // Tahap 2: Update Transaksi Normal
      await db.customStatement("UPDATE transactions SET description = 'Makan Malam Seafood' WHERE id = 'tx_flow_1';");

      // Tahap 3: Soft Delete
      await db.customStatement("UPDATE transactions SET is_deleted = 1, deleted_at = ? WHERE id = 'tx_flow_1';", [baseEpoch + 10000]);

      // Tahap 4: Restore
      await db.customStatement("UPDATE transactions SET is_deleted = 0, deleted_at = NULL WHERE id = 'tx_flow_1';");

      // Tahap 5: System Adjustment & Reversal
      await insertTx(
        id: 'adj_flow_1',
        walletId: 'w_main',
        journalId: 'j_main',
        categoryId: 'salary',
        type: 'INCOME',
        amount: 250000,
        isSystemAdjustment: 1,
      );

      await insertTx(
        id: 'rev_flow_1',
        walletId: 'w_main',
        journalId: 'j_main',
        categoryId: 'salary',
        type: 'EXPENSE',
        amount: 250000,
        isReversal: 1,
        reversalOfTxId: 'adj_flow_1',
      );

      // Verifikasi status adjustment akhir
      final adjResult = await db.customSelect("SELECT is_reversed, sync_status FROM transactions WHERE id = 'adj_flow_1';").getSingle();
      expect(adjResult.read<int>('is_reversed'), equals(1));
      expect(adjResult.read<String>('sync_status'), equals('PENDING'));

      // Verifikasi bahwa seluruh audit trail tercatat secara kronologis tanpa duplikasi ID
      final auditEvents = await db.customSelect(
        "SELECT id, action, entity_type, entity_id FROM audit_events ORDER BY created_at ASC;",
      ).get();

      expect(auditEvents.isNotEmpty, isTrue);
      final uniqueIds = auditEvents.map((e) => e.read<String>('id')).toSet();
      expect(uniqueIds.length, equals(auditEvents.length), reason: 'Seluruh ID audit wajib unik dan terdefinisi');
    });
  });
}
