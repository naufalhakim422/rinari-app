import 'dart:async';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rinari_app/core/database/rinari_database.dart';
import 'package:rinari_app/core/repositories/rinari_repositories.dart';
import 'package:rinari_app/core/services/preferences_service.dart';
import 'package:rinari_app/core/state/rinari_state.dart';
import 'package:rinari_app/features/profile/settings_screen.dart';
import 'package:rinari_app/features/wallets/add_wallet_sheet.dart';

class _ControlledPreferencesService extends PreferencesService {
  Completer<void>? pendingCurrencySave;
  bool shouldFailCurrencySave = false;
  int setCurrencyCalls = 0;

  @override
  Future<void> setCurrency(String currency) async {
    setCurrencyCalls++;
    if (pendingCurrencySave != null) {
      await pendingCurrencySave!.future;
    }
    if (shouldFailCurrencySave) {
      throw StateError('SIMULATED_PREFS_WRITE_ERROR');
    }
    return super.setCurrency(currency);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Step 3.5.6.17 — Currency Preference Persistence & Multi-Currency Integrity', () {
    test('1-4 & 6-7. Selecting MYR and JPY persists across RinariState restarts without altering existing wallets/transactions', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      // Session 1: Create IDR wallet and transaction, then select MYR
      final state1 = RinariState(repositories: RinariRepositories.fromDatabase(db));
      await state1.initialize();

      const oldWallet = Wallet(
        id: 'w_old_idr',
        journalId: 'journal_default',
        name: 'Dompet IDR Lama',
        type: WalletType.cash,
        balance: 500000,
        currency: 'IDR',
      );
      await state1.addWallet(oldWallet);

      final oldTx = TransactionItem(
        id: 'tx_old_idr',
        description: 'Belanja Awal',
        amount: 75000,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: 'w_old_idr',
        journalId: 'journal_default',
        timestamp: DateTime.now().toUtc().subtract(const Duration(minutes: 5)),
      );
      await state1.addTransaction(oldTx);

      // Select MYR
      await state1.setCurrency('MYR (RM)');
      expect(state1.currency, 'MYR (RM)');
      expect(state1.currencyCode, 'MYR');
      expect(state1.defaultNewWalletCurrency, 'MYR');

      // Verify SharedPreferences stored MYR
      final sp = await SharedPreferences.getInstance();
      expect(sp.getString('rinari_pref_currency'), 'MYR (RM)');

      // Existing wallet & transaction remain IDR and balance unchanged
      expect(state1.wallets.firstWhere((w) => w.id == 'w_old_idr').currency, 'IDR');
      expect(state1.wallets.firstWhere((w) => w.id == 'w_old_idr').balance, 425000.0);
      expect(state1.activeJournalCurrency, 'IDR');
      expect(state1.transactions.firstWhere((t) => t.id == 'tx_old_idr').amount, 75000.0);

      state1.dispose();

      // Session 2: New RinariState instance reloads MYR from SharedPreferences
      final state2 = RinariState(repositories: RinariRepositories.fromDatabase(db));
      await state2.initialize();

      expect(state2.currency, 'MYR (RM)');
      expect(state2.currencyCode, 'MYR');
      expect(state2.wallets.firstWhere((w) => w.id == 'w_old_idr').currency, 'IDR');
      expect(state2.wallets.firstWhere((w) => w.id == 'w_old_idr').balance, 425000.0);
      expect(state2.activeJournalCurrency, 'IDR');

      // Switch to JPY and verify persistence across another restart
      await state2.setCurrency('JPY (¥)');
      expect(state2.currencyCode, 'JPY');
      expect(sp.getString('rinari_pref_currency'), 'JPY (¥)');
      state2.dispose();

      final state3 = RinariState(repositories: RinariRepositories.fromDatabase(db));
      await state3.initialize();
      addTearDown(state3.dispose);

      expect(state3.currency, 'JPY (¥)');
      expect(state3.currencyCode, 'JPY');
      expect(state3.wallets.firstWhere((w) => w.id == 'w_old_idr').currency, 'IDR');
    });

    test('8. Persistence failure does not alter state currency or emit false success', () async {
      final controlledPrefs = _ControlledPreferencesService()..shouldFailCurrencySave = true;
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final state = RinariState(
        preferencesService: controlledPrefs,
        repositories: RinariRepositories.fromDatabase(db),
      );
      await state.initialize();
      addTearDown(state.dispose);

      int notifyCount = 0;
      state.addListener(() => notifyCount++);

      expect(state.currencyCode, 'IDR');

      await expectLater(
        () => state.setCurrency('MYR (RM)'),
        throwsA(isA<StateError>()),
      );

      expect(state.currency, 'IDR (Rp)');
      expect(state.currencyCode, 'IDR');
      expect(notifyCount, 0);
    });

    test('9. Sequential/repeated currency changes remain consistent without race condition', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final state = RinariState(repositories: RinariRepositories.fromDatabase(db));
      await state.initialize();
      addTearDown(state.dispose);

      await state.setCurrency('MYR (RM)');
      await state.setCurrency('JPY (¥)');
      await state.setCurrency('SGD (S\$)');

      expect(state.currency, 'SGD (S\$)');
      expect(state.currencyCode, 'SGD');
      final sp = await SharedPreferences.getInstance();
      expect(sp.getString('rinari_pref_currency'), 'SGD (S\$)');
    });
  });

  group('Step 3.5.6.17 — SettingsScreen & AddWalletSheet Widget Tests', () {
    testWidgets('5 & 9. Settings picker awaits save, blocks double-tap, shows confirmation, and AddWalletSheet picks new default', (tester) async {
      final controlledPrefs = _ControlledPreferencesService();
      final completer = Completer<void>();
      controlledPrefs.pendingCurrencySave = completer;

      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final state = RinariState(
        preferencesService: controlledPrefs,
        repositories: RinariRepositories.fromDatabase(db),
      );
      await state.initialize();
      addTearDown(state.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: SettingsScreen(state: state),
        ),
      );
      await tester.pumpAndSettle();

      // Verify updated label
      expect(find.text('Mata Uang Default Dompet Baru'), findsOneWidget);

      // Open currency picker
      await tester.tap(find.text('Mata Uang Default Dompet Baru'));
      await tester.pumpAndSettle();

      // Tap MYR (RM) -> enters saving state, blocks second tap
      await tester.tap(find.text('MYR (RM)'));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.text('JPY (¥)'));
      await tester.pump();
      expect(controlledPrefs.setCurrencyCalls, 1);

      // Complete save -> picker closes, SnackBar confirmation appears, subtitle updates
      completer.complete();
      await tester.pumpAndSettle();

      expect(find.text('Ringgit Malaysia'), findsNothing);
      expect(find.textContaining('MYR (RM)'), findsWidgets);
      expect(find.textContaining('dompet yang dibuat berikutnya'), findsOneWidget);
      expect(state.currencyCode, 'MYR');

      // Verify AddWalletSheet picks MYR automatically
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: AddWalletSheet(state: state)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('MYR'), findsOneWidget);
      expect(find.text('MYR '), findsOneWidget);
    });

    testWidgets('8. Settings picker keeps sheet open and shows error SnackBar when SharedPreferences fails', (tester) async {
      final controlledPrefs = _ControlledPreferencesService()..shouldFailCurrencySave = true;
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final state = RinariState(
        preferencesService: controlledPrefs,
        repositories: RinariRepositories.fromDatabase(db),
      );
      await state.initialize();
      addTearDown(state.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: SettingsScreen(state: state),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mata Uang Default Dompet Baru'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('JPY (¥)'));
      await tester.pumpAndSettle();

      // Picker remains open, error shown, state still IDR
      expect(find.text('Japanese Yen'), findsOneWidget);
      expect(find.textContaining('Gagal menyimpan mata uang default'), findsOneWidget);
      expect(state.currencyCode, 'IDR');
    });
  });
}
