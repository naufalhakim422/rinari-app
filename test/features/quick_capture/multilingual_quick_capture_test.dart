import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rinari_app/core/database/rinari_database.dart';
import 'package:rinari_app/core/models/category_item.dart';
import 'package:rinari_app/core/models/wallet.dart';
import 'package:rinari_app/core/parser/multilingual_normalizer.dart';
import 'package:rinari_app/core/parser/quick_capture_ai_provider.dart';
import 'package:rinari_app/core/parser/quick_capture_parser.dart';
import 'package:rinari_app/core/repositories/rinari_repositories.dart';
import 'package:rinari_app/core/state/rinari_state.dart';
import 'package:rinari_app/core/theme/rinari_theme.dart';
import 'package:rinari_app/features/quick_capture/quick_capture_sheet.dart';

class _StubConfigurableAiProvider implements QuickCaptureAiProvider {
  final QuickCaptureAiResponse Function(QuickCaptureAiRequest req) handler;
  final bool shouldThrow;

  const _StubConfigurableAiProvider({
    required this.handler,
    this.shouldThrow = false,
  });

  @override
  bool get isConfigured => true;

  @override
  Future<QuickCaptureAiResponse> parseComplexInput(QuickCaptureAiRequest request) async {
    if (shouldThrow) {
      throw Exception('Simulated network timeout');
    }
    return handler(request);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await initializeDateFormatting('id_ID', null);
  });

  group('1. Bahasa Indonesia', () {
    test('Expense, income, methods, debt repayment, and multi-tx', () {
      final exp = QuickCaptureParser.parse('Tadi pagi gue beli makan 25 ribu pakai cash.');
      expect(exp.length, 1);
      expect(exp.first.detectedLanguage, QuickCaptureLanguage.id);
      expect(exp.first.type, TransactionType.expense);
      expect(exp.first.amount, 25000.0);
      expect(exp.first.detectedCurrency, 'IDR');
      expect(exp.first.paymentMethod, WalletType.cash);
      expect(exp.first.categoryId, 'food');

      final inc = QuickCaptureParser.parse('Gaji bulan ini masuk 8 juta lewat transfer bank.');
      expect(inc.first.type, TransactionType.income);
      expect(inc.first.amount, 8000000.0);
      expect(inc.first.detectedCurrency, 'IDR');
      expect(inc.first.paymentMethod, WalletType.bank);
      expect(inc.first.categoryId, 'salary');

      final ew = QuickCaptureParser.parse('Bayar kopi 25k pakai QRIS');
      expect(ew.first.paymentMethod, WalletType.ewallet);
      expect(ew.first.amount, 25000.0);

      final repay = QuickCaptureParser.parse('Teman gue bayar utang ke gue 200 ribu');
      expect(repay.first.type, TransactionType.income);
      expect(repay.first.isDebtRepayment, isTrue);
      expect(repay.first.amount, 200000.0);

      final multi = QuickCaptureParser.parse('Beli nasi Padang 25 ribu. Minum kopi 15k.');
      expect(multi.length, 2);
    });
  });

  group('2. Bahasa Melayu', () {
    test('Expense, income, decimals, methods, debt repayment, multi-tx', () {
      final exp = QuickCaptureParser.parse('Pagi tadi saya beli nasi RM12 menggunakan tunai.');
      expect(exp.length, 1);
      expect(exp.first.detectedLanguage, QuickCaptureLanguage.ms);
      expect(exp.first.type, TransactionType.expense);
      expect(exp.first.amount, 12.0);
      expect(exp.first.detectedCurrency, 'MYR');
      expect(exp.first.paymentMethod, WalletType.cash);
      expect(exp.first.categoryId, 'food');

      final dec = QuickCaptureParser.parse('Beli kopi RM12.50 guna tng');
      expect(dec.first.amount, 12.5);
      expect(dec.first.hasUnsupportedFraction, isTrue);
      expect(dec.first.fractionalPart, '.50');
      expect(dec.first.detectedCurrency, 'MYR');
      expect(dec.first.paymentMethod, WalletType.ewallet);

      final inc = QuickCaptureParser.parse('Terima pendapatan gaji MYR 4500 melalui maybank');
      expect(inc.first.type, TransactionType.income);
      expect(inc.first.amount, 4500.0);
      expect(inc.first.detectedCurrency, 'MYR');
      expect(inc.first.paymentMethod, WalletType.bank);

      final repay = QuickCaptureParser.parse('Kawan pulangkan duit hutang RM 150');
      expect(repay.first.type, TransactionType.income);
      expect(repay.first.isDebtRepayment, isTrue);
      expect(repay.first.detectedCurrency, 'MYR');

      final multi = QuickCaptureParser.parse('Makan tengahari RM15 selepas itu beli minyak kereta RM50');
      expect(multi.length, 2);
      expect(multi[0].amount, 15.0);
      expect(multi[1].amount, 50.0);
      expect(multi[1].categoryId, 'transport');
    });
  });

  group('3. English', () {
    test('Expense, income, decimals, methods, debt repayment, multi-tx', () {
      final exp = QuickCaptureParser.parse('I bought lunch for 15 SGD using cash.');
      expect(exp.length, 1);
      expect(exp.first.detectedLanguage, QuickCaptureLanguage.en);
      expect(exp.first.type, TransactionType.expense);
      expect(exp.first.amount, 15.0);
      expect(exp.first.detectedCurrency, 'SGD');
      expect(exp.first.paymentMethod, WalletType.cash);
      expect(exp.first.categoryId, 'food');

      final inc = QuickCaptureParser.parse('Received monthly salary 3500 USD via bank transfer');
      expect(inc.first.type, TransactionType.income);
      expect(inc.first.amount, 3500.0);
      expect(inc.first.detectedCurrency, 'USD');
      expect(inc.first.paymentMethod, WalletType.bank);
      expect(inc.first.categoryId, 'salary');

      final ew = QuickCaptureParser.parse('Paid coffee 6 USD with apple pay');
      expect(ew.first.paymentMethod, WalletType.ewallet);

      final dec = QuickCaptureParser.parse('Bought book 1234.50 USD');
      expect(dec.first.amount, 1234.5);
      expect(dec.first.hasUnsupportedFraction, isTrue);
      expect(dec.first.detectedCurrency, 'USD');
      expect(dec.first.categoryId, 'education');

      final repay = QuickCaptureParser.parse('My friend paid me back 200 USD debt');
      expect(repay.first.type, TransactionType.income);
      expect(repay.first.isDebtRepayment, isTrue);

      final userPayDebt = QuickCaptureParser.parse('I repaid my loan 200 USD to Alex');
      expect(userPayDebt.first.type, TransactionType.expense);
      expect(userPayDebt.first.isDebtRepayment, isFalse);

      final multi = QuickCaptureParser.parse('Bought coffee 5 USD and then paid taxi 18 USD');
      expect(multi.length, 2);
      expect(multi[0].categoryId, 'food');
      expect(multi[1].categoryId, 'transport');

      final singlePhrase = QuickCaptureParser.parse('Bought bread and butter for 12 USD');
      expect(singlePhrase.length, 1);
      expect(singlePhrase.first.amount, 12.0);
    });
  });

  group('4. 日本語 (Japanese)', () {
    test('Expense, income, fullwidth/comma numerals, methods, debt repayment, multi-tx', () {
      final exp = QuickCaptureParser.parse('今日、昼ご飯に1000円使った。');
      expect(exp.length, 1);
      expect(exp.first.detectedLanguage, QuickCaptureLanguage.ja);
      expect(exp.first.type, TransactionType.expense);
      expect(exp.first.amount, 1000.0);
      expect(exp.first.detectedCurrency, 'JPY');
      expect(exp.first.categoryId, 'food');

      final formattedComma = QuickCaptureParser.parse('昼ご飯に１，０００円を現金で払った');
      expect(formattedComma.first.amount, 1000.0);
      expect(formattedComma.first.detectedCurrency, 'JPY');
      expect(formattedComma.first.paymentMethod, WalletType.cash);

      final inc = QuickCaptureParser.parse('給料30万円が銀行口座に振り込まれた');
      expect(inc.first.type, TransactionType.income);
      expect(inc.first.amount, 300000.0);
      expect(inc.first.detectedCurrency, 'JPY');
      expect(inc.first.paymentMethod, WalletType.bank);
      expect(inc.first.categoryId, 'salary');

      final ew = QuickCaptureParser.parse('電車代500円をSuicaで払った');
      expect(ew.first.paymentMethod, WalletType.ewallet);
      expect(ew.first.categoryId, 'transport');

      final repay = QuickCaptureParser.parse('友達が借金を5000円返してくれた');
      expect(repay.first.type, TransactionType.income);
      expect(repay.first.isDebtRepayment, isTrue);

      final multi = QuickCaptureParser.parse('昼ご飯に1000円使った。電車に500円払った。');
      expect(multi.length, 2);
      expect(multi[0].amount, 1000.0);
      expect(multi[1].amount, 500.0);
    });
  });

  group('5. 简体中文 (Simplified Chinese)', () {
    test('Expense, income, methods, debt repayment, ambiguous yuan, multi-tx', () {
      final exp = QuickCaptureParser.parse('今天午餐花了20新币。');
      expect(exp.length, 1);
      expect(exp.first.detectedLanguage, QuickCaptureLanguage.zh);
      expect(exp.first.type, TransactionType.expense);
      expect(exp.first.amount, 20.0);
      expect(exp.first.detectedCurrency, 'SGD');
      expect(exp.first.categoryId, 'food');

      final inc = QuickCaptureParser.parse('收到工资5000美元银行转账');
      expect(inc.first.type, TransactionType.income);
      expect(inc.first.amount, 5000.0);
      expect(inc.first.detectedCurrency, 'USD');
      expect(inc.first.paymentMethod, WalletType.bank);
      expect(inc.first.categoryId, 'salary');

      final cashEw = QuickCaptureParser.parse('买咖啡5新币用现金，打车15新币用支付宝');
      expect(cashEw.length, 2);
      expect(cashEw[0].paymentMethod, WalletType.cash);
      expect(cashEw[1].paymentMethod, WalletType.ewallet);
      expect(cashEw[1].categoryId, 'transport');

      final repay = QuickCaptureParser.parse('朋友还钱给我100新币');
      expect(repay.first.type, TransactionType.income);
      expect(repay.first.isDebtRepayment, isTrue);

      // B3 decision (Step B1.1): reliable Chinese context with `元` now resolves to CNY.
      final contextualCny = QuickCaptureParser.parse('今天午饭花了20元');
      expect(contextualCny.first.amount, 20.0);
      expect(contextualCny.first.detectedCurrency, 'CNY');
      expect(contextualCny.first.hasCurrencyAmbiguity, isFalse);
    });
  });

  group('6. العربية (Arabic & Unicode RTL)', () {
    test('Expense, income, Arabic-Indic Unicode numerals, decimals, methods, debt repayment, multi-tx', () {
      final exp = QuickCaptureParser.parse('أنفقت ٢٠ ريالًا على الغداء.');
      expect(exp.length, 1);
      expect(exp.first.detectedLanguage, QuickCaptureLanguage.ar);
      expect(exp.first.type, TransactionType.expense);
      expect(exp.first.amount, 20.0);
      expect(exp.first.detectedCurrency, 'SAR');
      expect(exp.first.categoryId, 'food');

      final dec = QuickCaptureParser.parse('دفعت ١٢٣٤٫٥٠ دولار بالبطاقة');
      expect(dec.first.amount, 1234.5);
      expect(dec.first.hasUnsupportedFraction, isTrue);
      expect(dec.first.fractionalPart, '.50');
      expect(dec.first.detectedCurrency, 'USD');
      expect(dec.first.paymentMethod, WalletType.bank);

      final cash = QuickCaptureParser.parse('اشتريت قهوة ١٥ ريال نقدًا');
      expect(cash.first.amount, 15.0);
      expect(cash.first.detectedCurrency, 'SAR');
      expect(cash.first.paymentMethod, WalletType.cash);

      final ew = QuickCaptureParser.parse('دفعت تاكسي ٣٠ ريال عبر محفظة رقمية');
      expect(ew.first.paymentMethod, WalletType.ewallet);
      expect(ew.first.categoryId, 'transport');

      final inc = QuickCaptureParser.parse('استلمت الراتب ٥٠٠٠ ريال تحويل بنكي');
      expect(inc.first.type, TransactionType.income);
      expect(inc.first.amount, 5000.0);
      expect(inc.first.detectedCurrency, 'SAR');
      expect(inc.first.paymentMethod, WalletType.bank);
      expect(inc.first.categoryId, 'salary');

      final repay = QuickCaptureParser.parse('صديقي سدد لي ٢٠٠ ريال دين');
      expect(repay.first.type, TransactionType.income);
      expect(repay.first.isDebtRepayment, isTrue);

      final multi = QuickCaptureParser.parse('أنفقت ٢٠ ريالًا على الغداء و١٠ ريالًا على القهوة');
      expect(multi.length, 2);
      expect(multi[0].amount, 20.0);
      expect(multi[1].amount, 10.0);
    });
  });

  group('7. Mixed-Language, Language != Currency, & Invalid/Incomplete Input', () {
    test('Mixed-language batch parses each item currency independently', () {
      final mixed = QuickCaptureParser.parse(
        'I bought lunch 15 SGD, kemudian beli kopi 25 ribu, 晩ご飯に1000円使った',
      );
      expect(mixed.length, 3);
      expect(mixed[0].amount, 15.0);
      expect(mixed[0].detectedCurrency, 'SGD');
      expect(mixed[1].amount, 25000.0);
      expect(mixed[1].detectedCurrency, 'IDR');
      expect(mixed[2].amount, 1000.0);
      expect(mixed[2].detectedCurrency, 'JPY');
    });

    test('Invalid/incomplete inputs safely classify as Note or Ambiguous without crashing', () {
      expect(QuickCaptureParser.parse('   '), isEmpty);

      final noteOnly = QuickCaptureParser.parse('Need to track my spending carefully this month.');
      expect(noteOnly.length, 1);
      expect(noteOnly.first.isNote, isTrue);

      final bareAmount = QuickCaptureParser.parse('١٥٠');
      expect(bareAmount.first.amount, 150.0);
      expect(bareAmount.first.isAmbiguous, isTrue);
      expect(bareAmount.first.detectedCurrency, isNull);
    });
  });

  group('8. Hybrid AI Provider Security, Validation & Offline Fallback', () {
    test('DisabledGeminiAiProvider operates offline with zero API keys', () async {
      const engine = HybridQuickCaptureEngine();
      expect(engine.aiProvider.isConfigured, isFalse);

      final res = await engine.parse('I bought lunch for 15 SGD using cash.');
      expect(res.usedRemoteAi, isFalse);
      expect(res.providerName, 'local_offline');
      expect(res.items.length, 1);
      expect(res.items.first.amount, 15.0);
      expect(res.items.first.detectedCurrency, 'SGD');
    });

    test('Sanitized AI request bounds length to 500 chars and strips control chars', () {
      final longInput = 'a' * 900;
      final req = QuickCaptureAiRequest.sanitized(
        rawText: '\u0000$longInput',
        activeCurrencyHint: ' sgd ',
      );
      expect(req.rawText.length, QuickCaptureAiRequest.maxRawTextLength);
      expect(req.rawText.contains('\u0000'), isFalse);
      expect(req.activeCurrencyHint, 'SGD');
    });

    test('Local validator rejects fabricated AI amounts, bad categories, and flags low confidence', () async {
      final fabricatingAi = _StubConfigurableAiProvider(
        handler: (_) => const QuickCaptureAiResponse(
          usedRemoteAi: true,
          providerName: 'mock_backend_proxy',
          candidates: [
            // Fabricated amount when input has ZERO numbers -> MUST be rejected!
            QuickCaptureAiCandidate(
              description: 'Fake Lunch',
              amount: 99999,
              type: TransactionType.expense,
              categoryId: 'food',
              detectedCurrency: 'USD',
              confidence: 0.99,
            ),
          ],
        ),
      );

      final engine = HybridQuickCaptureEngine(aiProvider: fabricatingAi);
      // Clear local parse -> does not even need remote AI fallback
      final validatedFromEngine = await engine.parse('Bought food 50 MYR');
      expect(validatedFromEngine.usedRemoteAi, isFalse);

      final validatedDirect = QuickCaptureLocalValidator.validateCandidate(
        const QuickCaptureAiCandidate(
          description: 'Fabricated expense',
          amount: 50000,
          type: TransactionType.expense,
          categoryId: 'nonexistent_category_id',
          detectedCurrency: 'USD',
          confidence: 0.95,
        ),
        originalInputText: 'Just walking around the park today',
      );
      expect(validatedDirect, isNull);

      final badCatLowConf = QuickCaptureLocalValidator.validateCandidate(
        const QuickCaptureAiCandidate(
          description: 'Paid friend',
          amount: 50,
          type: TransactionType.expense,
          categoryId: 'hacked_cat',
          detectedCurrency: 'MYR',
          confidence: 0.55,
        ),
        originalInputText: '50 MYR',
      );
      expect(badCatLowConf, isNotNull);
      expect(badCatLowConf!.categoryId, 'other_expense');
      expect(badCatLowConf.isAmbiguous, isTrue);

      // Failing remote provider safely falls back to offline parser
      const failingEngine = HybridQuickCaptureEngine(
        aiProvider: _StubConfigurableAiProvider(
          handler: _unusedHandler,
          shouldThrow: true,
        ),
      );
      final fallbackRes = await failingEngine.parse('50000');
      expect(fallbackRes.usedRemoteAi, isFalse);
      expect(fallbackRes.providerName, 'local_fallback_on_error');
      expect(fallbackRes.items.length, 1);
      expect(fallbackRes.items.first.amount, 50000.0);
    });
  });

  group('9. Widget Integration: Language != Currency, Ambiguous Currency, Arabic RTL', () {
    Future<void> openSheet(WidgetTester tester, RinariState state, {ThemeData? theme}) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme ?? RinariTheme.lightTheme,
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

    testWidgets('Language does not dictate wallet currency: Japanese text routes to MYR wallet when currency unspecified', (tester) async {
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final state = RinariState(repositories: RinariRepositories.fromDatabase(db));
      await state.initialize();
      addTearDown(state.dispose);

      await state.addWallet(
        const Wallet(
          id: 'w_myr_only',
          journalId: 'journal_default',
          name: 'Maybank MYR',
          type: WalletType.bank,
          balance: 500,
          currency: 'MYR',
        ),
      );

      await openSheet(tester, state);
      await tester.enterText(find.byType(TextField), '昼ご飯に50使った');
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();

      expect(state.transactions.length, 1);
      expect(state.transactions.first.walletId, 'w_myr_only');
      expect(state.allWalletsGlobal.firstWhere((w) => w.id == 'w_myr_only').balance, 450);
    });

    testWidgets('Arabic RTL text renders with TextDirection.rtl and saves SAR cleanly; ambiguous Mandarin yuan prompts multi-currency wallet choice', (tester) async {
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final state = RinariState(repositories: RinariRepositories.fromDatabase(db));
      await state.initialize();
      addTearDown(state.dispose);

      await state.addWallet(
        const Wallet(
          id: 'w_sar_cash',
          journalId: 'journal_default',
          name: 'Dompet SAR',
          type: WalletType.cash,
          balance: 1000,
          currency: 'SAR',
        ),
      );
      await state.addWallet(
        const Wallet(
          id: 'w_sgd_cash',
          journalId: 'journal_default',
          name: 'Dompet SGD',
          type: WalletType.cash,
          balance: 500,
          currency: 'SGD',
        ),
      );

      await openSheet(tester, state, theme: RinariTheme.darkTheme);
      await tester.enterText(find.byType(TextField), 'أنفقت ٢٠ ريالًا على الغداء.');
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      final rtlText = tester.widget<Text>(find.textContaining('الغداء').last);
      expect(rtlText.textDirection, TextDirection.rtl);
      expect(find.textContaining('SAR 20'), findsOneWidget);

      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();

      expect(state.allWalletsGlobal.firstWhere((w) => w.id == 'w_sar_cash').balance, 980);
      expect(state.allWalletsGlobal.firstWhere((w) => w.id == 'w_sgd_cash').balance, 500);

      // B3 decision: "今天午饭花了20元" resolves to CNY and blocks save in multi-currency
      // journal lacking a CNY wallet (never silent fallback to IDR/SAR/SGD).
      await tester.tap(find.text('Buka Quick Capture'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '今天午饭花了20元');
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();
      expect(state.transactions.length, 1); // Still blocked from silent fallback!
    });

    testWidgets('Hybrid AI candidate requires user confirmation before saving to SQLite', (tester) async {
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final state = RinariState(repositories: RinariRepositories.fromDatabase(db));
      await state.initialize();
      addTearDown(state.dispose);

      await state.addWallet(
        const Wallet(
          id: 'w_usd_bank',
          journalId: 'journal_default',
          name: 'USD Bank',
          type: WalletType.bank,
          balance: 1000,
          currency: 'USD',
        ),
      );

      final aiEngine = HybridQuickCaptureEngine(
        aiProvider: _StubConfigurableAiProvider(
          handler: (_) => const QuickCaptureAiResponse(
            usedRemoteAi: true,
            providerName: 'mock_backend_proxy',
            candidates: [
              QuickCaptureAiCandidate(
                description: 'AI Lunch USD',
                amount: 25,
                type: TransactionType.expense,
                categoryId: 'food',
                detectedCurrency: 'USD',
                paymentMethod: WalletType.bank,
                confidence: 0.92,
                rawSegment: '25 USD',
              ),
            ],
          ),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: RinariTheme.lightTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => QuickCaptureSheet(state: state, engine: aiEngine),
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

      await tester.enterText(find.byType(TextField), '25 USD');
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      // Must NOT auto-write to DB before user confirms
      expect(state.transactions, isEmpty);
      expect(find.text('AI Lunch USD'), findsOneWidget);

      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();

      expect(state.transactions.length, 1);
      expect(state.allWalletsGlobal.firstWhere((w) => w.id == 'w_usd_bank').balance, 975);
    });
  });
}

QuickCaptureAiResponse _unusedHandler(QuickCaptureAiRequest _) =>
    const QuickCaptureAiResponse(
      usedRemoteAi: false,
      providerName: 'unused',
      candidates: [],
    );
