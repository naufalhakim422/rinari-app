import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rinari_app/core/database/rinari_database.dart';
import 'package:rinari_app/core/models/audit_event.dart';
import 'package:rinari_app/core/models/category_item.dart';
import 'package:rinari_app/core/models/exchange_rate.dart';
import 'package:rinari_app/core/models/journal_context.dart';
import 'package:rinari_app/core/models/quarantined_transaction.dart';
import 'package:rinari_app/core/models/transaction_item.dart';
import 'package:rinari_app/core/models/wallet.dart';
import 'package:rinari_app/core/repositories/mappers/audit_mapper.dart';
import 'package:rinari_app/core/repositories/mappers/category_mapper.dart';
import 'package:rinari_app/core/repositories/mappers/exchange_rate_mapper.dart';
import 'package:rinari_app/core/repositories/mappers/icon_codec.dart';
import 'package:rinari_app/core/repositories/mappers/journal_mapper.dart';
import 'package:rinari_app/core/repositories/mappers/quarantine_mapper.dart';
import 'package:rinari_app/core/repositories/mappers/transaction_mapper.dart';
import 'package:rinari_app/core/repositories/mappers/wallet_mapper.dart';

void main() {
  group('Model Mapping Layer Tests (Step 3.4)', () {
    test('1. IconCodec bidirectional encoding and decoding', () {
      expect(IconCodec.decode('restaurant'), Icons.restaurant_outlined);
      expect(IconCodec.decode('account_balance_wallet'), Icons.account_balance_wallet_outlined);
      expect(IconCodec.decode('person'), Icons.person_outline);
      expect(IconCodec.decode('unknown_icon_code'), Icons.category_outlined);

      expect(IconCodec.encode(Icons.restaurant_outlined), 'restaurant');
      expect(IconCodec.encode(Icons.savings_outlined), 'savings');
    });

    test('2. CategoryMapper domain <-> companion and entry', () {
      const domain = CategoryItem(
        id: 'food',
        name: 'Makanan & Minuman',
        icon: Icons.restaurant_outlined,
        type: TransactionType.expense,
      );

      final companion = CategoryMapper.toCompanion(domain, isDefault: true);
      expect(companion.id.value, 'food');
      expect(companion.name.value, 'Makanan & Minuman');
      expect(companion.type.value, 'EXPENSE');
      expect(companion.iconCode.value, 'restaurant');
      expect(companion.isDefault.value, 1);

      const entry = CategoryEntry(
        id: 'salary',
        journalId: 'journal_default',
        name: 'Gaji Pokok',
        type: 'INCOME',
        iconCode: 'payments',
        colorValue: 4281240400,
        isDefault: 1,
        createdAt: 1715000000000,
        updatedAt: 1715000000000,
      );

      final mappedDomain = CategoryMapper.toDomain(entry);
      expect(mappedDomain.id, 'salary');
      expect(mappedDomain.journalId, 'journal_default');
      expect(mappedDomain.name, 'Gaji Pokok');
      expect(mappedDomain.type, TransactionType.income);
      expect(mappedDomain.icon, Icons.payments_outlined);
    });

    test('3. JournalMapper domain <-> companion and entry', () {
      const domain = JournalContext(
        id: 'j_personal',
        name: 'Jurnal Pribadi',
        description: 'Keuangan harian',
        icon: Icons.person_outline,
        isDefault: true,
      );

      final companion = JournalMapper.toCompanion(domain);
      expect(companion.id.value, 'j_personal');
      expect(companion.name.value, 'Jurnal Pribadi');
      expect(companion.description.value, 'Keuangan harian');
      expect(companion.iconCode.value, 'person');
      expect(companion.isDefault.value, 1);

      const entry = JournalContextEntry(
        id: 'j_business',
        name: 'Studio Freelance',
        description: 'Proyek desain',
        iconCode: 'business_center',
        colorValue: 4282548848,
        isDefault: 0,
        isArchived: 0,
        archivedAt: null,
        createdAt: 1715000000000,
        updatedAt: 1715000000000,
      );

      final mappedDomain = JournalMapper.toDomain(entry);
      expect(mappedDomain.id, 'j_business');
      expect(mappedDomain.name, 'Studio Freelance');
      expect(mappedDomain.isDefault, false);
      expect(mappedDomain.isArchived, false);
      expect(mappedDomain.icon, Icons.business_center_outlined);
    });

    test('4. WalletMapper domain <-> companion and entry with calculated balance', () {
      const domain = Wallet(
        id: 'w_cash',
        name: 'Dompet Tunai',
        type: WalletType.cash,
        balance: 250000.0,
        currency: 'IDR',
        isArchived: false,
      );

      final companion = WalletMapper.toCompanion(domain, initialBalance: 250000);
      expect(companion.id.value, 'w_cash');
      expect(companion.name.value, 'Dompet Tunai');
      expect(companion.type.value, 'CASH');
      expect(companion.currencyCode.value, 'IDR');
      expect(companion.initialBalance.value, 250000);
      expect(companion.isArchived.value, 0);

      const entry = WalletEntry(
        id: 'w_bank',
        journalId: 'journal_default',
        name: 'BCA Utama',
        type: 'BANK',
        currencyCode: 'IDR',
        initialBalance: 1000000,
        iconCode: 'account_balance',
        colorValue: 4282548848,
        isArchived: 0,
        archivedAt: null,
        reconciliationStatus: 'RESOLVED',
        createdAt: 1715000000000,
        updatedAt: 1715000000000,
      );

      // Mapping with calculated balance override (e.g. from transaction aggregation)
      final mappedDomain = WalletMapper.toDomain(entry, calculatedBalance: 1750000.0);
      expect(mappedDomain.id, 'w_bank');
      expect(mappedDomain.name, 'BCA Utama');
      expect(mappedDomain.type, WalletType.bank);
      expect(mappedDomain.balance, 1750000.0);
      expect(mappedDomain.currency, 'IDR');
      expect(mappedDomain.isArchived, false);
    });

    test('5. TransactionMapper financial transaction mapping (EXPENSE & INCOME)', () {
      final txDate = DateTime.utc(2026, 5, 10, 14, 30);
      final domain = TransactionItem(
        id: 'tx_exp_1',
        description: 'Beli Nasi Padang',
        amount: 28000.0,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: 'w_cash',
        journalId: 'j_personal',
        timestamp: txDate,
        rawInputText: 'nasi padang 28k',
        isNote: false,
      );

      final companion = TransactionMapper.toCompanion(domain);
      expect(companion.id.value, 'tx_exp_1');
      expect(companion.type.value, 'EXPENSE');
      expect(companion.amount.value, 28000);
      expect(companion.convertedAmount.value, 28000);
      expect(companion.originalCurrencyCode.value, 'IDR');
      expect(companion.convertedCurrencyCode.value, 'IDR');
      expect(companion.exchangeRateScaled.value, 100000000);
      expect(companion.isNote.value, 0);
      expect(companion.walletId.value, 'w_cash');
      expect(companion.categoryId.value, 'food');
      expect(companion.timestamp.value, txDate.millisecondsSinceEpoch);

      final entry = TransactionEntry(
        id: 'tx_inc_1',
        walletId: 'w_bank',
        journalId: 'j_personal',
        categoryId: 'salary',
        type: 'INCOME',
        amount: 8500000,
        convertedAmount: 8500000,
        originalCurrencyCode: 'IDR',
        convertedCurrencyCode: 'IDR',
        exchangeRateScaled: 100000000,
        timestamp: txDate.millisecondsSinceEpoch,
        timezoneName: 'Asia/Jakarta',
        timezoneOffsetMinutes: 420,
        description: 'Gaji Bulanan',
        rawInputText: 'gaji masuk 8.5jt',
        syncStatus: 'PENDING',
        isNote: 0,
        isSystemAdjustment: 0,
        isReversal: 0,
        reversalOfTransactionId: null,
        isReversed: 0,
        isDeleted: 0,
        deletedAt: null,
        createdAt: txDate.millisecondsSinceEpoch,
        updatedAt: txDate.millisecondsSinceEpoch,
      );

      final mappedDomain = TransactionMapper.toDomain(entry);
      expect(mappedDomain.id, 'tx_inc_1');
      expect(mappedDomain.description, 'Gaji Bulanan');
      expect(mappedDomain.amount, 8500000.0);
      expect(mappedDomain.type, TransactionType.income);
      expect(mappedDomain.categoryId, 'salary');
      expect(mappedDomain.walletId, 'w_bank');
      expect(mappedDomain.isNote, false);
      expect(mappedDomain.timestamp.millisecondsSinceEpoch, txDate.millisecondsSinceEpoch);
    });

    test('6. TransactionMapper NOTE transaction mapping contract', () {
      final txDate = DateTime.utc(2026, 5, 10, 15, 0);
      final domain = TransactionItem(
        id: 'tx_note_1',
        description: 'Perasaan tenang hari ini setelah budgeting',
        amount: 0.0,
        type: TransactionType.note,
        categoryId: '',
        walletId: '',
        journalId: 'j_personal',
        timestamp: txDate,
        rawInputText: 'renungan budgeting',
        isNote: true,
      );

      final companion = TransactionMapper.toCompanion(domain);
      expect(companion.id.value, 'tx_note_1');
      expect(companion.type.value, 'NOTE');
      expect(companion.isNote.value, 1);
      expect(companion.amount.value, 0);
      expect(companion.convertedAmount.value, 0);
      expect(companion.exchangeRateScaled.value, 100000000);
      expect(companion.walletId.value, isNull);
      expect(companion.categoryId.value, isNull);
      expect(companion.originalCurrencyCode.value, companion.convertedCurrencyCode.value);

      final entry = TransactionEntry(
        id: 'tx_note_2',
        walletId: null,
        journalId: 'j_personal',
        categoryId: null,
        type: 'NOTE',
        amount: 0,
        convertedAmount: 0,
        originalCurrencyCode: 'IDR',
        convertedCurrencyCode: 'IDR',
        exchangeRateScaled: 100000000,
        timestamp: txDate.millisecondsSinceEpoch,
        timezoneName: 'Asia/Jakarta',
        timezoneOffsetMinutes: 420,
        description: 'Catatan finansial',
        rawInputText: 'refleksi',
        syncStatus: 'PENDING',
        isNote: 1,
        isSystemAdjustment: 0,
        isReversal: 0,
        reversalOfTransactionId: null,
        isReversed: 0,
        isDeleted: 0,
        deletedAt: null,
        createdAt: txDate.millisecondsSinceEpoch,
        updatedAt: txDate.millisecondsSinceEpoch,
      );

      final mappedDomain = TransactionMapper.toDomain(entry);
      expect(mappedDomain.id, 'tx_note_2');
      expect(mappedDomain.amount, 0.0);
      expect(mappedDomain.isNote, true);
      expect(mappedDomain.type, TransactionType.note);
      expect(mappedDomain.walletId, '');
      expect(mappedDomain.categoryId, '');
    });

    test('7. TransactionMapper multi-currency mapping', () {
      final txDate = DateTime.utc(2026, 5, 10, 16, 0);
      final domain = TransactionItem(
        id: 'tx_usd_1',
        description: 'SaaS Subscription USD',
        amount: 10.0, // 10 USD
        type: TransactionType.expense,
        categoryId: 'bills',
        walletId: 'w_bank',
        journalId: 'j_personal',
        timestamp: txDate,
      );

      final companion = TransactionMapper.toCompanion(
        domain,
        originalCurrencyCode: 'USD',
        convertedCurrencyCode: 'IDR',
        exchangeRateScaled: 1600000000000, // 1 USD = 16,000 IDR
        convertedAmount: 160000, // 160,000 IDR
      );

      expect(companion.amount.value, 10);
      expect(companion.convertedAmount.value, 160000);
      expect(companion.originalCurrencyCode.value, 'USD');
      expect(companion.convertedCurrencyCode.value, 'IDR');
      expect(companion.exchangeRateScaled.value, 1600000000000);
    });

    test('8. ExchangeRateMapper domain <-> companion and entry', () {
      final now = DateTime.utc(2026, 5, 10, 0, 0);
      final domain = ExchangeRate(
        id: 'rate_usd_idr',
        baseCurrency: 'USD',
        targetCurrency: 'IDR',
        rateScaled: 1625000000000,
        effectiveDate: now,
        createdAt: now,
      );

      expect(domain.rate, 16250.0);

      final companion = ExchangeRateMapper.toCompanion(domain);
      expect(companion.id.value, 'rate_usd_idr');
      expect(companion.baseCurrency.value, 'USD');
      expect(companion.targetCurrency.value, 'IDR');
      expect(companion.rateScaled.value, 1625000000000);
      expect(companion.effectiveDate.value, now.millisecondsSinceEpoch);

      final entry = ExchangeRateEntry(
        id: 'rate_sgd_idr',
        baseCurrency: 'SGD',
        targetCurrency: 'IDR',
        rateScaled: 1200000000000,
        effectiveDate: now.millisecondsSinceEpoch,
        createdAt: now.millisecondsSinceEpoch,
      );

      final mappedDomain = ExchangeRateMapper.toDomain(entry);
      expect(mappedDomain.id, 'rate_sgd_idr');
      expect(mappedDomain.rate, 12000.0);
    });

    test('9. QuarantineMapper domain <-> companion and entry', () {
      final now = DateTime.utc(2026, 5, 10, 10, 0);
      final domain = QuarantinedTransaction(
        id: 'q_item_1',
        legacyTransactionId: 'leg_99',
        walletId: 'w_cash',
        journalId: 'j_personal',
        categoryId: 'food',
        type: TransactionType.expense,
        amount: 15000,
        originalCurrencyCode: 'IDR',
        description: 'Kopi Kenangan',
        rawInputText: 'kopi 15k',
        quarantineReason: 'Uncategorized legacy token',
        quarantinedAt: now,
        status: QuarantineStatus.quarantined,
      );

      final companion = QuarantineMapper.toCompanion(domain);
      expect(companion.id.value, 'q_item_1');
      expect(companion.status.value, 'QUARANTINED');
      expect(companion.amount.value, 15000);
      expect(companion.resolvedTransactionId.value, isNull);

      final entry = QuarantinedTransactionEntry(
        id: 'q_item_2',
        legacyTransactionId: 'leg_100',
        walletId: 'w_cash',
        journalId: 'j_personal',
        categoryId: 'food',
        type: 'EXPENSE',
        amount: 20000,
        originalCurrencyCode: 'IDR',
        description: 'Snack',
        rawInputText: 'snack 20k',
        quarantineReason: 'Invalid timestamp',
        quarantinedAt: now.millisecondsSinceEpoch,
        status: 'RECOVERED',
        resolvedTransactionId: 'tx_rec_1',
        resolvedBy: 'system_admin',
        resolvedAt: now.millisecondsSinceEpoch,
        resolvedTimestamp: now.millisecondsSinceEpoch,
        resolvedTimezoneName: 'Asia/Jakarta',
        resolvedTimezoneOffsetMinutes: 420,
        resolvedConvertedAmount: 20000,
        resolvedExchangeRateScaled: 100000000,
      );

      final mappedDomain = QuarantineMapper.toDomain(entry);
      expect(mappedDomain.id, 'q_item_2');
      expect(mappedDomain.status, QuarantineStatus.recovered);
      expect(mappedDomain.resolvedTransactionId, 'tx_rec_1');
      expect(mappedDomain.resolvedBy, 'system_admin');
    });

    test('10. AuditMapper domain <-> companion and entry', () {
      final now = DateTime.utc(2026, 5, 10, 12, 0);
      final domain = AuditEvent(
        id: 'aud_tx_1',
        entityType: 'TRANSACTION',
        entityId: 'tx_123',
        action: 'INSERT',
        transactionId: 'tx_123',
        payloadJson: '{"action": "INSERT"}',
        createdAt: now,
      );

      final companion = AuditMapper.toCompanion(domain);
      expect(companion.id.value, 'aud_tx_1');
      expect(companion.entityType.value, 'TRANSACTION');
      expect(companion.entityId.value, 'tx_123');
      expect(companion.transactionId.value, 'tx_123');
      expect(companion.walletId.value, isNull);

      final entry = AuditEventEntry(
        id: 'aud_w_1',
        entityType: 'WALLET',
        entityId: 'w_cash',
        action: 'UPDATE',
        transactionId: null,
        walletId: 'w_cash',
        journalId: null,
        quarantineId: null,
        categoryId: null,
        exchangeRateId: null,
        payloadJson: '{"action": "UPDATE"}',
        createdAt: now.millisecondsSinceEpoch,
      );

      final mappedDomain = AuditMapper.toDomain(entry);
      expect(mappedDomain.id, 'aud_w_1');
      expect(mappedDomain.entityType, 'WALLET');
      expect(mappedDomain.walletId, 'w_cash');
      expect(mappedDomain.action, 'UPDATE');
    });
  });
}
