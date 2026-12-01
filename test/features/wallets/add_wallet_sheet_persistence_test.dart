import 'dart:async';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rinari_app/core/database/rinari_database.dart';
import 'package:rinari_app/core/repositories/rinari_repositories.dart';
import 'package:rinari_app/core/state/rinari_state.dart';
import 'package:rinari_app/features/wallets/add_wallet_sheet.dart';

class _ControlledWalletRepository extends DriftWalletRepository {
  Completer<void>? pendingCreate;
  bool shouldFailCreate = false;
  int createCalls = 0;

  _ControlledWalletRepository(super.db);

  @override
  Future<void> createWallet(
    Wallet wallet, {
    int? initialBalance,
    int? colorValue,
    String? iconCode,
  }) async {
    createCalls++;
    if (pendingCreate != null) {
      await pendingCreate!.future;
    }
    if (shouldFailCreate) {
      throw StateError('SIMULATED_WALLET_DB_FAILURE');
    }
    return super.createWallet(
      wallet,
      initialBalance: initialBalance,
      colorValue: colorValue,
      iconCode: iconCode,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  setUpAll(() {
    SharedPreferences.setMockInitialValues({});
  });

  Widget buildSheetHost(RinariState state) {
    return MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: ElevatedButton(
              onPressed: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => AddWalletSheet(state: state),
                );
              },
              child: const Text('Open Sheet'),
            ),
          ),
        ),
      ),
    );
  }

  group('Step 3.5.6.16 — C. AddWalletSheet Widget Persistence Tests', () {
    testWidgets('Double-tap while saving is blocked and succeeds cleanly on completion', (tester) async {
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final controlledWalletRepo = _ControlledWalletRepository(db);
      final completer = Completer<void>();
      controlledWalletRepo.pendingCreate = completer;

      final repos = RinariRepositories(
        db: db,
        wallets: controlledWalletRepo,
      );
      final state = RinariState(repositories: repos);
      await state.initialize();
      addTearDown(state.dispose);

      await tester.pumpWidget(buildSheetHost(state));
      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'Dompet Anti Double');
      await tester.enterText(find.byType(TextField).last, '250000');

      final saveBtn = find.widgetWithText(ElevatedButton, 'Simpan Sumber Dana');
      expect(saveBtn, findsOneWidget);

      // First tap starts saving
      await tester.tap(saveBtn);
      await tester.pump();

      // While saving: progress indicator shown, button disabled, second tap ignored
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      final savingBtnWidget = tester.widget<ElevatedButton>(
        find.descendant(
          of: find.byType(AddWalletSheet),
          matching: find.byType(ElevatedButton),
        ),
      );
      expect(savingBtnWidget.onPressed, isNull);

      await tester.tap(find.descendant(
        of: find.byType(AddWalletSheet),
        matching: find.byType(ElevatedButton),
      ));
      await tester.pump();
      expect(controlledWalletRepo.createCalls, 1);

      // Complete DB write -> sheet closes, success SnackBar appears, 1 wallet added
      completer.complete();
      await tester.pumpAndSettle();

      expect(find.byType(AddWalletSheet), findsNothing);
      expect(find.textContaining('Dompet Anti Double'), findsOneWidget);
      expect(state.wallets.where((w) => w.name == 'Dompet Anti Double').length, 1);
    });

    testWidgets('Database failure keeps sheet open, displays error, and does not mutate state', (tester) async {
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final controlledWalletRepo = _ControlledWalletRepository(db)
        ..shouldFailCreate = true;

      final repos = RinariRepositories(
        db: db,
        wallets: controlledWalletRepo,
      );
      final state = RinariState(repositories: repos);
      await state.initialize();
      addTearDown(state.dispose);

      await tester.pumpWidget(buildSheetHost(state));
      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'Dompet Gagal DB');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Simpan Sumber Dana'));
      await tester.pumpAndSettle();

      // Sheet remains open, error SnackBar visible, button re-enabled, state unchanged
      expect(find.byType(AddWalletSheet), findsOneWidget);
      expect(find.textContaining('Gagal menyimpan dompet'), findsOneWidget);
      expect(find.widgetWithText(ElevatedButton, 'Simpan Sumber Dana'), findsOneWidget);
      expect(state.wallets.any((w) => w.name == 'Dompet Gagal DB'), isFalse);
    });
  });
}
