import 'package:drift/drift.dart' hide Column, isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:rinari_app/core/database/rinari_database.dart';
import 'package:rinari_app/core/parser/amount_candidate_extractor.dart';
import 'package:rinari_app/core/parser/quick_capture_ai_provider.dart';
import 'package:rinari_app/core/parser/quick_capture_parser.dart';
import 'package:rinari_app/core/repositories/rinari_repositories.dart';
import 'package:rinari_app/core/state/rinari_state.dart';
import 'package:rinari_app/core/theme/rinari_theme.dart';
import 'package:rinari_app/core/utils/currency_formatter.dart';
import 'package:rinari_app/core/widgets/rinari_balance_card.dart';
import 'package:rinari_app/features/insights/insights_screen.dart';
import 'package:rinari_app/features/profile/settings_screen.dart';
import 'package:rinari_app/features/quick_capture/quick_capture_sheet.dart';
import 'package:rinari_app/features/wallets/add_wallet_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockB3AiProvider implements QuickCaptureAiProvider {
  final List<QuickCaptureAiCandidate> Function(QuickCaptureAiRequest req)
      builder;

  _MockB3AiProvider(this.builder);

  @override
  bool get isConfigured => true;

  @override
  Future<QuickCaptureAiResponse> parseComplexInput(
    QuickCaptureAiRequest request,
  ) async {
    return QuickCaptureAiResponse(
      usedRemoteAi: true,
      providerName: 'mock_b3_ai',
      candidates: builder(request),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await initializeDateFormatting('id_ID', null);
    await initializeDateFormatting('zh_CN', null);
    await initializeDateFormatting('ja_JP', null);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<RinariState> createCleanState(
    WidgetTester tester,
    List<Wallet> customWallets,
  ) async {
    final db = RinariDatabase(NativeDatabase.memory());
    addTearDown(() async => await db.close());

    final state = RinariState(repositories: RinariRepositories.fromDatabase(db));
    await state.initialize();
    addTearDown(state.dispose);

    for (final w in List<Wallet>.from(state.activeWallets)) {
      await state.archiveWallet(w.id);
    }
    for (final w in customWallets) {
      await state.addWallet(w);
    }
    return state;
  }

  Future<void> openQuickCapture(WidgetTester tester, RinariState state) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: RinariTheme.lightTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => QuickCaptureSheet(state: state),
              ),
              child: const Text('Buka Quick Capture'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buka Quick Capture'));
    await tester.pumpAndSettle();
  }

  group('C1 — Explicit & Contextual CNY Extraction & Parsing', () {
    test('detects CNY for explicit Chinese, ISO/RMB, and contextual ¥/￥ inputs', () {
      const cases = <({String input, double amount, TransactionType type})>[
        (input: '买咖啡 20元', amount: 20.0, type: TransactionType.expense),
        (input: '午餐 35人民币', amount: 35.0, type: TransactionType.expense),
        (input: '花了 100 CNY', amount: 100.0, type: TransactionType.expense),
        (input: '收到 200元', amount: 200.0, type: TransactionType.income),
        (input: 'Buy lunch 20 CNY', amount: 20.0, type: TransactionType.expense),
        (input: 'Spent 50 RMB', amount: 50.0, type: TransactionType.expense),
        (input: '支付 ¥50', amount: 50.0, type: TransactionType.expense),
        (input: '花了 ￥50', amount: 50.0, type: TransactionType.expense),
        (input: 'CN¥ 88', amount: 88.0, type: TransactionType.expense),
      ];

      for (final tc in cases) {
        final items = QuickCaptureParser.parse(tc.input);
        expect(items.length, 1, reason: 'Input: ${tc.input}');
        final item = items.single;
        expect(item.detectedCurrency, 'CNY', reason: 'Input: ${tc.input}');
        expect(item.currencySource, CurrencySource.explicit,
            reason: 'Input: ${tc.input}');
        expect(item.amount, tc.amount, reason: 'Input: ${tc.input}');
        expect(item.type, tc.type, reason: 'Input: ${tc.input}');
        expect(item.hasCurrencyAmbiguity, isFalse, reason: 'Input: ${tc.input}');
      }
    });
  });

  group('C2 — Non-Regression & Disambiguation Guarantees', () {
    test('preserves JPY, large-number 3亿元, SGD/USD/EUR compounds, SAR/MYR/IDR', () {
      // Japanese inputs remain JPY
      for (final ja in const ['ランチ ¥900', '30万円', 'JPY 3000']) {
        final items = QuickCaptureParser.parse(ja);
        expect(items.single.detectedCurrency, 'JPY', reason: 'Input: $ja');
        expect(items.single.hasCurrencyAmbiguity, isFalse, reason: 'Input: $ja');
      }

      // 3亿元 keeps 300,000,000 large-number meaning, NOT 3 CNY
      final yiCandidates = AmountCandidateExtractor.extract('3亿元');
      expect(yiCandidates.single.normalizedValue, 300000000.0);
      expect(yiCandidates.single.scale.kind, CandidateScaleKind.cjkYi);
      expect(yiCandidates.single.currencyCode, isNull);

      // Longer compound currencies beat bare 元
      expect(QuickCaptureParser.parse('20新元').single.detectedCurrency, 'SGD');
      expect(
          QuickCaptureParser.parse('20新加坡元').single.detectedCurrency, 'SGD');
      expect(QuickCaptureParser.parse('50美元').single.detectedCurrency, 'USD');
      expect(QuickCaptureParser.parse('10欧元').single.detectedCurrency, 'EUR');
      expect(QuickCaptureParser.parse('100 SAR').single.detectedCurrency, 'SAR');
      expect(QuickCaptureParser.parse('25 RM').single.detectedCurrency, 'MYR');
      expect(
          QuickCaptureParser.parse('Rp 25rb').single.detectedCurrency, 'IDR');
    });

    test('bare ¥50 / ￥3000 / Paid ¥50 trigger explicit currency ambiguity without guessing JPY or CNY', () {
      for (final amb in const ['¥50', '￥3000', 'Paid ¥50']) {
        final items = QuickCaptureParser.parse(amb);
        expect(items.length, 1, reason: 'Input: $amb');
        final item = items.single;
        expect(item.detectedCurrency, isNull, reason: 'Input: $amb');
        expect(item.currencySource, CurrencySource.none,
            reason: 'Input: $amb');
        expect(item.hasCurrencyAmbiguity, isTrue, reason: 'Input: $amb');
        expect(item.currencyAmbiguityReason, isNotNull, reason: 'Input: $amb');
      }
    });
  });

  group('C3 — Formatter, Settings, AddWalletSheet & Multi-Currency Safety UI', () {
    test('CurrencyFormatter distinguishes CNY (CN¥) from JPY (¥)', () {
      expect(CurrencyFormatter.getSymbol('CNY'), 'CN¥');
      expect(CurrencyFormatter.getSymbol('JPY'), '¥');
      expect(CurrencyFormatter.extractCurrencyCode('CNY (CN¥)'), 'CNY');
      expect(CurrencyFormatter.extractCurrencyCode('RMB'), 'CNY');
      expect(CurrencyFormatter.extractCurrencyCode('JPY (¥)'), 'JPY');

      final cnyText = CurrencyFormatter.format(2500, currency: 'CNY');
      final jpyText = CurrencyFormatter.format(2500, currency: 'JPY');
      expect(cnyText, startsWith('CN¥'));
      expect(jpyText, startsWith('¥'));
      expect(cnyText, isNot(equals(jpyText)));
    });

    testWidgets('AddWalletSheet & SettingsScreen include CNY option and persist selection', (tester) async {
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final state = RinariState(repositories: RinariRepositories.fromDatabase(db));
      await state.initialize();
      addTearDown(state.dispose);

      // AddWalletSheet shows CNY chip and creates a CNY wallet
      await tester.pumpWidget(
        MaterialApp(
          theme: RinariTheme.lightTheme,
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: ctx,
                  isScrollControlled: true,
                  builder: (_) => AddWalletSheet(state: state),
                ),
                child: const Text('Buka Tambah Dompet'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buka Tambah Dompet'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'Alipay CNY');
      await tester.tap(find.byType(DropdownButtonFormField<String>).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('CNY').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, '500');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Simpan Sumber Dana'));
      await tester.pumpAndSettle();

      final createdCny =
          state.wallets.firstWhere((w) => w.name == 'Alipay CNY');
      expect(createdCny.currency, 'CNY');
      expect(createdCny.balance, 500.0);

      // SettingsScreen lists CNY (CN¥) and persists preference cleanly
      await tester.pumpWidget(
        MaterialApp(
          theme: RinariTheme.lightTheme,
          home: Scaffold(body: SettingsScreen(state: state)),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mata Uang Default Dompet Baru'));
      await tester.pumpAndSettle();
      expect(find.text('CNY (CN¥)'), findsWidgets);
      expect(find.text('Chinese Yuan (Renminbi)'), findsOneWidget);

      await tester.tap(find.text('CNY (CN¥)'));
      await tester.pumpAndSettle();
      expect(state.currencyCode, 'CNY');
    });

    testWidgets('QuickCaptureSheet auto-routes CNY to CNY wallet, isolates JPY vs CNY, and blocks save on ambiguous ¥50', (tester) async {
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final state = RinariState(repositories: RinariRepositories.fromDatabase(db));
      await state.initialize();
      addTearDown(state.dispose);

      for (final w in List<Wallet>.from(state.activeWallets)) {
        await state.archiveWallet(w.id);
      }
      await state.addWallet(const Wallet(
        id: 'w_cny_cash',
        journalId: 'journal_default',
        name: 'Dompet CNY',
        type: WalletType.cash,
        balance: 500,
        currency: 'CNY',
      ));
      await state.addWallet(const Wallet(
        id: 'w_jpy_cash',
        journalId: 'journal_default',
        name: 'Dompet JPY',
        type: WalletType.cash,
        balance: 5000,
        currency: 'JPY',
      ));

      // 1. Contextual CNY auto-matches CNY wallet and persists original_currency_code == 'CNY'
      await openQuickCapture(tester, state);
      await tester.enterText(find.byType(TextField), '买咖啡 20元');
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      expect(find.text('Simpan Catatan'), findsOneWidget);
      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();

      expect(state.transactions.length, 1);
      expect(state.wallets.firstWhere((w) => w.id == 'w_cny_cash').balance, 480);
      expect(state.wallets.firstWhere((w) => w.id == 'w_jpy_cash').balance, 5000);

      final dbRows = await db
          .customSelect('SELECT original_currency_code, amount FROM transactions')
          .get();
      expect(dbRows.single.read<String>('original_currency_code'), 'CNY');
      expect(dbRows.single.read<int>('amount'), 20);

      // 2. Ambiguous bare ¥50 MUST block save until user explicitly picks a wallet
      await openQuickCapture(tester, state);
      await tester.enterText(find.byType(TextField), 'Paid ¥50');
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();

      // Still 1 transaction: save blocked!
      expect(state.transactions.length, 1);

      // Explicit manual resolution to CNY wallet succeeds
      await tester.tap(find.byType(DropdownButtonFormField<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Dompet CNY (CNY').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();

      expect(state.transactions.length, 2);
      expect(state.wallets.firstWhere((w) => w.id == 'w_cny_cash').balance, 430);
    });

    testWidgets('even with a SINGLE JPY wallet, bare ¥50 never auto-selects or auto-saves', (tester) async {
      final state = await createCleanState(tester, const [
        Wallet(
          id: 'w_only_jpy',
          journalId: 'journal_default',
          name: 'Single JPY Wallet',
          type: WalletType.cash,
          balance: 1000,
          currency: 'JPY',
        ),
      ]);

      await openQuickCapture(tester, state);
      await tester.enterText(find.byType(TextField), 'Paid ¥50');
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();

      expect(state.transactions, isEmpty);
      expect(state.wallets.firstWhere((w) => w.id == 'w_only_jpy').balance,
          1000.0);
    });

    testWidgets('rejects fractional CNY amount 12.50 CNY in Save Gate', (tester) async {
      final state = await createCleanState(tester, const [
        Wallet(
          id: 'w_cny',
          journalId: 'journal_default',
          name: 'CNY Wallet',
          type: WalletType.cash,
          balance: 500,
          currency: 'CNY',
        ),
      ]);

      await openQuickCapture(tester, state);
      await tester.enterText(find.byType(TextField), 'Spent 12.50 CNY');
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();

      expect(state.transactions, isEmpty);
    });
  });

  group('C4 — Multi-Currency Aggregation Isolation (CNY + JPY + IDR)', () {
    testWidgets('keeps CNY, JPY, and IDR isolated across BalanceCard, InsightsScreen, and CSV export', (tester) async {
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final state = RinariState(repositories: RinariRepositories.fromDatabase(db));
      await state.initialize();
      addTearDown(state.dispose);

      for (final w in List<Wallet>.from(state.activeWallets)) {
        await state.archiveWallet(w.id);
      }

      await state.addWallet(const Wallet(
        id: 'w_cny',
        journalId: 'journal_default',
        name: 'Alipay',
        type: WalletType.ewallet,
        balance: 500,
        currency: 'CNY',
      ));
      await state.addWallet(const Wallet(
        id: 'w_jpy',
        journalId: 'journal_default',
        name: 'Suica',
        type: WalletType.ewallet,
        balance: 3000,
        currency: 'JPY',
      ));
      await state.addWallet(const Wallet(
        id: 'w_idr',
        journalId: 'journal_default',
        name: 'Cash IDR',
        type: WalletType.cash,
        balance: 100000,
        currency: 'IDR',
      ));

      final now = DateTime.now().toUtc();
      await state.addTransaction(TransactionItem(
        id: 'tx_cny_1',
        description: 'Kopi Beijing',
        amount: 20,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: 'w_cny',
        journalId: 'journal_default',
        timestamp: now,
      ));
      await state.addTransaction(TransactionItem(
        id: 'tx_jpy_1',
        description: 'Ramen Tokyo',
        amount: 900,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: 'w_jpy',
        journalId: 'journal_default',
        timestamp: now,
      ));
      await state.addTransaction(TransactionItem(
        id: 'tx_idr_1',
        description: 'Nasi Goreng',
        amount: 25000,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: 'w_idr',
        journalId: 'journal_default',
        timestamp: now,
      ));

      expect(state.balancesByCurrency['CNY'], 480);
      expect(state.balancesByCurrency['JPY'], 2100);
      expect(state.balancesByCurrency['IDR'], 75000);
      expect(state.monthlyExpenseByCurrency['CNY'], 20);
      expect(state.monthlyExpenseByCurrency['JPY'], 900);
      expect(state.monthlyExpenseByCurrency['IDR'], 25000);

      // CSV export includes explicit currency column without collapsing FX
      final csv = state.exportTransactionsAsCsv(locale: 'en');
      expect(csv, contains('CNY'));
      expect(csv, contains('JPY'));
      expect(csv, contains('IDR'));

      // RinariBalanceCard renders distinct CNY and JPY rows without FX merge
      await tester.pumpWidget(
        MaterialApp(
          theme: RinariTheme.lightTheme,
          home: Scaffold(
            body: Column(
              children: [
                RinariBalanceCard(
                  totalBalance: 0,
                  isMasked: false,
                  onToggleMask: () {},
                  monthlyIncome: 0,
                  monthlyExpense: 0,
                  expenseChangePercent: 0,
                  currency: state.currencyCode,
                  balancesByCurrency: state.balancesByCurrency,
                  monthlyIncomeByCurrency: state.monthlyIncomeByCurrency,
                  monthlyExpenseByCurrency: state.monthlyExpenseByCurrency,
                ),
                Expanded(child: InsightsScreen(state: state)),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('CN¥'), findsWidgets);
      expect(find.text('¥ 2,100'), findsOneWidget);
      expect(find.textContaining('Rp'), findsWidgets);
    });
  });

  group('C5 — AI Gate Protection for CNY & Ambiguous ¥/￥', () {
    test('HybridQuickCaptureEngine prevents AI from bypassing bare ¥50 currency ambiguity or overwriting CNY', () async {
      final ai = _MockB3AiProvider((req) => const [
            QuickCaptureAiCandidate(
              description: 'Paid ¥50',
              amount: 50,
              type: TransactionType.expense,
              categoryId: 'food',
              detectedCurrency: 'JPY',
              confidence: 0.99,
              rawSegment: 'Paid ¥50',
            ),
          ]);
      final engine = HybridQuickCaptureEngine(aiProvider: ai);
      final result = await engine.parse('Paid ¥50');

      expect(result.items.length, 1);
      final item = result.items.single;
      expect(item.detectedCurrency, isNull);
      expect(item.hasCurrencyAmbiguity, isTrue);

      // AI cannot overwrite local CNY with IDR or JPY on 买咖啡 20元
      final aiOverwriteCny = _MockB3AiProvider((req) => const [
            QuickCaptureAiCandidate(
              description: 'Beli kopi',
              amount: 20,
              type: TransactionType.expense,
              categoryId: 'food',
              detectedCurrency: 'JPY',
              confidence: 0.99,
              rawSegment: '买咖啡 20元',
            ),
          ]);
      final engine2 = HybridQuickCaptureEngine(aiProvider: aiOverwriteCny);
      final cnyRes = await engine2.parse('买咖啡 20元');
      expect(cnyRes.items.single.detectedCurrency, 'CNY');
      expect(cnyRes.items.single.hasCurrencyAmbiguity, isFalse);
    });
  });
}
