import 'package:drift/drift.dart';
import '../../database/rinari_database.dart';
import '../../models/wallet.dart';
import '../interfaces/wallet_repository.dart';
import '../mappers/icon_codec.dart';
import '../mappers/wallet_mapper.dart';

class DriftWalletRepository implements WalletRepository {
  final RinariDatabase db;

  DriftWalletRepository(this.db);

  @override
  Future<List<Wallet>> getAllWallets({bool includeArchived = false, String? journalId}) async {
    final query = db.select(db.walletEntries)
      ..orderBy([
        (t) => OrderingTerm(expression: t.isArchived, mode: OrderingMode.asc),
        (t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc),
      ]);

    if (!includeArchived) {
      query.where((t) => t.isArchived.equals(0));
    }
    if (journalId != null) {
      query.where((t) => t.journalId.equals(journalId));
    }

    final rows = await query.get();
    final results = <Wallet>[];
    for (final row in rows) {
      final balance = await _computeBalance(row.id, row.initialBalance, journalId: row.journalId);
      results.add(WalletMapper.toDomain(row, calculatedBalance: balance.toDouble()));
    }
    return results;
  }

  @override
  Future<List<Wallet>> getWalletsByJournal(String journalId, {bool includeArchived = false}) async {
    return getAllWallets(includeArchived: includeArchived, journalId: journalId);
  }

  @override
  Future<Wallet?> getWalletById(String id) async {
    final query = db.select(db.walletEntries)..where((t) => t.id.equals(id));
    final row = await query.getSingleOrNull();
    if (row == null) return null;
    final balance = await _computeBalance(row.id, row.initialBalance, journalId: row.journalId);
    return WalletMapper.toDomain(row, calculatedBalance: balance.toDouble());
  }

  @override
  Future<void> createWallet(
    Wallet wallet, {
    int? initialBalance,
    int? colorValue,
    String? iconCode,
  }) async {
    final companion = WalletMapper.toCompanion(
      wallet,
      initialBalance: initialBalance,
      colorValue: colorValue,
      iconCode: iconCode,
    );
    await db.into(db.walletEntries).insert(companion);
  }

  @override
  Future<void> updateWallet(Wallet wallet) async {
    final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;
    await (db.update(db.walletEntries)..where((t) => t.id.equals(wallet.id))).write(
      WalletEntriesCompanion(
        name: Value(wallet.name),
        type: Value(WalletMapper.mapTypeToDb(wallet.type)),
        iconCode: Value(IconCodec.encode(wallet.icon)),
        updatedAt: Value(nowMs),
      ),
    );
  }

  @override
  Future<void> archiveWallet(String id) async {
    final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;
    await (db.update(db.walletEntries)..where((t) => t.id.equals(id))).write(
      WalletEntriesCompanion(
        isArchived: const Value(1),
        archivedAt: Value(nowMs),
        updatedAt: Value(nowMs),
      ),
    );
  }

  @override
  Future<void> unarchiveWallet(String id) async {
    final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;
    await (db.update(db.walletEntries)..where((t) => t.id.equals(id))).write(
      WalletEntriesCompanion(
        isArchived: const Value(0),
        archivedAt: const Value(null),
        updatedAt: Value(nowMs),
      ),
    );
  }

  @override
  Future<int> getCalculatedBalance(String id) async {
    final query = db.select(db.walletEntries)..where((t) => t.id.equals(id));
    final row = await query.getSingleOrNull();
    if (row == null) return 0;
    return _computeBalance(row.id, row.initialBalance, journalId: row.journalId);
  }

  @override
  Future<void> reconcileWallet({
    required String walletId,
    required Map<String, int> initialBalanceByJournal,
  }) async {
    await db.transaction(() async {
      final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;

      // 1. Validasi keberadaan dompet dan perlindungan rekonsiliasi ganda (WARNING-3)
      final walletRow = await (db.select(db.walletEntries)..where((t) => t.id.equals(walletId))).getSingleOrNull();
      if (walletRow == null) {
        throw ArgumentError('WALLET_NOT_FOUND: Dompet dengan ID "$walletId" tidak ditemukan.');
      }
      if (walletRow.reconciliationStatus == 'RESOLVED') {
        throw StateError(
          'WALLET_ALREADY_RESOLVED: Dompet "${walletRow.name}" ($walletId) telah selesai direkonsiliasi dan tidak dapat direkonsiliasi ulang.',
        );
      }

      final totalHistoricalInitial = walletRow.initialBalance;

      // 2. Validasi nilai non-negatif dan konsistensi matematis (WARNING-1)
      for (final entry in initialBalanceByJournal.entries) {
        final allocAmount = entry.value;
        if (allocAmount < 0) {
          throw ArgumentError(
            'INVALID_ALLOCATION_AMOUNT: Alokasi untuk jurnal "${entry.key}" bernilai negatif ($allocAmount). Alokasi saldo awal wajib berupa bilangan bulat non-negatif (>= 0).',
          );
        }
      }

      final allocatedTotal = initialBalanceByJournal.values.fold<int>(0, (sum, val) => sum + val);
      if (allocatedTotal != totalHistoricalInitial) {
        throw ArgumentError(
          'RECONCILIATION_BALANCE_MISMATCH: Total alokasi ($allocatedTotal) wajib sama persis dengan saldo awal historis ($totalHistoricalInitial).',
        );
      }

      // 3. Cakupan seluruh transaksi historis (WARNING-2)
      // Identifikasi seluruh jurnal yang memiliki transaksi historis terkait wallet ini (termasuk jurnal arsip)
      final txJournalRows = await db.customSelect(
        'SELECT DISTINCT journal_id FROM transactions WHERE wallet_id = ?;',
        variables: [Variable.withString(walletId)],
        readsFrom: {db.transactionEntries},
      ).get();
      final journalsWithTransactions = txJournalRows.map((r) => r.read<String>('journal_id')).toSet();

      final baseJournalId = walletRow.journalId;
      final baseAllocation = initialBalanceByJournal[baseJournalId] ?? 0;

      // Himpun seluruh jurnal yang terlibat: jurnal dengan alokasi saldo awal ATAU memiliki transaksi historis
      final allInvolvedJournals = <String>{...initialBalanceByJournal.keys, ...journalsWithTransactions};

      // 4. Perbarui dompet basis dengan alokasi untuk baseJournalId dan status RESOLVED
      await (db.update(db.walletEntries)..where((t) => t.id.equals(walletId))).write(
        WalletEntriesCompanion(
          initialBalance: Value(baseAllocation),
          reconciliationStatus: const Value('RESOLVED'),
          updatedAt: Value(nowMs),
        ),
      );

      // 5. Untuk setiap jurnal lain yang terlibat:
      for (final jId in allInvolvedJournals) {
        if (jId == baseJournalId) continue;

        final jRow = await (db.select(db.journalContextEntries)..where((t) => t.id.equals(jId))).getSingleOrNull();
        if (jRow == null) {
          throw StateError(
            'JOURNAL_NOT_FOUND: Transaksi historis dompet "$walletId" merujuk jurnal "$jId" yang tidak ditemukan di basis data. Rekonsiliasi dibatalkan demi keamanan data.',
          );
        }

        final companionWalletId = '${walletId}_$jId';
        final allocAmount = initialBalanceByJournal[jId] ?? 0;

        // Buat companion wallet di jurnal ini
        await db.into(db.walletEntries).insert(
          WalletEntriesCompanion(
            id: Value(companionWalletId),
            journalId: Value(jId),
            name: Value('${walletRow.name} (${jRow.name})'),
            type: Value(walletRow.type),
            currencyCode: Value(walletRow.currencyCode),
            initialBalance: Value(allocAmount),
            iconCode: Value(walletRow.iconCode),
            colorValue: Value(walletRow.colorValue),
            reconciliationStatus: const Value('RESOLVED'),
            isArchived: const Value(0),
            createdAt: Value(nowMs),
            updatedAt: Value(nowMs),
          ),
          mode: InsertMode.insertOrReplace,
        );

        // Alihkan transaksi historis milik jurnal ini ke companion wallet
        await db.customStatement('''
          UPDATE transactions 
          SET wallet_id = ? 
          WHERE wallet_id = ? AND journal_id = ?;
        ''', [companionWalletId, walletId, jId]);
      }

      // 6. Verifikasi final bahwa tidak ada transaksi historis lintas-jurnal yang tertinggal
      final unhandledCheck = await db.customSelect(
        'SELECT COUNT(*) as c FROM transactions WHERE wallet_id = ? AND journal_id != ?;',
        variables: [Variable.withString(walletId), Variable.withString(baseJournalId)],
        readsFrom: {db.transactionEntries},
      ).getSingle();
      final unhandledCount = unhandledCheck.read<int>('c');
      if (unhandledCount > 0) {
        throw StateError(
          'UNHANDLED_HISTORICAL_TRANSACTIONS: Terdapat $unhandledCount transaksi historis yang tidak berhasil dialihkan ke jurnal yang sesuai. Rekonsiliasi dibatalkan.',
        );
      }
    });
  }

  @override
  Stream<List<Wallet>> watchWallets({bool includeArchived = false, String? journalId}) {
    final query = db.select(db.walletEntries)
      ..orderBy([
        (t) => OrderingTerm(expression: t.isArchived, mode: OrderingMode.asc),
        (t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc),
      ]);

    if (!includeArchived) {
      query.where((t) => t.isArchived.equals(0));
    }
    if (journalId != null) {
      query.where((t) => t.journalId.equals(journalId));
    }

    return query.watch().asyncMap((rows) async {
      final results = <Wallet>[];
      for (final row in rows) {
        final balance = await _computeBalance(row.id, row.initialBalance, journalId: row.journalId);
        results.add(WalletMapper.toDomain(row, calculatedBalance: balance.toDouble()));
      }
      return results;
    });
  }

  /// Menghitung saldo riil dompet dari initial_balance dan mutasi transaksi aktif
  Future<int> _computeBalance(String walletId, int initialBalance, {String? journalId}) async {
    if (journalId != null) {
      final result = await db.customSelect(
        '''
        SELECT 
          ? + 
          COALESCE((SELECT SUM(converted_amount) FROM transactions WHERE wallet_id = ? AND journal_id = ? AND type = 'INCOME' AND is_deleted = 0 AND is_note = 0), 0) - 
          COALESCE((SELECT SUM(converted_amount) FROM transactions WHERE wallet_id = ? AND journal_id = ? AND type = 'EXPENSE' AND is_deleted = 0 AND is_note = 0), 0) AS current_balance;
        ''',
        variables: [
          Variable.withInt(initialBalance),
          Variable.withString(walletId),
          Variable.withString(journalId),
          Variable.withString(walletId),
          Variable.withString(journalId),
        ],
        readsFrom: {db.transactionEntries, db.walletEntries},
      ).getSingle();

      return result.read<int>('current_balance');
    }

    final result = await db.customSelect(
      '''
      SELECT 
        ? + 
        COALESCE((SELECT SUM(converted_amount) FROM transactions WHERE wallet_id = ? AND type = 'INCOME' AND is_deleted = 0 AND is_note = 0), 0) - 
        COALESCE((SELECT SUM(converted_amount) FROM transactions WHERE wallet_id = ? AND type = 'EXPENSE' AND is_deleted = 0 AND is_note = 0), 0) AS current_balance;
      ''',
      variables: [
        Variable.withInt(initialBalance),
        Variable.withString(walletId),
        Variable.withString(walletId),
      ],
      readsFrom: {db.transactionEntries, db.walletEntries},
    ).getSingle();

    return result.read<int>('current_balance');
  }
}
