import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rinari_app/core/models/category_item.dart';
import 'package:rinari_app/core/models/transaction_item.dart';
import 'package:rinari_app/core/models/wallet.dart';
import 'package:rinari_app/core/state/rinari_state.dart';
import 'package:rinari_app/core/theme/rinari_theme.dart';
import 'package:rinari_app/core/utils/currency_formatter.dart';
import 'package:rinari_app/features/journals/journal_management_screen.dart';
import 'package:rinari_app/features/profile/profile_screen.dart';
import 'package:rinari_app/features/wallets/wallets_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await initializeDateFormatting('id_ID', null);
  });

  Widget buildTestApp(Widget child) {
    return MaterialApp(
      theme: RinariTheme.lightTheme,
      home: child,
    );
  }

  group('RINARI Phase 1.6 Step 3.5.1: Real Device Functional Gap Remediation Tests', () {
    // ------------------------------------------------------------------------
    // Gap A (GAP-3.5-01): Wallet Detection & Default Assignment (P0)
    // ------------------------------------------------------------------------
    test('1. GAP-3.5-01: Adding first wallet on empty state auto-assigns defaultWalletId', () async {
      final state = RinariState();
      // Simulate empty state
      state.resetAllData();
      // Clear wallets to simulate zero-state
      while (state.activeWallets.isNotEmpty) {
        await state.archiveWallet(state.activeWallets.first.id);
      }

      expect(state.activeWallets, isEmpty);
      expect(state.hasDefaultWallet, isFalse);
      expect(state.defaultWallet, isNull);
      expect(state.defaultWalletIdOrNull, isNull);

      // User creates new wallet "Dana"
      const danaWallet = Wallet(
        id: 'wallet_dana_1',
        name: 'Dana',
        type: WalletType.ewallet,
        balance: 300000.0,
        currency: 'IDR',
      );
      await state.addWallet(danaWallet);

      // Verified: hasDefaultWallet is now TRUE and defaultWallet is "Dana"
      expect(state.activeWallets.length, equals(1));
      expect(state.hasDefaultWallet, isTrue);
      expect(state.defaultWallet, isNotNull);
      expect(state.defaultWallet?.id, equals('wallet_dana_1'));
      expect(state.defaultWallet?.name, equals('Dana'));
      expect(state.defaultWalletIdOrNull, equals('wallet_dana_1'));
      expect(state.defaultWalletId, equals('wallet_dana_1'));
    });

    test('2. GAP-3.5-01: Archiving default wallet auto-re-resolves to next remaining active wallet', () async {
      final state = RinariState();
      // Ensure zero-state for clean test
      while (state.activeWallets.isNotEmpty) {
        await state.archiveWallet(state.activeWallets.first.id);
      }
      const w1 = Wallet(id: 'w_active_1', name: 'Dompet 1', type: WalletType.cash, balance: 100000);
      const w2 = Wallet(id: 'w_active_2', name: 'Dompet 2', type: WalletType.bank, balance: 200000);

      await state.addWallet(w1);
      await state.addWallet(w2);
      state.setDefaultWallet('w_active_1');

      expect(state.defaultWallet?.id, equals('w_active_1'));

      // Archive w_active_1
      await state.archiveWallet('w_active_1');

      // Verified: default wallet falls back to w_active_2
      expect(state.defaultWallet?.id, equals('w_active_2'));
      expect(state.hasDefaultWallet, isTrue);

      // Archive w_active_2 as well -> now 0 active wallets
      await state.archiveWallet('w_active_2');
      expect(state.activeWallets, isEmpty);
      expect(state.hasDefaultWallet, isFalse);
      expect(state.defaultWallet, isNull);
      expect(state.defaultWalletIdOrNull, isNull);
    });

    // ------------------------------------------------------------------------
    // Gap B (GAP-3.5-02): Currency Formatting & State ISO Extraction (P1)
    // ------------------------------------------------------------------------
    test('3. GAP-3.5-02: CurrencyFormatter dynamically formats USD, EUR, SGD, IDR', () {
      expect(CurrencyFormatter.extractCurrencyCode('IDR (Rp)'), equals('IDR'));
      expect(CurrencyFormatter.extractCurrencyCode('USD (\$)'), equals('USD'));
      expect(CurrencyFormatter.extractCurrencyCode('EUR (€)'), equals('EUR'));
      expect(CurrencyFormatter.extractCurrencyCode('SGD (S\$)'), equals('SGD'));

      // IDR formatting (0 decimal digits)
      final idrFormatted = CurrencyFormatter.format(50000, currency: 'IDR');
      expect(idrFormatted, contains('Rp'));
      expect(idrFormatted, contains('50.000'));

      // USD formatting (2 decimal digits)
      final usdFormatted = CurrencyFormatter.format(125.5, currency: 'USD');
      expect(usdFormatted, contains('\$'));
      expect(usdFormatted, contains('125.50'));

      // EUR formatting (2 decimal digits)
      final eurFormatted = CurrencyFormatter.format(75.2, currency: 'EUR');
      expect(eurFormatted, contains('€'));

      // SGD formatting (2 decimal digits)
      final sgdFormatted = CurrencyFormatter.format(99.0, currency: 'SGD');
      expect(sgdFormatted, contains('S\$'));
    });

    test('4. GAP-3.5-02: State currencyCode reflects setting changes', () {
      final state = RinariState();
      state.setCurrency('USD (\$)');
      expect(state.currency, equals('USD (\$)'));
      expect(state.currencyCode, equals('USD'));

      state.setCurrency('EUR (€)');
      expect(state.currencyCode, equals('EUR'));

      state.setCurrency('IDR (Rp)');
      expect(state.currencyCode, equals('IDR'));
    });

    // ------------------------------------------------------------------------
    // Gap C (GAP-3.5-03): Journal Period Filters (P1)
    // ------------------------------------------------------------------------
    test('5. GAP-3.5-03: Period filter today only returns transactions timestamped today', () {
      final state = RinariState();
      final now = DateTime.now();
      final todayTx = TransactionItem(
        id: 'tx_test_today',
        description: 'Makan Siang Hari Ini',
        amount: 25000,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: 'wallet_cash',
        journalId: 'journal_default',
        timestamp: now,
      );
      final yesterdayTx = TransactionItem(
        id: 'tx_test_yesterday',
        description: 'Bensin Kemarin',
        amount: 40000,
        type: TransactionType.expense,
        categoryId: 'transport',
        walletId: 'wallet_cash',
        journalId: 'journal_default',
        timestamp: now.subtract(const Duration(days: 2)),
      );

      state.addTransaction(yesterdayTx);
      state.addTransaction(todayTx);

      // Default allTime includes both
      state.setPeriodFilter(JournalPeriodFilter.allTime);
      expect(state.filteredTransactions.any((t) => t.id == 'tx_test_today'), isTrue);
      expect(state.filteredTransactions.any((t) => t.id == 'tx_test_yesterday'), isTrue);

      // Filter today only includes todayTx
      state.setPeriodFilter(JournalPeriodFilter.today);
      expect(state.filteredTransactions.any((t) => t.id == 'tx_test_today'), isTrue);
      expect(state.filteredTransactions.any((t) => t.id == 'tx_test_yesterday'), isFalse);
    });

    test('6. GAP-3.5-03: Custom date range filter accurately filters transaction boundary', () {
      final state = RinariState();
      final now = DateTime.now();

      final inRangeTx = TransactionItem(
        id: 'tx_in_range',
        description: 'Beli Buku',
        amount: 50000,
        type: TransactionType.expense,
        categoryId: 'education',
        walletId: 'wallet_cash',
        journalId: 'journal_default',
        timestamp: now.subtract(const Duration(days: 4)),
      );
      final outOfRangeTx = TransactionItem(
        id: 'tx_out_range',
        description: 'Tiket Liburan',
        amount: 500000,
        type: TransactionType.expense,
        categoryId: 'entertainment',
        walletId: 'wallet_cash',
        journalId: 'journal_default',
        timestamp: now.subtract(const Duration(days: 20)),
      );

      state.addTransaction(outOfRangeTx);
      state.addTransaction(inRangeTx);

      final customRange = DateTimeRange(
        start: now.subtract(const Duration(days: 7)),
        end: now.subtract(const Duration(days: 1)),
      );
      state.setPeriodFilter(JournalPeriodFilter.custom, customRange: customRange);

      expect(state.filteredTransactions.any((t) => t.id == 'tx_in_range'), isTrue);
      expect(state.filteredTransactions.any((t) => t.id == 'tx_out_range'), isFalse);

      // Reset filters restores allTime
      state.resetFilters();
      expect(state.selectedPeriodFilter, equals(JournalPeriodFilter.allTime));
      expect(state.customDateRange, isNull);
    });

    // ------------------------------------------------------------------------
    // Gap D (GAP-3.5-04): Profile Statistics Navigation (P2)
    // ------------------------------------------------------------------------
    testWidgets('7. GAP-3.5-04: Tapping Total Transaksi on Profile invokes onNavigateToJournal', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final state = RinariState();
      bool journalNavigated = false;

      await tester.pumpWidget(buildTestApp(ProfileScreen(
        state: state,
        onNavigateToJournal: () {
          journalNavigated = true;
        },
      )));
      await tester.pump();

      // Find Total Transaksi summary card
      final totalTxFinder = find.text('Total Transaksi');
      expect(totalTxFinder, findsOneWidget);

      await tester.tap(totalTxFinder);
      await tester.pump();

      expect(journalNavigated, isTrue);
    });

    testWidgets('8. GAP-3.5-04: Tapping Dompet Aktif card pushes WalletsScreen', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final state = RinariState();

      await tester.pumpWidget(buildTestApp(ProfileScreen(state: state)));
      await tester.pump();

      final walletsCardFinder = find.text('Dompet Aktif');
      expect(walletsCardFinder, findsOneWidget);

      await tester.tap(walletsCardFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Verified: WalletsScreen is pushed
      expect(find.byType(WalletsScreen), findsOneWidget);
    });

    testWidgets('9. GAP-3.5-04: Tapping Konteks Jurnal card pushes JournalManagementScreen', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final state = RinariState();

      await tester.pumpWidget(buildTestApp(ProfileScreen(state: state)));
      await tester.pump();

      final journalsCardFinder = find.text('Konteks Jurnal').first;

      await tester.tap(journalsCardFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Verified: JournalManagementScreen is pushed
      expect(find.byType(JournalManagementScreen), findsOneWidget);
    });
  });
}
