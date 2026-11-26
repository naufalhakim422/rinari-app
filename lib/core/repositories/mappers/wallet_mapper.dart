import 'package:drift/drift.dart';
import '../../database/rinari_database.dart';
import '../../models/wallet.dart';
import 'icon_codec.dart';

class WalletMapper {
  static WalletType mapTypeToDomain(String dbType) {
    switch (dbType.toUpperCase()) {
      case 'CASH':
        return WalletType.cash;
      case 'BANK':
        return WalletType.bank;
      case 'EWALLET':
        return WalletType.ewallet;
      case 'SAVINGS':
        return WalletType.savings;
      default:
        return WalletType.cash;
    }
  }

  static String mapTypeToDb(WalletType domainType) {
    switch (domainType) {
      case WalletType.cash:
        return 'CASH';
      case WalletType.bank:
        return 'BANK';
      case WalletType.ewallet:
        return 'EWALLET';
      case WalletType.savings:
        return 'SAVINGS';
    }
  }

  static Wallet toDomain(WalletEntry entry, {double? calculatedBalance}) {
    return Wallet(
      id: entry.id,
      journalId: entry.journalId,
      name: entry.name,
      type: mapTypeToDomain(entry.type),
      balance: calculatedBalance ?? entry.initialBalance.toDouble(),
      currency: entry.currencyCode,
      isArchived: entry.isArchived == 1,
      reconciliationStatus: entry.reconciliationStatus,
    );
  }

  static WalletEntriesCompanion toCompanion(
    Wallet domain, {
    int? initialBalance,
    int? colorValue,
    String? iconCode,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? archivedAt,
  }) {
    final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;
    final createdMs = createdAt?.toUtc().millisecondsSinceEpoch ?? nowMs;
    final updatedMs = updatedAt?.toUtc().millisecondsSinceEpoch ?? createdMs;
    if (domain.balance != domain.balance.roundToDouble()) {
      throw ArgumentError(
        'FRACTIONAL_BALANCE_NOT_SUPPORTED: Saldo dompet pecahan (${domain.balance}) tidak didukung pada skema penyimpanan whole-unit integer SQLite RINARI.',
      );
    }

    final initialBal = initialBalance ?? domain.balance.round();

    return WalletEntriesCompanion(
      id: Value(domain.id),
      journalId: Value(domain.journalId),
      name: Value(domain.name),
      type: Value(mapTypeToDb(domain.type)),
      currencyCode: Value(domain.currency.toUpperCase()),
      initialBalance: Value(initialBal),
      iconCode: Value(iconCode ?? IconCodec.encode(domain.icon)),
      colorValue: Value(colorValue ?? 4282548848),
      reconciliationStatus: Value(domain.reconciliationStatus),
      isArchived: Value(domain.isArchived ? 1 : 0),
      archivedAt: Value(archivedAt != null
          ? archivedAt.toUtc().millisecondsSinceEpoch
          : (domain.isArchived ? updatedMs : null)),
      createdAt: Value(createdMs),
      updatedAt: Value(updatedMs),
    );
  }
}
