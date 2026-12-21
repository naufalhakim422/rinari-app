import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:rinari_app/core/database/rinari_database.dart';
import 'package:rinari_app/core/parser/quick_capture_ai_provider.dart';
import 'package:rinari_app/core/repositories/rinari_repositories.dart';
import 'package:rinari_app/core/state/rinari_state.dart';
import 'package:rinari_app/core/theme/rinari_theme.dart';
import 'package:rinari_app/features/quick_capture/quick_capture_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _RecordingAiProvider implements QuickCaptureAiProvider {
  final List<QuickCaptureAiCandidate> Function(QuickCaptureAiRequest request)
      builder;
  int callCount = 0;

  _RecordingAiProvider(this.builder);

  @override
  bool get isConfigured => true;

  @override
  Future<QuickCaptureAiResponse> parseComplexInput(
    QuickCaptureAiRequest request,
  ) async {
    callCount++;
    return QuickCaptureAiResponse(
      usedRemoteAi: true,
      providerName: 'mock_ai_guard_probe',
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
  });

  group('1. Zero AI Bypass Guard (HybridQuickCaptureEngine)', () {
    test(
        'preserves local amount ambiguity even when AI claims unambiguous amount',
        () async {
      final ai = _RecordingAiProvider(
        (req) => [
          QuickCaptureAiCandidate(
            description: 'Belanja versi AI',
            amount: 350000,
            type: TransactionType.expense,
            categoryId: 'shopping',
            detectedCurrency: 'IDR',
            confidence: 0.96,
            rawSegment: req.rawText,
          ),
        ],
      );
      final engine = HybridQuickCaptureEngine(aiProvider: ai);
      final res = await engine.parse('300rb atau 350rb');

      expect(res.items.length, 1);
      final item = res.items.first;
      expect(
          HybridQuickCaptureEngine.hasLocalFinancialProtection(item), isTrue);
      expect(item.isAmountAmbiguous, isTrue);
      expect(item.requiresAmountConfirmation, isTrue);
      expect(item.candidateAmounts.map((c) => c.amount).toList(),
          [300000.0, 350000.0]);
      // AI must not override protected local monetary structure into an auto-savable item.
      expect(res.items.any((i) => i.requiresAmountConfirmation), isTrue);
    });

    test('preserves unsupported fraction and blocks AI rounding/replacement',
        () async {
      final ai = _RecordingAiProvider(
        (req) => [
          QuickCaptureAiCandidate(
            description: 'Permen bulat AI',
            amount: 38000,
            type: TransactionType.expense,
            categoryId: 'food',
            detectedCurrency: 'IDR',
            confidence: 0.95,
            rawSegment: req.rawText,
          ),
        ],
      );
      final engine = HybridQuickCaptureEngine(aiProvider: ai);
      final res = await engine.parse('3 permen @ 12.50');

      expect(res.items.length, 1);
      final item = res.items.first;
      expect(
          HybridQuickCaptureEngine.hasLocalFinancialProtection(item), isTrue);
      expect(item.hasUnsupportedFraction, isTrue);
      expect(item.requiresAmountConfirmation, isTrue);
      expect(item.amount, isNot(38000.0));
    });

    test(
        'preserves percentage discount flag and gross amount against AI override',
        () async {
      final ai = _RecordingAiProvider(
        (req) => [
          QuickCaptureAiCandidate(
            description: 'Belanja diskon persen',
            amount: 160000,
            type: TransactionType.expense,
            categoryId: 'shopping',
            detectedCurrency: 'IDR',
            confidence: 0.98,
            rawSegment: req.rawText,
          ),
        ],
      );
      final engine = HybridQuickCaptureEngine(aiProvider: ai);
      final res = await engine.parse('200rb diskon 20%');

      expect(res.items.length, 1);
      final item = res.items.first;
      expect(
          HybridQuickCaptureEngine.hasLocalFinancialProtection(item), isTrue);
      expect(item.hasPercentageDiscount, isTrue);
      expect(item.grossAmount, 200000.0);
      expect(item.requiresAmountConfirmation, isTrue);
      expect(item.amount, isNot(160000.0));
    });

    test('preserves gross/net discount pair and requiresAmountConfirmation',
        () async {
      final ai = _RecordingAiProvider(
        (req) => [
          QuickCaptureAiCandidate(
            description: 'Belanja diskon',
            amount: 150000,
            type: TransactionType.expense,
            categoryId: 'shopping',
            detectedCurrency: 'IDR',
            confidence: 0.97,
            rawSegment: req.rawText,
          ),
        ],
      );
      final engine = HybridQuickCaptureEngine(aiProvider: ai);
      final res = await engine.parse('200rb diskon 50rb');

      expect(res.items.length, 1);
      final item = res.items.first;
      expect(
          HybridQuickCaptureEngine.hasLocalFinancialProtection(item), isTrue);
      expect(item.grossAmount, 200000.0);
      expect(item.discountAmount, 50000.0);
      expect(item.requiresAmountConfirmation, isTrue);
      expect(item.candidateAmounts.length, greaterThanOrEqualTo(2));
    });

    test(
        'preserves cross-currency ambiguity and distinctCurrencies against AI collapse',
        () async {
      final ai = _RecordingAiProvider(
        (req) => [
          QuickCaptureAiCandidate(
            description: 'Belanja IDR saja',
            amount: 300000,
            type: TransactionType.expense,
            categoryId: 'shopping',
            detectedCurrency: 'IDR',
            confidence: 0.95,
            rawSegment: req.rawText,
          ),
        ],
      );
      final engine = HybridQuickCaptureEngine(aiProvider: ai);
      final res = await engine.parse('USD 20 atau 300rb');

      expect(res.items.length, 1);
      final item = res.items.first;
      expect(
          HybridQuickCaptureEngine.hasLocalFinancialProtection(item), isTrue);
      expect(
        item.candidateAmounts
            .map((c) => c.currencyCode)
            .whereType<String>()
            .toSet(),
        containsAll(['USD', 'IDR']),
      );
      expect(item.isAmountAmbiguous, isTrue);
      expect(item.requiresAmountConfirmation, isTrue);
    });

    test(
        'rejects AI monetary disagreement (amount/currency/isNote) on ambiguous direction item',
        () async {
      // 'Budi 50000' triggers AI fallback because direction is ambiguous, while local amount=50000 IDR.
      final aiWrongAmount = _RecordingAiProvider(
        (req) => [
          QuickCaptureAiCandidate(
            description: 'Kopi Budi',
            amount: 90000,
            type: TransactionType.expense,
            categoryId: 'food',
            detectedCurrency: 'IDR',
            confidence: 0.95,
            rawSegment: req.rawText,
          ),
        ],
      );
      final resAmountMismatch =
          await HybridQuickCaptureEngine(aiProvider: aiWrongAmount)
              .parse('Budi 50rb');
      expect(resAmountMismatch.items.length, 1);
      expect(resAmountMismatch.items.first.amount, 50000.0);
      expect(resAmountMismatch.items.first.detectedCurrency, 'IDR');
      expect(resAmountMismatch.items.first.isAmountAmbiguous, isTrue);

      // F-24R-01: monetary disagreement must NEVER transfer AI direction, category,
      // confidence, payment method, or debt metadata, and must retain Direction Gate.
      final aiDisagreeRich = _RecordingAiProvider(
        (req) => [
          QuickCaptureAiCandidate(
            description: 'Gaji Bank AI',
            amount: 90000,
            type: TransactionType.income,
            categoryId: 'salary',
            detectedCurrency: 'IDR',
            paymentMethod: WalletType.bank,
            isDebtRepayment: true,
            confidence: 0.96,
            rawSegment: req.rawText,
          ),
        ],
      );
      final resRichDisagree =
          await HybridQuickCaptureEngine(aiProvider: aiDisagreeRich)
              .parse('Budi 50rb');
      expect(resRichDisagree.items.length, 1);
      final richItem = resRichDisagree.items.first;
      expect(richItem.amount, 50000.0);
      expect(richItem.detectedCurrency, 'IDR');
      expect(richItem.type, TransactionType.expense);
      expect(richItem.categoryId, isNot('salary'));
      expect(richItem.paymentMethod, isNull);
      expect(richItem.isDebtRepayment, isFalse);
      expect(richItem.confidence, lessThan(0.75));
      expect(richItem.isAmbiguous, isTrue);
      expect(richItem.requiresDirectionConfirmation, isTrue);
      expect(richItem.isAmountAmbiguous, isTrue);
      expect(richItem.requiresAmountConfirmation, isTrue);

      final aiWrongCurrency = _RecordingAiProvider(
        (req) => [
          QuickCaptureAiCandidate(
            description: 'Kopi Budi USD',
            amount: 50000,
            type: TransactionType.expense,
            categoryId: 'food',
            detectedCurrency: 'USD',
            confidence: 0.95,
            rawSegment: req.rawText,
          ),
        ],
      );
      final resCurrencyMismatch =
          await HybridQuickCaptureEngine(aiProvider: aiWrongCurrency)
              .parse('Budi 50rb');
      expect(resCurrencyMismatch.items.first.detectedCurrency, 'IDR');
      expect(resCurrencyMismatch.items.first.amount, 50000.0);

      final aiTriesNote = _RecordingAiProvider(
        (req) => [
          QuickCaptureAiCandidate(
            description: 'Catatan saja',
            amount: 0,
            type: TransactionType.expense,
            categoryId: 'other_expense',
            detectedCurrency: 'IDR',
            confidence: 0.95,
            isNote: true,
            rawSegment: req.rawText,
          ),
        ],
      );
      final resNoteRejected =
          await HybridQuickCaptureEngine(aiProvider: aiTriesNote)
              .parse('Budi 50000');
      expect(resNoteRejected.items.first.isNote, isFalse);
      expect(resNoteRejected.items.first.amount, 50000.0);
    });

    test('preserves local items on structural segment count mismatch',
        () async {
      final aiTwoSegments = _RecordingAiProvider(
        (req) => const [
          QuickCaptureAiCandidate(
            description: 'Roti',
            amount: 5000,
            type: TransactionType.expense,
            categoryId: 'food',
            detectedCurrency: 'IDR',
            confidence: 0.95,
            rawSegment: '2 roti',
          ),
          QuickCaptureAiCandidate(
            description: 'Susu',
            amount: 5000,
            type: TransactionType.expense,
            categoryId: 'food',
            detectedCurrency: 'IDR',
            confidence: 0.95,
            rawSegment: '3 susu',
          ),
        ],
      );
      final engine = HybridQuickCaptureEngine(aiProvider: aiTwoSegments);
      final res = await engine.parse('Budi 2 roti dan 3 susu 10000');

      expect(res.items.length, 1);
      expect(res.items.first.amount, 10000.0);
    });

    test(
        'F-24R-01: reversed AI item order cannot cross-contaminate transactions',
        () async {
      // Unprovenanced / mismatched order: "Budi 50rb dan Siti 20rb" -> AI swaps [Siti, Budi].
      final aiReversed = _RecordingAiProvider(
        (req) => const [
          QuickCaptureAiCandidate(
            description: 'Siti bayar hutang',
            amount: 20000,
            type: TransactionType.income,
            categoryId: 'salary',
            detectedCurrency: 'IDR',
            paymentMethod: WalletType.bank,
            isDebtRepayment: true,
            confidence: 0.96,
          ),
          QuickCaptureAiCandidate(
            description: 'Makan sama Budi',
            amount: 50000,
            type: TransactionType.expense,
            categoryId: 'food',
            detectedCurrency: 'IDR',
            paymentMethod: WalletType.cash,
            confidence: 0.95,
          ),
        ],
      );
      final resReversed = await HybridQuickCaptureEngine(aiProvider: aiReversed)
          .parse('Budi 50rb dan Siti 20rb');

      expect(resReversed.items.length, 2);
      expect(resReversed.items[0].amount, 50000.0);
      expect(resReversed.items[0].type, TransactionType.expense);
      expect(resReversed.items[0].categoryId, isNot('salary'));
      expect(resReversed.items[0].paymentMethod, isNull);
      expect(resReversed.items[0].isDebtRepayment, isFalse);
      expect(resReversed.items[0].requiresDirectionConfirmation, isTrue);

      expect(resReversed.items[1].amount, 20000.0);
      expect(resReversed.items[1].categoryId, isNot('food'));
      expect(resReversed.items[1].paymentMethod, isNull);
      expect(resReversed.items[1].requiresDirectionConfirmation, isTrue);

      // Reversed AI order WITH explicit matching source-segment provenance aligns 1-to-1 safely.
      final aiReversedProvenanced = _RecordingAiProvider(
        (req) => const [
          QuickCaptureAiCandidate(
            description: 'Siti kasih uang',
            amount: 20000,
            type: TransactionType.income,
            categoryId: 'gift',
            detectedCurrency: 'IDR',
            paymentMethod: WalletType.ewallet,
            confidence: 0.93,
            rawSegment: 'Siti 20rb',
          ),
          QuickCaptureAiCandidate(
            description: 'Transfer Budi',
            amount: 50000,
            type: TransactionType.expense,
            categoryId: 'other_expense',
            detectedCurrency: 'IDR',
            paymentMethod: WalletType.bank,
            confidence: 0.91,
            rawSegment: 'Budi 50rb',
          ),
        ],
      );
      final resAligned =
          await HybridQuickCaptureEngine(aiProvider: aiReversedProvenanced)
              .parse('Budi 50rb dan Siti 20rb');
      expect(resAligned.items.length, 2);
      expect(resAligned.items[0].amount, 50000.0);
      expect(resAligned.items[0].type, TransactionType.expense);
      expect(resAligned.items[0].paymentMethod, WalletType.bank);
      expect(resAligned.items[1].amount, 20000.0);
      expect(resAligned.items[1].type, TransactionType.income);
      expect(resAligned.items[1].categoryId, 'gift');
      expect(resAligned.items[1].paymentMethod, WalletType.ewallet);
    });

    test(
        'F-24R-01: identical amounts in multi-item input do not justify positional matching when AI reverses order',
        () async {
      final aiReversedEqual = _RecordingAiProvider(
        (req) => const [
          QuickCaptureAiCandidate(
            description: 'Transfer dari Siti',
            amount: 50000,
            type: TransactionType.income,
            categoryId: 'salary',
            detectedCurrency: 'IDR',
            paymentMethod: WalletType.bank,
            isDebtRepayment: true,
            confidence: 0.97,
          ),
          QuickCaptureAiCandidate(
            description: 'Bayar Budi',
            amount: 50000,
            type: TransactionType.expense,
            categoryId: 'food',
            detectedCurrency: 'IDR',
            paymentMethod: WalletType.cash,
            confidence: 0.94,
          ),
        ],
      );
      final res = await HybridQuickCaptureEngine(aiProvider: aiReversedEqual)
          .parse('Budi 50rb dan Siti 50rb');

      expect(res.items.length, 2);
      expect(res.items[0].amount, 50000.0);
      expect(res.items[0].description.toLowerCase(), contains('budi'));
      expect(res.items[0].categoryId, isNot('salary'));
      expect(res.items[0].paymentMethod, isNull);
      expect(res.items[0].isDebtRepayment, isFalse);
      expect(res.items[0].requiresDirectionConfirmation, isTrue);

      expect(res.items[1].amount, 50000.0);
      expect(res.items[1].description.toLowerCase(), contains('siti'));
      expect(res.items[1].categoryId, isNot('food'));
      expect(res.items[1].paymentMethod, isNull);
      expect(res.items[1].requiresDirectionConfirmation, isTrue);
    });

    test(
        'F-24R-01: two concrete local transactions survive AI item-count merge or split',
        () async {
      final aiCombined = _RecordingAiProvider(
        (req) => [
          QuickCaptureAiCandidate(
            description: 'Gabungan AI',
            amount: 70000,
            type: TransactionType.expense,
            categoryId: 'food',
            detectedCurrency: 'IDR',
            confidence: 0.97,
            rawSegment: req.rawText,
          ),
        ],
      );
      final resMerged = await HybridQuickCaptureEngine(aiProvider: aiCombined)
          .parse('Budi 50rb dan Siti 20rb');
      expect(resMerged.items.length, 2);
      expect(resMerged.items[0].amount, 50000.0);
      expect(resMerged.items[1].amount, 20000.0);

      final aiSplitThree = _RecordingAiProvider(
        (req) => const [
          QuickCaptureAiCandidate(
            description: 'Satu',
            amount: 25000,
            type: TransactionType.expense,
            categoryId: 'food',
            detectedCurrency: 'IDR',
            confidence: 0.95,
          ),
          QuickCaptureAiCandidate(
            description: 'Dua',
            amount: 25000,
            type: TransactionType.expense,
            categoryId: 'food',
            detectedCurrency: 'IDR',
            confidence: 0.95,
          ),
          QuickCaptureAiCandidate(
            description: 'Tiga',
            amount: 20000,
            type: TransactionType.expense,
            categoryId: 'food',
            detectedCurrency: 'IDR',
            confidence: 0.95,
          ),
        ],
      );
      final resSplit = await HybridQuickCaptureEngine(aiProvider: aiSplitThree)
          .parse('Budi 50rb dan Siti 20rb');
      expect(resSplit.items.length, 2);
      expect(resSplit.items[0].amount, 50000.0);
      expect(resSplit.items[1].amount, 20000.0);
    });

    test(
        'allows valid unambiguous AI assist when local item is unprotected and AI agrees monetarily',
        () async {
      final aiAgree = _RecordingAiProvider(
        (req) => [
          QuickCaptureAiCandidate(
            description: 'Budi Kirim Uang',
            amount: 75000,
            type: TransactionType.expense,
            categoryId: 'other_expense',
            detectedCurrency: 'IDR',
            confidence: 0.92,
            rawSegment: req.rawText,
          ),
        ],
      );
      final res = await HybridQuickCaptureEngine(aiProvider: aiAgree)
          .parse('Budi 75 ribu');

      expect(res.usedRemoteAi, isTrue);
      expect(res.items.length, 1);
      expect(res.items.first.amount, 75000.0);
      expect(res.items.first.detectedCurrency, 'IDR');
      expect(res.items.first.description, 'Budi Kirim Uang');
      expect(res.items.first.type, TransactionType.expense);
    });

    test(
        'offline DisabledGeminiAiProvider preserves local protected items cleanly',
        () async {
      const engine = HybridQuickCaptureEngine(
        aiProvider: DisabledGeminiAiProvider(),
      );
      final res = await engine.parse('200rb diskon 20%');
      expect(res.usedRemoteAi, isFalse);
      expect(res.items.length, 1);
      expect(res.items.first.hasPercentageDiscount, isTrue);
      expect(res.items.first.requiresAmountConfirmation, isTrue);
    });
  });

  group('2. Amount Confirmation UI, Save Gate & Wallet Compatibility', () {
    Future<void> openQuickCapture(
      WidgetTester tester,
      RinariState state, {
      HybridQuickCaptureEngine? engine,
    }) async {
      tester.view.physicalSize = const Size(1080, 2600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: RinariTheme.lightTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => QuickCaptureSheet(
                    state: state,
                    engine: engine,
                  ),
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

    Future<RinariState> createTestState({
      List<Wallet> wallets = const [
        Wallet(
          id: 'w_idr',
          journalId: 'journal_default',
          name: 'Dompet IDR',
          type: WalletType.cash,
          balance: 1000000,
          currency: 'IDR',
        ),
      ],
    }) async {
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final state =
          RinariState(repositories: RinariRepositories.fromDatabase(db));
      await state.initialize();
      addTearDown(state.dispose);

      for (final w in wallets) {
        await state.addWallet(w);
      }
      return state;
    }

    Future<void> tapEnsureVisible(WidgetTester tester, Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    testWidgets(
        'W-01: ambiguous amount blocks save until chip + explicit Konfirmasi Nominal tap',
        (tester) async {
      final state = await createTestState();
      await openQuickCapture(tester, state);

      await tester.enterText(
        find.byType(TextField).first,
        'Beli 300rb atau 350rb',
      );
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      expect(find.text('Nominal Terkonfirmasi'), findsNothing);
      expect(find.text('Rp 300.000'), findsWidgets);
      expect(find.text('Rp 350.000'), findsWidgets);
      expect(find.text('Konfirmasi Nominal'), findsOneWidget);

      // Save must be blocked initially (no silent default).
      await tapEnsureVisible(tester, find.text('Simpan Catatan'));
      expect(state.transactions, isEmpty);
      expect(state.allWalletsGlobal.first.balance, 1000000.0);

      // Select candidate A (Rp 300.000) -> NOT confirmed yet -> save blocked.
      await tapEnsureVisible(tester, find.text('Rp 300.000').last);
      expect(find.text('Nominal Terkonfirmasi'), findsNothing);

      await tapEnsureVisible(tester, find.text('Simpan Catatan'));
      expect(state.transactions, isEmpty);

      // Confirm candidate A explicitly.
      await tapEnsureVisible(tester, find.text('Konfirmasi Nominal'));
      expect(find.text('Nominal Terkonfirmasi'), findsOneWidget);

      // F-24R-02: switching to candidate B (Rp 350.000) in the SAME currency must
      // invalidate prior confirmation and keep save blocked until explicitly re-confirmed.
      await tapEnsureVisible(tester, find.text('Rp 350.000').last);
      expect(find.text('Nominal Terkonfirmasi'), findsNothing);

      await tapEnsureVisible(tester, find.text('Simpan Catatan'));
      expect(state.transactions, isEmpty);

      // Explicit confirmation on candidate B unlocks save.
      await tapEnsureVisible(tester, find.text('Konfirmasi Nominal'));
      expect(find.text('Nominal Terkonfirmasi'), findsOneWidget);

      await tapEnsureVisible(tester, find.text('Simpan Catatan'));
      expect(state.transactions.length, 1);
      expect(state.transactions.first.amount, 350000.0);
      expect(state.transactions.first.walletId, 'w_idr');
      expect(state.allWalletsGlobal.first.balance, 650000.0);
    });

    testWidgets('W-02: Direction Gate and Amount Gate stay independent',
        (tester) async {
      final state = await createTestState();
      await openQuickCapture(tester, state);

      await tester.enterText(
          find.byType(TextField).first, 'Budi 300rb atau 350rb');
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Perlu Konfirmasi Arah'), findsOneWidget);
      expect(find.text('Konfirmasi Nominal'), findsOneWidget);

      // Resolving direction alone does NOT clear Amount Gate.
      await tapEnsureVisible(tester, find.text('Pemasukan'));
      expect(find.textContaining('Perlu Konfirmasi Arah'), findsNothing);
      expect(find.text('Konfirmasi Nominal'), findsOneWidget);

      await tapEnsureVisible(tester, find.text('Simpan Catatan'));
      expect(state.transactions, isEmpty);

      // Completing Amount Gate allows save as Pemasukan.
      await tapEnsureVisible(tester, find.text('Rp 300.000').last);
      await tapEnsureVisible(tester, find.text('Konfirmasi Nominal'));
      await tapEnsureVisible(tester, find.text('Simpan Catatan'));

      expect(state.transactions.length, 1);
      expect(state.transactions.first.type, TransactionType.income);
      expect(state.transactions.first.amount, 300000.0);
      expect(state.allWalletsGlobal.first.balance, 1300000.0);
    });

    testWidgets(
        'W-03: gross/net discount displays formula and saves only after explicit confirmation',
        (tester) async {
      final state = await createTestState();
      await openQuickCapture(tester, state);

      await tester.enterText(
        find.byType(TextField).first,
        'Beli sepatu 200rb diskon 50rb',
      );
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Bruto: Rp 200.000 • Diskon: Rp 50.000'),
          findsOneWidget);
      expect(
          find.textContaining(
              'Rumus diskon: Rp 200.000 - Rp 50.000 = Rp 150.000'),
          findsOneWidget);

      await tapEnsureVisible(tester, find.text('Simpan Catatan'));
      expect(state.transactions, isEmpty);

      await tapEnsureVisible(tester, find.text('Netto: Rp 150.000'));
      await tapEnsureVisible(tester, find.text('Konfirmasi Nominal'));
      await tapEnsureVisible(tester, find.text('Simpan Catatan'));

      expect(state.transactions.length, 1);
      expect(state.transactions.first.amount, 150000.0);
      expect(state.allWalletsGlobal.first.balance, 850000.0);
    });

    testWidgets(
        'W-04: zero and negative net discounts block save until manual positive integer edit',
        (tester) async {
      final state = await createTestState();
      await openQuickCapture(tester, state);

      await tester.enterText(
        find.byType(TextField).first,
        'Beli barang 50rb diskon 60rb',
      );
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Rumus diskon:'), findsOneWidget);
      await tapEnsureVisible(tester, find.text('Simpan Catatan'));
      expect(state.transactions, isEmpty);

      // Manual editor should be accessible and accept positive round integer.
      final editField = find.byKey(const ValueKey('qc_manual_amount_input_0'));
      expect(editField, findsOneWidget);
      await tester.enterText(editField, '5000');
      await tapEnsureVisible(
        tester,
        find.byKey(const ValueKey('qc_apply_manual_amount_0')),
      );

      expect(find.text('Nominal Terkonfirmasi'), findsOneWidget);
      await tapEnsureVisible(tester, find.text('Simpan Catatan'));

      expect(state.transactions.length, 1);
      expect(state.transactions.first.amount, 5000.0);
    });

    testWidgets(
        'W-05: percentage discount blocks auto-save until manual integer edit',
        (tester) async {
      final state = await createTestState();
      await openQuickCapture(tester, state);

      await tester.enterText(
        find.byType(TextField).first,
        'Beli jaket 200rb diskon 20%',
      );
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Potongan % tidak dihitung otomatis'),
        findsOneWidget,
      );
      await tapEnsureVisible(tester, find.text('Simpan Catatan'));
      expect(state.transactions, isEmpty);

      await tester.enterText(
        find.byKey(const ValueKey('qc_manual_amount_input_0')),
        '160000',
      );
      await tapEnsureVisible(
        tester,
        find.byKey(const ValueKey('qc_apply_manual_amount_0')),
      );

      expect(
        find.byKey(const ValueKey('qc_manual_amount_input_0')),
        findsNothing,
      );
      expect(find.textContaining('Rp 160.000'), findsWidgets);
      await tapEnsureVisible(tester, find.text('Simpan Catatan'));

      expect(state.transactions.length, 1);
      expect(state.transactions.first.amount, 160000.0);
    });

    testWidgets(
        'W-06: unsupported fraction rejects decimal/zero/negative/text manual inputs without mutating item',
        (tester) async {
      final state = await createTestState();
      await openQuickCapture(tester, state);

      await tester.enterText(
        find.byType(TextField).first,
        'Beli 3 permen @ 12.50',
      );
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      await tapEnsureVisible(tester, find.text('Simpan Catatan'));
      expect(state.transactions, isEmpty);

      final editField = find.byKey(const ValueKey('qc_manual_amount_input_0'));
      final applyBtn = find.byKey(const ValueKey('qc_apply_manual_amount_0'));
      expect(editField, findsOneWidget);

      for (final invalidInput in const ['37.5', '37,5', '0', '-5000', 'abc']) {
        await tester.enterText(editField, invalidInput);
        await tapEnsureVisible(tester, applyBtn);
        expect(find.text('Nominal Terkonfirmasi'), findsNothing,
            reason: 'Invalid input "$invalidInput" must not confirm');
        await tapEnsureVisible(tester, find.text('Simpan Catatan'));
        expect(state.transactions, isEmpty,
            reason: 'Invalid input "$invalidInput" must not save');
      }

      // Valid integer edit unlocks confirmation and save.
      await tester.enterText(editField, '38');
      await tapEnsureVisible(tester, applyBtn);
      expect(editField, findsNothing);
      expect(find.textContaining('Rp 38'), findsWidgets);

      await tapEnsureVisible(tester, find.text('Simpan Catatan'));
      expect(state.transactions.length, 1);
      expect(state.transactions.first.amount, 38.0);
    });

    testWidgets(
        'W-07: cross-currency candidate switch updates compatible wallet, resets prior confirmation, and avoids FX',
        (tester) async {
      final state = await createTestState(
        wallets: const [
          Wallet(
            id: 'w_idr',
            journalId: 'journal_default',
            name: 'Dompet IDR',
            type: WalletType.cash,
            balance: 1000000,
            currency: 'IDR',
          ),
          Wallet(
            id: 'w_usd',
            journalId: 'journal_default',
            name: 'Dompet USD',
            type: WalletType.bank,
            balance: 100,
            currency: 'USD',
          ),
        ],
      );
      await openQuickCapture(tester, state);

      await tester.enterText(
        find.byType(TextField).first,
        'Beli game USD 20 atau 300rb',
      );
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      // Confirm IDR first, then switch to USD -> confirmation must invalidate!
      await tapEnsureVisible(tester, find.text('Rp 300.000').last);
      await tapEnsureVisible(tester, find.text('Konfirmasi Nominal'));
      expect(find.text('Nominal Terkonfirmasi'), findsOneWidget);

      // Switch candidate to $ 20 -> prior confirmation invalidated & wallet switched cleanly to Dompet USD.
      await tapEnsureVisible(tester, find.text(r'$ 20').last);
      expect(find.text('Nominal Terkonfirmasi'), findsNothing);
      await tapEnsureVisible(tester, find.text('Simpan Catatan'));
      expect(state.transactions, isEmpty);

      // Explicitly confirm $ 20 and save -> deducts 20.0 USD from Dompet USD only.
      await tapEnsureVisible(tester, find.text('Konfirmasi Nominal'));
      await tapEnsureVisible(tester, find.text('Simpan Catatan'));

      expect(state.transactions.length, 1);
      expect(state.transactions.first.amount, 20.0);
      expect(state.transactions.first.walletId, 'w_usd');
      expect(
        state.allWalletsGlobal.firstWhere((w) => w.id == 'w_usd').balance,
        80.0,
      );
      expect(
        state.allWalletsGlobal.firstWhere((w) => w.id == 'w_idr').balance,
        1000000.0,
      );
    });

    testWidgets('W-08: AI guard prevents Sheet from bypassing Amount Gate',
        (tester) async {
      final state = await createTestState();
      final ai = _RecordingAiProvider(
        (req) => [
          QuickCaptureAiCandidate(
            description: 'AI Yakin Tunggal',
            amount: 350000,
            type: TransactionType.expense,
            categoryId: 'shopping',
            detectedCurrency: 'IDR',
            confidence: 0.99,
            rawSegment: req.rawText,
          ),
        ],
      );
      await openQuickCapture(
        tester,
        state,
        engine: HybridQuickCaptureEngine(aiProvider: ai),
      );

      await tester.enterText(
        find.byType(TextField).first,
        'Beli 300rb atau 350rb',
      );
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      expect(find.text('Konfirmasi Nominal'), findsOneWidget);
      await tapEnsureVisible(tester, find.text('Simpan Catatan'));
      expect(state.transactions, isEmpty);
    });

    testWidgets(
        'W-09: switching to currency with no matching wallet clears incompatible wallet and blocks save',
        (tester) async {
      // Only IDR wallet exists; no USD wallet is available.
      final state = await createTestState();
      await openQuickCapture(tester, state);

      await tester.enterText(
        find.byType(TextField).first,
        'Beli game USD 20 atau 300rb',
      );
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      // Switch from IDR candidate to USD candidate -> incompatible IDR wallet is cleared.
      await tapEnsureVisible(tester, find.text('Rp 300.000').last);
      await tapEnsureVisible(tester, find.text(r'$ 20').last);
      await tapEnsureVisible(tester, find.text('Konfirmasi Nominal'));
      expect(find.textContaining('Dompet USD tidak ditemukan'), findsWidgets);

      await tapEnsureVisible(tester, find.text('Simpan Catatan'));
      expect(state.transactions, isEmpty);
      expect(state.allWalletsGlobal.first.balance, 1000000.0);
    });

    testWidgets(
        'F-24R-02 (W-10): manual edit on discount pair replaces misleading discount formula and enforces confirmation',
        (tester) async {
      final state = await createTestState();
      await openQuickCapture(tester, state);

      await tester.enterText(
        find.byType(TextField).first,
        'Beli sepatu 200rb diskon 50rb',
      );
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      // Prior to confirmation, save is blocked and original discount formula is shown.
      expect(
        find.textContaining(
            'Rumus diskon: Rp 200.000 - Rp 50.000 = Rp 150.000'),
        findsOneWidget,
      );
      await tapEnsureVisible(tester, find.text('Simpan Catatan'));
      expect(state.transactions, isEmpty);

      // Open manual editor and apply 180000.
      await tapEnsureVisible(tester, find.text('Edit Nominal'));
      await tester.enterText(
        find.byKey(const ValueKey('qc_manual_amount_input_0')),
        '180000',
      );
      await tapEnsureVisible(
        tester,
        find.byKey(const ValueKey('qc_apply_manual_amount_0')),
      );

      // Misleading bruto/diskon & 150.000 net formula must NOT remain displayed.
      expect(
        find.text('Bruto: Rp 200.000 • Diskon: Rp 50.000'),
        findsNothing,
      );
      expect(find.textContaining('Rumus diskon:'), findsNothing);
      expect(find.text('Rp 150.000'), findsNothing);
      expect(find.text('Rp 180.000'), findsOneWidget);
      expect(
        find.textContaining('Nominal disesuaikan manual menjadi Rp 180.000'),
        findsOneWidget,
      );
      expect(find.text('Nominal Terkonfirmasi'), findsOneWidget);

      // Switching away from manual correction to a candidate invalidates confirmation
      // and keeps save blocked until explicitly re-confirmed or re-applied.
      await tapEnsureVisible(tester, find.text('Bruto: Rp 200.000'));
      expect(find.text('Nominal Terkonfirmasi'), findsNothing);
      await tapEnsureVisible(tester, find.text('Simpan Catatan'));
      expect(state.transactions, isEmpty);

      // Re-apply manual 180000 and save -> saves exact 180000.0 IDR.
      await tapEnsureVisible(tester, find.text('Edit Nominal'));
      await tester.enterText(
        find.byKey(const ValueKey('qc_manual_amount_input_0')),
        '180000',
      );
      await tapEnsureVisible(
        tester,
        find.byKey(const ValueKey('qc_apply_manual_amount_0')),
      );
      await tapEnsureVisible(tester, find.text('Simpan Catatan'));

      expect(state.transactions.length, 1);
      expect(state.transactions.first.amount, 180000.0);
      expect(state.allWalletsGlobal.first.balance, 820000.0);
    });

    testWidgets(
        'G-25-02 A (W-08 UI): OQ-1 multi-quantity shared price blocks save until manual positive integer correction',
        (tester) async {
      final state = await createTestState();
      await openQuickCapture(tester, state);

      await tester.enterText(
        find.byType(TextField).first,
        'Beli 2 roti dan 3 susu 10000',
      );
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      // Ambiguous banner shown and save is blocked prior to manual correction.
      expect(find.text('Nominal Terkonfirmasi'), findsNothing);
      expect(find.text('Konfirmasi Nominal'), findsOneWidget);
      await tapEnsureVisible(tester, find.text('Simpan Catatan'));
      expect(state.transactions, isEmpty);

      // Manual positive integer correction unlocks confirmation & saves exactly 1 transaction.
      await tapEnsureVisible(tester, find.text('Edit Nominal'));
      await tester.enterText(
        find.byKey(const ValueKey('qc_manual_amount_input_0')),
        '15000',
      );
      await tapEnsureVisible(
        tester,
        find.byKey(const ValueKey('qc_apply_manual_amount_0')),
      );

      expect(find.text('Nominal Terkonfirmasi'), findsOneWidget);
      await tapEnsureVisible(tester, find.text('Simpan Catatan'));

      expect(state.transactions.length, 1);
      expect(state.transactions.first.amount, 15000.0);
      expect(state.allWalletsGlobal.first.balance, 985000.0);
    });

    testWidgets(
        'G-25-02 B: gross amount candidate selection saves exact gross 200000.0 after explicit confirmation',
        (tester) async {
      final state = await createTestState();
      await openQuickCapture(tester, state);

      await tester.enterText(
        find.byType(TextField).first,
        'Beli sepatu 200rb diskon 50rb',
      );
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      expect(find.text('Bruto: Rp 200.000'), findsOneWidget);
      await tapEnsureVisible(tester, find.text('Bruto: Rp 200.000'));
      // Chip tap alone does not confirm.
      expect(find.text('Nominal Terkonfirmasi'), findsNothing);
      await tapEnsureVisible(tester, find.text('Simpan Catatan'));
      expect(state.transactions, isEmpty);

      await tapEnsureVisible(tester, find.text('Konfirmasi Nominal'));
      expect(find.text('Nominal Terkonfirmasi'), findsOneWidget);
      await tapEnsureVisible(tester, find.text('Simpan Catatan'));

      expect(state.transactions.length, 1);
      expect(state.transactions.first.amount, 200000.0);
      expect(state.allWalletsGlobal.first.balance, 800000.0);
    });

    testWidgets(
        'G-25-02 C: zero net discount blocks zero save until manual positive integer correction',
        (tester) async {
      final state = await createTestState();
      await openQuickCapture(tester, state);

      await tester.enterText(
        find.byType(TextField).first,
        'Beli barang 50rb diskon 50rb',
      );
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Rumus diskon: Rp 50.000 - Rp 50.000 = Rp 0'),
        findsOneWidget,
      );
      await tapEnsureVisible(tester, find.text('Simpan Catatan'));
      expect(state.transactions, isEmpty);

      await tester.enterText(
        find.byKey(const ValueKey('qc_manual_amount_input_0')),
        '45000',
      );
      await tapEnsureVisible(
        tester,
        find.byKey(const ValueKey('qc_apply_manual_amount_0')),
      );
      expect(find.text('Nominal Terkonfirmasi'), findsOneWidget);

      await tapEnsureVisible(tester, find.text('Simpan Catatan'));
      expect(state.transactions.length, 1);
      expect(state.transactions.first.amount, 45000.0);
      expect(state.allWalletsGlobal.first.balance, 955000.0);
    });

    testWidgets(
        'G-25-01 & G-25-02 D (L-3): deleting multi-item cards preserves surviving item identity, currency, and wallet selection',
        (tester) async {
      final state = await createTestState(
        wallets: const [
          Wallet(
            id: 'w_idr',
            journalId: 'journal_default',
            name: 'Dompet IDR',
            type: WalletType.cash,
            balance: 1000000,
            currency: 'IDR',
          ),
          Wallet(
            id: 'w_usd_cash',
            journalId: 'journal_default',
            name: 'USD Cash',
            type: WalletType.cash,
            balance: 50,
            currency: 'USD',
          ),
          Wallet(
            id: 'w_usd_bank',
            journalId: 'journal_default',
            name: 'USD Bank',
            type: WalletType.bank,
            balance: 200,
            currency: 'USD',
          ),
        ],
      );
      await openQuickCapture(tester, state);

      // Part 1: Two-item input "Beli kopi 18k dan gaji USD 20", select USD Bank on item 1, remove item 0.
      await tester.enterText(
        find.byType(TextField).first,
        'Beli kopi 18k dan gaji USD 20',
      );
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('qc_item_card_0')), findsOneWidget);
      expect(find.byKey(const ValueKey('qc_item_card_1')), findsOneWidget);
      expect(
          find.byKey(const ValueKey('qc_wallet_dropdown_1')), findsOneWidget);

      // Pick 'USD Bank' specifically on card 1's wallet dropdown.
      await tapEnsureVisible(
        tester,
        find.byKey(const ValueKey('qc_wallet_dropdown_1')),
      );
      await tester.tap(find.textContaining('USD Bank').last);
      await tester.pumpAndSettle();

      // Remove first item (kopi 18k) via Icons.close.
      await tapEnsureVisible(
        tester,
        find.byKey(const ValueKey('qc_remove_item_0')),
      );

      // Surviving item retains its stable identity (1), USD currency, and selected USD Bank wallet.
      expect(find.byKey(const ValueKey('qc_item_card_0')), findsNothing);
      expect(find.byKey(const ValueKey('qc_item_card_1')), findsOneWidget);
      expect(
          find.byKey(const ValueKey('qc_wallet_dropdown_1')), findsOneWidget);
      expect(find.text(r'$ 20'), findsWidgets);
      expect(find.textContaining('USD Bank'), findsOneWidget);

      await tapEnsureVisible(tester, find.text('Simpan Catatan'));
      expect(state.transactions.length, 1);
      expect(state.transactions.first.amount, 20.0);
      expect(state.transactions.first.type, TransactionType.income);
      expect(state.transactions.first.walletId, 'w_usd_bank');
      expect(
        state.allWalletsGlobal.firstWhere((w) => w.id == 'w_usd_bank').balance,
        220.0,
      );
      expect(
        state.allWalletsGlobal.firstWhere((w) => w.id == 'w_idr').balance,
        1000000.0,
      );
    });

    testWidgets(
        'G-25-01 & G-25-02 D: 3-item middle/last deletion and remaining item mutation keep stable identities',
        (tester) async {
      final state = await createTestState(
        wallets: const [
          Wallet(
            id: 'w_idr',
            journalId: 'journal_default',
            name: 'Dompet IDR',
            type: WalletType.cash,
            balance: 1000000,
            currency: 'IDR',
          ),
          Wallet(
            id: 'w_usd_cash',
            journalId: 'journal_default',
            name: 'USD Cash',
            type: WalletType.cash,
            balance: 50,
            currency: 'USD',
          ),
          Wallet(
            id: 'w_usd_bank',
            journalId: 'journal_default',
            name: 'USD Bank',
            type: WalletType.bank,
            balance: 200,
            currency: 'USD',
          ),
        ],
      );
      await openQuickCapture(tester, state);

      await tester.enterText(
        find.byType(TextField).first,
        'Beli kopi 18k, beli makan 25k, dan gaji USD 20',
      );
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('qc_item_card_0')), findsOneWidget);
      expect(find.byKey(const ValueKey('qc_item_card_1')), findsOneWidget);
      expect(find.byKey(const ValueKey('qc_item_card_2')), findsOneWidget);

      // Delete middle item (card 1).
      await tapEnsureVisible(
        tester,
        find.byKey(const ValueKey('qc_remove_item_1')),
      );
      expect(find.byKey(const ValueKey('qc_item_card_1')), findsNothing);
      expect(find.byKey(const ValueKey('qc_item_card_0')), findsOneWidget);
      expect(find.byKey(const ValueKey('qc_item_card_2')), findsOneWidget);

      // Mutate surviving card 2 wallet dropdown, then mutate surviving card 0 type.
      await tapEnsureVisible(
        tester,
        find.byKey(const ValueKey('qc_wallet_dropdown_2')),
      );
      await tester.tap(find.textContaining('USD Cash').last);
      await tester.pumpAndSettle();
      await tapEnsureVisible(tester, find.text('Ubah ke Pemasukan').first);
      expect(find.byKey(const ValueKey('qc_item_card_0')), findsOneWidget);
      expect(find.byKey(const ValueKey('qc_item_card_2')), findsOneWidget);

      // Delete last item (card 2) -> only card 0 remains and saves with its updated type.
      await tapEnsureVisible(
        tester,
        find.byKey(const ValueKey('qc_remove_item_2')),
      );
      expect(find.byKey(const ValueKey('qc_item_card_2')), findsNothing);
      expect(find.byKey(const ValueKey('qc_item_card_0')), findsOneWidget);

      await tapEnsureVisible(tester, find.text('Simpan Catatan'));
      expect(state.transactions.length, 1);
      expect(state.transactions.first.amount, 18000.0);
      expect(state.transactions.first.type, TransactionType.income);
      expect(state.transactions.first.walletId, 'w_idr');
      expect(
        state.allWalletsGlobal.firstWhere((w) => w.id == 'w_idr').balance,
        1018000.0,
      );
    });

    testWidgets(
        'G-25-02 E: Ketik Ulang and re-parse fully resets candidate, gate, error, controller, manual flag, and wallet state',
        (tester) async {
      final state = await createTestState();
      await openQuickCapture(tester, state);

      // First parse: trigger selection + invalid manual edit error state.
      await tester.enterText(
        find.byType(TextField).first,
        'Beli 300rb atau 350rb',
      );
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      await tapEnsureVisible(tester, find.text('Rp 300.000').last);
      await tapEnsureVisible(tester, find.text('Edit Nominal'));
      await tester.enterText(
        find.byKey(const ValueKey('qc_manual_amount_input_0')),
        'abc',
      );
      await tapEnsureVisible(
        tester,
        find.byKey(const ValueKey('qc_apply_manual_amount_0')),
      );
      expect(find.textContaining('Nominal tidak valid'), findsOneWidget);

      // Tap Ketik Ulang and enter a fresh input.
      await tapEnsureVisible(tester, find.text('Ketik Ulang'));
      await tester.enterText(
        find.byType(TextField).first,
        'Beli sepatu 200rb diskon 50rb',
      );
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      // Prior error, selection, and confirmation state must not leak.
      expect(find.textContaining('Nominal tidak valid'), findsNothing);
      expect(find.text('Nominal Terkonfirmasi'), findsNothing);
      expect(
        find.textContaining(
            'Rumus diskon: Rp 200.000 - Rp 50.000 = Rp 150.000'),
        findsOneWidget,
      );

      // Save stays blocked until fresh explicit confirmation.
      await tapEnsureVisible(tester, find.text('Simpan Catatan'));
      expect(state.transactions, isEmpty);

      await tapEnsureVisible(tester, find.text('Netto: Rp 150.000'));
      await tapEnsureVisible(tester, find.text('Konfirmasi Nominal'));
      await tapEnsureVisible(tester, find.text('Simpan Catatan'));

      expect(state.transactions.length, 1);
      expect(state.transactions.first.amount, 150000.0);
      expect(state.allWalletsGlobal.first.balance, 850000.0);
    });
  });
}
