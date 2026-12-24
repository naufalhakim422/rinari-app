import 'package:drift/drift.dart' hide Column, isNull, isNotNull;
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

class _MockB5AiProvider implements QuickCaptureAiProvider {
  final List<QuickCaptureAiCandidate> Function(QuickCaptureAiRequest req)
      builder;

  _MockB5AiProvider(this.builder);

  @override
  bool get isConfigured => true;

  @override
  Future<QuickCaptureAiResponse> parseComplexInput(
    QuickCaptureAiRequest request,
  ) async {
    return QuickCaptureAiResponse(
      usedRemoteAi: true,
      providerName: 'mock_b5_ai',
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
    await initializeDateFormatting('en', null);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Group A — Negation Detection & Save Gate Safety', () {
    test('detects cancelled action, not-yet-occurred, and actor denial without silent persistence', () {
      const cancelledCases = [
        'Batal beli kopi 20 ribu',
        'Tadi beli kopi 20 ribu, tapi batal',
        'Dibatalkan beli sepatu 200rb',
        'Tidak jadi beli makan 35rb',
        'Nggak jadi bayar parkir 5rb',
        'Gajadi beli pulsa 25rb',
      ];
      for (final input in cancelledCases) {
        final items = QuickCaptureParser.parse(input);
        expect(items.length, 1, reason: input);
        expect(items.single.isNote, isFalse, reason: input);
        expect(items.single.hasNegationSignal, isTrue, reason: input);
        expect(items.single.negationKind, NegationKind.cancelledAction,
            reason: input);
        expect(items.single.isAmbiguous, isTrue, reason: input);
        expect(items.single.requiresNegationConfirmation, isTrue,
            reason: input);
        expect(items.single.hasPendingConfirmationGate, isTrue, reason: input);
        expect(items.single.negationReason, isNotEmpty, reason: input);
      }

      const notYetCases = [
        'Belum beli kopi 20 ribu',
        'Saya belum bayar listrik 150 ribu',
        'Belum menerima gaji 5 juta',
        'Adik belum bayar utang 100 ribu',
      ];
      for (final input in notYetCases) {
        final items = QuickCaptureParser.parse(input);
        expect(items.length, 1, reason: input);
        expect(items.single.isNote, isFalse, reason: input);
        expect(items.single.hasNegationSignal, isTrue, reason: input);
        expect(items.single.negationKind, NegationKind.notYetOccurred,
            reason: input);
        expect(items.single.isAmbiguous, isTrue, reason: input);
        expect(items.single.isDebtRepayment, isFalse, reason: input);
        expect(items.single.requiresNegationConfirmation, isTrue,
            reason: input);
      }

      final actorDenial =
          QuickCaptureParser.parse('Bukan saya yang bayar makan 40 ribu');
      expect(actorDenial.length, 1);
      expect(actorDenial.single.isNote, isFalse);
      expect(actorDenial.single.hasNegationSignal, isTrue);
      expect(actorDenial.single.negationKind, NegationKind.actorDenial);
      expect(actorDenial.single.isAmbiguous, isTrue);
      expect(actorDenial.single.requiresNegationConfirmation, isTrue);
    });

    testWidgets('QuickCaptureSheet blocks saving negated item until deleted, while sibling positive item saves cleanly', (tester) async {
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());
      final state = RinariState(repositories: RinariRepositories.fromDatabase(db));
      await state.initialize();
      addTearDown(state.dispose);

      await state.addWallet(const Wallet(
        id: 'w_b5_cash',
        journalId: 'journal_default',
        name: 'Cash IDR',
        type: WalletType.cash,
        balance: 500000,
        currency: 'IDR',
      ));

      await tester.pumpWidget(
        MaterialApp(
          theme: RinariTheme.lightTheme,
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: ctx,
                  isScrollControlled: true,
                  builder: (_) => QuickCaptureSheet(
                    state: state,
                    nowProvider: () => DateTime(2026, 6, 15, 14, 0),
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

      await tester.enterText(
          find.byType(TextField), 'Kopi 15rb batal tapi beli teh 10rb');
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Simpan 2 Catatan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan 2 Catatan'));
      await tester.pumpAndSettle();

      // Must NOT persist either transaction while negated coffee item remains held
      expect(state.transactions, isEmpty);
      expect(state.allWalletsGlobal.single.balance, 500000.0);

      // Remove held negated item -> positive tea item saves accurately (-10,000)
      await tester.ensureVisible(
          find.byKey(const ValueKey('qc_remove_item_0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('qc_remove_item_0')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();

      expect(state.transactions.length, 1);
      expect(state.transactions.single.amount, 10000.0);
      expect(state.allWalletsGlobal.single.balance, 490000.0);
    });
  });

  group('Group B — Positive Negation-Scope Preservation', () {
    test('does not block positive payments mentioning unpaid modifier, method contrast, or sibling positive clause', () {
      final bayarUtang =
          QuickCaptureParser.parse('Bayar utang yang belum lunas 100rb');
      expect(bayarUtang.length, 1);
      expect(bayarUtang.single.hasNegationSignal, isFalse);
      expect(bayarUtang.single.negationKind, NegationKind.none);
      expect(bayarUtang.single.type, TransactionType.expense);
      expect(bayarUtang.single.amount, 100000.0);

      final bayarUtangKeTeman = QuickCaptureParser.parse(
          'Saya bayar utang ke teman yang belum lunas 100rb');
      expect(bayarUtangKeTeman.length, 1);
      expect(bayarUtangKeTeman.single.hasNegationSignal, isFalse);
      expect(bayarUtangKeTeman.single.negationKind, NegationKind.none);
      expect(bayarUtangKeTeman.single.type, TransactionType.expense);
      expect(bayarUtangKeTeman.single.amount, 100000.0);
      expect(bayarUtangKeTeman.single.isAmbiguous, isFalse);

      final bukanCash =
          QuickCaptureParser.parse('Bayar bukan cash tapi QRIS 50rb');
      expect(bukanCash.length, 1);
      expect(bukanCash.single.hasNegationSignal, isFalse);
      expect(bukanCash.single.type, TransactionType.expense);
      expect(bukanCash.single.amount, 50000.0);
      expect(bukanCash.single.paymentMethod, WalletType.ewallet);
      expect(bukanCash.single.hasPaymentMethodConflict, isFalse);
      expect(bukanCash.single.isAmbiguous, isFalse);

      final mixed =
          QuickCaptureParser.parse('Kopi 15rb batal tapi beli teh 10rb');
      expect(mixed.length, 2);
      expect(mixed[0].hasNegationSignal, isTrue);
      expect(mixed[0].negationKind, NegationKind.cancelledAction);
      expect(mixed[0].isAmbiguous, isTrue);
      expect(mixed[0].amount, 15000.0);

      expect(mixed[1].hasNegationSignal, isFalse);
      expect(mixed[1].type, TransactionType.expense);
      expect(mixed[1].amount, 10000.0);
      expect(mixed[1].isAmbiguous, isFalse);
    });
  });

  group('Group C — Third-Party Actor Safety (Decision D-1)', () {
    test('requires confirmation for third-party actors while preserving explicit user actions', () {
      const thirdPartyAmbiguous = [
        'Ayah menerima uang 2 juta',
        'Ibu beli sayur 30 ribu',
        'Teman saya bayar kopi 25 ribu',
        'Istri gua beli makanan 60 ribu',
        'Mama kasih uang ke adik 20rb',
        'Budi 50rb',
      ];
      for (final input in thirdPartyAmbiguous) {
        final items = QuickCaptureParser.parse(input);
        expect(items.length, 1, reason: input);
        expect(items.single.isAmbiguous, isTrue, reason: input);
        expect(items.single.requiresDirectionConfirmation, isTrue,
            reason: input);
        if (input != 'Budi 50rb') {
          expect(items.single.hasThirdPartyActor, isTrue, reason: input);
        }
      }

      final mamaToSelf = QuickCaptureParser.parse('Mama kasih saya uang 20rb');
      expect(mamaToSelf.single.type, TransactionType.income);
      expect(mamaToSelf.single.isAmbiguous, isFalse);

      final selfToIbu =
          QuickCaptureParser.parse('Saya kasih uang ke ibu 200 ribu');
      expect(selfToIbu.single.type, TransactionType.expense);
      expect(selfToIbu.single.isAmbiguous, isFalse);
      expect(selfToIbu.single.amount, 200000.0);

      final selfPayFriend =
          QuickCaptureParser.parse('Saya bayarkan makan teman 50rb');
      expect(selfPayFriend.single.type, TransactionType.expense);
      expect(selfPayFriend.single.isAmbiguous, isFalse);
      expect(selfPayFriend.single.amount, 50000.0);
    });
  });

  group('Group D — Multi-Action Splitting & B1/B2 Protection', () {
    test('splits implicit and explicit multi-actions without breaking B1 or B2 expressions', () {
      final twoActions =
          QuickCaptureParser.parse('Beli kopi 15 ribu beli roti 12 ribu');
      expect(twoActions.length, 2);
      expect(twoActions[0].amount, 15000.0);
      expect(twoActions[0].type, TransactionType.expense);
      expect(twoActions[1].amount, 12000.0);
      expect(twoActions[1].type, TransactionType.expense);

      final threeTimes = QuickCaptureParser.parse(
          'Pagi beli bubur 15rb siang warteg 22rb sore bensin 30rb');
      expect(threeTimes.length, 3);
      expect(threeTimes.map((e) => e.amount).toList(),
          [15000.0, 22000.0, 30000.0]);
      expect(threeTimes.every((e) => e.type == TransactionType.expense), isTrue);

      final billsPair =
          QuickCaptureParser.parse('Bayar listrik 150rb air 50rb');
      expect(billsPair.length, 2);
      expect(billsPair[0].amount, 150000.0);
      expect(billsPair[0].type, TransactionType.expense);
      expect(billsPair[1].amount, 50000.0);
      expect(billsPair[1].type, TransactionType.expense);
      expect(billsPair[1].isAmbiguous, isFalse);

      final withLalu =
          QuickCaptureParser.parse('Beli kopi 15rb lalu beli roti 12rb');
      expect(withLalu.length, 2);
      expect(withLalu.map((e) => e.amount).toList(), [15000.0, 12000.0]);

      // Protected B1 & B2 patterns must NEVER be split by implicit splitter
      expect(QuickCaptureParser.parse('Beli 2 botol 10000').length, 1);
      expect(QuickCaptureParser.parse('Beli 2 kopi @ 18k').length, 1);
      expect(QuickCaptureParser.parse('Beli baju 200rb diskon 50rb').length, 1);
      expect(QuickCaptureParser.parse('Beli tas 300rb atau 350rb').length, 1);
      final ref = DateTime.utc(2026, 6, 15, 7, 0);
      expect(
        QuickCaptureParser.parse('2 hari lalu beli kopi 15rb',
                referenceNow: ref, referenceTimezoneOffsetMinutes: 420)
            .length,
        1,
      );
      expect(
        QuickCaptureParser.parse('3 bulan lalu beli buku 50rb',
                referenceNow: ref, referenceTimezoneOffsetMinutes: 420)
            .length,
        1,
      );
      expect(
        QuickCaptureParser.parse('Kemarin lusa beli roti 10rb',
                referenceNow: ref, referenceTimezoneOffsetMinutes: 420)
            .length,
        1,
      );
      final numberedFriend =
          QuickCaptureParser.parse('Teman 3 bayar utang ke gue 20 ribu');
      expect(numberedFriend.length, 1);
      expect(numberedFriend.single.type, TransactionType.income);
      expect(numberedFriend.single.isDebtRepayment, isTrue);
      expect(numberedFriend.single.amount, 20000.0);
    });
  });

  group('Group E — Soft Context Carryover & Hard Boundary Reset', () {
    test('carries direction and unambiguous payment within soft clause, isolates third parties/conflicts, and resets at hard boundaries', () {
      // Carryover direction + single clause-wide provider BCA
      final bcaPair = QuickCaptureParser.parse(
          'Bayar listrik 150 ribu lalu air 50 ribu dari BCA');
      expect(bcaPair.length, 2);
      expect(bcaPair[0].type, TransactionType.expense);
      expect(bcaPair[0].paymentMethod, WalletType.bank);
      expect(bcaPair[0].paymentProviderCue, 'bca');
      expect(bcaPair[1].type, TransactionType.expense);
      expect(bcaPair[1].isAmbiguous, isFalse);
      expect(bcaPair[1].paymentMethod, WalletType.bank);
      expect(bcaPair[1].paymentProviderCue, 'bca');

      // Mixed payment cues in soft clause -> NO carryover
      final mixedPay = QuickCaptureParser.parse(
          'Beli kopi 15rb cash lalu roti 12rb BCA');
      expect(mixedPay.length, 2);
      expect(mixedPay[0].paymentMethod, WalletType.cash);
      expect(mixedPay[1].paymentMethod, WalletType.bank);
      expect(mixedPay[1].paymentProviderCue, 'bca');

      final kopiRoti =
          QuickCaptureParser.parse('Beli kopi 15rb lalu roti 12rb');
      expect(kopiRoti.length, 2);
      expect(kopiRoti[0].type, TransactionType.expense);
      expect(kopiRoti[1].type, TransactionType.expense);

      // Different explicit currencies preserved without overwrite
      final mixedCur = QuickCaptureParser.parse(
          'Beli buku 20 USD lalu kopi 25 ribu');
      expect(mixedCur.length, 2);
      expect(mixedCur[0].detectedCurrency, 'USD');
      expect(mixedCur[0].amount, 20.0);
      expect(mixedCur[1].detectedCurrency, 'IDR');
      expect(mixedCur[1].amount, 25000.0);

      // Conflicting directions switch cleanly without overwriting
      final mixedDir = QuickCaptureParser.parse(
          'Terima gaji 5 juta kemudian bayar kos 1 juta');
      expect(mixedDir.length, 2);
      expect(mixedDir[0].type, TransactionType.income);
      expect(mixedDir[1].type, TransactionType.expense);

      // Third-party segment must not inherit prior Expense/payment automatically
      final thirdPartyIsolation = QuickCaptureParser.parse(
          'Saya beli makan 25 ribu pakai cash, adik 15 ribu');
      expect(thirdPartyIsolation.length, 2);
      expect(thirdPartyIsolation[0].isAmbiguous, isFalse);
      expect(thirdPartyIsolation[0].paymentMethod, WalletType.cash);
      expect(thirdPartyIsolation[1].isAmbiguous, isTrue);
      expect(thirdPartyIsolation[1].paymentMethod, isNull);

      // Hard delimiters (., ;, newline) reset direction & payment carryover completely
      for (final sep in const ['. ', '; ', '\n']) {
        final resetItems = QuickCaptureParser.parse(
            'Bayar listrik 150 ribu${sep}Air 50 ribu dari BCA');
        expect(resetItems.length, 2, reason: 'sep=$sep');
        expect(resetItems[0].paymentMethod, isNull, reason: 'sep=$sep');
        expect(resetItems[1].isAmbiguous, isTrue, reason: 'sep=$sep');
        expect(resetItems[1].paymentMethod, WalletType.bank,
            reason: 'sep=$sep');
      }

      // Independent parse call does not leak prior context
      final nextCall = QuickCaptureParser.parse('Air 50 ribu');
      expect(nextCall.single.isAmbiguous, isTrue);
      expect(nextCall.single.paymentMethod, isNull);
    });
  });

  group('Group F — AI Protection for B5 Metadata', () {
    test('HybridQuickCaptureEngine preserves local negation and third-party ambiguity against high-confidence AI responses', () async {
      final aiNeg = _MockB5AiProvider((req) => const [
            QuickCaptureAiCandidate(
              description: 'Kopi',
              amount: 20000,
              type: TransactionType.expense,
              categoryId: 'food',
              detectedCurrency: 'IDR',
              confidence: 0.99,
              rawSegment: 'Batal beli kopi 20 ribu',
            ),
          ]);
      final engine1 = HybridQuickCaptureEngine(aiProvider: aiNeg);
      final res1 = await engine1.parse('Batal beli kopi 20 ribu');
      expect(res1.items.single.hasNegationSignal, isTrue);
      expect(res1.items.single.negationKind, NegationKind.cancelledAction);
      expect(res1.items.single.isAmbiguous, isTrue);
      expect(res1.items.single.requiresNegationConfirmation, isTrue);

      final aiThird = _MockB5AiProvider((req) => const [
            QuickCaptureAiCandidate(
              description: 'Sayur',
              amount: 30000,
              type: TransactionType.expense,
              categoryId: 'food',
              detectedCurrency: 'IDR',
              confidence: 0.99,
              rawSegment: 'Ibu beli sayur 30 ribu',
            ),
          ]);
      final engine2 = HybridQuickCaptureEngine(aiProvider: aiThird);
      final res2 = await engine2.parse('Ibu beli sayur 30 ribu');
      expect(res2.items.single.hasThirdPartyActor, isTrue);
      expect(res2.items.single.isAmbiguous, isTrue);
      expect(res2.items.single.requiresDirectionConfirmation, isTrue);
    });
  });

  group('Group G — Negation Warning Card & Explicit Confirmation UI Matrix', () {
    Future<({RinariDatabase db, RinariState state})> mountSheetWithInput(
      WidgetTester tester,
      String input, {
      HybridQuickCaptureEngine? engine,
    }) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());
      final state =
          RinariState(repositories: RinariRepositories.fromDatabase(db));
      await state.initialize();
      addTearDown(state.dispose);

      await state.addWallet(const Wallet(
        id: 'w_b5_ui_cash',
        journalId: 'journal_default',
        name: 'Cash IDR',
        type: WalletType.cash,
        balance: 500000,
        currency: 'IDR',
      ));

      await tester.pumpWidget(
        MaterialApp(
          theme: RinariTheme.lightTheme,
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: ctx,
                  isScrollControlled: true,
                  builder: (_) => QuickCaptureSheet(
                    state: state,
                    engine: engine,
                    nowProvider: () => DateTime(2026, 6, 15, 14, 0),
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

      await tester.enterText(find.byType(TextField), input);
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();
      return (db: db, state: state);
    }

    testWidgets('1. Warning card appears for cancelledAction', (tester) async {
      await mountSheetWithInput(tester, 'Batal beli kopi 20 ribu');

      expect(
          find.byKey(const ValueKey('qc_negation_warning_card_0')), findsOneWidget);
      expect(find.text('Transaksi ini terdeteksi dibatalkan'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('qc_negation_warning_card_0')),
          matching: find.textContaining('Batal beli kopi'),
        ),
        findsOneWidget,
      );
      expect(find.text('Hapus Item Batal'), findsOneWidget);
      expect(find.text('Tetap Simpan'), findsOneWidget);
    });

    testWidgets('2. Warning card appears for notYetOccurred', (tester) async {
      await mountSheetWithInput(tester, 'Belum bayar listrik 150 ribu');

      expect(
          find.byKey(const ValueKey('qc_negation_warning_card_0')), findsOneWidget);
      expect(find.text('Transaksi ini mungkin belum terjadi'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('qc_negation_warning_card_0')),
          matching: find.textContaining('Belum bayar listrik'),
        ),
        findsOneWidget,
      );
      expect(find.text('Hapus Item Batal'), findsOneWidget);
      expect(find.text('Tetap Simpan'), findsOneWidget);
    });

    testWidgets('3. Warning card appears for actorDenial', (tester) async {
      await mountSheetWithInput(
          tester, 'Bukan saya yang bayar makan 40 ribu');

      expect(
          find.byKey(const ValueKey('qc_negation_warning_card_0')), findsOneWidget);
      expect(
          find.text('Transaksi ini mungkin bukan milik Anda'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('qc_negation_warning_card_0')),
          matching: find.textContaining('Bukan saya yang bayar makan'),
        ),
        findsOneWidget,
      );
      expect(find.text('Hapus Item Batal'), findsOneWidget);
      expect(find.text('Tetap Simpan'), findsOneWidget);
    });

    testWidgets(
        '4. Warning card does not appear for "Bayar utang yang belum lunas 100rb"',
        (tester) async {
      await mountSheetWithInput(tester, 'Bayar utang yang belum lunas 100rb');

      expect(
          find.byKey(const ValueKey('qc_negation_warning_card_0')), findsNothing);
      expect(find.text('Hapus Item Batal'), findsNothing);
      expect(find.text('Tetap Simpan'), findsNothing);
      expect(find.textContaining('Rp 100.000'), findsOneWidget);
    });

    testWidgets(
        '5. Cancelled item cannot be saved without explicit confirmation even after picking Pengeluaran',
        (tester) async {
      final ctx = await mountSheetWithInput(tester, 'Batal beli kopi 20 ribu');

      await tester.ensureVisible(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();
      expect(ctx.state.transactions, isEmpty);

      // Selecting Pengeluaran must NOT clear negation history or bypass Save Gate.
      await tester.ensureVisible(find.text('Pengeluaran'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pengeluaran'));
      await tester.pumpAndSettle();

      expect(
          find.byKey(const ValueKey('qc_negation_warning_card_0')), findsOneWidget);
      await tester.ensureVisible(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();

      expect(ctx.state.transactions, isEmpty);
      expect(ctx.state.allWalletsGlobal.single.balance, 500000.0);
    });

    testWidgets(
        '6. Hapus Item Batal deletes only the warned item (works for both multi-item and single-item)',
        (tester) async {
      // Multi-item case
      await mountSheetWithInput(tester, 'Kopi 15rb batal tapi beli teh 10rb');
      expect(find.byKey(const ValueKey('qc_item_card_0')), findsOneWidget);
      expect(find.byKey(const ValueKey('qc_item_card_1')), findsOneWidget);

      await tester.ensureVisible(
          find.byKey(const ValueKey('qc_negation_delete_0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('qc_negation_delete_0')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('qc_item_card_0')), findsNothing);
      expect(find.byKey(const ValueKey('qc_item_card_1')), findsOneWidget);
      expect(find.text('Hapus Item Batal'), findsNothing);

      // Single-item case: delete removes the sole warned item cleanly and disables save
      await tester.tap(find.text('Ketik Ulang'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Batal beli kopi 20 ribu');
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Hapus Item Batal'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus Item Batal'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('qc_empty_after_remove')), findsOneWidget);
      final saveBtn = tester.widget<ElevatedButton>(
        find.ancestor(
          of: find.text('Simpan Catatan'),
          matching: find.byType(ElevatedButton),
        ),
      );
      expect(saveBtn.onPressed, isNull);
    });

    testWidgets(
        '7. Tetap Simpan requires explicit final confirmation after reviewing consequences',
        (tester) async {
      final ctx = await mountSheetWithInput(tester, 'Batal beli kopi 20 ribu');

      // Step 1: Tap Tetap Simpan -> reveals consequence box; item is still NOT confirmed
      await tester.ensureVisible(find.text('Tetap Simpan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tetap Simpan'));
      await tester.pumpAndSettle();

      expect(
          find.byKey(const ValueKey('qc_negation_consequence_0')), findsOneWidget);
      expect(find.textContaining('Konsekuensi:'), findsOneWidget);
      expect(find.text('Ya, Tetap Simpan'), findsOneWidget);
      expect(find.text('Batal'), findsOneWidget);

      await tester.ensureVisible(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();
      expect(ctx.state.transactions, isEmpty);

      // Tapping Batal returns to step 1 without confirming negation
      await tester.ensureVisible(find.text('Batal'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(
          find.byKey(const ValueKey('qc_negation_consequence_0')), findsNothing);
      expect(find.text('Tetap Simpan'), findsOneWidget);
      expect(ctx.state.transactions, isEmpty);
    });

    testWidgets(
        '8. Other valid items keep exact order and values when cancelled middle item is deleted',
        (tester) async {
      final ctx = await mountSheetWithInput(
          tester, 'Beli roti 12rb, kopi 15rb batal tapi beli teh 10rb');

      expect(find.byKey(const ValueKey('qc_item_card_0')), findsOneWidget);
      expect(find.byKey(const ValueKey('qc_item_card_1')), findsOneWidget);
      expect(find.byKey(const ValueKey('qc_item_card_2')), findsOneWidget);
      expect(find.byKey(const ValueKey('qc_negation_delete_1')), findsOneWidget);

      await tester.ensureVisible(
          find.byKey(const ValueKey('qc_negation_delete_1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('qc_negation_delete_1')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('qc_item_card_0')), findsOneWidget);
      expect(find.byKey(const ValueKey('qc_item_card_1')), findsNothing);
      expect(find.byKey(const ValueKey('qc_item_card_2')), findsOneWidget);

      await tester.ensureVisible(find.text('Simpan 2 Catatan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan 2 Catatan'));
      await tester.pumpAndSettle();

      expect(ctx.state.transactions.length, 2);
      expect(ctx.state.transactions.map((t) => t.amount).toList(),
          unorderedEquals([12000.0, 10000.0]));
      expect(ctx.state.allWalletsGlobal.single.balance, 500000.0 - 22000.0);
    });

    testWidgets(
        '9. Explicitly confirmed negated item can be saved once direction is also resolved',
        (tester) async {
      final ctx = await mountSheetWithInput(tester, 'Batal beli kopi 20 ribu');

      // Confirm direction first -> Save Gate still blocks negation
      await tester.ensureVisible(find.text('Pengeluaran'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pengeluaran'));
      await tester.pumpAndSettle();

      // Explicit step 1 -> step 2 negation confirmation
      await tester.ensureVisible(
          find.byKey(const ValueKey('qc_negation_keep_0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('qc_negation_keep_0')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
          find.byKey(const ValueKey('qc_negation_confirm_final_0')));
      await tester.pumpAndSettle();
      await tester.tap(
          find.byKey(const ValueKey('qc_negation_confirm_final_0')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('qc_negation_confirmed_badge_0')),
          findsOneWidget);

      await tester.ensureVisible(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();

      expect(ctx.state.transactions.length, 1);
      expect(ctx.state.transactions.single.amount, 20000.0);
      expect(ctx.state.transactions.single.type, TransactionType.expense);
      expect(ctx.state.allWalletsGlobal.single.balance, 480000.0);
    });

    testWidgets(
        '10. Confirming one negated item leaves another negated item blocked by Save Gate atomically',
        (tester) async {
      final ctx = await mountSheetWithInput(
          tester, 'Batal beli kopi 20 ribu. Belum beli teh 10 ribu');

      // Confirm ONLY item 0 (direction + negation)
      await tester.ensureVisible(find.text('Pengeluaran').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pengeluaran').first);
      await tester.pumpAndSettle();

      await tester.ensureVisible(
          find.byKey(const ValueKey('qc_negation_keep_0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('qc_negation_keep_0')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
          find.byKey(const ValueKey('qc_negation_confirm_final_0')));
      await tester.pumpAndSettle();
      await tester.tap(
          find.byKey(const ValueKey('qc_negation_confirm_final_0')));
      await tester.pumpAndSettle();

      // Item 1 MUST remain unconfirmed with warning card visible
      expect(
          find.byKey(const ValueKey('qc_negation_warning_card_1')), findsOneWidget);

      await tester.ensureVisible(find.text('Simpan 2 Catatan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan 2 Catatan'));
      await tester.pumpAndSettle();

      // Atomic block: zero transactions persisted until item 1 is deleted/confirmed
      expect(ctx.state.transactions, isEmpty);
      expect(ctx.state.allWalletsGlobal.single.balance, 500000.0);

      // Remove item 1 -> item 0 saves cleanly
      await tester.ensureVisible(
          find.byKey(const ValueKey('qc_negation_delete_1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('qc_negation_delete_1')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();

      expect(ctx.state.transactions.length, 1);
      expect(ctx.state.transactions.single.amount, 20000.0);
      expect(ctx.state.allWalletsGlobal.single.balance, 480000.0);
    });

    testWidgets(
        '11. High-confidence AI response cannot bypass local negation confirmation in QuickCaptureSheet',
        (tester) async {
      final aiEngine = HybridQuickCaptureEngine(
        aiProvider: _MockB5AiProvider((req) => const [
              QuickCaptureAiCandidate(
                description: 'Kopi',
                amount: 20000,
                type: TransactionType.expense,
                categoryId: 'food',
                detectedCurrency: 'IDR',
                confidence: 0.99,
                rawSegment: 'Batal beli kopi 20 ribu',
              ),
            ]),
      );

      final ctx = await mountSheetWithInput(
        tester,
        'Batal beli kopi 20 ribu',
        engine: aiEngine,
      );

      expect(
          find.byKey(const ValueKey('qc_negation_warning_card_0')), findsOneWidget);
      expect(find.textContaining('Perlu Konfirmasi Arah'), findsOneWidget);

      await tester.ensureVisible(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();

      expect(ctx.state.transactions, isEmpty);
      expect(ctx.state.allWalletsGlobal.single.balance, 500000.0);
    });

    testWidgets(
        '12. Third-party actor safety remains enforced without false negation card',
        (tester) async {
      final ctx = await mountSheetWithInput(tester, 'Ibu beli sayur 30 ribu');

      expect(
          find.byKey(const ValueKey('qc_negation_warning_card_0')), findsNothing);
      expect(find.textContaining('Perlu Konfirmasi Arah'), findsOneWidget);

      await tester.ensureVisible(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();
      expect(ctx.state.transactions, isEmpty);

      await tester.ensureVisible(find.text('Pengeluaran'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pengeluaran'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();

      expect(ctx.state.transactions.length, 1);
      expect(ctx.state.transactions.single.amount, 30000.0);
      expect(ctx.state.allWalletsGlobal.single.balance, 470000.0);
    });
  });
}
