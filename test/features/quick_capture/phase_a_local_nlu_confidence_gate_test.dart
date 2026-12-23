import 'dart:io';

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

class _StubLowConfidenceAiProvider implements QuickCaptureAiProvider {
  final double confidence;

  const _StubLowConfidenceAiProvider(this.confidence);

  @override
  bool get isConfigured => true;

  @override
  Future<QuickCaptureAiResponse> parseComplexInput(QuickCaptureAiRequest request) async {
    return QuickCaptureAiResponse(
      usedRemoteAi: true,
      providerName: 'mock_backend_proxy',
      candidates: [
        QuickCaptureAiCandidate(
          description: 'Transaksi AI Ragu',
          amount: 75000,
          type: TransactionType.expense,
          categoryId: 'other_expense',
          detectedCurrency: 'IDR',
          confidence: confidence,
          rawSegment: request.rawText,
        ),
      ],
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

  group('1. Permanent Real-Device Bug & Actor-Action-Recipient Semantics', () {
    test('Permanent device bug regression: "Mama saya kasih uang tadi malam 20 ribu"', () {
      final results = QuickCaptureParser.parse('Mama saya kasih uang tadi malam 20 ribu');
      expect(results.length, 1);

      final item = results.first;
      expect(item.type, TransactionType.income);
      expect(item.amount, 20000.0);
      expect(item.detectedCurrency, 'IDR');
      expect(item.isAmbiguous, isFalse);
      expect(item.requiresDirectionConfirmation, isFalse);
      expect(item.confidence, greaterThanOrEqualTo(0.85));
      expect(item.description.toLowerCase(), contains('mama saya kasih uang'));
      expect(item.description.toLowerCase(), contains('tadi malam'));
    });

    test('All mandatory actor-action-recipient cases classify direction accurately', () {
      final cases = <(String input, TransactionType expectedType, double expectedAmount)>[
        ('Mama saya kasih uang 20 ribu', TransactionType.income, 20000.0),
        ('Mama kasih saya uang 20 ribu', TransactionType.income, 20000.0),
        ('Saya dikasih Mama 20 ribu', TransactionType.income, 20000.0),
        ('Saya kasih Mama uang 20 ribu', TransactionType.expense, 20000.0),
        ('Saya memberi Mama 20 ribu', TransactionType.expense, 20000.0),
        ('Mama transfer uang ke saya 50 ribu', TransactionType.income, 50000.0),
        ('Saya transfer uang ke Mama 50 ribu', TransactionType.expense, 50000.0),
        // Additional natural variations
        ('Tadi malam mama saya kasih uang 20 ribu', TransactionType.income, 20000.0),
        ('Tadi malam saya kasih mama uang 20 ribu', TransactionType.expense, 20000.0),
        ('Bos saya transfer bonus 300 ribu', TransactionType.income, 300000.0),
        ('Budi kasih uang ke saya 35 ribu', TransactionType.income, 35000.0),
        ('Saya ngasih adik uang jajan 25 ribu', TransactionType.expense, 25000.0),
        ('Dikasih tante 50 ribu', TransactionType.income, 50000.0),
        ('Istri gue minta dibeliin nasi Padang 20 ribu', TransactionType.expense, 20000.0),
        ('My mom gave me 25 USD', TransactionType.income, 25.0),
        ('I gave my mom 25 USD', TransactionType.expense, 25.0),
      ];

      for (final c in cases) {
        final parsed = QuickCaptureParser.parse(c.$1);
        expect(parsed.length, 1, reason: 'Input: ${c.$1}');
        expect(parsed.first.type, c.$2, reason: 'Type mismatch on: ${c.$1}');
        expect(parsed.first.amount, c.$3, reason: 'Amount mismatch on: ${c.$1}');
        expect(parsed.first.isAmbiguous, isFalse, reason: 'Should not be ambiguous: ${c.$1}');
        expect(
          parsed.first.confidence,
          greaterThanOrEqualTo(ParsedItem.confidenceConfirmationThreshold),
          reason: 'Confidence too low on: ${c.$1}',
        );
      }
    });

    test('Payment method stays Bank on "transfer ke saya" and "transfer ke Mama"', () {
      final incoming = QuickCaptureParser.parse('Mama transfer uang ke saya 50 ribu').first;
      expect(incoming.type, TransactionType.income);
      expect(incoming.paymentMethod, WalletType.bank);

      final outgoing = QuickCaptureParser.parse('Saya transfer uang ke Mama 50 ribu').first;
      expect(outgoing.type, TransactionType.expense);
      expect(outgoing.paymentMethod, WalletType.bank);
    });
  });

  group('2. No Silent Expense Fallback & Ambiguous / Conflict Detection', () {
    test('Unknown direction phrases must trigger ambiguous confirmation instead of silent Expense', () {
      final unknownInputs = <String>[
        '50000',
        'Budi 50rb',
        'Transfer 250 ribu',
        'Uang 100 ribu',
        'Terima kasih 20 ribu',
        'Keluarga 500 ribu',
        'PayPal 50 USD',
        'Repair 100 ribu',
        'Chair 200 ribu',
        'AirPods 900 ribu',
        'Tugas 50 ribu',
        'Menggunakan dompet 50 ribu',
        'Pinjam uang 100 ribu',
        'Bayar utang 100 ribu',
        'Mama kasih uang ke adik 20 ribu',
      ];

      for (final input in unknownInputs) {
        final parsed = QuickCaptureParser.parse(input);
        expect(parsed.length, 1, reason: 'Input: $input');
        expect(parsed.first.isAmbiguous, isTrue, reason: 'Silent fallback occurred on: $input');
        expect(
          parsed.first.confidence,
          lessThan(ParsedItem.confidenceConfirmationThreshold),
          reason: 'Confidence should trigger gate on: $input',
        );
        expect(
          parsed.first.requiresDirectionConfirmation,
          isTrue,
          reason: 'Should require confirmation on: $input',
        );
      }
    });

    test('Conflicting Income and Expense cues must flag hasDirectionConflict and require confirmation', () {
      final conflictingInputs = <String>[
        'Dapat uang 50rb beli makan',
        'Gaji masuk bayar listrik 500rb',
        'Terima uang 100rb bayar kos',
      ];

      for (final input in conflictingInputs) {
        final parsed = QuickCaptureParser.parse(input);
        expect(parsed.length, 1, reason: 'Input: $input');
        expect(parsed.first.hasDirectionConflict, isTrue, reason: 'Input: $input');
        expect(parsed.first.isAmbiguous, isTrue, reason: 'Input: $input');
        expect(
          parsed.first.confidence,
          lessThan(ParsedItem.confidenceConfirmationThreshold),
          reason: 'Input: $input',
        );
        expect(parsed.first.requiresDirectionConfirmation, isTrue, reason: 'Input: $input');
      }
    });
  });

  group('3. Word Boundary Protections (Latin & Multilingual Unicode)', () {
    test('Prevents substring false positives across all mandatory cases', () {
      // keluarga != keluar
      final keluarga = QuickCaptureParser.parse('Kiriman dari keluarga 500 ribu').first;
      expect(keluarga.type, TransactionType.income);
      expect(keluarga.hasDirectionConflict, isFalse);
      expect(keluarga.categoryId, 'gift');
      final keluargaOnly = QuickCaptureParser.parse('Keluarga 500 ribu').first;
      expect(keluargaOnly.isAmbiguous, isTrue);

      // PayPal != pay
      final paypalIncome = QuickCaptureParser.parse('Received 50 USD via PayPal').first;
      expect(paypalIncome.type, TransactionType.income);
      expect(paypalIncome.hasDirectionConflict, isFalse);
      expect(paypalIncome.isAmbiguous, isFalse);
      expect(paypalIncome.paymentMethod, WalletType.ewallet);

      // repair, chair, AirPods != air (bills)
      for (final phrase in ['Beli repair kit 100 ribu', 'Beli chair 200 ribu', 'Beli AirPods 900 ribu']) {
        final item = QuickCaptureParser.parse(phrase).first;
        expect(item.type, TransactionType.expense, reason: phrase);
        expect(item.categoryId, isNot('bills'), reason: 'False bills match on: $phrase');
      }

      // tugas != gas (transport)
      final tugas = QuickCaptureParser.parse('Bayar print tugas 25 ribu').first;
      expect(tugas.type, TransactionType.expense);
      expect(tugas.categoryId, isNot('transport'));

      // menggunakan != guna (expense)
      final menggunakanIncome =
          QuickCaptureParser.parse('Terima gaji 5 juta menggunakan rekening bank').first;
      expect(menggunakanIncome.type, TransactionType.income);
      expect(menggunakanIncome.hasDirectionConflict, isFalse);
      expect(menggunakanIncome.isAmbiguous, isFalse);

      // terima kasih != terima (income)
      final terimaKasih = QuickCaptureParser.parse('Terima kasih atas bantuannya 20 ribu').first;
      expect(terimaKasih.isAmbiguous, isTrue);
      expect(terimaKasih.requiresDirectionConfirmation, isTrue);
    });
  });

  group('4. Confidence Gate & Hybrid AI Validator Alignment', () {
    test('QuickCaptureLocalValidator flags AI candidates below threshold 0.75 for confirmation', () async {
      const engine = HybridQuickCaptureEngine(
        aiProvider: _StubLowConfidenceAiProvider(0.68),
      );
      final res = await engine.parse('Budi 75 ribu');
      expect(res.usedRemoteAi, isTrue);
      expect(res.items.length, 1);
      expect(res.items.first.isAmbiguous, isTrue);
      expect(res.items.first.confidence, 0.68);
      expect(res.items.first.requiresDirectionConfirmation, isTrue);
    });
  });

  group('5. Widget & SQLite Persistence Confirmation Gate Tests', () {
    Future<void> openQuickCapture(
      WidgetTester tester,
      RinariState state, {
      DateTime Function()? nowProvider,
    }) async {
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
                    nowProvider: nowProvider,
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

    testWidgets('Device bug fix saves "Mama saya kasih uang tadi malam 20 ribu" as INCOME to Dana Wallet', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final tempDir = Directory.systemTemp.createTempSync('rinari_phase_a_bug_');
      addTearDown(() {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      });
      final dbFile = File('${tempDir.path}/phase_a_bug.sqlite');

      final db = RinariDatabase(NativeDatabase(dbFile));
      addTearDown(() async => await db.close());

      final state = RinariState(repositories: RinariRepositories.fromDatabase(db));
      await state.initialize();
      addTearDown(state.dispose);

      await state.addWallet(
        const Wallet(
          id: 'w_dana_idr',
          journalId: 'journal_default',
          name: 'Dana Wallet',
          type: WalletType.ewallet,
          balance: 100000,
          currency: 'IDR',
        ),
      );

      await openQuickCapture(
        tester,
        state,
        nowProvider: () => DateTime(2026, 6, 15, 14, 0),
      );
      await tester.enterText(
        find.byType(TextField),
        'Mama saya kasih uang tadi malam 20 ribu',
      );
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Pemasukan'), findsWidgets);
      expect(find.textContaining('Rp 20.000'), findsOneWidget);
      expect(find.textContaining('Perlu Konfirmasi Arah'), findsNothing);

      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();

      expect(state.transactions.length, 1);
      final saved = state.transactions.first;
      expect(saved.type, TransactionType.income);
      expect(saved.amount, 20000.0);
      expect(saved.walletId, 'w_dana_idr');
      expect(state.allWalletsGlobal.firstWhere((w) => w.id == 'w_dana_idr').balance, 120000.0);
    });

    testWidgets('Confidence Gate blocks saving ambiguous/conflicting inputs until user chooses type, and persists chosen type cleanly', (tester) async {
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

      await state.addWallet(
        const Wallet(
          id: 'w_dana_idr',
          journalId: 'journal_default',
          name: 'Dana Wallet',
          type: WalletType.ewallet,
          balance: 500000,
          currency: 'IDR',
        ),
      );

      await openQuickCapture(tester, state);
      await tester.enterText(find.byType(TextField), 'Budi 50rb');
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      // Must warn and refuse save while ambiguous/low-confidence
      expect(find.textContaining('Perlu Konfirmasi Arah'), findsOneWidget);
      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();

      expect(state.transactions, isEmpty);
      expect(state.allWalletsGlobal.first.balance, 500000.0);

      // User confirms as Pemasukan -> banner resolves and save succeeds as INCOME
      await tester.tap(find.text('Pemasukan'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Perlu Konfirmasi Arah'), findsNothing);
      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();

      expect(state.transactions.length, 1);
      expect(state.transactions.first.type, TransactionType.income);
      expect(state.transactions.first.amount, 50000.0);
      expect(state.allWalletsGlobal.first.balance, 550000.0);
    });

    testWidgets('User can flip transaction type on confirmed card before saving', (tester) async {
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

      await state.addWallet(
        const Wallet(
          id: 'w_cash_idr',
          journalId: 'journal_default',
          name: 'Kas Cash IDR',
          type: WalletType.cash,
          balance: 100000,
          currency: 'IDR',
        ),
      );

      await openQuickCapture(tester, state);
      await tester.enterText(find.byType(TextField), 'Kopi 18k');
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      // Switch Expense -> Income manually before saving
      await tester.tap(find.text('Ubah ke Pemasukan'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();

      expect(state.transactions.length, 1);
      expect(state.transactions.first.type, TransactionType.income);
      expect(state.transactions.first.amount, 18000.0);
      expect(state.allWalletsGlobal.first.balance, 118000.0);
    });
  });
}
