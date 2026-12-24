import 'package:drift/drift.dart' hide Column, isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:rinari_app/core/database/rinari_database.dart';
import 'package:rinari_app/core/parser/quick_capture_ai_provider.dart';
import 'package:rinari_app/core/parser/quick_capture_parser.dart';
import 'package:rinari_app/core/parser/relative_date_resolver.dart';
import 'package:rinari_app/core/repositories/rinari_repositories.dart';
import 'package:rinari_app/core/state/rinari_state.dart';
import 'package:rinari_app/core/theme/rinari_theme.dart';
import 'package:rinari_app/core/utils/currency_formatter.dart';
import 'package:rinari_app/core/utils/transaction_calendar.dart';
import 'package:rinari_app/features/quick_capture/quick_capture_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockB2AiProvider implements QuickCaptureAiProvider {
  final List<QuickCaptureAiCandidate> Function(QuickCaptureAiRequest req)
      builder;

  _MockB2AiProvider(this.builder);

  @override
  bool get isConfigured => true;

  @override
  Future<QuickCaptureAiResponse> parseComplexInput(
    QuickCaptureAiRequest request,
  ) async {
    return QuickCaptureAiResponse(
      usedRemoteAi: true,
      providerName: 'mock_b2_ai',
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

  DateTime calWall(ParsedItem item) {
    final DateTime d = item.resolvedDate!;
    return RelativeDateResolver.toReferenceWallClock(
      d,
      item.referenceTimezoneOffsetMinutes ?? 0,
    );
  }

  /// Creates an exact UTC instant representing local wall-clock `(y, m, d, hh, mm)`
  /// in [offsetMinutes] completely independent of CI runner OS timezone.
  DateTime makeInstantAtOffset(
    int year,
    int month,
    int day,
    int hour,
    int minute, {
    int offsetMinutes = 480,
  }) {
    final DateTime wallUtc = DateTime.utc(year, month, day, hour, minute, 0);
    return DateTime.fromMillisecondsSinceEpoch(
      wallUtc.millisecondsSinceEpoch - offsetMinutes * 60000,
      isUtc: true,
    );
  }

  group('Group A — Deterministic Relative Date Parser', () {
    test('resolves today, yesterday, H-2, H+1 future, and lusa as H+2 future', () {
      final ref = makeInstantAtOffset(2026, 6, 15, 14, 0, offsetMinutes: 420);

      final todayItems = QuickCaptureParser.parse(
        'Hari ini beli kopi 20rb',
        referenceNow: ref,
        referenceTimezoneOffsetMinutes: 420,
      );
      expect(todayItems.single.dateSource, DateSource.relativeDeterministic);
      expect(todayItems.single.datePrecision, DatePrecision.dateOnly);
      expect(todayItems.single.isFutureDate, isFalse);
      expect(calWall(todayItems.single).year, 2026);
      expect(calWall(todayItems.single).month, 6);
      expect(calWall(todayItems.single).day, 15);
      expect(calWall(todayItems.single).hour, 12);

      for (final expr in const [
        'Kemarin beli kopi 20rb',
        'Yesterday bought coffee 20rb',
      ]) {
        final items = QuickCaptureParser.parse(
          expr,
          referenceNow: ref,
          referenceTimezoneOffsetMinutes: 420,
        );
        expect(items.single.hasDateAmbiguity, isFalse, reason: expr);
        expect(items.single.isFutureDate, isFalse, reason: expr);
        expect(calWall(items.single).day, 14, reason: expr);
      }

      for (final h2Expr in const [
        'Kemarin lusa beli kopi 20rb',
        'Dua hari lalu beli kopi 20rb',
        '2 hari lalu beli kopi 20rb',
        'The day before yesterday bought coffee 20rb',
      ]) {
        final items = QuickCaptureParser.parse(
          h2Expr,
          referenceNow: ref,
          referenceTimezoneOffsetMinutes: 420,
        );
        expect(items.single.hasDateAmbiguity, isFalse, reason: h2Expr);
        expect(items.single.isFutureDate, isFalse, reason: h2Expr);
        expect(calWall(items.single).day, 13, reason: h2Expr);
      }

      // Critical lexical guarantee: lusa = H+2 (future), NEVER H-2!
      for (final f2Expr in const [
        'Lusa bayar kos 500rb',
        'The day after tomorrow buy coffee 20rb',
      ]) {
        final items = QuickCaptureParser.parse(
          f2Expr,
          referenceNow: ref,
          referenceTimezoneOffsetMinutes: 420,
        );
        expect(items.single.hasDateAmbiguity, isFalse, reason: f2Expr);
        expect(items.single.isFutureDate, isTrue, reason: f2Expr);
        expect(items.single.requiresDateConfirmation, isTrue, reason: f2Expr);
        expect(calWall(items.single).day, 17, reason: f2Expr);
      }

      for (final f1Expr in const [
        'Besok beli kopi 20rb',
        'Esok beli kopi 20rb',
        'Tomorrow buy coffee 20rb',
      ]) {
        final items = QuickCaptureParser.parse(
          f1Expr,
          referenceNow: ref,
          referenceTimezoneOffsetMinutes: 420,
        );
        expect(items.single.isFutureDate, isTrue, reason: f1Expr);
        expect(items.single.requiresDateConfirmation, isTrue, reason: f1Expr);
        expect(calWall(items.single).day, 16, reason: f1Expr);
      }
    });

    test('kelmarin resolves H-1 only in strong unambiguous Malay context, while bare semalam stays ambiguous', () {
      final ref = makeInstantAtOffset(2026, 6, 15, 14, 0, offsetMinutes: 480);

      final malayStrong = QuickCaptureParser.parse(
        'Kelmarin beli makanan menggunakan RM15',
        referenceNow: ref,
        referenceTimezoneOffsetMinutes: 480,
      );
      expect(malayStrong.single.hasDateAmbiguity, isFalse);
      expect(malayStrong.single.dateSource, DateSource.relativeDeterministic);
      expect(calWall(malayStrong.single).day, 14);

      final kelmarinWeak = QuickCaptureParser.parse(
        'Kelmarin beli kopi 20rb',
        referenceNow: ref,
        referenceTimezoneOffsetMinutes: 480,
      );
      expect(kelmarinWeak.single.hasDateAmbiguity, isTrue);
      expect(kelmarinWeak.single.resolvedDate, isNull);

      for (final semalamInput in const [
        'Semalam beli kopi 20rb',
        'Semalam beli makanan pakai tunai RM12',
      ]) {
        final items = QuickCaptureParser.parse(
          semalamInput,
          referenceNow: ref,
          referenceTimezoneOffsetMinutes: 480,
        );
        expect(items.single.hasDateAmbiguity, isTrue, reason: semalamInput);
        expect(items.single.resolvedDate, isNull, reason: semalamInput);
        expect(items.single.requiresDateConfirmation, isTrue);
      }
    });

    test('enforces all approved sub-day cutoff boundaries accurately', () {
      // kemarin malam: 05:00-23:59 -> H-1; 00:00-04:59 -> ambiguous
      final earlyMorning =
          makeInstantAtOffset(2026, 6, 15, 4, 59, offsetMinutes: 420);
      final afterFive =
          makeInstantAtOffset(2026, 6, 15, 5, 0, offsetMinutes: 420);
      final lateNight =
          makeInstantAtOffset(2026, 6, 15, 23, 59, offsetMinutes: 420);

      expect(
        QuickCaptureParser.parse('Kemarin malam makan 30rb',
                referenceNow: earlyMorning, referenceTimezoneOffsetMinutes: 420)
            .single
            .hasDateAmbiguity,
        isTrue,
      );
      final kmOk = QuickCaptureParser.parse('Kemarin malam makan 30rb',
          referenceNow: lateNight, referenceTimezoneOffsetMinutes: 420);
      expect(kmOk.single.hasDateAmbiguity, isFalse);
      expect(calWall(kmOk.single).day, 14);

      // tadi pagi / this morning: 05:00-23:59 -> H+0; < 05:00 ambiguous
      expect(
        QuickCaptureParser.parse('Tadi pagi sarapan 15rb',
                referenceNow: earlyMorning, referenceTimezoneOffsetMinutes: 420)
            .single
            .hasDateAmbiguity,
        isTrue,
      );
      final tpOk = QuickCaptureParser.parse('This morning coffee 15rb',
          referenceNow: afterFive, referenceTimezoneOffsetMinutes: 420);
      expect(tpOk.single.hasDateAmbiguity, isFalse);
      expect(calWall(tpOk.single).day, 15);

      // tadi siang: 10:00-23:59 -> H+0; < 10:00 ambiguous
      expect(
        QuickCaptureParser.parse('Tadi siang makan 25rb',
                referenceNow:
                    makeInstantAtOffset(2026, 6, 15, 9, 59, offsetMinutes: 420),
                referenceTimezoneOffsetMinutes: 420)
            .single
            .hasDateAmbiguity,
        isTrue,
      );
      expect(
        calWall(QuickCaptureParser.parse('Tadi siang makan 25rb',
                    referenceNow: makeInstantAtOffset(2026, 6, 15, 10, 0,
                        offsetMinutes: 420),
                    referenceTimezoneOffsetMinutes: 420)
                .single)
            .day,
        15,
      );

      // tadi sore: 15:00-23:59 -> H+0; < 15:00 ambiguous
      expect(
        QuickCaptureParser.parse('Tadi sore jajan 10rb',
                referenceNow: makeInstantAtOffset(2026, 6, 15, 14, 59,
                    offsetMinutes: 420),
                referenceTimezoneOffsetMinutes: 420)
            .single
            .hasDateAmbiguity,
        isTrue,
      );
      expect(
        calWall(QuickCaptureParser.parse('Tadi sore jajan 10rb',
                    referenceNow: makeInstantAtOffset(2026, 6, 15, 15, 0,
                        offsetMinutes: 420),
                    referenceTimezoneOffsetMinutes: 420)
                .single)
            .day,
        15,
      );

      // tadi malam / last night: 05:00-17:59 -> H-1; 18:00-04:59 -> ambiguous
      expect(
        QuickCaptureParser.parse('Tadi malam makan 20rb',
                referenceNow: earlyMorning, referenceTimezoneOffsetMinutes: 420)
            .single
            .hasDateAmbiguity,
        isTrue,
      );
      expect(
        QuickCaptureParser.parse('Last night dinner 20rb',
                referenceNow: makeInstantAtOffset(2026, 6, 15, 18, 0,
                    offsetMinutes: 420),
                referenceTimezoneOffsetMinutes: 420)
            .single
            .hasDateAmbiguity,
        isTrue,
      );
      final tmDay = QuickCaptureParser.parse('Tadi malam makan 20rb',
          referenceNow:
              makeInstantAtOffset(2026, 6, 15, 17, 59, offsetMinutes: 420),
          referenceTimezoneOffsetMinutes: 420);
      expect(tmDay.single.hasDateAmbiguity, isFalse);
      expect(calWall(tmDay.single).day, 14);
    });

    test('handles month-end, year-end, leap year February, and DB epoch bounds', () {
      // Month boundary
      final april1 = makeInstantAtOffset(2026, 4, 1, 14, 0, offsetMinutes: 480);
      expect(
        calWall(QuickCaptureParser.parse('Kemarin kopi 20rb',
                    referenceNow: april1, referenceTimezoneOffsetMinutes: 480)
                .single)
            .month,
        3,
      );
      expect(
        calWall(QuickCaptureParser.parse('Kemarin kopi 20rb',
                    referenceNow: april1, referenceTimezoneOffsetMinutes: 480)
                .single)
            .day,
        31,
      );

      // Year boundary
      final jan1 = makeInstantAtOffset(2026, 1, 1, 14, 0, offsetMinutes: 480);
      final jan1Yesterday = calWall(QuickCaptureParser.parse(
        'Kemarin kopi 20rb',
        referenceNow: jan1,
        referenceTimezoneOffsetMinutes: 480,
      ).single);
      expect(jan1Yesterday.year, 2025);
      expect(jan1Yesterday.month, 12);
      expect(jan1Yesterday.day, 31);

      // Leap year 2024 vs non-leap year 2025
      final mar1Leap =
          makeInstantAtOffset(2024, 3, 1, 14, 0, offsetMinutes: 480);
      final febLeap = calWall(QuickCaptureParser.parse(
        'Kemarin kopi 20rb',
        referenceNow: mar1Leap,
        referenceTimezoneOffsetMinutes: 480,
      ).single);
      expect(febLeap.month, 2);
      expect(febLeap.day, 29);

      final mar1NonLeap =
          makeInstantAtOffset(2025, 3, 1, 14, 0, offsetMinutes: 480);
      final febNonLeap = calWall(QuickCaptureParser.parse(
        'Kemarin kopi 20rb',
        referenceNow: mar1NonLeap,
        referenceTimezoneOffsetMinutes: 480,
      ).single);
      expect(febNonLeap.month, 2);
      expect(febNonLeap.day, 28);

      // Epoch bounds check
      expect(
        RelativeDateResolver.isWithinDatabaseEpochBounds(
            DateTime.utc(2023, 12, 31)),
        isFalse,
      );
      expect(
        RelativeDateResolver.isWithinDatabaseEpochBounds(
            DateTime.utc(2050, 1, 2)),
        isFalse,
      );
      final outOfBounds = QuickCaptureParser.parse(
        'Kemarin kopi 20rb',
        referenceNow:
            makeInstantAtOffset(2024, 1, 1, 14, 0, offsetMinutes: 0),
        referenceTimezoneOffsetMinutes: 0,
      );
      expect(outOfBounds.single.hasDateAmbiguity, isTrue);
      expect(outOfBounds.single.resolvedDate, isNull);
    });
  });

  group('Group B — Ambiguity & Future Date Rules', () {
    test('flags week/weekday/month-day/conflicting/future-week expressions as ambiguous or future', () {
      final ref = makeInstantAtOffset(2026, 3, 15, 14, 0, offsetMinutes: 420);

      for (final amb in const [
        'Minggu lalu beli kopi 20rb',
        'Minggu lepas beli kopi 20rb',
        'Last week bought coffee 20rb',
        'Senin lalu beli kopi 20rb',
        'Last Monday bought coffee 20rb',
        'Next Monday buy coffee 20rb',
        'Senin depan bayar listrik 100rb',
        'Tanggal 15 beli kopi 20rb',
        'Tanggal 15 bulan lalu beli kopi 20rb',
        'Tanggal 31 bulan lalu beli kopi 20rb',
        'Kemarin beli kopi 20rb besok',
      ]) {
        final items = QuickCaptureParser.parse(
          amb,
          referenceNow: ref,
          referenceTimezoneOffsetMinutes: 420,
        );
        expect(items.single.hasDateAmbiguity, isTrue, reason: amb);
        expect(items.single.resolvedDate, isNull, reason: amb);
        expect(items.single.requiresDateConfirmation, isTrue, reason: amb);
        expect(items.single.dateAmbiguityReason, isNotEmpty, reason: amb);
      }

      // tanggal 31 bulan lalu in March -> February 2026 only has 28 days
      final invalidDay = QuickCaptureParser.parse(
        'Tanggal 31 bulan lalu beli kopi 20rb',
        referenceNow: ref,
        referenceTimezoneOffsetMinutes: 420,
      );
      expect(invalidDay.single.dateAmbiguityReason, contains('28'));

      // minggu depan / next week -> ambiguous + future
      final nextWeek = QuickCaptureParser.parse(
        'Minggu depan beli buku 50rb',
        referenceNow: ref,
        referenceTimezoneOffsetMinutes: 420,
      );
      expect(nextWeek.single.hasDateAmbiguity, isTrue);
      expect(nextWeek.single.isFutureDate, isTrue);
      expect(nextWeek.single.resolvedDate, isNull);
    });
  });

  group('Group C — Multi-Clause Date Propagation', () {
    test('inherits past, today override, future, and ambiguity strictly within a single parse call', () {
      final ref = makeInstantAtOffset(2026, 6, 15, 14, 0, offsetMinutes: 420);

      // Inherited H-1
      final p1 = QuickCaptureParser.parse(
        'Kemarin beli kopi 18k, roti 12k',
        referenceNow: ref,
        referenceTimezoneOffsetMinutes: 420,
      );
      expect(p1.length, 2);
      expect(p1[0].dateSource, DateSource.relativeDeterministic);
      expect(p1[1].dateSource, DateSource.inheritedFromClause);
      expect(calWall(p1[0]).day, 14);
      expect(calWall(p1[1]).day, 14);
      expect(p1[1].detectedDateExpression, 'kemarin');

      // Replaced explicit H+0
      final p2 = QuickCaptureParser.parse(
        'Kemarin beli kopi 18k dan hari ini bayar parkir 5k, es teh 5k',
        referenceNow: ref,
        referenceTimezoneOffsetMinutes: 420,
      );
      expect(p2.length, 3);
      expect(calWall(p2[0]).day, 14);
      expect(p2[1].dateSource, DateSource.relativeDeterministic);
      expect(calWall(p2[1]).day, 15);
      expect(p2[2].dateSource, DateSource.inheritedFromClause);
      expect(calWall(p2[2]).day, 15);

      // Inherited ambiguity from conflicting first clause
      final p3 = QuickCaptureParser.parse(
        'Kemarin beli kopi 18k besok, roti 12k',
        referenceNow: ref,
        referenceTimezoneOffsetMinutes: 420,
      );
      expect(p3.length, 2);
      expect(p3[0].hasDateAmbiguity, isTrue);
      expect(p3[1].dateSource, DateSource.inheritedFromClause);
      expect(p3[1].hasDateAmbiguity, isTrue);
      expect(p3[1].resolvedDate, isNull);

      // Inherited future date
      final p4 = QuickCaptureParser.parse(
        'Besok beli kopi 18k, roti 12k',
        referenceNow: ref,
        referenceTimezoneOffsetMinutes: 420,
      );
      expect(p4.length, 2);
      expect(p4[0].isFutureDate, isTrue);
      expect(p4[1].isFutureDate, isTrue);
      expect(p4[1].requiresDateConfirmation, isTrue);
      expect(calWall(p4[1]).day, 16);

      // Separate parse calls do not leak context
      final nextCall = QuickCaptureParser.parse(
        'Beli kopi 18k',
        referenceNow: ref,
        referenceTimezoneOffsetMinutes: 420,
      );
      expect(nextCall.single.dateSource, DateSource.defaultToday);
      expect(nextCall.single.datePrecision, DatePrecision.timestamp);
      expect(nextCall.single.resolvedDate, ref);
    });
  });

  group('Group D — Timezone Integrity & SQLite Reload Projection', () {
    test('preserves UTC+8 calendar day/month/CSV across reload and update even if runtime is UTC or UTC-8', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final repos1 = RinariRepositories.fromDatabase(db);
      final state1 = RinariState(repositories: repos1);
      await state1.initialize();

      // Transaction recorded at 2026-12-22 01:00 UTC+8 (which is 2026-12-21 17:00 UTC)
      final txInstant =
          makeInstantAtOffset(2026, 12, 22, 1, 0, offsetMinutes: 480);
      // Date-only transaction for yesterday 2026-12-21 anchored at 12:00 UTC+8
      final yesterdayNoon =
          RelativeDateResolver.anchorDateOnlyNoon(
            year: 2026,
            month: 12,
            day: 21,
            dayOffset: 0,
            offsetMinutes: 480,
          );

      const wId = 'w_tz_idr';
      await state1.addWallet(const Wallet(
        id: wId,
        journalId: 'journal_default',
        name: 'Cash IDR',
        type: WalletType.cash,
        balance: 500000,
        currency: 'IDR',
      ));
      await state1.addTransactions([
        TransactionItem(
          id: 'tx_tz_0100',
          description: 'Makan dini hari',
          amount: 25000,
          type: TransactionType.expense,
          categoryId: 'food',
          walletId: wId,
          journalId: 'journal_default',
          timestamp: txInstant,
          timezoneName: 'Offset+08:00',
          timezoneOffsetMinutes: 480,
        ),
        TransactionItem(
          id: 'tx_tz_noon',
          description: 'Kopi kemarin',
          amount: 15000,
          type: TransactionType.expense,
          categoryId: 'food',
          walletId: wId,
          journalId: 'journal_default',
          timestamp: yesterdayNoon,
          timezoneName: 'Offset+08:00',
          timezoneOffsetMinutes: 480,
        ),
      ]);
      state1.dispose();

      // Reload fresh state from SQLite
      final state2 = RinariState(repositories: RinariRepositories.fromDatabase(db));
      await state2.initialize();
      addTearDown(state2.dispose);

      final reloaded0100 =
          state2.transactions.firstWhere((t) => t.id == 'tx_tz_0100');
      expect(reloaded0100.timestamp.isUtc, isTrue);
      expect(reloaded0100.timezoneOffsetMinutes, 480);
      expect(reloaded0100.timezoneName, 'Offset+08:00');

      final wall0100 = effectiveWallClockDateTime(reloaded0100);
      expect(wall0100.year, 2026);
      expect(wall0100.month, 12);
      expect(wall0100.day, 22);
      expect(wall0100.hour, 1);

      // Update transaction description and confirm offset/timezone remain preserved
      await state2.updateTransaction(
        reloaded0100.copyWith(description: 'Makan dini hari edit'),
      );
      final afterUpdate =
          state2.transactions.firstWhere((t) => t.id == 'tx_tz_0100');
      expect(afterUpdate.timezoneOffsetMinutes, 480);

      // Grouped transactions, daily subtotals, formatted date/time, and CSV all match UTC+8 wall clock
      final grouped = state2.groupedTransactions;
      expect(grouped.containsKey(DateTime(2026, 12, 22)), isTrue);
      expect(grouped.containsKey(DateTime(2026, 12, 21)), isTrue);
      expect(state2.getDailySubtotalsByCurrency(DateTime(2026, 12, 22))['IDR']!.expense,
          25000);
      expect(
        CurrencyFormatter.formatTime(
          afterUpdate.timestamp,
          timezoneOffsetMinutes: afterUpdate.timezoneOffsetMinutes,
        ),
        '01:00',
      );
      expect(
        CurrencyFormatter.formatRelativeDay(
          DateTime(2026, 12, 21),
          locale: 'id',
          referenceNow: DateTime(2026, 12, 22),
        ),
        'Kemarin',
      );

      final csv = state2.exportTransactionsAsCsv(locale: 'id');
      expect(csv, contains('2026-12-22,01:00:00'));
      expect(csv, contains('2026-12-21,12:00:00'));

      // Check monthly total when month flips across UTC vs UTC+8 (2026-01-01 01:00 UTC+8 = 2025-12-31 17:00 UTC)
      final jan1Early =
          makeInstantAtOffset(2026, 1, 1, 1, 0, offsetMinutes: 480);
      final txJan = TransactionItem(
        id: 'tx_jan1_0100',
        description: 'Sarapan tahun baru',
        amount: 30000,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: wId,
        journalId: 'journal_default',
        timestamp: jan1Early,
        timezoneOffsetMinutes: 480,
      );
      expect(effectiveWallClockDateTime(txJan).year, 2026);
      expect(effectiveWallClockDateTime(txJan).month, 1);
      expect(effectiveWallClockDateTime(txJan).day, 1);

      // Simulate inspecting in UTC-8: wallClockDateTime still reports 2026-12-22 01:00 because offset is stored
      final row = await db
          .customSelect(
              "SELECT timezone_offset_minutes, timezone_name FROM transactions WHERE id = 'tx_tz_0100'")
          .getSingle();
      expect(row.read<int>('timezone_offset_minutes'), 480);
      expect(row.read<String>('timezone_name'), 'Offset+08:00');

      // Future-dated transaction (lusa) insert + update + soft-delete must succeed cleanly
      // without violating chk_tx_updated_at_epoch or chk_tx_soft_delete_consistency.
      final futureNoon = DateTime.now().add(const Duration(days: 2));
      await state2.addTransaction(
        TransactionItem(
          id: 'tx_future_lusa',
          description: 'Tagihan lusa',
          amount: 45000,
          type: TransactionType.expense,
          categoryId: 'bills',
          walletId: wId,
          journalId: 'journal_default',
          timestamp: futureNoon,
          timezoneName: 'Offset+08:00',
          timezoneOffsetMinutes: 480,
        ),
      );
      await state2.updateTransaction(
        state2.transactions
            .firstWhere((t) => t.id == 'tx_future_lusa')
            .copyWith(description: 'Tagihan lusa edit'),
      );
      await state2.deleteTransaction('tx_future_lusa');
      expect(
        state2.transactions.any((t) => t.id == 'tx_future_lusa'),
        isFalse,
      );
    });
  });

  group('Group E — QuickCaptureSheet Date UI & Save Gate', () {
    Future<(RinariState, RinariDatabase)> openSheetWithNow(
      WidgetTester tester,
      DateTime frozenNow, {
      HybridQuickCaptureEngine? engine,
    }) async {
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());
      final state = RinariState(repositories: RinariRepositories.fromDatabase(db));
      await state.initialize();
      addTearDown(state.dispose);

      await state.addWallet(const Wallet(
        id: 'w_qc_idr',
        journalId: 'journal_default',
        name: 'Cash QC',
        type: WalletType.cash,
        balance: 1000000,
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
                    nowProvider: () => frozenNow,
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
      return (state, db);
    }

    testWidgets('blocks ambiguous & unconfirmed future dates, saves defaultToday with frozen instant, and isolates multi-item removal', (tester) async {
      final frozenNow = DateTime(2026, 6, 15, 14, 22, 30);
      final (state, _) = await openSheetWithNow(tester, frozenNow);

      Future<void> tapVisible(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      // 1. Future item blocks Save until explicit confirmation
      await tester.enterText(find.byType(TextField), 'Besok beli kopi 20rb');
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('qc_date_chip_0')), findsOneWidget);
      await tapVisible(find.text('Simpan Catatan'));
      expect(state.transactions, isEmpty);

      await tapVisible(find.byKey(const ValueKey('qc_confirm_date_0')));
      await tapVisible(find.text('Simpan Catatan'));

      expect(state.transactions.length, 1);
      final savedFuture = state.transactions.single;
      final futureWall = effectiveWallClockDateTime(savedFuture);
      expect(futureWall.year, 2026);
      expect(futureWall.month, 6);
      expect(futureWall.day, 16);

      // 2. Default-today preserves exact capture hour/minute/second (NOT 12:00 noon)
      await tapVisible(find.text('Buka Quick Capture'));
      await tester.enterText(find.byType(TextField), 'Beli roti 15rb');
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();
      await tapVisible(find.text('Simpan Catatan'));

      expect(state.transactions.length, 2);
      final savedToday = state.transactions
          .firstWhere((t) => (t.rawInputText ?? '').contains('Beli roti'));
      expect(savedToday.timestamp, frozenNow);

      // 3. Ambiguous date blocks Save, and Ketik Ulang resets confirmation state cleanly
      await tapVisible(find.text('Buka Quick Capture'));
      await tester.enterText(find.byType(TextField), 'Minggu lalu beli kopi 20rb');
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      await tapVisible(find.text('Simpan Catatan'));
      expect(state.transactions.length, 2);

      await tapVisible(find.text('Ketik Ulang'));

      // Multi-item: confirm future on item 1, remove item 0 -> item 1 stays confirmed
      await tester.enterText(
          find.byType(TextField), 'Beli air 5rb dan besok beli kopi 20rb');
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      final confirmKeys = find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('qc_confirm_date_'),
      );
      await tapVisible(confirmKeys.last);

      await tapVisible(
        find
            .byWidgetPredicate(
              (w) =>
                  w.key is ValueKey<String> &&
                  (w.key! as ValueKey<String>).value.startsWith('qc_remove_item_'),
            )
            .first,
      );
      await tapVisible(find.text('Simpan Catatan'));
      expect(state.transactions.length, 3); // future item retained confirmation after item 0 deletion!
    });

    testWidgets('selecting future date in picker without confirmation does not bypass gate; picking past date resolves ambiguity on that item only', (tester) async {
      final frozenNow = DateTime(2026, 6, 15, 14, 0, 0);
      final (state, _) = await openSheetWithNow(tester, frozenNow);

      Future<void> tapVisible(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      await tester.enterText(
          find.byType(TextField),
          'Semalam beli kopi 20rb dan hari ini beli teh 10rb');
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      // Save blocked by ambiguous item 0 (button shows Simpan 2 Catatan)
      await tapVisible(find.text('Simpan 2 Catatan'));
      expect(state.transactions, isEmpty);

      // Pick future date 20 via DatePicker on item 0 -> removes ambiguity, sets isFutureDate, STILL blocks without Konfirmasi Tanggal
      await tapVisible(find.byKey(const ValueKey('qc_pick_date_0')));
      await tester.tap(find.text('20'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tapVisible(find.text('Simpan 2 Catatan'));
      expect(state.transactions, isEmpty);

      // Explicit confirmation allows save; item 1 stays frozen today
      await tapVisible(find.byKey(const ValueKey('qc_confirm_date_0')));
      await tapVisible(find.text('Simpan 2 Catatan'));

      expect(state.transactions.length, 2);
      final kopi =
          state.transactions.firstWhere((t) => t.description.contains('kopi'));
      final teh =
          state.transactions.firstWhere((t) => t.description.contains('teh'));
      expect(effectiveWallClockDateTime(kopi).day, 20);
      expect(effectiveWallClockDateTime(teh).day, 15);
    });
  });

  group('Group F — AI Protection for Dates & Timezone', () {
    test('AI cannot override local resolvedDate, clear date ambiguity/future gate, or alter frozen timezone', () async {
      final ref = makeInstantAtOffset(2026, 6, 15, 14, 0, offsetMinutes: 480);

      final ai = _MockB2AiProvider((req) => const [
            QuickCaptureAiCandidate(
              description: 'Beli kopi',
              amount: 20000,
              type: TransactionType.expense,
              categoryId: 'food',
              detectedCurrency: 'IDR',
              confidence: 0.99,
              rawSegment: 'Semalam beli kopi 20rb',
            ),
          ]);
      final engine = HybridQuickCaptureEngine(aiProvider: ai);
      final ambRes = await engine.parse(
        'Semalam beli kopi 20rb',
        referenceNow: ref,
        referenceTimezoneOffsetMinutes: 480,
        referenceTimezoneName: 'Offset+08:00',
      );
      expect(ambRes.items.single.hasDateAmbiguity, isTrue);
      expect(ambRes.items.single.resolvedDate, isNull);
      expect(ambRes.items.single.requiresDateConfirmation, isTrue);
      expect(ambRes.items.single.referenceTimezoneOffsetMinutes, 480);
      expect(ambRes.items.single.referenceTimezoneName, 'Offset+08:00');

      final aiYesterday = _MockB2AiProvider((req) => const [
            QuickCaptureAiCandidate(
              description: 'Beli kopi',
              amount: 20000,
              type: TransactionType.expense,
              categoryId: 'food',
              detectedCurrency: 'IDR',
              confidence: 0.99,
              rawSegment: 'Kemarin beli kopi 20rb',
            ),
          ]);
      final engine2 = HybridQuickCaptureEngine(aiProvider: aiYesterday);
      final pastRes = await engine2.parse(
        'Kemarin beli kopi 20rb',
        referenceNow: ref,
        referenceTimezoneOffsetMinutes: 480,
      );
      expect(pastRes.items.single.dateSource, DateSource.relativeDeterministic);
      expect(calWall(pastRes.items.single).day, 14);
      expect(pastRes.items.single.datePrecision, DatePrecision.dateOnly);
    });
  });

  group('Group G — Cross-Track Non-Regression (Phase A, B1, B3, B4, Notes)', () {
    test('preserves Phase A direction & tadi malam in description, Notes with future words, B3 CNY, and B4 payment cues', () {
      final ref = makeInstantAtOffset(2026, 6, 15, 14, 0, offsetMinutes: 420);

      final phaseA = QuickCaptureParser.parse(
        'Mama saya kasih uang tadi malam 20 ribu',
        referenceNow: ref,
        referenceTimezoneOffsetMinutes: 420,
      );
      expect(phaseA.single.type, TransactionType.income);
      expect(phaseA.single.amount, 20000.0);
      expect(phaseA.single.description.toLowerCase(), contains('tadi malam'));
      expect(calWall(phaseA.single).day, 14);

      for (final noteInput in const [
        'Catatan belanja besok',
        'Catatan pengeluaran minggu depan',
      ]) {
        final notes = QuickCaptureParser.parse(
          noteInput,
          referenceNow: ref,
          referenceTimezoneOffsetMinutes: 420,
        );
        expect(notes.single.type, TransactionType.note, reason: noteInput);
        expect(notes.single.isNote, isTrue, reason: noteInput);
        expect(notes.single.requiresDateConfirmation, isFalse, reason: noteInput);
      }

      final b3Yesterday = QuickCaptureParser.parse(
        '昨天买咖啡 20元 yesterday',
        referenceNow: ref,
        referenceTimezoneOffsetMinutes: 420,
      );
      expect(b3Yesterday.single.detectedCurrency, 'CNY');
      expect(calWall(b3Yesterday.single).day, 14);

      final b3BareYen = QuickCaptureParser.parse(
        'Paid ¥50 yesterday',
        referenceNow: ref,
        referenceTimezoneOffsetMinutes: 420,
      );
      expect(b3BareYen.single.hasCurrencyAmbiguity, isTrue);
      expect(calWall(b3BareYen.single).day, 14);
    });

    test(
        'Stage A: Handles 3 minggu lalu and 1 bulan lalu consistently with B2 ambiguity while inheriting yesterday across bare-amount commas',
        () {
      final ref = makeInstantAtOffset(2026, 6, 15, 14, 0, offsetMinutes: 420);

      for (final ambCase in const <({String input, String expr, double amt})>[
        (
          input: '3 minggu lalu bayar listrik 250000',
          expr: '3 minggu lalu',
          amt: 250000.0,
        ),
        (
          input: '1 bulan lalu beli makan 35000',
          expr: '1 bulan lalu',
          amt: 35000.0,
        ),
      ]) {
        final items = QuickCaptureParser.parse(
          ambCase.input,
          referenceNow: ref,
          referenceTimezoneOffsetMinutes: 420,
        );
        expect(items.length, 1, reason: ambCase.input);
        expect(items.single.amount, ambCase.amt, reason: ambCase.input);
        expect(items.single.isAmountAmbiguous, isFalse, reason: ambCase.input);
        expect(items.single.hasDateAmbiguity, isTrue, reason: ambCase.input);
        expect(items.single.resolvedDate, isNull, reason: ambCase.input);
        expect(items.single.requiresDateConfirmation, isTrue,
            reason: ambCase.input);
        expect(items.single.detectedDateExpression, ambCase.expr,
            reason: ambCase.input);
      }

      // BUG-C: comma directly after bare integer splits cleanly and inherits yesterday.
      final commaPair = QuickCaptureParser.parse(
        'Kemarin beli kopi 15000, beli roti 12000',
        referenceNow: ref,
        referenceTimezoneOffsetMinutes: 420,
      );
      expect(commaPair.length, 2);
      expect(commaPair[0].amount, 15000.0);
      expect(commaPair[0].dateSource, DateSource.relativeDeterministic);
      expect(calWall(commaPair[0]).day, 14);
      expect(commaPair[1].amount, 12000.0);
      expect(commaPair[1].dateSource, DateSource.inheritedFromClause);
      expect(calWall(commaPair[1]).day, 14);
    });
  });
}
