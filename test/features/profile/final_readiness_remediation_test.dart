import 'dart:io';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rinari_app/core/database/rinari_database.dart';
import 'package:rinari_app/core/repositories/rinari_repositories.dart';
import 'package:rinari_app/core/services/preferences_service.dart';
import 'package:rinari_app/core/state/rinari_state.dart';
import 'package:rinari_app/core/theme/rinari_theme.dart';
import 'package:rinari_app/features/profile/settings_screen.dart';

class _FailingPreferencesService extends PreferencesService {
  bool failTheme = false;
  bool failDateFormat = false;
  bool failLanguage = false;
  bool failProfile = false;

  @override
  Future<void> setThemeMode(ThemeMode mode) async {
    if (failTheme) {
      throw StateError('PREFERENCES_WRITE_FAILED: Simulated theme write error');
    }
    await super.setThemeMode(mode);
  }

  @override
  Future<void> setDateFormat(String format) async {
    if (failDateFormat) {
      throw StateError('PREFERENCES_WRITE_FAILED: Simulated date format write error');
    }
    await super.setDateFormat(format);
  }

  @override
  Future<void> setLanguage(String lang) async {
    if (failLanguage) {
      throw StateError('PREFERENCES_WRITE_FAILED: Simulated language write error');
    }
    await super.setLanguage(lang);
  }

  @override
  Future<void> saveProfilePreferences({
    required String name,
    required String avatar,
    String? photoPath,
  }) async {
    if (failProfile) {
      throw StateError('PREFERENCES_WRITE_FAILED: Simulated profile write error');
    }
    await super.saveProfilePreferences(
      name: name,
      avatar: avatar,
      photoPath: photoPath,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  group('A. P0 — resetAllData() Atomic SQLite & RAM/Prefs Consistency', () {
    test('1, 2 & 4. resetAllData wipes SQLite atomically, preserves non-financial prefs & survives restart', () async {
      SharedPreferences.setMockInitialValues({
        'external_onboarding_flag': true,
      });

      final tempDir = await Directory.systemTemp.createTemp('rinari_reset_disk_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });
      final dbFile = File('${tempDir.path}/reset_test.sqlite');

      final db1 = RinariDatabase(NativeDatabase(dbFile));
      var db1Closed = false;
      addTearDown(() async {
        if (!db1Closed) await db1.close();
      });

      final state1 = RinariState(repositories: RinariRepositories.fromDatabase(db1));
      await state1.initialize();

      // Set non-financial preferences that MUST survive financial reset
      await state1.setLanguage('English');
      await state1.setThemeMode(ThemeMode.dark);
      await state1.setDateFormat('dd MMM yyyy');
      await state1.setCurrency('SGD (S\$)');
      await state1.updateProfile(name: 'Naufal User', avatar: 'rinari_vault');

      // Seed custom journal, wallets, transactions, AND a system adjustment + reversal
      const jBiz = JournalContext(
        id: 'j_biz',
        name: 'Usaha',
        description: 'Bisnis',
        icon: Icons.store,
      );
      await state1.createJournal(jBiz);
      await state1.addWallet(
        const Wallet(
          id: 'w_biz_sgd',
          journalId: 'j_biz',
          name: 'SGD Bank',
          type: WalletType.bank,
          balance: 1000,
          currency: 'SGD',
        ),
      );
      final now = DateTime.now().toUtc().subtract(const Duration(minutes: 5));
      await state1.addTransaction(
        TransactionItem(
          id: 'tx_biz_1',
          description: 'Jual produk',
          amount: 250,
          type: TransactionType.income,
          categoryId: 'cat_j_biz_salary',
          walletId: 'w_biz_sgd',
          journalId: 'j_biz',
          timestamp: now,
        ),
      );

      // Seed a system adjustment + reversal + exchange rate directly via repo/db
      // to verify resetAllFinancialData handles immutable/self-FK rows cleanly.
      final repos1 = RinariRepositories.fromDatabase(db1);
      await repos1.transactions.createSystemAdjustment(
        id: 'tx_sys_adj_1',
        walletId: 'w_biz_sgd',
        journalId: 'j_biz',
        categoryId: 'cat_j_biz_other_income',
        type: TransactionType.income,
        amount: 100,
        currencyCode: 'SGD',
        timestamp: now,
        description: 'Penyesuaian Saldo Awal',
      );
      await repos1.transactions.createReversal(
        targetTransactionId: 'tx_sys_adj_1',
        reversalTransactionId: 'tx_sys_rev_1',
        timestamp: now.add(const Duration(seconds: 1)),
        description: 'Reversal Penyesuaian',
      );

      // Add system adjustment + reversal directly via repo to test self-FK + trigger purge
      await db1.transaction(() async {
        await db1.into(db1.exchangeRateEntries).insert(
              ExchangeRateEntriesCompanion(
                id: const Value('rate_test_1'),
                baseCurrency: const Value('SGD'),
                targetCurrency: const Value('IDR'),
                rateScaled: const Value(1200000000000),
                effectiveDate: Value(now.millisecondsSinceEpoch),
                createdAt: Value(now.millisecondsSinceEpoch),
              ),
            );
      });

      // Trigger full atomic reset
      await state1.resetAllData();

      // Immediate RAM consistency checks
      expect(state1.transactions, isEmpty);
      expect(state1.allWalletsGlobal, isEmpty);
      expect(state1.journals.length, 1);
      expect(state1.journals.first.id, 'journal_default');
      expect(state1.categories.length, 14);
      expect(state1.activeJournalId, 'journal_default');
      expect(state1.userName, 'Pengguna RINARI');
      expect(state1.userAvatar, 'rinari_monogram');

      // Non-financial preferences & external SharedPreferences keys preserved!
      expect(state1.language, 'English');
      expect(state1.themeMode, ThemeMode.dark);
      expect(state1.dateFormat, 'dd MMM yyyy');
      expect(state1.currency, 'SGD (S\$)');
      final sp = await SharedPreferences.getInstance();
      expect(sp.getBool('external_onboarding_flag'), isTrue);

      // Verify all 39 database triggers remain installed and FKs clean
      final trgCount = (await db1.customSelect(
        "SELECT count(*) AS cnt FROM sqlite_master WHERE type = 'trigger';",
      ).getSingle()).read<int>('cnt');
      expect(trgCount, 39);
      final txCountDb = (await db1.customSelect('SELECT count(*) AS cnt FROM transactions;').getSingle()).read<int>('cnt');
      final walletCountDb = (await db1.customSelect('SELECT count(*) AS cnt FROM wallets;').getSingle()).read<int>('cnt');
      final auditCountDb = (await db1.customSelect('SELECT count(*) AS cnt FROM audit_events;').getSingle()).read<int>('cnt');
      final rateCountDb = (await db1.customSelect('SELECT count(*) AS cnt FROM exchange_rates;').getSingle()).read<int>('cnt');
      expect(txCountDb, 0);
      expect(walletCountDb, 0);
      expect(auditCountDb, 0);
      expect(rateCountDb, 0);
      expect((await db1.customSelect('PRAGMA foreign_key_check;').get()), isEmpty);

      state1.dispose();
      await db1.close();
      db1Closed = true;

      // Restart from disk and verify ZERO ghost rows return
      final db2 = RinariDatabase(NativeDatabase(dbFile));
      addTearDown(() async => await db2.close());
      final state2 = RinariState(repositories: RinariRepositories.fromDatabase(db2));
      await state2.initialize();
      addTearDown(state2.dispose);

      expect(state2.transactions, isEmpty);
      expect(state2.allWalletsGlobal, isEmpty);
      expect(state2.journals.length, 1);
      expect(state2.journals.first.id, 'journal_default');
      expect(state2.categories.length, 14);
      expect(state2.language, 'English');
      expect(state2.themeMode, ThemeMode.dark);
      expect(state2.dateFormat, 'dd MMM yyyy');
      expect(state2.currency, 'SGD (S\$)');
      expect(state2.userName, 'Pengguna RINARI');
    });

    test('3. Failed mid-reset rolls back SQLite atomically and leaves RAM & prefs untouched', () async {
      SharedPreferences.setMockInitialValues({});
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final state = RinariState(repositories: RinariRepositories.fromDatabase(db));
      await state.initialize();
      addTearDown(state.dispose);

      await state.updateProfile(name: 'Owner Intact', avatar: 'rinari_leaf');
      await state.addWallet(
        const Wallet(
          id: 'w_intact',
          journalId: 'journal_default',
          name: 'Kas Intact',
          type: WalletType.cash,
          balance: 500000,
          currency: 'IDR',
        ),
      );
      await state.addTransaction(
        TransactionItem(
          id: 'tx_intact',
          description: 'Data aman',
          amount: 25000,
          type: TransactionType.expense,
          categoryId: 'food',
          walletId: 'w_intact',
          journalId: 'journal_default',
          timestamp: DateTime.now().toUtc().subtract(const Duration(minutes: 5)),
        ),
      );

      // Inject mid-transaction error after DELETE statements
      await expectLater(
        () => state.resetAllData(
          onBeforeDbResetCommit: () async {
            throw StateError('SIMULATED_RESET_ABORT');
          },
        ),
        throwsStateError,
      );

      // SQLite rollback MUST preserve every row and all triggers!
      expect(state.transactions.length, 1);
      expect(state.allWalletsGlobal.length, 1);
      expect(state.userName, 'Owner Intact');

      final txCountDb = (await db.customSelect('SELECT count(*) AS cnt FROM transactions;').getSingle()).read<int>('cnt');
      final walletCountDb = (await db.customSelect('SELECT count(*) AS cnt FROM wallets;').getSingle()).read<int>('cnt');
      final trgCount = (await db.customSelect(
        "SELECT count(*) AS cnt FROM sqlite_master WHERE type = 'trigger';",
      ).getSingle()).read<int>('cnt');
      expect(txCountDb, 1);
      expect(walletCountDb, 1);
      expect(trgCount, 39);
    });
  });

  group('B. P1 — Async Preference Persistence, Restart & Failure Handling', () {
    test('5, 6, 7 & 8. Theme, date format, language, and profile persist reliably across restart', () async {
      SharedPreferences.setMockInitialValues({});

      final db1 = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db1.close());
      final state1 = RinariState(repositories: RinariRepositories.fromDatabase(db1));
      await state1.initialize();
      addTearDown(state1.dispose);

      await state1.setThemeMode(ThemeMode.dark);
      await state1.setDateFormat('MM/dd/yyyy');
      await state1.setLanguage('English');
      await state1.updateProfile(
        name: 'Alya Pratama',
        avatar: 'rinari_compass',
        photoPath: '/tmp/alya.jpg',
      );

      // Restart simulation: new PreferencesService + RinariState reading from persisted SharedPreferences
      final db2 = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db2.close());
      final state2 = RinariState(repositories: RinariRepositories.fromDatabase(db2));
      await state2.initialize();
      addTearDown(state2.dispose);

      expect(state2.themeMode, ThemeMode.dark);
      expect(state2.dateFormat, 'MM/dd/yyyy');
      expect(state2.language, 'English');
      expect(state2.currentLocale, const Locale('en'));
      expect(state2.userName, 'Alya Pratama');
      expect(state2.userAvatar, 'rinari_compass');
      expect(state2.userPhotoPath, '/tmp/alya.jpg');
    });

    test('9a. Storage failure prevents stale RAM mutation for theme, date format, language, and profile', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = _FailingPreferencesService();
      await prefs.init();

      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());
      final state = RinariState(
        preferencesService: prefs,
        repositories: RinariRepositories.fromDatabase(db),
      );
      await state.initialize();
      addTearDown(state.dispose);

      prefs.failTheme = true;
      await expectLater(() => state.setThemeMode(ThemeMode.dark), throwsStateError);
      expect(state.themeMode, ThemeMode.system);

      prefs.failDateFormat = true;
      await expectLater(() => state.setDateFormat('MM/dd/yyyy'), throwsStateError);
      expect(state.dateFormat, 'dd/MM/yyyy');

      prefs.failLanguage = true;
      await expectLater(() => state.setLanguage('English'), throwsStateError);
      expect(state.language, 'Bahasa Indonesia');

      prefs.failProfile = true;
      await expectLater(
        () => state.updateProfile(name: 'Should Fail', avatar: 'rinari_zen'),
        throwsStateError,
      );
      expect(state.userName, 'Pengguna RINARI');
      expect(state.userAvatar, 'rinari_monogram');
    });

    testWidgets('9b. SettingsScreen shows error SnackBar and blocks silent success when persistence fails', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = _FailingPreferencesService();
      await prefs.init();

      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());
      final state = RinariState(
        preferencesService: prefs,
        repositories: RinariRepositories.fromDatabase(db),
      );
      await state.initialize();
      addTearDown(state.dispose);

      prefs.failTheme = true;

      await tester.pumpWidget(
        MaterialApp(
          theme: RinariTheme.lightTheme,
          home: Scaffold(
            body: SettingsScreen(state: state),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mode Tampilan'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Gelap (OLED Dark Mode)'));
      await tester.pumpAndSettle();

      expect(state.themeMode, ThemeMode.system);
      expect(find.textContaining('Gagal menyimpan mode tampilan'), findsOneWidget);
    });
  });
}
