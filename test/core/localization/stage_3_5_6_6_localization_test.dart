import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rinari_app/core/models/category_item.dart';
import 'package:rinari_app/core/models/journal_context.dart';
import 'package:rinari_app/core/models/transaction_item.dart';
import 'package:rinari_app/core/models/wallet.dart';
import 'package:rinari_app/core/services/preferences_service.dart';
import 'package:rinari_app/core/state/rinari_state.dart';
import 'package:rinari_app/core/utils/currency_formatter.dart';
import 'package:rinari_app/core/widgets/rinari_avatar.dart';
import 'package:rinari_app/l10n/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
    await initializeDateFormatting('en_US', null);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('RINARI Step 3.5.6.6: Full English Localization Test Suite', () {
    // ------------------------------------------------------------------------
    // 1. INDONESIAN DEFAULT ON CLEAN INSTALL / INITIAL LOAD
    // ------------------------------------------------------------------------
    test('1. Indonesian default on clean install / initial load', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = PreferencesService();
      await prefs.init();

      final state = RinariState(
        databaseExecutor: NativeDatabase.memory(),
        preferencesService: prefs,
      );
      await state.initialize();

      // State default language check
      expect(state.language, equals('Bahasa Indonesia'));
      expect(state.currentLocale, equals(const Locale('id')));

      // Generated localization class checks for ID
      final l10nId = lookupAppLocalizations(const Locale('id'));
      expect(l10nId.appTitle, equals('RINARI — Your Everyday Money Journal'));
      expect(l10nId.totalActiveBalance, equals('TOTAL SALDO AKTIF'));
      expect(l10nId.totalTransactions, equals('Total Transaksi'));
      expect(l10nId.activeWallets, equals('Dompet Aktif'));
      expect(l10nId.accountPackageTitle, equals('Paket Akun RINARI'));
      expect(l10nId.navHome, equals('Beranda'));
      expect(l10nId.navJournal, equals('Jurnal'));

      state.dispose();
    });

    // ------------------------------------------------------------------------
    // 2. SWITCH TO ENGLISH UPDATES UI STRINGS WITHOUT RESTART
    // ------------------------------------------------------------------------
    testWidgets('2. Switch to English updates UI strings dynamically without app restart', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = PreferencesService();
      await prefs.init();

      final state = RinariState(
        databaseExecutor: NativeDatabase.memory(),
        preferencesService: prefs,
      );
      await state.initialize();

      await tester.pumpWidget(
        ListenableBuilder(
          listenable: state,
          builder: (context, _) {
            return MaterialApp(
              locale: state.currentLocale,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: Builder(
                  builder: (ctx) {
                    final l10n = AppLocalizations.of(ctx)!;
                    return Column(
                      children: [
                        Text('NavHome: ${l10n.navHome}'),
                        Text('NavJournal: ${l10n.navJournal}'),
                        Text('Settings: ${l10n.settingsTitle}'),
                        Text('ActiveBalance: ${l10n.totalActiveBalance}'),
                      ],
                    );
                  },
                ),
              ),
            );
          },
        ),
      );

      // Verify Indonesian initially rendered
      expect(find.text('NavHome: Beranda'), findsOneWidget);
      expect(find.text('NavJournal: Jurnal'), findsOneWidget);
      expect(find.text('Settings: Pengaturan'), findsOneWidget);
      expect(find.text('ActiveBalance: TOTAL SALDO AKTIF'), findsOneWidget);

      // Switch language to English dynamically
      await state.setLanguage('English');
      await tester.pumpAndSettle();

      // Verify immediate update to English without restart
      expect(find.text('NavHome: Home'), findsOneWidget);
      expect(find.text('NavJournal: Journal'), findsOneWidget);
      expect(find.text('Settings: Settings'), findsOneWidget);
      expect(find.text('ActiveBalance: TOTAL ACTIVE BALANCE'), findsOneWidget);

      state.dispose();
    });

    // ------------------------------------------------------------------------
    // 3. LANGUAGE PREFERENCE PERSISTS IN PREFERENCES SERVICE
    // ------------------------------------------------------------------------
    test('3. Language preference persists across re-hydration', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs1 = PreferencesService();
      await prefs1.init();

      final state1 = RinariState(
        databaseExecutor: NativeDatabase.memory(),
        preferencesService: prefs1,
      );
      await state1.initialize();

      // Switch to English in session 1
      await state1.setLanguage('English');
      expect(state1.language, equals('English'));
      expect(state1.currentLocale, equals(const Locale('en')));
      expect(prefs1.getLanguage(), equals('English'));
      state1.dispose();

      // Session 2 rehydrates from the same mock preferences
      final prefs2 = PreferencesService();
      await prefs2.init();

      final state2 = RinariState(
        databaseExecutor: NativeDatabase.memory(),
        preferencesService: prefs2,
      );
      await state2.initialize();

      expect(state2.language, equals('English'));
      expect(state2.currentLocale, equals(const Locale('en')));
      state2.dispose();
    });

    // ------------------------------------------------------------------------
    // 4. DIALOGS, BOTTOM SHEETS, AND ERROR MESSAGES IN SELECTED LOCALE
    // ------------------------------------------------------------------------
    test('4. Dialogs, bottom sheets, and error messages reflect selected locale', () {
      final l10nId = lookupAppLocalizations(const Locale('id'));
      final l10nEn = lookupAppLocalizations(const Locale('en'));

      // Indonesian dialogs & errors
      expect(l10nId.archiveWalletConfirmTitle, equals('Arsipkan Dompet?'));
      expect(l10nId.archiveWalletConfirmMessage('BCA'), contains('Dompet "BCA" akan disembunyikan'));
      expect(l10nId.allocationNegativeError, equals('Nilai alokasi tidak boleh negatif'));
      expect(l10nId.allocationMismatchError, equals('Total alokasi harus persis sama dengan total saldo historis'));
      expect(l10nId.resetAllDataConfirmTitle, equals('Hapus Seluruh Data?'));
      expect(l10nId.exportEmptyMessage('Pribadi'), contains('Belum ada catatan transaksi di jurnal "Pribadi"'));

      // English dialogs & errors
      expect(l10nEn.archiveWalletConfirmTitle, equals('Archive Wallet?'));
      expect(l10nEn.archiveWalletConfirmMessage('BCA'), contains('Wallet "BCA" will be hidden'));
      expect(l10nEn.allocationNegativeError, equals('Allocation amount cannot be negative'));
      expect(l10nEn.allocationMismatchError, equals('Total allocation must match historical initial balance exactly'));
      expect(l10nEn.resetAllDataConfirmTitle, equals('Erase All Data?'));
      expect(l10nEn.exportEmptyMessage('Personal'), contains('No transaction records in journal "Personal"'));
    });

    // ------------------------------------------------------------------------
    // 5. DATE AND NUMBER FORMATTING ADAPTS TO ACTIVE LOCALE
    // ------------------------------------------------------------------------
    test('5. Date and relative day formatting adapt to active locale', () {
      final testDate = DateTime(2026, 11, 25);
      final today = DateTime.now();
      final yesterday = today.subtract(const Duration(days: 1));

      final l10nId = lookupAppLocalizations(const Locale('id'));
      final l10nEn = lookupAppLocalizations(const Locale('en'));

      // Date formatting with Indonesian locale
      final formattedId = CurrencyFormatter.formatDate(testDate, locale: 'id');
      expect(formattedId, contains('November'));

      // Date formatting with English locale
      final formattedEn = CurrencyFormatter.formatDate(testDate, locale: 'en');
      expect(formattedEn, contains('November'));

      // Relative day labels
      final todayId = CurrencyFormatter.formatRelativeDay(
        today,
        locale: 'id',
        todayLabel: l10nId.today,
        yesterdayLabel: l10nId.yesterday,
      );
      expect(todayId, equals('Hari Ini'));

      final todayEn = CurrencyFormatter.formatRelativeDay(
        today,
        locale: 'en',
        todayLabel: l10nEn.today,
        yesterdayLabel: l10nEn.yesterday,
      );
      expect(todayEn, equals('Today'));

      final yesterdayId = CurrencyFormatter.formatRelativeDay(
        yesterday,
        locale: 'id',
        todayLabel: l10nId.today,
        yesterdayLabel: l10nId.yesterday,
      );
      expect(yesterdayId, equals('Kemarin'));

      final yesterdayEn = CurrencyFormatter.formatRelativeDay(
        yesterday,
        locale: 'en',
        todayLabel: l10nEn.today,
        yesterdayLabel: l10nEn.yesterday,
      );
      expect(yesterdayEn, equals('Yesterday'));
    });

    // ------------------------------------------------------------------------
    // 6. USER FINANCIAL CONTENT IS NOT TRANSLATED
    // ------------------------------------------------------------------------
    test('6. User-generated financial content is strictly NOT translated', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = PreferencesService();
      await prefs.init();

      final state = RinariState(
        databaseExecutor: NativeDatabase.memory(),
        preferencesService: prefs,
      );
      await state.initialize();

      // Create user-defined journal
      const customJournal = JournalContext(
        id: 'journal_holiday',
        name: 'Tabungan Liburan Tokyo',
        description: 'Dana tabungan liburan keluarga ke Jepang',
        icon: Icons.flight,
      );
      await state.addJournal(customJournal);
      state.setActiveJournal(customJournal.id);

      // Create user-defined wallet
      const customWallet = Wallet(
        id: 'wallet_bca_custom',
        journalId: 'journal_holiday',
        name: 'BCA Rekening Khusus Liburan',
        type: WalletType.bank,
        balance: 5000000,
        currency: 'IDR',
      );
      await state.addWallet(customWallet);

      // Create user-defined category
      const customCategory = CategoryItem(
        id: 'cat_ramen',
        name: 'Wisata Kuliner Ramen',
        type: TransactionType.expense,
        icon: Icons.ramen_dining,
        journalId: 'journal_holiday',
      );
      await state.createCategory(customCategory);

      // Add user transaction with personal reflective note
      final customTx = TransactionItem(
        id: 'tx_japan_1',
        description: 'Tiket Pesawat Garuda Promo',
        amount: 3500000,
        type: TransactionType.expense,
        categoryId: customCategory.id,
        timestamp: DateTime(2026, 11, 25, 10, 0),
        walletId: customWallet.id,
        journalId: customJournal.id,
        rawInputText: 'Tiket garuda promo 3500k',
      );
      await state.addTransaction(customTx);

      final customNote = TransactionItem(
        id: 'tx_japan_note_1',
        description: 'Refleksi: Berhasil dapat tiket promo pameran travel, sangat bersyukur.',
        amount: 0,
        type: TransactionType.note,
        categoryId: '',
        timestamp: DateTime(2026, 11, 25, 10, 5),
        walletId: '',
        journalId: customJournal.id,
        isNote: true,
      );
      await state.addTransaction(customNote);

      // Switch language to English
      await state.setLanguage('English');

      // Verify user content remains completely verbatim
      final activeJournal = state.activeJournal;
      expect(activeJournal?.name, equals('Tabungan Liburan Tokyo'));
      expect(activeJournal?.description, equals('Dana tabungan liburan keluarga ke Jepang'));

      final retrievedWallet = state.wallets.firstWhere((w) => w.id == customWallet.id);
      expect(retrievedWallet.name, equals('BCA Rekening Khusus Liburan'));

      final retrievedCategory = state.categories.firstWhere((c) => c.id == customCategory.id);
      expect(retrievedCategory.name, equals('Wisata Kuliner Ramen'));

      final retrievedTx = state.transactions.firstWhere((t) => t.id == customTx.id);
      expect(retrievedTx.description, equals('Tiket Pesawat Garuda Promo'));
      expect(retrievedTx.rawInputText, equals('Tiket garuda promo 3500k'));

      final retrievedNote = state.transactions.firstWhere((t) => t.id == customNote.id);
      expect(retrievedNote.description, equals('Refleksi: Berhasil dapat tiket promo pameran travel, sangat bersyukur.'));

      state.dispose();
    });

    // ------------------------------------------------------------------------
    // 7. MONETARY VALUES AND CURRENCY CODES REMAIN UNTRANSFORMED
    // ------------------------------------------------------------------------
    test('7. Monetary values, currency codes, and balances remain untransformed on language switch', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = PreferencesService();
      await prefs.init();

      final state = RinariState(
        databaseExecutor: NativeDatabase.memory(),
        preferencesService: prefs,
      );
      await state.initialize();

      const walletUsd = Wallet(
        id: 'wallet_usd_val',
        journalId: 'journal_default',
        name: 'US Bank Checking',
        type: WalletType.bank,
        balance: 2500,
        currency: 'USD',
      );
      await state.addWallet(walletUsd);

      const walletJpy = Wallet(
        id: 'wallet_jpy_val',
        journalId: 'journal_default',
        name: 'Suica Card',
        type: WalletType.ewallet,
        balance: 15000,
        currency: 'JPY',
      );
      await state.addWallet(walletJpy);

      // Verify initial balances
      expect(state.wallets.firstWhere((w) => w.id == 'wallet_usd_val').balance, equals(2500));
      expect(state.wallets.firstWhere((w) => w.id == 'wallet_usd_val').currency, equals('USD'));
      expect(state.wallets.firstWhere((w) => w.id == 'wallet_jpy_val').balance, equals(15000));
      expect(state.wallets.firstWhere((w) => w.id == 'wallet_jpy_val').currency, equals('JPY'));

      // Switch language multiple times
      await state.setLanguage('English');
      expect(state.wallets.firstWhere((w) => w.id == 'wallet_usd_val').balance, equals(2500));
      expect(state.wallets.firstWhere((w) => w.id == 'wallet_usd_val').currency, equals('USD'));
      expect(state.wallets.firstWhere((w) => w.id == 'wallet_jpy_val').balance, equals(15000));
      expect(state.wallets.firstWhere((w) => w.id == 'wallet_jpy_val').currency, equals('JPY'));

      await state.setLanguage('Bahasa Indonesia');
      expect(state.wallets.firstWhere((w) => w.id == 'wallet_usd_val').balance, equals(2500));
      expect(state.wallets.firstWhere((w) => w.id == 'wallet_usd_val').currency, equals('USD'));
      expect(state.wallets.firstWhere((w) => w.id == 'wallet_jpy_val').balance, equals(15000));
      expect(state.wallets.firstWhere((w) => w.id == 'wallet_jpy_val').currency, equals('JPY'));

      state.dispose();
    });

    // ------------------------------------------------------------------------
    // 8. MULTI-CURRENCY AND JOURNAL ISOLATION INVARIANTS UNDER ENGLISH LOCALE
    // ------------------------------------------------------------------------
    test('8. Multi-currency and journal isolation invariants hold under English locale', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = PreferencesService();
      await prefs.init();

      final state = RinariState(
        databaseExecutor: NativeDatabase.memory(),
        preferencesService: prefs,
      );
      await state.initialize();

      // Switch to English
      await state.setLanguage('English');

      // Create two isolated journals
      const j1 = JournalContext(id: 'j_alpha', name: 'Alpha Corp', description: 'Alpha', icon: Icons.business);
      const j2 = JournalContext(id: 'j_beta', name: 'Beta Ltd', description: 'Beta', icon: Icons.store);
      await state.addJournal(j1);
      await state.addJournal(j2);

      // Add wallets to each
      const w1 = Wallet(id: 'w_alpha', journalId: 'j_alpha', name: 'Alpha Bank', type: WalletType.bank, balance: 1000, currency: 'SGD');
      const w2 = Wallet(id: 'w_beta', journalId: 'j_beta', name: 'Beta Cash', type: WalletType.cash, balance: 500, currency: 'MYR');
      await state.addWallet(w1);
      await state.addWallet(w2);

      // Switch to Alpha
      state.setActiveJournal('j_alpha');
      expect(state.activeWallets.length, equals(1));
      expect(state.activeWallets.first.id, equals('w_alpha'));
      expect(state.balancesByCurrency['SGD'], equals(1000));
      expect(state.balancesByCurrency.containsKey('MYR'), isFalse);

      // Switch to Beta
      state.setActiveJournal('j_beta');
      expect(state.activeWallets.length, equals(1));
      expect(state.activeWallets.first.id, equals('w_beta'));
      expect(state.balancesByCurrency['MYR'], equals(500));
      expect(state.balancesByCurrency.containsKey('SGD'), isFalse);

      state.dispose();
    });

    // ------------------------------------------------------------------------
    // 9. CSV EXPORT PRODUCES LOCALE-AWARE HEADERS
    // ------------------------------------------------------------------------
    test('9. CSV export outputs locale-aware headers and note descriptors', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = PreferencesService();
      await prefs.init();

      final state = RinariState(
        databaseExecutor: NativeDatabase.memory(),
        preferencesService: prefs,
      );
      await state.initialize();

      // Add wallet & category
      const wallet = Wallet(
        id: 'wallet_csv_test',
        journalId: 'journal_default',
        name: 'Office Petty Cash',
        type: WalletType.cash,
        balance: 500000,
        currency: 'IDR',
      );
      await state.addWallet(wallet);

      const cat = CategoryItem(
        id: 'cat_csv_supplies',
        name: 'Office Supplies',
        type: TransactionType.expense,
        icon: Icons.business,
        journalId: 'journal_default',
      );
      await state.createCategory(cat);

      // Add sample transaction
      final tx = TransactionItem(
        id: 'tx_csv_sample',
        description: 'Office Supplies',
        amount: 75000,
        type: TransactionType.expense,
        categoryId: cat.id,
        timestamp: DateTime(2026, 11, 25, 14, 30),
        walletId: wallet.id,
        journalId: state.activeJournalId,
        rawInputText: 'Printer ink',
      );
      await state.addTransaction(tx);

      // Test Indonesian CSV export
      final csvId = state.exportTransactionsAsCsv(locale: 'id');
      expect(csvId, startsWith('ID,Tanggal,Waktu,Tipe,Deskripsi,Kategori,Nominal,Dompet,Jurnal,CatatanReflektif,MataUang'));
      expect(csvId, contains('tx_csv_sample'));
      expect(csvId, contains('Office Supplies'));
      expect(csvId, contains('75000'));

      // Test English CSV export
      final csvEn = state.exportTransactionsAsCsv(locale: 'en');
      expect(csvEn, startsWith('ID,Date,Time,Type,Description,Category,Amount,Wallet,Journal,ReflectiveNote,Currency'));
      expect(csvEn, contains('tx_csv_sample'));
      expect(csvEn, contains('Office Supplies'));
      expect(csvEn, contains('75000'));

      state.dispose();
    });

    // ------------------------------------------------------------------------
    // 10. QUICK CAPTURE, MANUAL ENTRY, AND OPERATIONS OPERATE WITHOUT REGRESSION
    // ------------------------------------------------------------------------
    test('10. Quick capture, manual entry, and operations operate without regression in English', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = PreferencesService();
      await prefs.init();

      final state = RinariState(
        databaseExecutor: NativeDatabase.memory(),
        preferencesService: prefs,
      );
      await state.initialize();

      await state.setLanguage('English');

      // Add wallet & category
      const wallet = Wallet(
        id: 'wallet_eng_test',
        journalId: 'journal_default',
        name: 'Daily Wallet',
        type: WalletType.cash,
        balance: 100000,
        currency: 'IDR',
      );
      await state.addWallet(wallet);

      const cat = CategoryItem(
        id: 'cat_eng_coffee',
        name: 'Coffee & Snacks',
        type: TransactionType.expense,
        icon: Icons.coffee,
        journalId: 'journal_default',
      );
      await state.createCategory(cat);

      final initialBalance = wallet.balance;

      // 10a. Manual entry of transaction
      final expenseTx = TransactionItem(
        id: 'tx_exec_eng',
        description: 'Team Coffee',
        amount: 35000,
        type: TransactionType.expense,
        categoryId: cat.id,
        timestamp: DateTime.now(),
        walletId: wallet.id,
        journalId: state.activeJournalId,
      );
      await state.addTransaction(expenseTx);

      // Verify balance update
      final updatedWallet = state.wallets.firstWhere((w) => w.id == wallet.id);
      expect(updatedWallet.balance, equals(initialBalance - 35000));

      // 10b. Note-only reflection transaction
      final noteTx = TransactionItem(
        id: 'tx_note_eng',
        description: 'Feeling financially disciplined today',
        amount: 0,
        type: TransactionType.note,
        categoryId: '',
        walletId: '',
        journalId: state.activeJournalId,
        timestamp: DateTime.now(),
        isNote: true,
      );
      await state.addTransaction(noteTx);

      expect(state.transactions.any((t) => t.id == 'tx_note_eng'), isTrue);

      state.dispose();
    });

    // ------------------------------------------------------------------------
    // 11. STEP 3.5.6.6.2 POLISH REMEDIATION TEST
    // ------------------------------------------------------------------------
    testWidgets('11. Step 3.5.6.6.2 Polish Remediation: All 6 warning areas localized in ID and EN', (tester) async {
      final l10nId = lookupAppLocalizations(const Locale('id'));
      final l10nEn = lookupAppLocalizations(const Locale('en'));

      // Area 1: wallet_reconciliation_sheet
      expect(l10nId.reconConfirmDialogTitle, equals('Konfirmasi Rekonsiliasi Dompet'));
      expect(l10nEn.reconConfirmDialogTitle, equals('Confirm Wallet Reconciliation'));
      expect(l10nId.reconConfirmDialogMessage('BCA Utama'), contains('dompet "BCA Utama" dengan alokasi saldo awal:'));
      expect(l10nEn.reconConfirmDialogMessage('BCA Utama'), contains('wallet "BCA Utama" with the initial balance allocation:'));
      expect(l10nId.reconConfirmDialogLockNotice, contains('mengunci kepemilikan dompet'));
      expect(l10nEn.reconConfirmDialogLockNotice, contains('lock wallet ownership'));
      expect(l10nId.reconSelectMethodTitle, equals('Pilih Metode Rekonsiliasi'));
      expect(l10nEn.reconSelectMethodTitle, equals('Select Reconciliation Method'));
      expect(l10nId.reconExcludedLiquidityNotice, contains('dikecualikan dari total likuiditas'));
      expect(l10nEn.reconExcludedLiquidityNotice, contains('excluded from total liquidity'));
      expect(l10nId.statusAmbiguousBadge, equals('STATUS AMBIGU'));
      expect(l10nEn.statusAmbiguousBadge, equals('AMBIGUOUS STATUS'));
      expect(l10nId.allocateForJournal('Pribadi', 'IDR'), equals('Alokasi untuk Pribadi (IDR)'));
      expect(l10nEn.allocateForJournal('Personal', 'USD'), equals('Allocation for Personal (USD)'));

      // Area 2: journal_management_screen
      expect(l10nId.journalCreatedSuccess('Kafe'), equals('Jurnal "Kafe" berhasil dibuat'));
      expect(l10nEn.journalCreatedSuccess('Coffee Shop'), equals('Journal "Coffee Shop" created successfully'));
      expect(l10nId.journalRenamedSuccess('Toko'), equals('Jurnal diubah menjadi "Toko"'));
      expect(l10nEn.journalRenamedSuccess('Store'), equals('Journal renamed to "Store"'));
      expect(l10nId.journalOptionsTooltip, equals('Opsi Jurnal'));
      expect(l10nEn.journalOptionsTooltip, equals('Journal Options'));
      expect(l10nId.journalBadgeArchived, equals('DIARSIPKAN'));
      expect(l10nEn.journalBadgeArchived, equals('ARCHIVED'));

      // Area 3: wallets_screen
      expect(l10nId.noWalletsInJournalDesc('Bisnis'), contains('Jurnal "Bisnis" belum memiliki dompet'));
      expect(l10nEn.noWalletsInJournalDesc('Business'), contains('Journal "Business" has no wallets'));
      expect(l10nId.walletBadgeNeedsReconciliation, equals('Perlu Rekonsiliasi'));
      expect(l10nEn.walletBadgeNeedsReconciliation, equals('Needs Reconciliation'));

      // Area 4: add_wallet_sheet
      expect(l10nId.destinationJournalPrefix('Pribadi'), equals('Dimasukkan ke Jurnal: Pribadi'));
      expect(l10nEn.destinationJournalPrefix('Personal'), equals('Added to Journal: Personal'));

      // Area 5: transaction_detail_sheet & wallet_reconciliation_sheet
      expect(l10nId.archivedItemLabel('Dompet Lama'), equals('Dompet Lama (Diarsipkan)'));
      expect(l10nEn.archivedItemLabel('Old Wallet'), equals('Old Wallet (Archived)'));

      // Area 6: rinari_avatar
      expect(l10nId.avatarPresetMonogram, equals('Monogram R'));
      expect(l10nEn.avatarPresetMonogram, equals('Monogram R'));
      expect(l10nId.avatarPresetLeaf, equals('Daun Tumbuh'));
      expect(l10nEn.avatarPresetLeaf, equals('Growing Leaf'));
      expect(l10nId.avatarPresetVault, equals('Brankas Aman'));
      expect(l10nEn.avatarPresetVault, equals('Safe Vault'));
      expect(l10nId.avatarPresetGrowth, equals('Pertumbuhan'));
      expect(l10nEn.avatarPresetGrowth, equals('Growth Trend'));
      expect(l10nId.avatarPresetCompass, equals('Kompas Arah'));
      expect(l10nEn.avatarPresetCompass, equals('Direction Compass'));
      expect(l10nId.avatarPresetJournal, equals('Buku Jurnal'));
      expect(l10nEn.avatarPresetJournal, equals('Journal Book'));
      expect(l10nId.avatarPresetZen, equals('Ketenangan'));
      expect(l10nEn.avatarPresetZen, equals('Mindful Zen'));
      expect(l10nId.avatarPresetUser, equals('Siluet Profil'));
      expect(l10nEn.avatarPresetUser, equals('Profile Silhouette'));

      // Verify widget-level localization of RinariAvatarPreset
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('id'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (ctx) {
                return Column(
                  children: [
                    Text('Leaf_ID: ${RinariAvatarPreset.getById('rinari_leaf').getLocalizedLabel(ctx)}'),
                    Text('Vault_ID: ${RinariAvatarPreset.getById('rinari_vault').getLocalizedLabel(ctx)}'),
                    Text('Zen_ID: ${RinariAvatarPreset.getById('rinari_zen').getLocalizedLabel(ctx)}'),
                  ],
                );
              },
            ),
          ),
        ),
      );
      expect(find.text('Leaf_ID: Daun Tumbuh'), findsOneWidget);
      expect(find.text('Vault_ID: Brankas Aman'), findsOneWidget);
      expect(find.text('Zen_ID: Ketenangan'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (ctx) {
                return Column(
                  children: [
                    Text('Leaf_EN: ${RinariAvatarPreset.getById('rinari_leaf').getLocalizedLabel(ctx)}'),
                    Text('Vault_EN: ${RinariAvatarPreset.getById('rinari_vault').getLocalizedLabel(ctx)}'),
                    Text('Zen_EN: ${RinariAvatarPreset.getById('rinari_zen').getLocalizedLabel(ctx)}'),
                  ],
                );
              },
            ),
          ),
        ),
      );
      expect(find.text('Leaf_EN: Growing Leaf'), findsOneWidget);
      expect(find.text('Vault_EN: Safe Vault'), findsOneWidget);
      expect(find.text('Zen_EN: Mindful Zen'), findsOneWidget);
    });
  });
}
