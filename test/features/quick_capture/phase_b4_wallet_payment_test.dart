import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:rinari_app/core/database/rinari_database.dart';
import 'package:rinari_app/core/parser/quick_capture_ai_provider.dart';
import 'package:rinari_app/core/parser/quick_capture_parser.dart';
import 'package:rinari_app/core/repositories/rinari_repositories.dart';
import 'package:rinari_app/core/state/rinari_state.dart';
import 'package:rinari_app/core/theme/rinari_theme.dart';
import 'package:rinari_app/features/quick_capture/quick_capture_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockB4AiProvider implements QuickCaptureAiProvider {
  final List<QuickCaptureAiCandidate> Function(QuickCaptureAiRequest req)
      builder;

  _MockB4AiProvider(this.builder);

  @override
  bool get isConfigured => true;

  @override
  Future<QuickCaptureAiResponse> parseComplexInput(
    QuickCaptureAiRequest request,
  ) async {
    return QuickCaptureAiResponse(
      usedRemoteAi: true,
      providerName: 'mock_b4_ai',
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

  Future<RinariState> createCleanState(
    WidgetTester tester,
    List<Wallet> customWallets,
  ) async {
    final db = RinariDatabase(NativeDatabase.memory());
    addTearDown(() async => await db.close());

    final state = RinariState(repositories: RinariRepositories.fromDatabase(db));
    await state.initialize();
    addTearDown(state.dispose);

    // Replace default seeded wallets with exact test wallets via archive/add
    for (final w in List<Wallet>.from(state.activeWallets)) {
      await state.archiveWallet(w.id);
    }
    for (final w in customWallets) {
      await state.addWallet(w);
    }
    return state;
  }

  group('Group A — Specific vs Generic Payment Detection', () {
    test('specific providers beat generic transfer/tf/trf while preserving Phase A regression', () {
      final mamaTransfer =
          QuickCaptureParser.parse('Mama transfer uang ke saya 50 ribu').first;
      expect(mamaTransfer.type, TransactionType.income);
      expect(mamaTransfer.isAmbiguous, isFalse);
      expect(mamaTransfer.paymentMethod, WalletType.bank);
      expect(mamaTransfer.paymentProviderCue, isNull);
      expect(mamaTransfer.hasPaymentMethodConflict, isFalse);

      final tfGopay = QuickCaptureParser.parse('Saya tf GoPay 25rb').first;
      expect(tfGopay.type, TransactionType.expense);
      expect(tfGopay.paymentMethod, WalletType.ewallet);
      expect(tfGopay.paymentProviderCue, 'gopay');
      expect(tfGopay.hasPaymentMethodConflict, isFalse);

      final transferDana =
          QuickCaptureParser.parse('Transfer ke DANA 50rb').first;
      expect(transferDana.paymentMethod, WalletType.ewallet);
      expect(transferDana.paymentProviderCue, 'dana');
      expect(transferDana.hasPaymentMethodConflict, isFalse);

      final trfBca = QuickCaptureParser.parse('Trf BCA 50rb').first;
      expect(trfBca.paymentMethod, WalletType.bank);
      expect(trfBca.paymentProviderCue, 'bca');
      expect(trfBca.isAmbiguous, isTrue);

      final trfFromDana = QuickCaptureParser.parse('Trf dari DANA 100rb').first;
      expect(trfFromDana.type, TransactionType.income);
      expect(trfFromDana.isAmbiguous, isFalse);
      expect(trfFromDana.paymentMethod, WalletType.ewallet);
      expect(trfFromDana.paymentProviderCue, 'dana');

      final transferBank =
          QuickCaptureParser.parse('Transfer bank 100rb').first;
      expect(transferBank.paymentMethod, WalletType.bank);
      expect(transferBank.paymentProviderCue, isNull);

      final cashPay =
          QuickCaptureParser.parse('Bayar pakai cash 25rb').first;
      expect(cashPay.type, TransactionType.expense);
      expect(cashPay.paymentMethod, WalletType.cash);
      expect(cashPay.paymentProviderCue, isNull);
    });
  });

  group('Group B — DANA Provider vs Generic Noun vs Dana Darurat', () {
    test('recognizes legitimate DANA mentions and blocks generic Indonesian dana nouns', () {
      final dana1 = QuickCaptureParser.parse('Bayar kopi pakai DANA 18k').first;
      expect(dana1.type, TransactionType.expense);
      expect(dana1.paymentMethod, WalletType.ewallet);
      expect(dana1.paymentProviderCue, 'dana');

      final dana2 = QuickCaptureParser.parse('Top up DANA 100rb').first;
      expect(dana2.paymentMethod, WalletType.ewallet);
      expect(dana2.paymentProviderCue, 'dana');

      final dana3 = QuickCaptureParser.parse('Beli pulsa via dana 50rb').first;
      expect(dana3.type, TransactionType.expense);
      expect(dana3.paymentMethod, WalletType.ewallet);
      expect(dana3.paymentProviderCue, 'dana');

      final emergency =
          QuickCaptureParser.parse('Ambil dari dana darurat 1jt').first;
      expect(emergency.paymentMethod, isNot(WalletType.ewallet));
      expect(emergency.paymentMethod, isNull);
      expect(emergency.paymentProviderCue, isNull);

      final aid =
          QuickCaptureParser.parse('Dapat dana bantuan 500rb').first;
      expect(aid.type, TransactionType.income);
      expect(aid.paymentMethod, isNot(WalletType.ewallet));
      expect(aid.paymentMethod, isNull);
      expect(aid.paymentProviderCue, isNull);

      final ops =
          QuickCaptureParser.parse('Dana operasional kantor 2jt').first;
      expect(ops.paymentMethod, isNot(WalletType.ewallet));
      expect(ops.paymentMethod, isNull);
      expect(ops.paymentProviderCue, isNull);
    });

    test('generic transfer dana phrasing stays bank transfer while ke and top up DANA remain ewallet', () {
      final danaToBudi =
          QuickCaptureParser.parse('Saya transfer dana ke Budi 100rb').first;
      expect(danaToBudi.type, TransactionType.expense);
      expect(danaToBudi.isAmbiguous, isFalse);
      expect(danaToBudi.isSelfTransferAmbiguous, isFalse);
      expect(danaToBudi.paymentMethod, WalletType.bank);
      expect(danaToBudi.paymentProviderCue, isNull);

      final tfDanaMama =
          QuickCaptureParser.parse('Tf dana ke Mama 200rb').first;
      expect(tfDanaMama.isSelfTransferAmbiguous, isFalse);
      expect(tfDanaMama.paymentMethod, WalletType.bank);
      expect(tfDanaMama.paymentProviderCue, isNull);

      final trfDanaIbu =
          QuickCaptureParser.parse('Trf dana ke rekening ibu 300rb').first;
      expect(trfDanaIbu.isSelfTransferAmbiguous, isFalse);
      expect(trfDanaIbu.paymentMethod, WalletType.bank);
      expect(trfDanaIbu.paymentProviderCue, isNull);

      final toDana = QuickCaptureParser.parse('Transfer ke DANA 50rb').first;
      expect(toDana.paymentMethod, WalletType.ewallet);
      expect(toDana.paymentProviderCue, 'dana');

      final topUpDana = QuickCaptureParser.parse('Top up DANA 50rb').first;
      expect(topUpDana.paymentMethod, WalletType.ewallet);
      expect(topUpDana.paymentProviderCue, 'dana');

      final emergencyRemain =
          QuickCaptureParser.parse('Ambil dari dana darurat 1jt').first;
      expect(emergencyRemain.paymentMethod, isNull);
      expect(emergencyRemain.paymentProviderCue, isNull);
    });
  });

  group('Group C — Arabic Mada & Multilingual Non-Regression', () {
    test('maps normalized Mada to WalletType.bank and protects against Arabic false positives', () {
      final mada1 = QuickCaptureParser.parse('دفعت 50 ريال عبر مدى').first;
      expect(mada1.type, TransactionType.expense);
      expect(mada1.isAmbiguous, isFalse);
      expect(mada1.detectedCurrency, 'SAR');
      expect(mada1.paymentMethod, WalletType.bank);
      expect(mada1.paymentProviderCue, 'mada');

      final mada2 =
          QuickCaptureParser.parse('تم الدفع بـمدى 50 ريال').first;
      expect(mada2.type, TransactionType.expense);
      expect(mada2.isAmbiguous, isFalse);
      expect(mada2.detectedCurrency, 'SAR');
      expect(mada2.paymentMethod, WalletType.bank);
      expect(mada2.paymentProviderCue, 'mada');

      final mada3 = QuickCaptureParser.parse('دفع عبر مدى 75 ريال').first;
      expect(mada3.type, TransactionType.expense);
      expect(mada3.isAmbiguous, isFalse);
      expect(mada3.detectedCurrency, 'SAR');
      expect(mada3.paymentMethod, WalletType.bank);
      expect(mada3.paymentProviderCue, 'mada');

      // Existing Arabic payment rules preserved
      final ewalletAr =
          QuickCaptureParser.parse('دفعت تاكسي ٣٠ ريال عبر محفظة رقمية')
              .first;
      expect(ewalletAr.paymentMethod, WalletType.ewallet);

      final cardAr =
          QuickCaptureParser.parse('دفعت ١٢٣٤٫٥٠ دولار بالبطاقة').first;
      expect(cardAr.paymentMethod, WalletType.bank);

      final bankTransferAr =
          QuickCaptureParser.parse('استلمت الراتب ٥٠٠٠ ريال تحويل بنكي')
              .first;
      expect(bankTransferAr.type, TransactionType.income);
      expect(bankTransferAr.paymentMethod, WalletType.bank);

      final cashAr1 = QuickCaptureParser.parse('دفعت 40 ريال نقدا').first;
      expect(cashAr1.paymentMethod, WalletType.cash);

      final cashAr2 = QuickCaptureParser.parse('دفعت 40 ريال كاش').first;
      expect(cashAr2.paymentMethod, WalletType.cash);

      // Non-Mada Arabic words containing م-د-ي substring must NOT trigger Mada
      final nonMada1 =
          QuickCaptureParser.parse('دفعت اشتراك تمديد 50 ريال').first;
      expect(nonMada1.paymentMethod, isNull);
      expect(nonMada1.paymentProviderCue, isNull);

      final nonMada2 = QuickCaptureParser.parse('دفعت في مدينة 50 ريال').first;
      expect(nonMada2.paymentMethod, isNull);
      expect(nonMada2.paymentProviderCue, isNull);
    });
  });

  group('Group D — Conflict & Self-Transfer Rules + Zero AI Bypass', () {
    test('detects genuine dual payment conflicts without confusing source/destination flows', () {
      final conflict1 =
          QuickCaptureParser.parse('Bayar pakai BCA atau GoPay 50rb').first;
      expect(conflict1.hasPaymentMethodConflict, isTrue);
      expect(conflict1.paymentMethod, isNull);
      expect(conflict1.paymentProviderCue, isNull);

      final conflict2 =
          QuickCaptureParser.parse('Bayar cash atau transfer 50rb').first;
      expect(conflict2.hasPaymentMethodConflict, isTrue);
      expect(conflict2.paymentMethod, isNull);

      final conflict3 = QuickCaptureParser.parse(
        'Bayar tagihan menggunakan GoPay dan kartu debit 150rb',
      ).first;
      expect(conflict3.hasPaymentMethodConflict, isTrue);
      expect(conflict3.paymentMethod, isNull);

      // Source/destination: NOT a method conflict
      final gopayFromBca =
          QuickCaptureParser.parse('Bayar pakai GoPay dari BCA 50rb').first;
      expect(gopayFromBca.type, TransactionType.expense);
      expect(gopayFromBca.isAmbiguous, isFalse);
      expect(gopayFromBca.hasPaymentMethodConflict, isFalse);
      expect(gopayFromBca.paymentMethod, WalletType.ewallet);
      expect(gopayFromBca.paymentProviderCue, 'gopay');

      // Cash withdrawal from bank: NOT cash+bank conflict
      final atmWithdraw =
          QuickCaptureParser.parse('Tarik tunai dari Bank BCA 200rb').first;
      expect(atmWithdraw.hasPaymentMethodConflict, isFalse);

      // Self-transfers (OQ-B4-1): ambiguous + not silent expense/income
      final self1 =
          QuickCaptureParser.parse('Transfer antar rekening sendiri 500rb')
              .first;
      expect(self1.isAmbiguous, isTrue);
      expect(self1.isSelfTransferAmbiguous, isTrue);
      expect(self1.requiresDirectionConfirmation, isTrue);

      final self2 =
          QuickCaptureParser.parse('Top up GoPay dari BCA 100rb').first;
      expect(self2.isAmbiguous, isTrue);
      expect(self2.isSelfTransferAmbiguous, isTrue);
      expect(self2.hasPaymentMethodConflict, isFalse);

      final self3 =
          QuickCaptureParser.parse('Pindah saldo BCA ke GoPay 250rb').first;
      expect(self3.isAmbiguous, isTrue);
      expect(self3.isSelfTransferAmbiguous, isTrue);

      final self4 =
          QuickCaptureParser.parse('Transfer dari BCA ke Mandiri 300rb').first;
      expect(self4.isAmbiguous, isTrue);
      expect(self4.isSelfTransferAmbiguous, isTrue);

      // Third-party transfer preserved as Expense
      final toBudi = QuickCaptureParser.parse('Transfer ke Budi 50rb').first;
      expect(toBudi.type, TransactionType.expense);
      expect(toBudi.isAmbiguous, isFalse);
      expect(toBudi.isSelfTransferAmbiguous, isFalse);
      expect(toBudi.paymentMethod, WalletType.bank);
    });

    test('third-party transfers mentioning rekening are not misclassified as self-transfer', () {
      final toMamaAcc = QuickCaptureParser.parse(
        'Saya transfer ke rekening Mama 200rb',
      ).first;
      expect(toMamaAcc.isSelfTransferAmbiguous, isFalse);
      expect(toMamaAcc.isAmbiguous, isFalse);
      expect(toMamaAcc.type, TransactionType.expense);
      expect(toMamaAcc.paymentMethod, WalletType.bank);

      final toBudiAcc =
          QuickCaptureParser.parse('Transfer ke rekening Budi 500rb').first;
      expect(toBudiAcc.isSelfTransferAmbiguous, isFalse);
      expect(toBudiAcc.paymentMethod, WalletType.bank);

      final bcaToMamaAcc = QuickCaptureParser.parse(
        'Transfer dari BCA ke rekening Mama 200rb',
      ).first;
      expect(bcaToMamaAcc.isSelfTransferAmbiguous, isFalse);

      // Explicit own-account targets still enforce self-transfer ambiguity
      final keOwn =
          QuickCaptureParser.parse('Transfer ke rekening sendiri 500rb').first;
      expect(keOwn.isSelfTransferAmbiguous, isTrue);
      expect(keOwn.isAmbiguous, isTrue);

      final antarOwn = QuickCaptureParser.parse(
        'Transfer antar rekening sendiri 500rb',
      ).first;
      expect(antarOwn.isSelfTransferAmbiguous, isTrue);
      expect(antarOwn.isAmbiguous, isTrue);

      final topUpOwn =
          QuickCaptureParser.parse('Top up GoPay dari BCA 100rb').first;
      expect(topUpOwn.isSelfTransferAmbiguous, isTrue);
      expect(topUpOwn.isAmbiguous, isTrue);
    });

    test('AI cannot overwrite local payment conflict, provider cue, or self-transfer ambiguity', () async {
      final ai = _MockB4AiProvider(
        (req) => [
          QuickCaptureAiCandidate(
            description: 'AI override attempt',
            amount: 500000,
            type: TransactionType.expense,
            categoryId: 'other_expense',
            detectedCurrency: 'IDR',
            paymentMethod: WalletType.cash,
            confidence: 0.96,
            rawSegment: req.rawText,
          ),
        ],
      );
      final engine = HybridQuickCaptureEngine(aiProvider: ai);

      final selfRes = await engine.parse('Transfer antar rekening sendiri 500rb');
      expect(selfRes.items.single.isAmbiguous, isTrue);
      expect(selfRes.items.single.isSelfTransferAmbiguous, isTrue);
      expect(selfRes.items.single.requiresDirectionConfirmation, isTrue);

      final conflictRes =
          await engine.parse('Pakai BCA atau GoPay 500rb');
      expect(conflictRes.items.single.hasPaymentMethodConflict, isTrue);
      expect(conflictRes.items.single.paymentMethod, isNull);
    });

    test('AI merge preserves generic local paymentMethod when AI omits paymentMethod', () async {
      final ai = _MockB4AiProvider(
        (req) => [
          QuickCaptureAiCandidate(
            description: 'Transfer ibu',
            amount: 300000,
            type: TransactionType.expense,
            categoryId: 'other_expense',
            detectedCurrency: 'IDR',
            paymentMethod: null,
            confidence: 0.90,
            rawSegment: req.rawText,
          ),
        ],
      );
      final engine = HybridQuickCaptureEngine(aiProvider: ai);

      final res = await engine.parse('Trf dana ke rekening ibu 300rb');
      expect(res.items.single.type, TransactionType.expense);
      expect(res.items.single.amount, 300000.0);
      expect(res.items.single.paymentMethod, WalletType.bank);
      expect(res.items.single.paymentProviderCue, isNull);
    });
  });

  group('Group E — QuickCaptureSheet Wallet Matching & Safety UI', () {
    testWidgets('unique wallet name match selects Bank BCA over Bank Mandiri',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final state = await createCleanState(tester, const [
        Wallet(
          id: 'w_bca',
          journalId: 'journal_default',
          name: 'Bank BCA',
          type: WalletType.bank,
          balance: 2000000,
          currency: 'IDR',
        ),
        Wallet(
          id: 'w_mandiri',
          journalId: 'journal_default',
          name: 'Bank Mandiri',
          type: WalletType.bank,
          balance: 1500000,
          currency: 'IDR',
        ),
      ]);

      await openQuickCapture(tester, state);
      await tester.enterText(
          find.byType(TextField), 'Bayar listrik pakai Bank BCA 300rb');
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();

      expect(state.transactions.length, 1);
      expect(state.transactions.single.walletId, 'w_bca');
      expect(state.transactions.single.amount, 300000.0);
    });

    testWidgets('unique DANA match selects DANA wallet and Dana Darurat matches savings safely',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final state = await createCleanState(tester, const [
        Wallet(
          id: 'w_dana',
          journalId: 'journal_default',
          name: 'DANA',
          type: WalletType.ewallet,
          balance: 500000,
          currency: 'IDR',
        ),
        Wallet(
          id: 'w_savings',
          journalId: 'journal_default',
          name: 'Dana Darurat',
          type: WalletType.savings,
          balance: 5000000,
          currency: 'IDR',
        ),
      ]);

      await openQuickCapture(tester, state);
      await tester.enterText(
          find.byType(TextField), 'Bayar kopi pakai DANA 18k');
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();

      expect(state.transactions.length, 1);
      expect(state.transactions.single.walletId, 'w_dana');

      // Re-open and test "Ambil dari Dana Darurat 1jt" resolves to w_savings (not w_dana)
      await openQuickCapture(tester, state);
      await tester.enterText(
          find.byType(TextField), 'Ambil dari Dana Darurat 1jt');
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      // Blocked until direction confirmed, and pre-selected dropdown value is Dana Darurat (w_savings)
      expect(find.textContaining('Perlu Konfirmasi Arah'), findsOneWidget);
      final dropdown = tester.widget<DropdownButtonFormField<String>>(
        find.byWidgetPredicate(
          (w) => w is DropdownButtonFormField<String>,
        ),
      );
      expect(dropdown.initialValue, 'w_savings');
    });

    testWidgets('provider unavailable blocks silent GoPay substitution for DANA',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final state = await createCleanState(tester, const [
        Wallet(
          id: 'w_gopay',
          journalId: 'journal_default',
          name: 'GoPay',
          type: WalletType.ewallet,
          balance: 300000,
          currency: 'IDR',
        ),
        Wallet(
          id: 'w_cash',
          journalId: 'journal_default',
          name: 'Kas Tunai',
          type: WalletType.cash,
          balance: 400000,
          currency: 'IDR',
        ),
      ]);

      await openQuickCapture(tester, state);
      await tester.enterText(
          find.byType(TextField), 'Bayar kopi pakai DANA 18k');
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      expect(find.textContaining('DANA'), findsWidgets);
      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();

      // Must NOT auto-select GoPay or save silently
      expect(state.transactions, isEmpty);
      expect(
        state.activeWallets.firstWhere((w) => w.id == 'w_gopay').balance,
        300000.0,
      );
    });

    testWidgets('conflicting name+type wallet refuses auto-select and ambiguous wallet names require manual selection',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final state = await createCleanState(tester, const [
        Wallet(
          id: 'w_dana_bank',
          journalId: 'journal_default',
          name: 'DANA',
          type: WalletType.bank, // deliberately mismatched vs ewallet
          balance: 700000,
          currency: 'IDR',
        ),
        Wallet(
          id: 'w_bca_1',
          journalId: 'journal_default',
          name: 'BCA Utama',
          type: WalletType.bank,
          balance: 1000000,
          currency: 'IDR',
        ),
        Wallet(
          id: 'w_bca_2',
          journalId: 'journal_default',
          name: 'BCA Bisnis',
          type: WalletType.bank,
          balance: 2000000,
          currency: 'IDR',
        ),
      ]);

      await openQuickCapture(tester, state);
      await tester.enterText(
          find.byType(TextField), 'Bayar kopi pakai DANA 20rb');
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();
      expect(state.transactions, isEmpty);

      // Re-open fresh sheet to test ambiguous multi-BCA cue: "Bayar listrik pakai BCA 150rb"
      Navigator.of(tester.element(find.byType(QuickCaptureSheet))).pop();
      await tester.pumpAndSettle();
      await openQuickCapture(tester, state);
      await tester.enterText(
          find.byType(TextField), 'Bayar listrik pakai BCA 150rb');
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Ditemukan 2 dompet yang cocok'), findsOneWidget);
      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();
      expect(state.transactions, isEmpty);

      // Re-open to test multiple bank wallets with generic "transfer bank" -> manual choice
      Navigator.of(tester.element(find.byType(QuickCaptureSheet))).pop();
      await tester.pumpAndSettle();
      await openQuickCapture(tester, state);
      await tester.enterText(
          find.byType(TextField), 'Bayar listrik transfer bank 150rb');
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Ditemukan 3 dompet Bank'), findsOneWidget);
      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();
      expect(state.transactions, isEmpty);
    });

    testWidgets('excludes archived and pending-reconciliation wallets and blocks cross-currency selection',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final state = await createCleanState(tester, const [
        Wallet(
          id: 'w_pending_bca',
          journalId: 'journal_default',
          name: 'Bank BCA',
          type: WalletType.bank,
          balance: 1000000,
          currency: 'IDR',
          reconciliationStatus: 'PENDING_USER_RESOLUTION',
        ),
        Wallet(
          id: 'w_archived_gopay',
          journalId: 'journal_default',
          name: 'GoPay',
          type: WalletType.ewallet,
          balance: 500000,
          currency: 'IDR',
          isArchived: true,
        ),
        Wallet(
          id: 'w_sar_mada',
          journalId: 'journal_default',
          name: 'AlRajhi Mada',
          type: WalletType.bank,
          balance: 1000,
          currency: 'SAR',
        ),
      ]);

      await openQuickCapture(tester, state);
      await tester.enterText(
        find.byType(TextField),
        'Bayar listrik via Bank BCA 200rb. تم الدفع بـمدى 50 ريال',
      );
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Simpan 2 Catatan'));
      await tester.pumpAndSettle();

      // Saved items must remain 0 because Item 1 has NO usable resolved IDR wallet!
      expect(state.transactions, isEmpty);

      // Re-open fresh sheet -> SAR Mada item saves cleanly to AlRajhi Mada
      Navigator.of(tester.element(find.byType(QuickCaptureSheet))).pop();
      await tester.pumpAndSettle();
      await openQuickCapture(tester, state);
      await tester.enterText(
        find.byType(TextField),
        'تم الدفع بـمدى 50 ريال',
      );
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();

      expect(state.transactions.length, 1);
      expect(state.transactions.single.walletId, 'w_sar_mada');
      expect(state.transactions.single.amount, 50.0);
    });

    testWidgets('self-transfer UI blocks save and preserves multi-item wallet independence',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final state = await createCleanState(tester, const [
        Wallet(
          id: 'w_cash',
          journalId: 'journal_default',
          name: 'Kas Tunai',
          type: WalletType.cash,
          balance: 500000,
          currency: 'IDR',
        ),
        Wallet(
          id: 'w_bca',
          journalId: 'journal_default',
          name: 'Bank BCA',
          type: WalletType.bank,
          balance: 3000000,
          currency: 'IDR',
        ),
        Wallet(
          id: 'w_dana',
          journalId: 'journal_default',
          name: 'DANA',
          type: WalletType.ewallet,
          balance: 400000,
          currency: 'IDR',
        ),
      ]);

      // Self-transfer blocked
      await openQuickCapture(tester, state);
      await tester.enterText(
          find.byType(TextField), 'Transfer antar rekening sendiri 500rb');
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Perlu Konfirmasi Arah'), findsOneWidget);
      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();
      expect(state.transactions, isEmpty);

      // Re-open fresh sheet -> Multi-item independent wallet selection (Cash -> w_cash, DANA -> w_dana, BCA -> w_bca)
      Navigator.of(tester.element(find.byType(QuickCaptureSheet))).pop();
      await tester.pumpAndSettle();
      await openQuickCapture(tester, state);
      await tester.enterText(
        find.byType(TextField),
        'Beli makan 25rb pakai cash. Bayar kopi 20rb pakai DANA. Bayar listrik 150rb via BCA',
      );
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Simpan 3 Catatan'));
      await tester.pumpAndSettle();

      expect(state.transactions.length, 3);
      final cashTx = state.transactions.firstWhere((t) => t.amount == 25000.0);
      final danaTx = state.transactions.firstWhere((t) => t.amount == 20000.0);
      final bcaTx = state.transactions.firstWhere((t) => t.amount == 150000.0);
      expect(cashTx.walletId, 'w_cash');
      expect(danaTx.walletId, 'w_dana');
      expect(bcaTx.walletId, 'w_bca');
    });

    testWidgets('enforces strict currency isolation across IDR, MYR, SGD, and USD without cross-currency fallback',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final state = await createCleanState(tester, const [
        Wallet(
          id: 'w_idr_bca',
          journalId: 'journal_default',
          name: 'Bank BCA',
          type: WalletType.bank,
          balance: 2000000,
          currency: 'IDR',
        ),
        Wallet(
          id: 'w_myr_tng',
          journalId: 'journal_default',
          name: 'TnG MYR',
          type: WalletType.ewallet,
          balance: 500,
          currency: 'MYR',
        ),
        Wallet(
          id: 'w_sgd_dbs',
          journalId: 'journal_default',
          name: 'DBS SGD',
          type: WalletType.bank,
          balance: 800,
          currency: 'SGD',
        ),
      ]);

      // USD transaction with NO USD wallet in activeWallets must block auto-select & save
      await openQuickCapture(tester, state);
      await tester.enterText(find.byType(TextField), 'Paid 12 USD by PayPal');
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Dompet USD tidak ditemukan'), findsOneWidget);
      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();
      expect(state.transactions, isEmpty);

      // MYR + SGD transactions route only to matching currency wallets
      Navigator.of(tester.element(find.byType(QuickCaptureSheet))).pop();
      await tester.pumpAndSettle();
      await openQuickCapture(tester, state);
      await tester.enterText(
        find.byType(TextField),
        'Bayar makan 25 RM pakai TnG. Paid 15 SGD via DBS',
      );
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Simpan 2 Catatan'));
      await tester.pumpAndSettle();

      expect(state.transactions.length, 2);
      final myrTx = state.transactions.firstWhere((t) => t.amount == 25.0);
      final sgdTx = state.transactions.firstWhere((t) => t.amount == 15.0);
      expect(myrTx.walletId, 'w_myr_tng');
      expect(sgdTx.walletId, 'w_sgd_dbs');
    });
  });

  group('Group F — Ownership Qualifier Boundary for Self-Transfer (F-B4-01)', () {
    test('bare account qualifiers without ownership proof are not self-transfers while explicit ownership remains protected', () {
      final secondAcc =
          QuickCaptureParser.parse('Transfer ke rekening kedua 200rb').first;
      expect(secondAcc.type, TransactionType.expense);
      expect(secondAcc.isAmbiguous, isTrue);
      expect(secondAcc.isSelfTransferAmbiguous, isFalse);
      expect(secondAcc.paymentMethod, WalletType.bank);
      expect(secondAcc.requiresDirectionConfirmation, isTrue);

      final otherAcc =
          QuickCaptureParser.parse('Transfer ke rekening lain 200rb').first;
      expect(otherAcc.type, TransactionType.expense);
      expect(otherAcc.isAmbiguous, isTrue);
      expect(otherAcc.isSelfTransferAmbiguous, isFalse);
      expect(otherAcc.paymentMethod, WalletType.bank);
      expect(otherAcc.requiresDirectionConfirmation, isTrue);

      final mamaPrimaryAcc = QuickCaptureParser.parse(
        'Transfer ke rekening utama Mama 200rb',
      ).first;
      expect(mamaPrimaryAcc.type, TransactionType.expense);
      expect(mamaPrimaryAcc.isAmbiguous, isTrue);
      expect(mamaPrimaryAcc.isSelfTransferAmbiguous, isFalse);
      expect(mamaPrimaryAcc.paymentMethod, WalletType.bank);
      expect(mamaPrimaryAcc.requiresDirectionConfirmation, isTrue);

      final sayaToMamaPrimary = QuickCaptureParser.parse(
        'Saya transfer ke rekening utama Mama 200rb',
      ).first;
      expect(sayaToMamaPrimary.type, TransactionType.expense);
      expect(sayaToMamaPrimary.isAmbiguous, isFalse);
      expect(sayaToMamaPrimary.isSelfTransferAmbiguous, isFalse);
      expect(sayaToMamaPrimary.paymentMethod, WalletType.bank);
      expect(sayaToMamaPrimary.requiresDirectionConfirmation, isFalse);

      final myPrimaryAcc = QuickCaptureParser.parse(
        'Transfer ke rekening utama saya 200rb',
      ).first;
      expect(myPrimaryAcc.type, TransactionType.expense);
      expect(myPrimaryAcc.isAmbiguous, isTrue);
      expect(myPrimaryAcc.isSelfTransferAmbiguous, isTrue);
      expect(myPrimaryAcc.paymentMethod, isNull);
      expect(myPrimaryAcc.requiresDirectionConfirmation, isTrue);

      final privateAcc = QuickCaptureParser.parse(
        'Transfer ke rekening pribadi 200rb',
      ).first;
      expect(privateAcc.type, TransactionType.expense);
      expect(privateAcc.isAmbiguous, isTrue);
      expect(privateAcc.isSelfTransferAmbiguous, isTrue);
      expect(privateAcc.paymentMethod, isNull);
      expect(privateAcc.requiresDirectionConfirmation, isTrue);

      final ownAcc = QuickCaptureParser.parse(
        'Transfer ke rekening sendiri 200rb',
      ).first;
      expect(ownAcc.type, TransactionType.expense);
      expect(ownAcc.isAmbiguous, isTrue);
      expect(ownAcc.isSelfTransferAmbiguous, isTrue);
      expect(ownAcc.paymentMethod, isNull);
      expect(ownAcc.requiresDirectionConfirmation, isTrue);

      final interAcc =
          QuickCaptureParser.parse('Transfer antar rekening 200rb').first;
      expect(interAcc.type, TransactionType.expense);
      expect(interAcc.isAmbiguous, isTrue);
      expect(interAcc.isSelfTransferAmbiguous, isTrue);
      expect(interAcc.paymentMethod, isNull);
      expect(interAcc.requiresDirectionConfirmation, isTrue);

      final interOwnAcc = QuickCaptureParser.parse(
        'Transfer antar rekening sendiri 200rb',
      ).first;
      expect(interOwnAcc.type, TransactionType.expense);
      expect(interOwnAcc.isAmbiguous, isTrue);
      expect(interOwnAcc.isSelfTransferAmbiguous, isTrue);
      expect(interOwnAcc.paymentMethod, isNull);
      expect(interOwnAcc.requiresDirectionConfirmation, isTrue);
    });
  });
}
