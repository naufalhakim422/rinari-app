import 'dart:io';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rinari_app/core/database/rinari_database.dart';
import 'package:rinari_app/core/parser/quick_capture_parser.dart';
import 'package:rinari_app/core/repositories/rinari_repositories.dart';
import 'package:rinari_app/core/state/rinari_state.dart';
import 'package:rinari_app/core/theme/rinari_colors.dart';
import 'package:rinari_app/core/theme/rinari_theme.dart';
import 'package:rinari_app/features/quick_capture/quick_capture_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await initializeDateFormatting('id_ID', null);
  });

  group('A. Nominal & Currency Detection Tests', () {
    test('Indonesian scale words and Rp resolve to IDR even standalone', () {
      final cases = <(String input, double amount, String currency)>[
        ('Beli makan 25 ribu', 25000.0, 'IDR'),
        ('Beli makan 60 ribu', 60000.0, 'IDR'),
        ('Bayar hutang 1 juta', 1000000.0, 'IDR'),
        ('Beli buku Rp25.000', 25000.0, 'IDR'),
        ('25k', 25000.0, 'IDR'),
        ('Kopi 25k', 25000.0, 'IDR'),
      ];

      for (final c in cases) {
        final parsed = QuickCaptureParser.parse(c.$1);
        expect(parsed.length, 1, reason: 'Input: ${c.$1}');
        expect(parsed.first.amount, c.$2, reason: 'Input: ${c.$1}');
        expect(parsed.first.detectedCurrency, c.$3, reason: 'Input: ${c.$1}');
      }
    });

    test('Explicit multi-currency codes resolve cleanly for JPY, MYR, SGD, SAR, USD, EUR', () {
      final cases = <(String input, double amount, String currency)>[
        ('Makan ramen JPY 1000', 1000.0, 'JPY'),
        ('Belanja MYR 50', 50.0, 'MYR'),
        ('Kopi SGD 20', 20.0, 'SGD'),
        ('Makan USD 10', 10.0, 'USD'),
        ('Tiket EUR 10', 10.0, 'EUR'),
        ('Kurma SAR 20', 20.0, 'SAR'),
        ('Snack S\$ 15', 15.0, 'SGD'),
        ('Belanja RM 35', 35.0, 'MYR'),
        ('Buku \$ 12', 12.0, 'USD'),
      ];

      for (final c in cases) {
        final parsed = QuickCaptureParser.parse(c.$1);
        expect(parsed.length, 1, reason: 'Input: ${c.$1}');
        expect(parsed.first.amount, c.$2, reason: 'Input: ${c.$1}');
        expect(parsed.first.detectedCurrency, c.$3, reason: 'Input: ${c.$1}');
        expect(parsed.first.currencySource, CurrencySource.explicit, reason: 'Input: ${c.$1}');
      }
    });
  });

  group('B & D. Multi-Transaction Narrative Splitting & Semantic Classification', () {
    test('Mandatory 4-sentence story splits accurately without corrupting "nasi Padang" or misclassifying debt repayment', () {
      const story =
          'Tadi pagi beli makanan 25 ribu pakai cash. '
          'Istri gue minta dibeliin nasi Padang 20 ribu. '
          'Siangnya gue makan di kantin habis 39 ribu. '
          'Teman gue bayar utang ke gue 200 ribu.';

      final items = QuickCaptureParser.parse(story);
      expect(items.length, 4);
      expect(items.any((i) => i.isNote), isFalse);

      // 1. Expense IDR 25.000, Cash
      expect(items[0].type, TransactionType.expense);
      expect(items[0].amount, 25000.0);
      expect(items[0].detectedCurrency, 'IDR');
      expect(items[0].paymentMethod, WalletType.cash);
      expect(items[0].categoryId, 'food');

      // 2. Expense IDR 20.000, "nasi Padang" intact
      expect(items[1].type, TransactionType.expense);
      expect(items[1].amount, 20000.0);
      expect(items[1].detectedCurrency, 'IDR');
      expect(items[1].categoryId, 'food');
      expect(items[1].description.toLowerCase(), contains('padang'));

      // 3. Expense IDR 39.000
      expect(items[2].type, TransactionType.expense);
      expect(items[2].amount, 39000.0);
      expect(items[2].detectedCurrency, 'IDR');
      expect(items[2].categoryId, 'food');

      // 4. Income / debt repayment IDR 200.000
      expect(items[3].type, TransactionType.income);
      expect(items[3].isDebtRepayment, isTrue);
      expect(items[3].amount, 200000.0);
      expect(items[3].detectedCurrency, 'IDR');
      expect(items[3].categoryId, 'other_income');
    });

    test('Screenshot phrase parses debt repayment as INCOME IDR 1,000,000 and food as EXPENSE IDR 60,000', () {
      const screenshotInput =
          'Terus temen gua bayar hutang 1 juta dan istri gua beli makanan 60 ribu';
      final items = QuickCaptureParser.parse(screenshotInput);
      expect(items.length, 2);

      expect(items[0].type, TransactionType.income);
      expect(items[0].isDebtRepayment, isTrue);
      expect(items[0].amount, 1000000.0);
      expect(items[0].detectedCurrency, 'IDR');

      expect(items[1].type, TransactionType.expense);
      expect(items[1].isAmbiguous, isTrue);
      expect(items[1].hasThirdPartyActor, isTrue);
      expect(items[1].requiresDirectionConfirmation, isTrue);
      expect(items[1].amount, 60000.0);
      expect(items[1].detectedCurrency, 'IDR');
      expect(items[1].categoryId, 'food');
    });

    test('Conjunction "dan" does not split phrase lacking amount on one side', () {
      final items = QuickCaptureParser.parse('Makan siang dan minum kopi 35 ribu');
      expect(items.length, 1);
      expect(items.first.isNote, isFalse);
      expect(items.first.amount, 35000.0);
      expect(items.first.type, TransactionType.expense);
    });

    test('Semantic intent distinguishes debt repayment, debt payment, lending, salary, and purchase', () {
      final repay = QuickCaptureParser.parse('Teman gue bayar utang ke gue 200 ribu').first;
      expect(repay.type, TransactionType.income);
      expect(repay.isDebtRepayment, isTrue);

      final payDebt = QuickCaptureParser.parse('Gue bayar utang ke teman 200 ribu').first;
      expect(payDebt.type, TransactionType.expense);
      expect(payDebt.isDebtRepayment, isFalse);

      final lendOut = QuickCaptureParser.parse('Teman pinjam uang dari gue 100 ribu').first;
      expect(lendOut.type, TransactionType.expense);

      final salary = QuickCaptureParser.parse('Gue menerima gaji 5 juta').first;
      expect(salary.type, TransactionType.income);
      expect(salary.categoryId, 'salary');
      expect(salary.amount, 5000000.0);

      final buy = QuickCaptureParser.parse('Gue beli makan 25 ribu').first;
      expect(buy.type, TransactionType.expense);
      expect(buy.categoryId, 'food');

      final ambiguousDebt = QuickCaptureParser.parse('utang 100 ribu').first;
      expect(ambiguousDebt.isAmbiguous, isTrue);
    });

    test('Payment method detection identifies cash and bank independently of currency', () {
      final cash = QuickCaptureParser.parse('Beli makan 25 ribu pakai cash').first;
      expect(cash.paymentMethod, WalletType.cash);
      expect(cash.detectedCurrency, 'IDR');

      final bank1 = QuickCaptureParser.parse('Beli makan 25 ribu lewat bank').first;
      expect(bank1.paymentMethod, WalletType.bank);
      expect(bank1.detectedCurrency, 'IDR');

      final bank2 = QuickCaptureParser.parse('Bayar listrik 150 ribu transfer bank').first;
      expect(bank2.paymentMethod, WalletType.bank);
      expect(bank2.detectedCurrency, 'IDR');

      final foreignCash = QuickCaptureParser.parse('Beli ramen 1000 yen pakai cash').first;
      expect(foreignCash.paymentMethod, WalletType.cash);
      expect(foreignCash.detectedCurrency, 'JPY');
    });
  });

  group('C & E. Multi-Currency Wallet Matching, Dark Mode Readability & Batch Persistence', () {
    Future<void> openQuickCapture(WidgetTester tester, RinariState state, {ThemeData? theme}) async {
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

    testWidgets('Dark Mode preview renders legible text and routes IDR to IDR wallet despite JPY defaultWallet', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final state = RinariState(repositories: RinariRepositories.fromDatabase(db));
      await state.initialize();
      addTearDown(state.dispose);

      // Seed JPY wallet first alphabetically so JPY becomes defaultWallet (matching screenshot!)
      await state.addWallet(
        const Wallet(
          id: 'w_a_jpy',
          journalId: 'journal_default',
          name: 'A Bank JPY',
          type: WalletType.bank,
          balance: 340520,
          currency: 'JPY',
        ),
      );
      await state.addWallet(
        const Wallet(
          id: 'w_b_idr_cash',
          journalId: 'journal_default',
          name: 'Kas Cash IDR',
          type: WalletType.cash,
          balance: 5560000,
          currency: 'IDR',
        ),
      );
      expect(state.defaultWallet?.currency, 'JPY');

      await openQuickCapture(tester, state, theme: RinariTheme.darkTheme);

      await tester.enterText(
        find.byType(TextField),
        'Terus temen gua bayar hutang 1 juta dan istri gua beli makanan 60 ribu',
      );
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      // Verify preview shows Rp (IDR), NOT ¥ (JPY), and Dark Mode text color is light ink (#F4F4F5)
      expect(find.textContaining('Rp 1.000.000'), findsOneWidget);
      expect(find.textContaining('Rp 60.000'), findsOneWidget);
      expect(find.textContaining('¥'), findsNothing);
      expect(find.textContaining('Pelunasan Piutang'), findsOneWidget);

      final titleWidget = tester.widget<Text>(find.textContaining('Temen gua').first);
      expect(titleWidget.style?.color, RinariColors.darkPrimaryInk);

      // Decision D-1: item 2 ("istri gua beli makanan 60 ribu") requires confirmation before save
      expect(find.textContaining('Perlu Konfirmasi Arah'), findsOneWidget);
      await tester.tap(find.text('Simpan 2 Catatan'));
      await tester.pumpAndSettle();
      expect(
        state.allWalletsGlobal.firstWhere((w) => w.id == 'w_b_idr_cash').balance,
        5560000,
      );

      // Confirm third-party item as Pengeluaran, then save -> credits +1,000,000 and debits -60,000
      await tester.ensureVisible(find.text('Pengeluaran').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pengeluaran').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Simpan 2 Catatan'));
      await tester.pumpAndSettle();

      expect(state.allWalletsGlobal.firstWhere((w) => w.id == 'w_a_jpy').balance, 340520);
      expect(
        state.allWalletsGlobal.firstWhere((w) => w.id == 'w_b_idr_cash').balance,
        5560000 + 1000000 - 60000,
      );
    });

    testWidgets('Wallet matching routes mixed IDR + JPY batch independently, respects Cash vs Bank, and persists across restart', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final tempDir = Directory.systemTemp.createTempSync('rinari_qc_multicurrency_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });
      final dbFile = File('${tempDir.path}/qc_multi.sqlite');

      final db1 = RinariDatabase(NativeDatabase(dbFile));
      final state1 = RinariState(repositories: RinariRepositories.fromDatabase(db1));
      await tester.runAsync(() async {
        await state1.initialize();

        // Old transaction to verify untouched preservation
        await state1.addWallet(
          const Wallet(
            id: 'w_jpy',
            journalId: 'journal_default',
            name: 'A Wallet JPY',
            type: WalletType.cash,
            balance: 10000,
            currency: 'JPY',
          ),
        );
        await state1.addWallet(
          const Wallet(
            id: 'w_idr_bank',
            journalId: 'journal_default',
            name: 'Bank BCA IDR',
            type: WalletType.bank,
            balance: 1000000,
            currency: 'IDR',
          ),
        );
        await state1.addWallet(
          const Wallet(
            id: 'w_idr_cash',
            journalId: 'journal_default',
            name: 'Kas Cash IDR',
            type: WalletType.cash,
            balance: 200000,
            currency: 'IDR',
          ),
        );
        await state1.addTransaction(
          TransactionItem(
            id: 'tx_legacy_preserved',
            description: 'Transaksi Lama',
            amount: 50000,
            type: TransactionType.expense,
            categoryId: 'food',
            walletId: 'w_idr_cash',
            journalId: 'journal_default',
            timestamp: DateTime.now().toUtc().subtract(const Duration(days: 1)),
          ),
        );
      });

      await openQuickCapture(tester, state1);

      const mixedInput =
          'Beli makan 25 ribu pakai cash. '
          'Bayar listrik 150 ribu transfer bank. '
          'Makan ramen JPY 1000';
      await tester.enterText(find.byType(TextField), mixedInput);
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Simpan 3 Catatan'));
      await tester.pumpAndSettle();

      // Verify exact per-wallet balance isolation
      expect(state1.allWalletsGlobal.firstWhere((w) => w.id == 'w_idr_cash').balance, 125000); // 200k - 50k (legacy) - 25k
      expect(state1.allWalletsGlobal.firstWhere((w) => w.id == 'w_idr_bank').balance, 850000); // 1000k - 150k
      expect(state1.allWalletsGlobal.firstWhere((w) => w.id == 'w_jpy').balance, 9000);        // 10k - 1k JPY

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();

      await tester.runAsync(() async {
        state1.dispose();
        await db1.close();

        // Reopen DB and verify persistence + untouched legacy tx
        final db2 = RinariDatabase(NativeDatabase(dbFile));
        final state2 = RinariState(repositories: RinariRepositories.fromDatabase(db2));
        await state2.initialize();

        expect(state2.transactions.length, 4);
        expect(state2.transactions.any((t) => t.id == 'tx_legacy_preserved' && t.amount == 50000), isTrue);
        expect(state2.allWalletsGlobal.firstWhere((w) => w.id == 'w_idr_cash').balance, 125000);
        expect(state2.allWalletsGlobal.firstWhere((w) => w.id == 'w_idr_bank').balance, 850000);
        expect(state2.allWalletsGlobal.firstWhere((w) => w.id == 'w_jpy').balance, 9000);

        state2.dispose();
        await db2.close();
      });
    });

    testWidgets('Refuses silent cross-currency fallback when target currency wallet is missing or ambiguous', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final state = RinariState(repositories: RinariRepositories.fromDatabase(db));
      await state.initialize();
      addTearDown(state.dispose);

      // Journal ONLY has a JPY wallet -> entering IDR "25 ribu" must warn & block silent JPY save!
      await state.addWallet(
        const Wallet(
          id: 'w_only_jpy',
          journalId: 'journal_default',
          name: 'JPY Wallet',
          type: WalletType.cash,
          balance: 50000,
          currency: 'JPY',
        ),
      );

      await openQuickCapture(tester, state);
      await tester.enterText(find.byType(TextField), 'Beli makan 25 ribu');
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Dompet IDR tidak ditemukan'), findsOneWidget);
      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();

      expect(state.transactions, isEmpty);
      expect(state.allWalletsGlobal.firstWhere((w) => w.id == 'w_only_jpy').balance, 50000);

      // Now add 2 Cash IDR wallets -> must prompt user instead of picking randomly
      await state.addWallet(
        const Wallet(
          id: 'w_idr_cash_1',
          journalId: 'journal_default',
          name: 'Kas Rumah IDR',
          type: WalletType.cash,
          balance: 300000,
          currency: 'IDR',
        ),
      );
      await state.addWallet(
        const Wallet(
          id: 'w_idr_cash_2',
          journalId: 'journal_default',
          name: 'Kas Usaha IDR',
          type: WalletType.cash,
          balance: 400000,
          currency: 'IDR',
        ),
      );

      await tester.tap(find.text('Ketik Ulang'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Beli makan 25 ribu pakai cash');
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Ditemukan 2 dompet Cash (IDR)'), findsOneWidget);
      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();
      expect(state.transactions, isEmpty); // Blocked until user picks one

      // Select Kas Usaha IDR in dropdown, then save cleanly
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Kas Usaha IDR').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();

      expect(state.transactions.length, 1);
      expect(state.allWalletsGlobal.firstWhere((w) => w.id == 'w_idr_cash_1').balance, 300000);
      expect(state.allWalletsGlobal.firstWhere((w) => w.id == 'w_idr_cash_2').balance, 375000);
      expect(state.allWalletsGlobal.firstWhere((w) => w.id == 'w_only_jpy').balance, 50000);
    });

    for (final batchCount in [1, 2, 4, 5, 10, 20]) {
      test('Parser + mixed-currency atomic batch of $batchCount items persists cleanly with restart & zero cross-currency corruption', () async {
        final tempDir = await Directory.systemTemp.createTemp('rinari_qc_batch_${batchCount}_');
        addTearDown(() async {
          if (await tempDir.exists()) {
            await tempDir.delete(recursive: true);
          }
        });
        final dbFile = File('${tempDir.path}/qc_batch_$batchCount.sqlite');

        final db1 = RinariDatabase(NativeDatabase(dbFile));
        var db1Closed = false;
        addTearDown(() async {
          if (!db1Closed) {
            await db1.close();
          }
        });
        final state1 = RinariState(repositories: RinariRepositories.fromDatabase(db1));
        await state1.initialize();

        await state1.addWallet(
          const Wallet(
            id: 'w_idr',
            journalId: 'journal_default',
            name: 'Kas IDR',
            type: WalletType.cash,
            balance: 1000000,
            currency: 'IDR',
          ),
        );
        await state1.addWallet(
          const Wallet(
            id: 'w_jpy',
            journalId: 'journal_default',
            name: 'Kas JPY',
            type: WalletType.cash,
            balance: 50000,
            currency: 'JPY',
          ),
        );

        final segments = List.generate(batchCount, (i) {
          if (i % 5 == 4) {
            return 'Makan ramen $i JPY 500';
          }
          if (i % 4 == 3) {
            return 'Teman $i bayar utang ke gue 20 ribu';
          }
          return 'Beli kopi $i 10 ribu';
        });

        final parsed = QuickCaptureParser.parse(segments.join('. '));
        expect(parsed.length, batchCount);

        final now = DateTime.now().toUtc().subtract(const Duration(minutes: 5));
        int expectedIdrDelta = 0;
        int expectedJpyDelta = 0;

        final txs = <TransactionItem>[];
        for (int i = 0; i < parsed.length; i++) {
          final p = parsed[i];
          final isJpy = p.detectedCurrency == 'JPY';
          final walletId = isJpy ? 'w_jpy' : 'w_idr';
          final delta = p.type == TransactionType.income ? p.amount.round() : -p.amount.round();
          if (isJpy) {
            expectedJpyDelta += delta;
          } else {
            expectedIdrDelta += delta;
          }

          txs.add(
            TransactionItem(
              id: 'tx_qc_scale_${batchCount}_$i',
              description: p.description,
              amount: p.amount,
              type: p.type,
              categoryId: p.categoryId,
              walletId: walletId,
              journalId: 'journal_default',
              timestamp: now.add(Duration(seconds: i)),
              rawInputText: p.rawSegment,
              isNote: p.isNote,
            ),
          );
        }

        await state1.addTransactions(txs);
        expect(state1.allWalletsGlobal.firstWhere((w) => w.id == 'w_idr').balance, 1000000 + expectedIdrDelta);
        expect(state1.allWalletsGlobal.firstWhere((w) => w.id == 'w_jpy').balance, 50000 + expectedJpyDelta);

        state1.dispose();
        await db1.close();
        db1Closed = true;

        final db2 = RinariDatabase(NativeDatabase(dbFile));
        addTearDown(() async => await db2.close());
        final state2 = RinariState(repositories: RinariRepositories.fromDatabase(db2));
        await state2.initialize();
        addTearDown(state2.dispose);

        expect(state2.transactions.length, batchCount);
        expect(state2.allWalletsGlobal.firstWhere((w) => w.id == 'w_idr').balance, 1000000 + expectedIdrDelta);
        expect(state2.allWalletsGlobal.firstWhere((w) => w.id == 'w_jpy').balance, 50000 + expectedJpyDelta);
      });
    }

    test('Atomic rollback: failing FK/category on one item in mixed batch commits zero rows and preserves all currency balances', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final state = RinariState(repositories: RinariRepositories.fromDatabase(db));
      await state.initialize();
      addTearDown(state.dispose);

      await state.addWallet(
        const Wallet(
          id: 'w_idr_atom',
          journalId: 'journal_default',
          name: 'Kas IDR',
          type: WalletType.cash,
          balance: 500000,
          currency: 'IDR',
        ),
      );
      await state.addWallet(
        const Wallet(
          id: 'w_jpy_atom',
          journalId: 'journal_default',
          name: 'Kas JPY',
          type: WalletType.cash,
          balance: 20000,
          currency: 'JPY',
        ),
      );

      final now = DateTime.now().toUtc().subtract(const Duration(minutes: 5));
      await expectLater(
        () => state.addTransactions([
          TransactionItem(
            id: 'tx_atom_ok_idr',
            description: 'Kopi',
            amount: 25000,
            type: TransactionType.expense,
            categoryId: 'food',
            walletId: 'w_idr_atom',
            journalId: 'journal_default',
            timestamp: now,
          ),
          TransactionItem(
            id: 'tx_atom_bad_fk',
            description: 'Invalid Wallet FK',
            amount: 1000,
            type: TransactionType.expense,
            categoryId: 'food',
            walletId: 'ghost_wallet',
            journalId: 'journal_default',
            timestamp: now,
          ),
        ]),
        throwsArgumentError,
      );

      expect(state.transactions, isEmpty);
      expect(state.allWalletsGlobal.firstWhere((w) => w.id == 'w_idr_atom').balance, 500000);
      expect(state.allWalletsGlobal.firstWhere((w) => w.id == 'w_jpy_atom').balance, 20000);
      expect(await state.repositories!.transactions.getTransactions(includeDeleted: true), isEmpty);
    });
  });
}
