import 'dart:io';
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rinari_app/core/database/rinari_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('RinariDatabase Foundation & Foreign Key Remediation Tests (Step 3.2.2)', () {
    late RinariDatabase db;

    setUp(() {
      // Menggunakan in-memory database murni untuk isolasi setiap test suite
      db = RinariDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    test('1. Database schema version harus bernilai 3 (Step 3.5.6)', () async {
      expect(db.schemaVersion, equals(3));
    });

    test('2. Foreign keys pragma harus aktif (PRAGMA foreign_keys = 1)', () async {
      final result = await db.customSelect('PRAGMA foreign_keys;').getSingle();
      final foreignKeysValue = result.read<int>('foreign_keys');
      expect(foreignKeysValue, equals(1), reason: 'PRAGMA foreign_keys wajib bernilai 1');
    });

    test('3. Seluruh 7 tabel master harus terbentuk di sqlite_master', () async {
      final rows = await db.customSelect(
        "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%';",
      ).get();

      final tableNames = rows.map((r) => r.read<String>('name')).toSet();

      final expectedTables = {
        'journal_contexts',
        'categories',
        'wallets',
        'exchange_rates',
        'transactions',
        'quarantined_transactions',
        'audit_events',
      };

      for (final expected in expectedTables) {
        expect(tableNames.contains(expected), isTrue,
            reason: 'Tabel $expected wajib terbentuk di database');
      }
    });

    test('4. Seluruh 13 indeks performa harus terbentuk di sqlite_master', () async {
      final rows = await db.customSelect(
        "SELECT name FROM sqlite_master WHERE type = 'index' AND name NOT LIKE 'sqlite_%';",
      ).get();

      final indexNames = rows.map((r) => r.read<String>('name')).toSet();

      final expectedIndices = {
        'idx_journal_single_default',
        'idx_categories_type',
        'idx_categories_journal_id',
        'idx_categories_journal_name_type',
        'idx_wallets_archived',
        'idx_wallets_journal_id',
        'idx_exchange_rates_lookup',
        'idx_tx_journal_time',
        'idx_tx_wallet_time',
        'idx_tx_sync_status',
        'idx_tx_reversal_unique',
        'idx_audit_entity',
        'idx_quarantine_status',
      };

      for (final expected in expectedIndices) {
        expect(indexNames.contains(expected), isTrue,
            reason: 'Indeks $expected wajib terbentuk di database');
      }
    });

    test('5. Kategori bawaan (14 kategori) harus ter-seed secara otomatis dan idempoten', () async {
      final categories = await db.select(db.categoryEntries).get();
      expect(categories.length, equals(14),
          reason: 'Harus ada tepat 14 kategori standar bawaan');

      final expenseCount = categories.where((c) => c.type == 'EXPENSE').length;
      final incomeCount = categories.where((c) => c.type == 'INCOME').length;
      final noteCount = categories.where((c) => c.type == 'NOTE').length;

      expect(expenseCount, equals(8), reason: 'Harus ada 8 kategori pengeluaran');
      expect(incomeCount, equals(5), reason: 'Harus ada 5 kategori pemasukan');
      expect(noteCount, equals(1), reason: 'Harus ada 1 kategori catatan');

      // Verifikasi bahwa tidak ada dompet bawaan atau transaksi fiktif yang ter-seed
      final wallets = await db.select(db.walletEntries).get();
      expect(wallets.isEmpty, isTrue,
          reason: 'Dompet bawaan TIDAK boleh di-seed pada Step 3.2');

      final txs = await db.select(db.transactionEntries).get();
      expect(txs.isEmpty, isTrue,
          reason: 'Transaksi fiktif TIDAK boleh di-seed pada Step 3.2');
    });

    test('6. Database dapat ditutup dan dibuka kembali dengan persistensi data utuh', () async {
      final tempDir = await Directory.systemTemp.createTemp('rinari_reopen_test_');
      final dbFile = File('${tempDir.path}/test_reopen.db');

      try {
        // Sesi 1: Buat database dan masukkan satu entitas jurnal
        final db1 = RinariDatabase(NativeDatabase(dbFile));
        final nowEpoch = DateTime.now().toUtc().millisecondsSinceEpoch;

        await db1.into(db1.journalContextEntries).insert(
              JournalContextEntriesCompanion.insert(
                id: 'journal_test_persist_1',
                name: 'Persisted Journal Test',
                createdAt: nowEpoch,
                updatedAt: nowEpoch,
              ),
            );

        final initialCount = (await db1.select(db1.journalContextEntries).get()).length;
        expect(initialCount, equals(2)); // 'journal_default' + 'journal_test_persist_1'
        await db1.close();

        // Sesi 2: Buka kembali database dari file yang sama
        final db2 = RinariDatabase(NativeDatabase(dbFile));
        expect(db2.schemaVersion, equals(3));

        final reopenedJournals = await db2.select(db2.journalContextEntries).get();
        expect(reopenedJournals.length, equals(2));
        expect(reopenedJournals.any((j) => j.id == 'journal_test_persist_1'), isTrue);
        expect(reopenedJournals.any((j) => j.id == 'journal_default'), isTrue);

        // Pastikan pragma foreign_keys tetap aktif pada sesi koneksi kedua
        final pragmaResult = await db2.customSelect('PRAGMA foreign_keys;').getSingle();
        expect(pragmaResult.read<int>('foreign_keys'), equals(1));

        await db2.close();
      } finally {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    });

    test('7. PRAGMA foreign_key_list verifikasi struktur 14 Foreign Keys', () async {
      // 1. transactions: 4 FKs
      final txFks = await db.customSelect('PRAGMA foreign_key_list(transactions);').get();
      expect(txFks.length, equals(4), reason: 'transactions wajib memiliki 4 FKs');

      final txFkMap = {for (var fk in txFks) fk.read<String>('from'): fk};
      expect(txFkMap['wallet_id']?.read<String>('table'), equals('wallets'));
      expect(txFkMap['wallet_id']?.read<String>('to'), equals('id'));
      expect(txFkMap['wallet_id']?.read<String>('on_delete'), equals('RESTRICT'));

      expect(txFkMap['journal_id']?.read<String>('table'), equals('journal_contexts'));
      expect(txFkMap['journal_id']?.read<String>('to'), equals('id'));
      expect(txFkMap['journal_id']?.read<String>('on_delete'), equals('RESTRICT'));

      expect(txFkMap['category_id']?.read<String>('table'), equals('categories'));
      expect(txFkMap['category_id']?.read<String>('to'), equals('id'));
      expect(txFkMap['category_id']?.read<String>('on_delete'), equals('RESTRICT'));

      expect(txFkMap['reversal_of_transaction_id']?.read<String>('table'), equals('transactions'));
      expect(txFkMap['reversal_of_transaction_id']?.read<String>('to'), equals('id'));
      expect(txFkMap['reversal_of_transaction_id']?.read<String>('on_delete'), equals('RESTRICT'));

      // 2. quarantined_transactions: 4 FKs
      final qFks = await db.customSelect('PRAGMA foreign_key_list(quarantined_transactions);').get();
      expect(qFks.length, equals(4), reason: 'quarantined_transactions wajib memiliki 4 FKs');

      final qFkMap = {for (var fk in qFks) fk.read<String>('from'): fk};
      expect(qFkMap['wallet_id']?.read<String>('table'), equals('wallets'));
      expect(qFkMap['wallet_id']?.read<String>('to'), equals('id'));
      expect(qFkMap['wallet_id']?.read<String>('on_delete'), equals('RESTRICT'));

      expect(qFkMap['journal_id']?.read<String>('table'), equals('journal_contexts'));
      expect(qFkMap['journal_id']?.read<String>('to'), equals('id'));
      expect(qFkMap['journal_id']?.read<String>('on_delete'), equals('RESTRICT'));

      expect(qFkMap['category_id']?.read<String>('table'), equals('categories'));
      expect(qFkMap['category_id']?.read<String>('to'), equals('id'));
      expect(qFkMap['category_id']?.read<String>('on_delete'), equals('RESTRICT'));

      expect(qFkMap['resolved_transaction_id']?.read<String>('table'), equals('transactions'));
      expect(qFkMap['resolved_transaction_id']?.read<String>('to'), equals('id'));
      expect(qFkMap['resolved_transaction_id']?.read<String>('on_delete'), equals('RESTRICT'));

      // 3. audit_events: 6 FKs
      final aFks = await db.customSelect('PRAGMA foreign_key_list(audit_events);').get();
      expect(aFks.length, equals(6), reason: 'audit_events wajib memiliki 6 FKs');

      final aFkMap = {for (var fk in aFks) fk.read<String>('from'): fk};
      expect(aFkMap['transaction_id']?.read<String>('table'), equals('transactions'));
      expect(aFkMap['transaction_id']?.read<String>('to'), equals('id'));
      expect(aFkMap['transaction_id']?.read<String>('on_delete'), equals('RESTRICT'));

      expect(aFkMap['wallet_id']?.read<String>('table'), equals('wallets'));
      expect(aFkMap['wallet_id']?.read<String>('to'), equals('id'));
      expect(aFkMap['wallet_id']?.read<String>('on_delete'), equals('RESTRICT'));

      expect(aFkMap['journal_id']?.read<String>('table'), equals('journal_contexts'));
      expect(aFkMap['journal_id']?.read<String>('to'), equals('id'));
      expect(aFkMap['journal_id']?.read<String>('on_delete'), equals('RESTRICT'));

      expect(aFkMap['quarantine_id']?.read<String>('table'), equals('quarantined_transactions'));
      expect(aFkMap['quarantine_id']?.read<String>('to'), equals('id'));
      expect(aFkMap['quarantine_id']?.read<String>('on_delete'), equals('RESTRICT'));

      expect(aFkMap['category_id']?.read<String>('table'), equals('categories'));
      expect(aFkMap['category_id']?.read<String>('to'), equals('id'));
      expect(aFkMap['category_id']?.read<String>('on_delete'), equals('RESTRICT'));

      expect(aFkMap['exchange_rate_id']?.read<String>('table'), equals('exchange_rates'));
      expect(aFkMap['exchange_rate_id']?.read<String>('to'), equals('id'));
      expect(aFkMap['exchange_rate_id']?.read<String>('on_delete'), equals('RESTRICT'));
    });

    test('8. PRAGMA foreign_key_check tidak menghasilkan pelanggaran', () async {
      final violations = await db.customSelect('PRAGMA foreign_key_check;').get();
      expect(violations.isEmpty, isTrue, reason: 'Tidak boleh ada pelanggaran Foreign Key pada skema');
    });

    test('9. Negative Tests: SQLite menolak relasi Foreign Key yang tidak valid', () async {
      final nowEpoch = DateTime.now().toUtc().millisecondsSinceEpoch;

      // Buat 1 journal valid dan 1 wallet valid untuk kontrol
      await db.customStatement('''
        INSERT INTO journal_contexts (id, name, created_at, updated_at)
        VALUES ('valid_jc_1', 'Jurnal Valid', ?, ?);
      ''', [nowEpoch, nowEpoch]);

      await db.customStatement('''
        INSERT INTO wallets (id, journal_id, name, type, currency_code, initial_balance, created_at, updated_at)
        VALUES ('valid_w_1', 'journal_default', 'Dompet Valid', 'CASH', 'IDR', 0, ?, ?);
      ''', [nowEpoch, nowEpoch]);

      // 9a. Transaksi dengan wallet_id fiktif wajib ditolak
      expect(
        () async => await db.customStatement('''
          INSERT INTO transactions (
            id, wallet_id, journal_id, category_id, type, amount, converted_amount,
            original_currency_code, converted_currency_code, exchange_rate_scaled,
            timestamp, sync_status, is_note, is_system_adjustment, is_reversal,
            is_reversed, is_deleted, created_at, updated_at
          ) VALUES (
            'tx_bad_wallet', 'non_existent_wallet', 'journal_default', 'food',
            'EXPENSE', 10000, 10000, 'IDR', 'IDR', 100000000,
            ?, 'PENDING', 0, 0, 0, 0, 0, ?, ?
          );
        ''', [nowEpoch, nowEpoch, nowEpoch]),
        throwsA(isA<SqliteException>().having((e) => e.message, 'message', anyOf(contains('FOREIGN KEY constraint failed'), contains('WALLET_NOT_FOUND')))),
        reason: 'Transaksi dengan wallet_id tidak valid wajib memicu penolakan (FK atau Trigger WALLET_NOT_FOUND)',
      );

      // 9b. Transaksi dengan journal_id fiktif wajib ditolak
      expect(
        () async => await db.customStatement('''
          INSERT INTO transactions (
            id, wallet_id, journal_id, category_id, type, amount, converted_amount,
            original_currency_code, converted_currency_code, exchange_rate_scaled,
            timestamp, sync_status, is_note, is_system_adjustment, is_reversal,
            is_reversed, is_deleted, created_at, updated_at
          ) VALUES (
            'tx_bad_journal', 'valid_w_1', 'non_existent_journal', 'food',
            'EXPENSE', 10000, 10000, 'IDR', 'IDR', 100000000,
            ?, 'PENDING', 0, 0, 0, 0, 0, ?, ?
          );
        ''', [nowEpoch, nowEpoch, nowEpoch]),
        throwsA(isA<SqliteException>().having((e) => e.message, 'message', anyOf(contains('FOREIGN KEY constraint failed'), contains('TX_WALLET_JOURNAL_MISMATCH'), contains('TX_CATEGORY_JOURNAL_MISMATCH')))),
        reason: 'Transaksi dengan journal_id tidak valid wajib memicu penolakan',
      );

      // 9c. Transaksi dengan category_id fiktif wajib ditolak
      expect(
        () async => await db.customStatement('''
          INSERT INTO transactions (
            id, wallet_id, journal_id, category_id, type, amount, converted_amount,
            original_currency_code, converted_currency_code, exchange_rate_scaled,
            timestamp, sync_status, is_note, is_system_adjustment, is_reversal,
            is_reversed, is_deleted, created_at, updated_at
          ) VALUES (
            'tx_bad_cat', 'valid_w_1', 'journal_default', 'non_existent_cat',
            'EXPENSE', 10000, 10000, 'IDR', 'IDR', 100000000,
            ?, 'PENDING', 0, 0, 0, 0, 0, ?, ?
          );
        ''', [nowEpoch, nowEpoch, nowEpoch]),
        throwsA(isA<SqliteException>().having((e) => e.message, 'message', anyOf(contains('FOREIGN KEY constraint failed'), contains('TX_CATEGORY_JOURNAL_MISMATCH')))),
        reason: 'Transaksi dengan category_id tidak valid wajib memicu penolakan',
      );

      // 9d. Karantina dengan wallet_id fiktif wajib ditolak
      expect(
        () async => await db.customStatement('''
          INSERT INTO quarantined_transactions (
            id, legacy_transaction_id, wallet_id, journal_id, category_id, type, amount,
            original_currency_code, quarantine_reason, quarantined_at, status
          ) VALUES (
            'q_bad_wallet', 'leg_1', 'non_existent_wallet', 'journal_default', 'food', 'EXPENSE', 10000,
            'IDR', 'Missing wallet', ?, 'QUARANTINED'
          );
        ''', [nowEpoch]),
        throwsA(isA<SqliteException>().having((e) => e.message, 'message', contains('FOREIGN KEY constraint failed'))),
        reason: 'Karantina dengan wallet_id tidak valid wajib memicu SqliteException(787)',
      );

      // 9e. Audit event dengan transaction_id fiktif wajib ditolak
      expect(
        () async => await db.customStatement('''
          INSERT INTO audit_events (
            id, entity_type, entity_id, action, transaction_id, payload_json, created_at
          ) VALUES (
            'aud_bad_tx', 'TRANSACTION', 'non_existent_tx', 'INSERT', 'non_existent_tx', '{}', ?
          );
        ''', [nowEpoch]),
        throwsA(isA<SqliteException>().having((e) => e.message, 'message', contains('FOREIGN KEY constraint failed'))),
        reason: 'Audit event dengan transaction_id tidak valid wajib memicu SqliteException(787)',
      );

      // 9f. Penghapusan parent record (ON DELETE RESTRICT) wajib ditolak
      // Insert satu transaksi sah terlebih dahulu
      await db.customStatement('''
        INSERT INTO transactions (
          id, wallet_id, journal_id, category_id, type, amount, converted_amount,
          original_currency_code, converted_currency_code, exchange_rate_scaled,
          timestamp, sync_status, is_note, is_system_adjustment, is_reversal,
          is_reversed, is_deleted, created_at, updated_at
        ) VALUES (
          'tx_for_restrict', 'valid_w_1', 'journal_default', 'food',
          'EXPENSE', 10000, 10000, 'IDR', 'IDR', 100000000,
          ?, 'PENDING', 0, 0, 0, 0, 0, ?, ?
        );
      ''', [nowEpoch, nowEpoch, nowEpoch]);

      // Hapus wallet yang sedang direferensikan oleh transaksi di atas
      expect(
        () async => await db.customStatement("DELETE FROM wallets WHERE id = 'valid_w_1';"),
        throwsA(isA<SqliteException>().having((e) => e.message, 'message', contains('FOREIGN KEY constraint failed'))),
        reason: 'Penghapusan parent record yang sedang direferensikan wajib ditolak oleh ON DELETE RESTRICT (787)',
      );
    });

    test('10. Positive Tests: Relasi valid dan nullable foreign keys berhasil disimpan', () async {
      final nowEpoch = DateTime.now().toUtc().millisecondsSinceEpoch;

      // 10a. Buat parent records yang sah
      await db.customStatement('''
        INSERT INTO journal_contexts (id, name, created_at, updated_at)
        VALUES ('jc_pos_1', 'Jurnal Positif', ?, ?);
      ''', [nowEpoch, nowEpoch]);

      await db.customStatement('''
        INSERT INTO wallets (id, name, type, currency_code, initial_balance, journal_id, created_at, updated_at)
        VALUES ('w_pos_1', 'Dompet Positif', 'BANK', 'IDR', 1000000, 'journal_default', ?, ?);
      ''', [nowEpoch, nowEpoch]);

      // 10b. Simpan transaksi sah
      await db.customStatement('''
        INSERT INTO transactions (
          id, wallet_id, journal_id, category_id, type, amount, converted_amount,
          original_currency_code, converted_currency_code, exchange_rate_scaled,
          timestamp, sync_status, is_note, is_system_adjustment, is_reversal,
          is_reversed, is_deleted, created_at, updated_at
        ) VALUES (
          'tx_pos_1', 'w_pos_1', 'journal_default', 'food',
          'EXPENSE', 25000, 25000, 'IDR', 'IDR', 100000000,
          ?, 'PENDING', 0, 0, 0, 0, 0, ?, ?
        );
      ''', [nowEpoch, nowEpoch, nowEpoch]);

      final tx = await (db.select(db.transactionEntries)..where((t) => t.id.equals('tx_pos_1'))).getSingle();
      expect(tx.walletId, equals('w_pos_1'));
      expect(tx.journalId, equals('journal_default'));
      expect(tx.categoryId, equals('food'));

      // 10c. Nullable Foreign Key: Simpan catatan reflektif (NOTE) dengan wallet_id = NULL dan category_id = NULL
      await db.customStatement('''
        INSERT INTO transactions (
          id, wallet_id, journal_id, category_id, type, amount, converted_amount,
          original_currency_code, converted_currency_code, exchange_rate_scaled,
          timestamp, sync_status, is_note, is_system_adjustment, is_reversal,
          is_reversed, is_deleted, created_at, updated_at
        ) VALUES (
          'tx_note_pos_1', NULL, 'journal_default', NULL,
          'NOTE', 0, 0, 'IDR', 'IDR', 100000000,
          ?, 'PENDING', 1, 0, 0, 0, 0, ?, ?
        );
      ''', [nowEpoch, nowEpoch, nowEpoch]);

      final noteTx = await (db.select(db.transactionEntries)..where((t) => t.id.equals('tx_note_pos_1'))).getSingle();
      expect(noteTx.walletId, isNull);
      expect(noteTx.categoryId, isNull);
      expect(noteTx.journalId, equals('journal_default'));

      // 10d. Simpan Audit Event yang sah mengacu ke tx_pos_1
      await db.customStatement('''
        INSERT INTO audit_events (
          id, entity_type, entity_id, action, transaction_id, payload_json, created_at
        ) VALUES (
          'aud_pos_1', 'TRANSACTION', 'tx_pos_1', 'INSERT', 'tx_pos_1', '{"amount":25000}', ?
        );
      ''', [nowEpoch]);

      final audit = await (db.select(db.auditEventEntries)..where((a) => a.id.equals('aud_pos_1'))).getSingle();
      expect(audit.transactionId, equals('tx_pos_1'));
      expect(audit.walletId, isNull);

      // 10e. Verifikasi pragma foreign_key_check tetap bersih (0 violations)
      final violations = await db.customSelect('PRAGMA foreign_key_check;').get();
      expect(violations.isEmpty, isTrue);
    });
  });
}
