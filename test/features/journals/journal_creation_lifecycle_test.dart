import 'dart:async';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rinari_app/core/database/rinari_database.dart';
import 'package:rinari_app/core/repositories/rinari_repositories.dart';
import 'package:rinari_app/core/state/rinari_state.dart';
import 'package:rinari_app/features/journals/journal_management_screen.dart';
import 'package:rinari_app/main.dart';

class _ControlledJournalRepository extends DriftJournalRepository {
  Completer<void>? pendingCreate;
  bool shouldFailCreate = false;
  int createCalls = 0;

  _ControlledJournalRepository(super.db);

  @override
  Future<void> createJournal(
    JournalContext journal, {
    int? colorValue,
    String? iconCode,
  }) async {
    createCalls++;
    if (pendingCreate != null) {
      await pendingCreate!.future;
    }
    if (shouldFailCreate) {
      throw StateError('SIMULATED_JOURNAL_DB_FAILURE');
    }
    return super.createJournal(
      journal,
      colorValue: colorValue,
      iconCode: iconCode,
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

  group('Step 3.5.6.18.2 — Journal Creation Persistence & Lifecycle Tests', () {
    test('1, 2, 5, 9, 10. Journal creation persists across restarts without altering existing journals, wallets, or transactions', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final state1 = RinariState(repositories: RinariRepositories.fromDatabase(db));
      await state1.initialize();

      // Seed existing wallet and transaction in default journal
      const existingWallet = Wallet(
        id: 'w_existing_idr',
        journalId: 'journal_default',
        name: 'Dompet Pribadi',
        type: WalletType.cash,
        balance: 500000,
        currency: 'IDR',
      );
      await state1.addWallet(existingWallet);

      final existingTx = TransactionItem(
        id: 'tx_existing_1',
        description: 'Makan Siang',
        amount: 35000,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: 'w_existing_idr',
        journalId: 'journal_default',
        timestamp: DateTime.now().toUtc().subtract(const Duration(minutes: 5)),
      );
      await state1.addTransaction(existingTx);

      // Create new journal
      const newJournal = JournalContext(
        id: 'j_warteg_new',
        name: 'Usaha Warteg',
        description: 'Pembukuan harian warteg',
        icon: Icons.book_outlined,
      );
      await state1.createJournal(newJournal);

      expect(state1.journals.any((j) => j.id == 'j_warteg_new'), isTrue);
      expect(state1.journals.any((j) => j.id == 'journal_default'), isTrue);
      expect(state1.activeJournalId, 'j_warteg_new');

      state1.dispose();

      // Re-initialize new state instance on the same DB
      final state2 = RinariState(repositories: RinariRepositories.fromDatabase(db));
      await state2.initialize();
      addTearDown(state2.dispose);

      expect(state2.journals.any((j) => j.id == 'j_warteg_new'), isTrue);
      expect(state2.journals.firstWhere((j) => j.id == 'j_warteg_new').name, 'Usaha Warteg');
      expect(state2.journals.any((j) => j.id == 'journal_default'), isTrue);

      // Existing wallet & transaction in journal_default remain completely intact
      state2.setActiveJournal('journal_default');
      expect(state2.wallets.firstWhere((w) => w.id == 'w_existing_idr').balance, 465000.0);
      expect(state2.transactions.any((t) => t.id == 'tx_existing_1'), isTrue);
    });

    test('3. Database failure during createJournal does not mutate journals or activeJournalId', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final controlledRepo = _ControlledJournalRepository(db)..shouldFailCreate = true;
      final state = RinariState(
        repositories: RinariRepositories(db: db, journals: controlledRepo),
      );
      await state.initialize();
      addTearDown(state.dispose);

      final initialCount = state.journals.length;
      final initialActiveId = state.activeJournalId;

      const failedJournal = JournalContext(
        id: 'j_fail_db',
        name: 'Jurnal Gagal',
        description: 'Harus rollback',
        icon: Icons.book_outlined,
      );

      await expectLater(
        () => state.createJournal(failedJournal),
        throwsA(isA<StateError>()),
      );

      expect(state.journals.length, initialCount);
      expect(state.journals.any((j) => j.id == 'j_fail_db'), isFalse);
      expect(state.activeJournalId, initialActiveId);
    });

    testWidgets('4, 6, 8. Full RinariApp -> JournalManagementScreen dialog saves cleanly without _dependents.isEmpty or duplicate writes', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final controlledRepo = _ControlledJournalRepository(db);
      final completer = Completer<void>();
      controlledRepo.pendingCreate = completer;

      final state = RinariState(
        repositories: RinariRepositories(db: db, journals: controlledRepo),
      );
      await state.initialize();
      addTearDown(state.dispose);

      await tester.pumpWidget(RinariApp(state: state));
      await tester.pumpAndSettle();

      // Open JournalManagementScreen via HomeScreen journal pill
      await tester.tap(find.textContaining('Jurnal:'));
      await tester.pumpAndSettle();
      expect(find.byType(JournalManagementScreen), findsOneWidget);

      // Open create journal dialog
      await tester.tap(find.text('Buat Jurnal Baru'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(0), 'Usaha Kopi');
      await tester.enterText(find.byType(TextField).at(1), 'Kas kedai kopi');

      // First tap starts saving
      await tester.tap(find.text('Buat Jurnal'));
      await tester.pump();

      // Loading indicator visible, second tap ignored
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byType(ElevatedButton).last);
      await tester.pump();
      expect(controlledRepo.createCalls, 1);

      // Finish DB write -> dialog closes smoothly, SnackBar shown, active journal updated
      completer.complete();
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Usaha Kopi'), findsWidgets);
      expect(find.textContaining('berhasil dibuat'), findsOneWidget);
      expect(state.journals.where((j) => j.name == 'Usaha Kopi').length, 1);
      expect(state.activeJournal?.name, 'Usaha Kopi');
    });

    testWidgets('3 & 7. Failed DB write keeps dialog open, shows error, and allows safe retry', (tester) async {
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final controlledRepo = _ControlledJournalRepository(db)..shouldFailCreate = true;
      final state = RinariState(
        repositories: RinariRepositories(db: db, journals: controlledRepo),
      );
      await state.initialize();
      addTearDown(state.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: JournalManagementScreen(state: state),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Buat Jurnal Baru'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(0), 'Jurnal Retry');
      await tester.tap(find.text('Buat Jurnal'));
      await tester.pumpAndSettle();

      // Dialog stays open with error message, journal not added
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.textContaining('Gagal menyimpan jurnal'), findsOneWidget);
      expect(state.journals.any((j) => j.name == 'Jurnal Retry'), isFalse);

      // Allow retry to succeed
      controlledRepo.shouldFailCreate = false;
      await tester.tap(find.text('Buat Jurnal'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(state.journals.any((j) => j.name == 'Jurnal Retry'), isTrue);
      expect(state.activeJournal?.name, 'Jurnal Retry');
    });
  });

  group('Step 3.5.6.18.3 — Journal Card Responsive Layout & Overflow Tests', () {
    Future<void> verifyViewportLayout(
      WidgetTester tester,
      Size logicalSize,
    ) async {
      tester.view.physicalSize = logicalSize;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final capturedErrors = <FlutterErrorDetails>[];
      final originalOnError = FlutterError.onError;
      FlutterError.onError = (details) {
        capturedErrors.add(details);
        originalOnError?.call(details);
      };
      addTearDown(() => FlutterError.onError = originalOnError);

      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final state = RinariState(repositories: RinariRepositories.fromDatabase(db));
      await state.initialize();
      addTearDown(state.dispose);

      // Add the exact user-reported journal name & an extra-long journal name
      await state.createJournal(
        const JournalContext(
          id: 'j_geprek',
          name: 'Usaha ayam geprek',
          description: 'Pembukuan harian usaha kuliner ayam geprek cabang utama',
          icon: Icons.book_outlined,
        ),
      );
      await state.createJournal(
        const JournalContext(
          id: 'j_super_long',
          name: 'Usaha Ayam Geprek Spesial Cabang Jakarta Selatan Utama',
          description: 'Deskripsi panjang untuk memastikan teks membungkus rapi tanpa overflow horizontal',
          icon: Icons.storefront_outlined,
        ),
        activate: false,
      );
      // Set 'Usaha ayam geprek' as active so ACTIVE badge renders alongside it
      state.setActiveJournal('j_geprek');

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: JournalManagementScreen(state: state),
        ),
      );
      await tester.pumpAndSettle();

      // Zero RenderFlex overflow or framework errors allowed
      expect(capturedErrors, isEmpty);

      // Short journal (inactive), reported journal (active), and long journal (inactive) are visible
      expect(find.text('Personal'), findsOneWidget);
      expect(find.text('Usaha ayam geprek'), findsOneWidget);
      expect(find.text('Usaha Ayam Geprek Spesial Cabang Jakarta Selatan Utama'), findsOneWidget);
      expect(find.text('AKTIF'), findsOneWidget);

      // Verify ACTIVE badge does not overlap title or trailing menu
      final titleRect = tester.getRect(find.text('Usaha ayam geprek'));
      final badgeRect = tester.getRect(find.text('AKTIF'));
      final activePopup = find.byType(PopupMenuButton<String>).at(1);
      final popupRect = tester.getRect(activePopup);

      expect(titleRect.overlaps(badgeRect), isFalse);
      expect(badgeRect.right <= popupRect.left, isTrue);

      // Verify trailing action menu works cleanly
      await tester.tap(activePopup);
      await tester.pumpAndSettle();
      expect(find.text('Ubah Nama & Deskripsi'), findsOneWidget);
      expect(find.text('Arsipkan Jurnal'), findsOneWidget);

      // Close menu & switch active journal by tapping card
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Personal'));
      await tester.pumpAndSettle();
      expect(state.activeJournalId, 'journal_default');
      expect(capturedErrors, isEmpty);
    }

    testWidgets('Narrow Android viewport (320x640) renders short, Usaha ayam geprek, and long journals without overflow', (tester) async {
      await verifyViewportLayout(tester, const Size(320, 640));
    });

    testWidgets('Standard narrow Android viewport (360x800) renders without overflow or badge overlap', (tester) async {
      await verifyViewportLayout(tester, const Size(360, 800));
    });

    testWidgets('Normal Android viewport (412x915) renders cleanly with accessible action menu', (tester) async {
      await verifyViewportLayout(tester, const Size(412, 915));
    });
  });
}
