import 'dart:io';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqlite3/sqlite3.dart' as raw_sqlite;
import 'package:rinari_app/core/database/rinari_database.dart';
import 'package:rinari_app/core/repositories/rinari_repositories.dart';
import 'package:rinari_app/core/state/rinari_state.dart';

class FailingQueryExecutor extends QueryExecutor {
  @override
  SqlDialect get dialect => SqlDialect.sqlite;

  @override
  TransactionExecutor beginTransaction() => throw Exception('DATABASE_CONNECTION_REFUSED');

  @override
  QueryExecutor beginExclusive() => throw Exception('DATABASE_CONNECTION_REFUSED');

  @override
  Future<bool> ensureOpen(QueryExecutorUser user) => throw Exception('DATABASE_CONNECTION_REFUSED');

  @override
  Future<void> runBatched(BatchedStatements statements) => throw Exception('DATABASE_CONNECTION_REFUSED');

  @override
  Future<void> runCustom(String statement, [List<Object?>? args]) => throw Exception('DATABASE_CONNECTION_REFUSED');

  @override
  Future<int> runDelete(String statement, List<Object?> args) => throw Exception('DATABASE_CONNECTION_REFUSED');

  @override
  Future<int> runInsert(String statement, List<Object?> args) => throw Exception('DATABASE_CONNECTION_REFUSED');

  @override
  Future<List<Map<String, Object?>>> runSelect(String statement, List<Object?> args) => throw Exception('DATABASE_CONNECTION_REFUSED');

  @override
  Future<int> runUpdate(String statement, List<Object?> args) => throw Exception('DATABASE_CONNECTION_REFUSED');
}

void main() {
  group('RINARI Stage 1: Repository Container, Database Init & State Lifecycle Tests', () {
    setUpAll(() {
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    });

    test('1. Repository container creates and provides all seven repositories', () {
      final repos = RinariRepositories.create(executor: NativeDatabase.memory());

      expect(repos.transactions, isNotNull);
      expect(repos.wallets, isNotNull);
      expect(repos.journals, isNotNull);
      expect(repos.categories, isNotNull);
      expect(repos.exchangeRates, isNotNull);
      expect(repos.quarantine, isNotNull);
      expect(repos.audit, isNotNull);
      expect(repos.db, isNotNull);
      expect(repos.ownsDatabase, isTrue);
      expect(repos.isDisposed, isFalse);
    });

    test('2. All seven repositories use the exact same database instance', () {
      final customDb = RinariDatabase(NativeDatabase.memory());
      final repos = RinariRepositories.fromDatabase(customDb);

      expect(repos.db, same(customDb));
      expect(repos.ownsDatabase, isFalse);

      final driftTx = repos.transactions as DriftTransactionRepository;
      final driftWal = repos.wallets as DriftWalletRepository;
      final driftJour = repos.journals as DriftJournalRepository;
      final driftCat = repos.categories as DriftCategoryRepository;
      final driftRate = repos.exchangeRates as DriftExchangeRateRepository;
      final driftQuar = repos.quarantine as DriftQuarantineRepository;
      final driftAud = repos.audit as DriftAuditRepository;

      expect(driftTx.db, same(customDb));
      expect(driftWal.db, same(customDb));
      expect(driftJour.db, same(customDb));
      expect(driftCat.db, same(customDb));
      expect(driftRate.db, same(customDb));
      expect(driftQuar.db, same(customDb));
      expect(driftAud.db, same(customDb));
    });

    test('3. Database is successfully initialized with schemaVersion 3 and active foreign keys', () async {
      final repos = RinariRepositories.create(executor: NativeDatabase.memory());

      expect(repos.db.schemaVersion, 3);

      // Trigger connection and verify connectivity
      final row = await repos.db.customSelect('SELECT 1 AS probe').getSingle();
      expect(row.read<int>('probe'), 1);

      // Verify PRAGMA foreign_keys is ON
      final fkPragma = await repos.db.customSelect('PRAGMA foreign_keys;').getSingle();
      expect(fkPragma.data.values.first, 1);

      await repos.dispose();
    });

    test('4. State lifecycle transitions cleanly: initial -> loading -> ready', () async {
      final repos = RinariRepositories.create(executor: NativeDatabase.memory());
      final state = RinariState(repositories: repos);

      expect(state.status, StateStatus.initial);
      expect(state.isReady, isFalse);
      expect(state.isLoading, isFalse);
      expect(state.hasError, isFalse);
      expect(state.initializationError, isNull);

      final recordedStatuses = <StateStatus>[];
      state.addListener(() {
        recordedStatuses.add(state.status);
      });

      await state.initialize();

      expect(state.status, StateStatus.ready);
      expect(state.isReady, isTrue);
      expect(state.isLoading, isFalse);
      expect(state.hasError, isFalse);
      expect(state.initializationError, isNull);

      // Verify status transitions occurred: loading then ready
      expect(recordedStatuses.contains(StateStatus.loading), isTrue);
      expect(recordedStatuses.last, StateStatus.ready);

      // Subsequent call to initialize() is idempotent
      await state.initialize();
      expect(state.status, StateStatus.ready);

      await repos.dispose();
    });

    test('5. Database initialization failure transitions lifecycle to error state', () async {
      // Create a database with a failing executor that rejects connection
      final failingDb = RinariDatabase(FailingQueryExecutor());
      final repos = RinariRepositories.fromDatabase(failingDb);
      final state = RinariState(repositories: repos);

      expect(state.status, StateStatus.initial);

      await state.initialize();

      expect(state.status, StateStatus.error);
      expect(state.hasError, isTrue);
      expect(state.isReady, isFalse);
      expect(state.initializationError, isNotNull);
      expect(state.errorMessage, contains('DATABASE_CONNECTION_REFUSED'));
    });

    test('6. Zero dummy entities: database initialization creates NO dummy wallets, journals, or transactions', () async {
      final repos = RinariRepositories.create(executor: NativeDatabase.memory());

      // Warm up database and migrations
      await repos.db.customSelect('SELECT 1').get();

      // Verify wallets table is 100% empty
      final walletsCount = await repos.db.customSelect('SELECT COUNT(*) as c FROM wallets').getSingle();
      expect(walletsCount.read<int>('c'), 0);

      // Verify journal_contexts table has exactly 1 default journal ('Personal')
      final journalsCount = await repos.db.customSelect('SELECT COUNT(*) as c FROM journal_contexts').getSingle();
      expect(journalsCount.read<int>('c'), 1);

      // Verify transactions table is 100% empty
      final txCount = await repos.db.customSelect('SELECT COUNT(*) as c FROM transactions').getSingle();
      expect(txCount.read<int>('c'), 0);

      // Verify quarantined_transactions table is 100% empty
      final quarCount = await repos.db.customSelect('SELECT COUNT(*) as c FROM quarantined_transactions').getSingle();
      expect(quarCount.read<int>('c'), 0);

      // Default categories (14) seeded as system metadata
      final catCount = await repos.db.customSelect('SELECT COUNT(*) as c FROM categories').getSingle();
      expect(catCount.read<int>('c'), 14);

      await repos.dispose();
    });

    test('7. Database disposal lifecycle: safe closing and no double-close', () async {
      // Case A: Container owns the database
      final ownedRepos = RinariRepositories.create(executor: NativeDatabase.memory());
      expect(ownedRepos.ownsDatabase, isTrue);
      expect(ownedRepos.isDisposed, isFalse);

      await ownedRepos.dispose();
      expect(ownedRepos.isDisposed, isTrue);

      // Calling dispose again is safe (idempotent)
      await ownedRepos.dispose();
      expect(ownedRepos.isDisposed, isTrue);

      // Case B: Container does NOT own the database
      final externalDb = RinariDatabase(NativeDatabase.memory());
      final nonOwnedRepos = RinariRepositories.fromDatabase(externalDb);
      expect(nonOwnedRepos.ownsDatabase, isFalse);

      await nonOwnedRepos.dispose();
      // External DB should still be functional
      final probe = await externalDb.customSelect('SELECT 42 as num').getSingle();
      expect(probe.read<int>('num'), 42);

      await externalDb.close();

      // Case C: RinariState disposal
      final stateWithOwned = RinariState(repositories: RinariRepositories.create(executor: NativeDatabase.memory()));
      stateWithOwned.dispose();
      expect(stateWithOwned.isDisposed, isTrue);
      expect(stateWithOwned.repositories!.isDisposed, isFalse); // Injected repos not owned by state

      final stateDefault = RinariState();
      stateDefault.dispose();
      expect(stateDefault.isDisposed, isTrue);
    });

    test('8. Constructor backward compatibility and default state preserved', () {
      final state = RinariState();

      expect(state.status, StateStatus.initial);
      expect(state.isReady, isFalse);
      expect(state.hasError, isFalse);
      expect(state.repositories, isNull);

      // Mock data and synchronous getters remain 100% functional
      expect(state.transactions.isNotEmpty, isTrue);
      expect(state.wallets.isNotEmpty, isTrue);
      expect(state.journals.isNotEmpty, isTrue);
      expect(state.totalBalance > 0, isTrue);
      expect(state.currency, 'IDR (Rp)');
    });

    test('9. Concurrent initialize() calls share the exact same Future and complete together in ready state', () async {
      final repos = RinariRepositories.create(executor: NativeDatabase.memory());
      final state = RinariState(repositories: repos);

      expect(state.status, StateStatus.initial);

      // Launch 5 concurrent calls
      final f1 = state.initialize();
      final f2 = state.initialize();
      final f3 = state.initialize();
      final f4 = state.initialize();
      final f5 = state.initialize();

      await Future.wait([f1, f2, f3, f4, f5]);

      expect(state.status, StateStatus.ready);
      expect(state.isReady, isTrue);
      expect(state.isLoading, isFalse);
      expect(state.hasError, isFalse);

      await repos.dispose();
    });

    test('10. RinariRepositories.dispose() handles concurrent calls without false completion', () async {
      final repos = RinariRepositories.create(executor: NativeDatabase.memory());
      expect(repos.isDisposed, isFalse);

      var completed1 = false;
      var completed2 = false;

      final f1 = repos.dispose().then((_) => completed1 = true);
      final f2 = repos.dispose().then((_) => completed2 = true);

      await Future.wait([f1, f2]);
      expect(completed1, isTrue);
      expect(completed2, isTrue);
      expect(repos.isDisposed, isTrue);

      // Subsequent call is idempotent
      await repos.dispose();
      expect(repos.isDisposed, isTrue);
    });

    test('11. Explicit schema V2 validation in RinariRepositories & RinariState rejects invalid schema', () async {
      // A. Valid DB passes validateSchema()
      final validRepos = RinariRepositories.create(executor: NativeDatabase.memory());
      await validRepos.validateSchema();

      // B. Invalid DB with forced user_version = 1 throws StateError
      final invalidDb = RinariDatabase(NativeDatabase.memory());
      // Warm up
      await invalidDb.customSelect('SELECT 1').getSingle();
      await invalidDb.customStatement('PRAGMA user_version = 1;');
      final invalidRepos = RinariRepositories.fromDatabase(invalidDb);
      expect(() => invalidRepos.validateSchema(), throwsA(isA<StateError>()));

      // C. RinariState initialization fails when schema validation fails
      final state = RinariState(repositories: invalidRepos);
      await state.initialize();
      expect(state.status, StateStatus.error);
      expect(state.errorMessage, contains('Schema version mismatch'));

      await validRepos.dispose();
      await invalidDb.close();
    });

    test('12. State disposed during asynchronous initialization aborts cleanly and cleans up owned resources', () async {
      final state = RinariState(databaseExecutor: NativeDatabase.memory());
      final initFuture = state.initialize();
      state.dispose();
      await initFuture;

      expect(state.isDisposed, isTrue);
      expect(state.repositories == null || state.repositories!.isDisposed, isTrue);
    });

    test('13. RinariState.disposeAsync() cleanly awaits owned repository disposal', () async {
      final state = RinariState(databaseExecutor: NativeDatabase.memory());
      await state.initialize();
      expect(state.isReady, isTrue);
      expect(state.repositories, isNotNull);
      expect(state.repositories!.isDisposed, isFalse);

      await state.disposeAsync();
      expect(state.isDisposed, isTrue);
      expect(state.repositories, isNull);

      // Concurrent and repeated calls to disposeAsync() are safe and idempotent
      await state.disposeAsync();
      expect(state.isDisposed, isTrue);
    });

    test('14. Initialization failure on owned repository cleans up and nulls repository reference', () async {
      final state = RinariState(databaseExecutor: FailingQueryExecutor());
      expect(state.status, StateStatus.initial);

      await state.initialize();

      expect(state.status, StateStatus.error);
      expect(state.hasError, isTrue);
      expect(state.repositories, isNull); // Owned failing repository safely disposed and nulled
      expect(state.initializationError, isNotNull);
    });

    test('15. validateSchema() rejects missing mandatory trigger and reports its exact name', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      // Warm up and initialize V2 schema
      await db.customSelect('SELECT 1').getSingle();

      // Drop one critical mandatory trigger: trg_apply_reversal_atomic
      await db.customStatement('DROP TRIGGER trg_apply_reversal_atomic;');

      final repos = RinariRepositories.fromDatabase(db);
      await expectLater(
        repos.validateSchema(),
        throwsA(isA<StateError>().having(
          (e) => e.message,
          'message',
          allOf(
            contains('Missing mandatory database trigger(s)'),
            contains('trg_apply_reversal_atomic'),
          ),
        )),
      );

      await db.close();
    });

    test('16. validateSchema() rejects renamed mandatory trigger and extra triggers do not mask missing triggers', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      await db.customSelect('SELECT 1').getSingle();

      // Drop trg_block_tx_physical_delete and create two dummy triggers
      await db.customStatement('DROP TRIGGER trg_block_tx_physical_delete;');
      await db.customStatement('CREATE TRIGGER trg_block_tx_physical_delete_renamed BEFORE DELETE ON transactions BEGIN SELECT 1; END;');
      await db.customStatement('CREATE TRIGGER trg_extra_dummy_trigger AFTER INSERT ON wallets BEGIN SELECT 1; END;');

      // Total count is still 40 (more than 39), but mandatory trigger is missing!
      final countRow = await db.customSelect("SELECT count(*) as c FROM sqlite_master WHERE type='trigger';").getSingle();
      expect(countRow.read<int>('c'), greaterThanOrEqualTo(39));

      final repos = RinariRepositories.fromDatabase(db);
      await expectLater(
        repos.validateSchema(),
        throwsA(isA<StateError>().having(
          (e) => e.message,
          'message',
          allOf(
            contains('Missing mandatory database trigger(s)'),
            contains('trg_block_tx_physical_delete'),
          ),
        )),
      );

      await db.close();
    });

    test('17. Synchronous RinariState.dispose() is idempotent and does not throw on repeated calls', () {
      final state = RinariState(databaseExecutor: NativeDatabase.memory());
      expect(state.isDisposed, isFalse);

      // First call
      state.dispose();
      expect(state.isDisposed, isTrue);

      // Second call (must be safe and not throw 'A RinariState was used after being disposed')
      expect(() => state.dispose(), returnsNormally);
      expect(state.isDisposed, isTrue);
    });

    test('18. RinariRepositories.createAsync() awaits database.close() when factory fails', () async {
      RinariDatabase? capturedDb;
      var factoryThrew = false;

      try {
        await RinariRepositories.createAsync(
          executor: NativeDatabase.memory(),
          repositoryFactory: (db) {
            capturedDb = db;
            // Warm up to open the connection before throwing
            db.customSelect('SELECT 1').get();
            throw Exception('FACTORY_FAILURE_SIMULATED');
          },
        );
      } catch (e) {
        factoryThrew = true;
      }

      expect(factoryThrew, isTrue);
      expect(capturedDb, isNotNull);

      // Verify that capturedDb was already closed by createAsync before exception was rethrown.
      await expectLater(
        capturedDb!.customSelect('SELECT 1').getSingle(),
        throwsA(isA<StateError>().having(
          (e) => e.message,
          'message',
          contains("Can't re-open a database after closing it"),
        )),
      );
    });

    test('19. Repeated creation after createAsync() failure succeeds without file lock or leak', () async {
      // First attempt fails
      try {
        await RinariRepositories.createAsync(
          executor: NativeDatabase.memory(),
          repositoryFactory: (db) => throw Exception('RETRY_TEST_FAILURE'),
        );
      } catch (_) {}

      // Second attempt succeeds immediately and validateSchema passes
      final repos = await RinariRepositories.createAsync(executor: NativeDatabase.memory());
      expect(repos.ownsDatabase, isTrue);
      await repos.validateSchema();
      await repos.dispose();
      expect(repos.isDisposed, isTrue);
    });

    test('20. createAsync() with external database does not close it upon factory failure', () async {
      final externalDb = RinariDatabase(NativeDatabase.memory());
      // Warm up and verify operational
      await externalDb.customSelect('SELECT 1').getSingle();

      var factoryThrew = false;
      try {
        await RinariRepositories.createAsync(
          database: externalDb,
          repositoryFactory: (db) => throw Exception('EXTERNAL_FACTORY_FAILURE'),
        );
      } catch (e) {
        factoryThrew = true;
      }

      expect(factoryThrew, isTrue);

      // Verify externalDb is STILL OPEN and completely operational
      final probe = await externalDb.customSelect('SELECT 100 AS val').getSingle();
      expect(probe.read<int>('val'), 100);

      // Clean up external database by the test as its rightful owner
      await externalDb.close();
    });

    test('21. createAsync() rejects mutually exclusive executor and database with ArgumentError', () async {
      final externalDb = RinariDatabase(NativeDatabase.memory());
      final executor = NativeDatabase.memory();

      expect(
        () => RinariRepositories.createAsync(
          executor: executor,
          database: externalDb,
        ),
        throwsArgumentError,
      );

      // Verify externalDb was not affected
      final probe = await externalDb.customSelect('SELECT 200 AS val').getSingle();
      expect(probe.read<int>('val'), 200);

      await externalDb.close();
      await executor.close();
    });

    test('22. H-B-01: Initialization failure clears mock data, blocks RAM-only mutations, preserves original error, and leaves disk DB intact', () async {
      SharedPreferences.setMockInitialValues({});
      final tempDir = Directory.systemTemp.createTempSync('rinari_hb01_test_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });
      final dbFile = File('${tempDir.path}/user_preserve.sqlite');

      // 1. Seed real user wallet + transaction on disk SQLite
      final setupDb = RinariDatabase(NativeDatabase(dbFile));
      final setupState = RinariState(repositories: RinariRepositories.fromDatabase(setupDb));
      await setupState.initialize();
      await setupState.addWallet(
        const Wallet(
          id: 'w_user_real',
          journalId: 'journal_default',
          name: 'Dompet Pengguna Nyata',
          type: WalletType.bank,
          balance: 1500000,
          currency: 'IDR',
        ),
      );
      await setupState.addTransaction(
        TransactionItem(
          id: 'tx_user_real',
          description: 'Gaji Nyata',
          amount: 500000,
          type: TransactionType.income,
          categoryId: 'salary',
          walletId: 'w_user_real',
          journalId: 'journal_default',
          timestamp: DateTime.utc(2026, 6, 15, 7, 0),
        ),
      );
      setupState.dispose();
      await setupDb.close();

      // 2. Simulate schema corruption (missing mandatory trigger) without deleting data
      final rawBefore = raw_sqlite.sqlite3.open(dbFile.path);
      rawBefore.execute('DROP TRIGGER trg_apply_reversal_atomic;');
      rawBefore.dispose();

      // 3. Boot persistence state (autoInitialize) and trigger schema validation failure
      final failingState = RinariState(
        databaseExecutor: NativeDatabase(dbFile),
        autoInitialize: true,
      );
      await failingState.initialize();

      expect(failingState.status, StateStatus.error);
      expect(failingState.hasError, isTrue);
      expect(failingState.isPersistenceMode, isTrue);
      expect(failingState.repositories, isNull);
      expect(failingState.errorMessage, contains('Missing mandatory database trigger(s)'));
      expect(failingState.errorMessage, contains('trg_apply_reversal_atomic'));

      // Mock data must NEVER be exposed on failure
      expect(failingState.wallets, isEmpty);
      expect(failingState.allWalletsGlobal, isEmpty);
      expect(failingState.transactions, isEmpty);
      expect(failingState.allTransactionsGlobal, isEmpty);
      expect(failingState.journals, isEmpty);
      expect(failingState.categories, isEmpty);
      expect(failingState.totalBalance, 0.0);
      expect(failingState.activeJournal, isNull);
      expect(failingState.defaultWallet, isNull);

      // Every persistence financial mutation must be blocked (no RAM-only fallback)
      final dummyTx = TransactionItem(
        id: 'tx_blocked',
        description: 'Blocked',
        amount: 10000,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: 'w_user_real',
        journalId: 'journal_default',
        timestamp: DateTime.utc(2026, 6, 15, 8, 0),
      );
      final persistenceErr = isA<StateError>().having(
        (e) => e.message,
        'message',
        contains('PERSISTENCE_UNAVAILABLE'),
      );

      await expectLater(() => failingState.addTransaction(dummyTx), throwsA(persistenceErr));
      await expectLater(() => failingState.addTransactions([dummyTx]), throwsA(persistenceErr));
      await expectLater(() => failingState.updateTransaction(dummyTx), throwsA(persistenceErr));
      await expectLater(() => failingState.deleteTransaction('tx_user_real'), throwsA(persistenceErr));
      await expectLater(
        () => failingState.addWallet(
          const Wallet(id: 'w_blocked', name: 'Blocked', type: WalletType.cash, balance: 100),
        ),
        throwsA(persistenceErr),
      );
      await expectLater(() => failingState.archiveWallet('w_user_real'), throwsA(persistenceErr));
      await expectLater(
        () => failingState.createJournal(
          const JournalContext(id: 'j_blocked', name: 'Blocked', description: '', icon: Icons.book),
        ),
        throwsA(persistenceErr),
      );
      await expectLater(
        () => failingState.createCategory(
          const CategoryItem(id: 'c_blocked', name: 'Blocked', icon: Icons.category, type: TransactionType.expense),
        ),
        throwsA(persistenceErr),
      );
      await expectLater(() => failingState.renameJournal('journal_default', 'X'), throwsA(persistenceErr));
      await expectLater(() => failingState.archiveJournal('j_blocked'), throwsA(persistenceErr));
      await expectLater(() => failingState.unarchiveJournal('j_blocked'), throwsA(persistenceErr));
      await expectLater(
        () => failingState.reconcileWallet(walletId: 'w_user_real', initialBalanceByJournal: {'journal_default': 1500000}),
        throwsA(persistenceErr),
      );
      await expectLater(() => failingState.resetAllData(), throwsA(persistenceErr));

      expect(failingState.transactions, isEmpty);
      expect(failingState.wallets, isEmpty);
      failingState.dispose();

      // 4. Verify disk database was NOT deleted or reset automatically
      expect(dbFile.existsSync(), isTrue);
      final rawAfter = raw_sqlite.sqlite3.open(dbFile.path);
      try {
        final wRows = rawAfter.select("SELECT id, initial_balance FROM wallets WHERE id = 'w_user_real';");
        final txRows = rawAfter.select("SELECT id, amount FROM transactions WHERE id = 'tx_user_real';");
        expect(wRows.length, 1);
        expect(wRows.first['initial_balance'], 1500000);
        expect(txRows.length, 1);
        expect(txRows.first['amount'], 500000);
      } finally {
        rawAfter.dispose();
      }
    });
  });
}
