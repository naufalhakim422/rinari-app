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
  Future<List<Wallet>> getAllWallets({bool includeArchived = false}) async {
    final query = db.select(db.walletEntries)
      ..orderBy([
        (t) => OrderingTerm(expression: t.isArchived, mode: OrderingMode.asc),
        (t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc),
      ]);

    if (!includeArchived) {
      query.where((t) => t.isArchived.equals(0));
    }

    final rows = await query.get();
    final results = <Wallet>[];
    for (final row in rows) {
      final balance = await _computeBalance(row.id, row.initialBalance);
      results.add(WalletMapper.toDomain(row, calculatedBalance: balance.toDouble()));
    }
    return results;
  }

  @override
  Future<Wallet?> getWalletById(String id) async {
    final query = db.select(db.walletEntries)..where((t) => t.id.equals(id));
    final row = await query.getSingleOrNull();
    if (row == null) return null;
    final balance = await _computeBalance(row.id, row.initialBalance);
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
    return _computeBalance(row.id, row.initialBalance);
  }

  @override
  Stream<List<Wallet>> watchWallets({bool includeArchived = false}) {
    final query = db.select(db.walletEntries)
      ..orderBy([
        (t) => OrderingTerm(expression: t.isArchived, mode: OrderingMode.asc),
        (t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc),
      ]);

    if (!includeArchived) {
      query.where((t) => t.isArchived.equals(0));
    }

    return query.watch().asyncMap((rows) async {
      final results = <Wallet>[];
      for (final row in rows) {
        final balance = await _computeBalance(row.id, row.initialBalance);
        results.add(WalletMapper.toDomain(row, calculatedBalance: balance.toDouble()));
      }
      return results;
    });
  }

  /// Menghitung saldo riil dompet dari initial_balance dan mutasi transaksi aktif
  Future<int> _computeBalance(String walletId, int initialBalance) async {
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
