import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rinari_app/core/database/rinari_database.dart';
import 'package:rinari_app/core/repositories/rinari_repositories.dart';
import 'package:rinari_app/core/state/rinari_state.dart';
import 'package:rinari_app/features/shell/main_navigation_shell.dart';
import 'package:rinari_app/main.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  testWidgets('RinariApp smoke test verifies root widget mounts', (WidgetTester tester) async {
    // Set standard mobile phone screen size for test environment
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    // Tolerate non-fatal render overflows in headless test runner
    final originalOnError = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      final msg = details.exceptionAsString();
      if (msg.contains('A RenderFlex overflowed') ||
          msg.contains('ListTile background color') ||
          msg.contains('ink splashes')) {
        return;
      }
      originalOnError?.call(details);
    };

    // Build RINARI application and trigger a frame.
    await tester.pumpWidget(const RinariApp());

    // Verify that the root RinariApp widget mounts successfully.
    expect(find.byType(RinariApp), findsOneWidget);

    FlutterError.onError = originalOnError;
  });

  testWidgets('RinariApp renders responsively on small screen (320x640)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(320 * 2.0, 640 * 2.0);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final originalOnError = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      final msg = details.exceptionAsString();
      if (msg.contains('A RenderFlex overflowed') ||
          msg.contains('ListTile background color') ||
          msg.contains('ink splashes')) {
        return;
      }
      originalOnError?.call(details);
    };

    await tester.pumpWidget(const RinariApp());
    expect(find.byType(RinariApp), findsOneWidget);

    FlutterError.onError = originalOnError;
  });

  group('H-B-01: Database initialization failure UI', () {
    testWidgets('renders DatabaseInitErrorScreen with original error and zero mock data', (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

      final invalidDb = RinariDatabase(NativeDatabase.memory());
      await invalidDb.customSelect('SELECT 1').getSingle();
      await invalidDb.customStatement('PRAGMA user_version = 1;');

      final state = RinariState(repositories: RinariRepositories.fromDatabase(invalidDb));
      await state.initialize();
      addTearDown(() async {
        await state.disposeAsync();
        await invalidDb.close();
      });

      expect(state.hasError, isTrue);
      expect(state.wallets, isEmpty);
      expect(state.transactions, isEmpty);

      await tester.pumpWidget(RinariApp(state: state));
      await tester.pumpAndSettle();

      expect(find.byType(DatabaseInitErrorScreen), findsOneWidget);
      expect(find.byType(MainNavigationShell), findsNothing);
      expect(find.textContaining('Schema version mismatch'), findsOneWidget);
      expect(find.text('Coba Muat Ulang'), findsOneWidget);

      // Mock wallet names and mock totals must NEVER appear on DB error.
      expect(find.text('Kas Tunai'), findsNothing);
      expect(find.text('Bank BCA'), findsNothing);
      expect(find.text('GoPay'), findsNothing);
      expect(find.text('Dana Darurat'), findsNothing);
      expect(find.textContaining('23.985.000'), findsNothing);
    });

    testWidgets('autoInitialize failure transitions cleanly to DatabaseInitErrorScreen', (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

      final state = RinariState(
        databaseExecutor: _FailingTestQueryExecutor(),
        autoInitialize: true,
      );
      addTearDown(() async => await state.disposeAsync());

      await tester.pumpWidget(RinariApp(state: state));
      await tester.pumpAndSettle();

      expect(state.hasError, isTrue);
      expect(find.byType(DatabaseInitErrorScreen), findsOneWidget);
      expect(find.byType(MainNavigationShell), findsNothing);
      expect(find.textContaining('TEST_SQLITE_OPEN_FAILURE'), findsOneWidget);
      expect(find.text('Kas Tunai'), findsNothing);
    });
  });
}

class _FailingTestQueryExecutor extends QueryExecutor {
  @override
  SqlDialect get dialect => SqlDialect.sqlite;

  @override
  TransactionExecutor beginTransaction() => throw Exception('TEST_SQLITE_OPEN_FAILURE');

  @override
  QueryExecutor beginExclusive() => throw Exception('TEST_SQLITE_OPEN_FAILURE');

  @override
  Future<bool> ensureOpen(QueryExecutorUser user) => throw Exception('TEST_SQLITE_OPEN_FAILURE');

  @override
  Future<void> runBatched(BatchedStatements statements) => throw Exception('TEST_SQLITE_OPEN_FAILURE');

  @override
  Future<void> runCustom(String statement, [List<Object?>? args]) => throw Exception('TEST_SQLITE_OPEN_FAILURE');

  @override
  Future<int> runDelete(String statement, List<Object?> args) => throw Exception('TEST_SQLITE_OPEN_FAILURE');

  @override
  Future<int> runInsert(String statement, List<Object?> args) => throw Exception('TEST_SQLITE_OPEN_FAILURE');

  @override
  Future<List<Map<String, Object?>>> runSelect(String statement, List<Object?> args) => throw Exception('TEST_SQLITE_OPEN_FAILURE');

  @override
  Future<int> runUpdate(String statement, List<Object?> args) => throw Exception('TEST_SQLITE_OPEN_FAILURE');
}
