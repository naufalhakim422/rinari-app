import '../utils/transaction_calendar.dart';
import 'multilingual_normalizer.dart';

enum DateSource {
  defaultToday,
  relativeDeterministic,
  inheritedFromClause,
  userConfirmed,
}

enum DatePrecision {
  timestamp,
  dateOnly,
}

class RelativeDateResolution {
  final DateTime? resolvedDate;
  final DateSource dateSource;
  final DatePrecision datePrecision;
  final bool hasDateAmbiguity;
  final bool isFutureDate;
  final String? dateAmbiguityReason;
  final String? detectedDateExpression;
  final String? detectedTimeExpression;
  final int referenceTimezoneOffsetMinutes;
  final String referenceTimezoneName;
  final DateTime? suggestedDate;
  final bool hasExplicitExpression;

  const RelativeDateResolution({
    required this.resolvedDate,
    required this.dateSource,
    required this.datePrecision,
    required this.hasDateAmbiguity,
    required this.isFutureDate,
    this.dateAmbiguityReason,
    this.detectedDateExpression,
    this.detectedTimeExpression,
    required this.referenceTimezoneOffsetMinutes,
    required this.referenceTimezoneName,
    this.suggestedDate,
    required this.hasExplicitExpression,
  });

  RelativeDateResolution asInheritedFromClause() {
    return RelativeDateResolution(
      resolvedDate: resolvedDate,
      dateSource: DateSource.inheritedFromClause,
      datePrecision: datePrecision,
      hasDateAmbiguity: hasDateAmbiguity,
      isFutureDate: isFutureDate,
      dateAmbiguityReason: dateAmbiguityReason,
      detectedDateExpression: detectedDateExpression,
      detectedTimeExpression: detectedTimeExpression,
      referenceTimezoneOffsetMinutes: referenceTimezoneOffsetMinutes,
      referenceTimezoneName: referenceTimezoneName,
      suggestedDate: suggestedDate,
      hasExplicitExpression: false,
    );
  }
}

enum _MatchedDateKind {
  dayOffsetMinus2,
  dayOffsetMinus1,
  dayOffsetZero,
  dayOffsetPlus1Future,
  dayOffsetPlus2Future,
  kelmarinConditional,
  kemarinMalamCutoff,
  morningCutoff,
  noonCutoff,
  afternoonCutoff,
  lastNightCutoff,
  alwaysAmbiguousSemalam,
  alwaysAmbiguousPastWeek,
  alwaysAmbiguousPastPeriod,
  alwaysAmbiguousFutureWeek,
  alwaysAmbiguousWeekday,
  alwaysAmbiguousMonthDayLastMonth,
  alwaysAmbiguousMonthDay,
}

class _DatePatternSpec {
  final _MatchedDateKind kind;
  final RegExp regex;

  _DatePatternSpec(this.kind, String rawLatinPattern)
      : regex = RegExp(
          '(?:^|[^a-z0-9_])($rawLatinPattern)(?=\$|[^a-z0-9_])',
          caseSensitive: false,
        );
}

class _MatchedSpan {
  final int start;
  final int end;
  final String expression;
  final _MatchedDateKind kind;

  const _MatchedSpan({
    required this.start,
    required this.end,
    required this.expression,
    required this.kind,
  });
}

/// Deterministic, offline relative-date & sub-day cutoff resolver for Quick Capture (B2).
///
/// Follows the ratified B2 specification strictly:
/// - Gregorian calendar arithmetic (`DateTime.utc(y, m, d + offset, 12)`)
/// - Date-only anchors stored at creation-time `12:00:00` converted cleanly via
///   [referenceTimezoneOffsetMinutes]
/// - Sub-day cutoffs (`00:00-04:59` ambiguity, `18:00-23:59` for `tadi malam`/`last night`)
/// - Strict lexical separation: `lusa` = H+2 (future), `kemarin lusa` = H-2 (past)
class RelativeDateResolver {
  RelativeDateResolver._();

  static final List<_DatePatternSpec> _orderedSpecs = [
    // Longest / multi-word compounds first so subsets like `kemarin` inside
    // `kemarin lusa` or `lusa` inside `kemarin lusa` never double-match.
    _DatePatternSpec(
      _MatchedDateKind.dayOffsetMinus2,
      r'kemarin\s+lusa|the\s+day\s+before\s+yesterday|(?:dua|2)\s+hari\s+(?:yang\s+)?lalu',
    ),
    _DatePatternSpec(
      _MatchedDateKind.dayOffsetPlus2Future,
      r'the\s+day\s+after\s+tomorrow',
    ),
    _DatePatternSpec(
      _MatchedDateKind.kemarinMalamCutoff,
      r'kemarin\s+malam',
    ),
    _DatePatternSpec(
      _MatchedDateKind.morningCutoff,
      r'tadi\s+pagi|pagi\s+tadi|this\s+morning',
    ),
    _DatePatternSpec(
      _MatchedDateKind.noonCutoff,
      r'tadi\s+siang|siang\s+tadi',
    ),
    _DatePatternSpec(
      _MatchedDateKind.afternoonCutoff,
      r'tadi\s+sore|sore\s+tadi',
    ),
    _DatePatternSpec(
      _MatchedDateKind.lastNightCutoff,
      r'tadi\s+malam|malam\s+tadi|last\s+night',
    ),
    _DatePatternSpec(
      _MatchedDateKind.alwaysAmbiguousMonthDayLastMonth,
      r'(?:tanggal|tgl|tarikh|date)\s+\d{1,2}\s+bulan\s+(?:lalu|lepas|kemarin)',
    ),
    _DatePatternSpec(
      _MatchedDateKind.alwaysAmbiguousMonthDay,
      r'(?:tanggal|tgl|tarikh|date)\s+\d{1,2}',
    ),
    _DatePatternSpec(
      _MatchedDateKind.alwaysAmbiguousWeekday,
      r'hari\s+(?:senin|selasa|rabu|kamis|jumat|sabtu|minggu)\s+(?:lalu|kemarin|lepas|depan|mendatang)',
    ),
    _DatePatternSpec(
      _MatchedDateKind.alwaysAmbiguousFutureWeek,
      r'(?:minggu|pekan)\s+(?:depan|mendatang)|next\s+week',
    ),
    _DatePatternSpec(
      _MatchedDateKind.alwaysAmbiguousPastWeek,
      r'(?:\d+\s+|satu\s+|dua\s+|tiga\s+|empat\s+)?(?:minggu|pekan)\s+(?:yang\s+)?(?:lalu|lepas)|(?:\d+|one|two|three|a)\s+weeks?\s+ago|last\s+week',
    ),
    _DatePatternSpec(
      _MatchedDateKind.alwaysAmbiguousPastPeriod,
      r'(?:\d+\s+|satu\s+|dua\s+|tiga\s+|empat\s+)?(?:bulan|tahun)\s+(?:yang\s+)?(?:lalu|lepas|kemarin)|(?:\d+|one|two|three|a)\s+(?:month|year)s?\s+ago|last\s+(?:month|year)',
    ),
    _DatePatternSpec(
      _MatchedDateKind.alwaysAmbiguousWeekday,
      r'(?:senin|selasa|rabu|kamis|jumat|sabtu|minggu|monday|tuesday|wednesday|thursday|friday|saturday|sunday)\s+(?:lalu|kemarin|lepas|depan|mendatang)|(?:last|next|this\s+past)\s+(?:monday|tuesday|wednesday|thursday|friday|saturday|sunday)',
    ),
    // Single/root relative expressions (after compound rules)
    _DatePatternSpec(
      _MatchedDateKind.dayOffsetZero,
      r'hari\s+ini|today',
    ),
    _DatePatternSpec(
      _MatchedDateKind.dayOffsetMinus1,
      r'kemarin|yesterday',
    ),
    _DatePatternSpec(
      _MatchedDateKind.kelmarinConditional,
      r'kelmarin',
    ),
    _DatePatternSpec(
      _MatchedDateKind.alwaysAmbiguousSemalam,
      r'semalam',
    ),
    _DatePatternSpec(
      _MatchedDateKind.dayOffsetPlus1Future,
      r'besok|esok|tomorrow',
    ),
    _DatePatternSpec(
      _MatchedDateKind.dayOffsetPlus2Future,
      r'lusa',
    ),
  ];

  static final RegExp _strongMalayTokensRegex = RegExp(
    r'(?:^|[^a-z0-9_])(?:ringgit|perbelanjaan|pendapatan|baki|bayaran|pulangkan|menggunakan|makan\s+tengahari|rm)(?=$|[^a-z0-9_])',
    caseSensitive: false,
  );

  static final RegExp _indonesianConflictTokensRegex = RegExp(
    r'(?:^|[^a-z0-9_])(?:ribu|rb|juta|jt|rupiah|rp|aku|gue|gua|gw|uang|kantin|warteg|gopay|ovo|dana|bca|bri|bni|mandiri|gocap|ceban|seceng)(?=$|[^a-z0-9_])',
    caseSensitive: false,
  );

  static final RegExp _extractDayNumRegex = RegExp(r'\d{1,2}');

  /// Converts a [referenceNow] + creation [offsetMinutes] into a UTC-tagged
  /// calendar container whose fields reflect the exact local wall-clock time.
  static DateTime toReferenceWallClock(
    DateTime referenceNow,
    int offsetMinutes,
  ) {
    return DateTime.fromMillisecondsSinceEpoch(
      referenceNow.millisecondsSinceEpoch + offsetMinutes * 60000,
      isUtc: true,
    );
  }

  /// Anchors date-only transactions (`H + dayOffset`) to `12:00:00` in the
  /// creation-time calendar defined by [offsetMinutes], returning the true instant.
  static DateTime anchorDateOnlyNoon({
    required int year,
    required int month,
    required int day,
    required int dayOffset,
    required int offsetMinutes,
  }) {
    final DateTime noonCal = DateTime.utc(year, month, day + dayOffset, 12, 0, 0);
    return DateTime.fromMillisecondsSinceEpoch(
      noonCal.millisecondsSinceEpoch - offsetMinutes * 60000,
      isUtc: true,
    );
  }

  /// Builds a confirmation-ready date-only instant from a picked calendar [pickedDate].
  static DateTime anchorPickedDate({
    required DateTime pickedDate,
    required int offsetMinutes,
  }) {
    return anchorDateOnlyNoon(
      year: pickedDate.year,
      month: pickedDate.month,
      day: pickedDate.day,
      dayOffset: 0,
      offsetMinutes: offsetMinutes,
    );
  }

  /// Validates whether an epoch millisecond value fits SQLite `chk_tx_timestamp_epoch`.
  static bool isWithinDatabaseEpochBounds(DateTime instant) =>
      isEpochWithinSupportedTransactionRange(instant.millisecondsSinceEpoch);

  static RelativeDateResolution resolveClause(
    String clauseText, {
    required DateTime referenceNow,
    int? referenceTimezoneOffsetMinutes,
    String? referenceTimezoneName,
  }) {
    final int offsetMin = (referenceTimezoneOffsetMinutes ??
            referenceNow.timeZoneOffset.inMinutes)
        .clamp(-720, 840);
    final String tzName = (referenceTimezoneName != null &&
            referenceTimezoneName.trim().isNotEmpty)
        ? referenceTimezoneName.trim()
        : resolveDeviceTimezoneName(
            offsetMinutes: offsetMin,
            referenceNow: referenceNow,
          );
    final DateTime refWall = toReferenceWallClock(referenceNow, offsetMin);

    final String normClause = MultilingualNormalizer.normalizeForKeywordMatch(
      MultilingualNormalizer.normalizeForParsing(clauseText),
    );

    final List<_MatchedSpan> spans = <_MatchedSpan>[];
    for (final spec in _orderedSpecs) {
      for (final m in spec.regex.allMatches(normClause)) {
        final String expr = m.group(1)!;
        final int exprEnd = m.end;
        final int exprStart = exprEnd - expr.length;
        final bool overlaps = spans.any(
          (existing) => !(exprEnd <= existing.start || exprStart >= existing.end),
        );
        if (!overlaps) {
          spans.add(
            _MatchedSpan(
              start: exprStart,
              end: exprEnd,
              expression: expr,
              kind: spec.kind,
            ),
          );
        }
      }
    }
    spans.sort((a, b) => a.start.compareTo(b.start));

    if (spans.isEmpty) {
      return RelativeDateResolution(
        resolvedDate: referenceNow,
        dateSource: DateSource.defaultToday,
        datePrecision: DatePrecision.timestamp,
        hasDateAmbiguity: false,
        isFutureDate: false,
        dateAmbiguityReason: null,
        detectedDateExpression: null,
        detectedTimeExpression: null,
        referenceTimezoneOffsetMinutes: offsetMin,
        referenceTimezoneName: tzName,
        hasExplicitExpression: false,
      );
    }

    final List<_SingleTokenOutcome> outcomes = <_SingleTokenOutcome>[
      for (final span in spans)
        _evaluateToken(
          span: span,
          normClause: normClause,
          refWall: refWall,
          offsetMin: offsetMin,
        ),
    ];

    final String combinedExpr = spans.map((s) => s.expression).join(', ');
    final bool anyFuture = outcomes.any((o) => o.isFutureDate);

    // Any ambiguous token marks the whole clause ambiguous.
    final _SingleTokenOutcome? firstAmbiguous =
        outcomes.where((o) => o.isAmbiguous).firstOrNull;
    if (firstAmbiguous != null) {
      return RelativeDateResolution(
        resolvedDate: null,
        dateSource: DateSource.relativeDeterministic,
        datePrecision: DatePrecision.dateOnly,
        hasDateAmbiguity: true,
        isFutureDate: anyFuture,
        dateAmbiguityReason: firstAmbiguous.ambiguityReason,
        detectedDateExpression: combinedExpr,
        detectedTimeExpression: null,
        referenceTimezoneOffsetMinutes: offsetMin,
        referenceTimezoneName: tzName,
        suggestedDate: firstAmbiguous.suggestedDate,
        hasExplicitExpression: true,
      );
    }

    // Multiple non-ambiguous tokens must agree on the same calendar day offset.
    final Set<int> distinctOffsets =
        outcomes.map((o) => o.dayOffset!).toSet();
    if (distinctOffsets.length > 1) {
      return RelativeDateResolution(
        resolvedDate: null,
        dateSource: DateSource.relativeDeterministic,
        datePrecision: DatePrecision.dateOnly,
        hasDateAmbiguity: true,
        isFutureDate: anyFuture,
        dateAmbiguityReason:
            'Terdeteksi beberapa ekspresi tanggal yang bertentangan ("$combinedExpr"). Pilih tanggal transaksi secara manual.',
        detectedDateExpression: combinedExpr,
        detectedTimeExpression: null,
        referenceTimezoneOffsetMinutes: offsetMin,
        referenceTimezoneName: tzName,
        hasExplicitExpression: true,
      );
    }

    final int resolvedDayOffset = distinctOffsets.single;
    final DateTime anchored = anchorDateOnlyNoon(
      year: refWall.year,
      month: refWall.month,
      day: refWall.day,
      dayOffset: resolvedDayOffset,
      offsetMinutes: offsetMin,
    );

    if (!isWithinDatabaseEpochBounds(anchored)) {
      return RelativeDateResolution(
        resolvedDate: null,
        dateSource: DateSource.relativeDeterministic,
        datePrecision: DatePrecision.dateOnly,
        hasDateAmbiguity: true,
        isFutureDate: anyFuture,
        dateAmbiguityReason:
            'Tanggal "$combinedExpr" berada di luar rentang tahun penyimpanan yang didukung (2024–2050). Pilih tanggal yang valid.',
        detectedDateExpression: combinedExpr,
        detectedTimeExpression: null,
        referenceTimezoneOffsetMinutes: offsetMin,
        referenceTimezoneName: tzName,
        hasExplicitExpression: true,
      );
    }

    return RelativeDateResolution(
      resolvedDate: anchored,
      dateSource: DateSource.relativeDeterministic,
      datePrecision: DatePrecision.dateOnly,
      hasDateAmbiguity: false,
      isFutureDate: resolvedDayOffset > 0 || anyFuture,
      dateAmbiguityReason: null,
      detectedDateExpression: combinedExpr,
      detectedTimeExpression: null,
      referenceTimezoneOffsetMinutes: offsetMin,
      referenceTimezoneName: tzName,
      hasExplicitExpression: true,
    );
  }

  static _SingleTokenOutcome _evaluateToken({
    required _MatchedSpan span,
    required String normClause,
    required DateTime refWall,
    required int offsetMin,
  }) {
    final int hour = refWall.hour;
    switch (span.kind) {
      case _MatchedDateKind.dayOffsetZero:
        return const _SingleTokenOutcome.resolved(dayOffset: 0);
      case _MatchedDateKind.dayOffsetMinus1:
        return const _SingleTokenOutcome.resolved(dayOffset: -1);
      case _MatchedDateKind.dayOffsetMinus2:
        return const _SingleTokenOutcome.resolved(dayOffset: -2);
      case _MatchedDateKind.dayOffsetPlus1Future:
        return const _SingleTokenOutcome.resolved(
          dayOffset: 1,
          isFutureDate: true,
        );
      case _MatchedDateKind.dayOffsetPlus2Future:
        return const _SingleTokenOutcome.resolved(
          dayOffset: 2,
          isFutureDate: true,
        );

      case _MatchedDateKind.kelmarinConditional:
        final bool hasStrongMalay = _strongMalayTokensRegex.hasMatch(normClause);
        final bool hasIdConflict =
            _indonesianConflictTokensRegex.hasMatch(normClause);
        if (hasStrongMalay && !hasIdConflict) {
          return const _SingleTokenOutcome.resolved(dayOffset: -1);
        }
        return _SingleTokenOutcome.ambiguous(
          reason:
              'Kata "${span.expression}" dapat berarti kemarin (H-1) atau dua hari lalu (H-2). Pilih tanggal secara manual.',
          suggestedDate: anchorDateOnlyNoon(
            year: refWall.year,
            month: refWall.month,
            day: refWall.day,
            dayOffset: -1,
            offsetMinutes: offsetMin,
          ),
        );

      case _MatchedDateKind.kemarinMalamCutoff:
        if (hour >= 5 && hour <= 23) {
          return const _SingleTokenOutcome.resolved(dayOffset: -1);
        }
        return const _SingleTokenOutcome.ambiguous(
          reason:
              'Ekspresi "kemarin malam" pada dini hari (00:00–04:59) ambigu terhadap pergantian tengah malam. Pilih tanggal secara manual.',
        );

      case _MatchedDateKind.morningCutoff:
        if (hour >= 5 && hour <= 23) {
          return const _SingleTokenOutcome.resolved(dayOffset: 0);
        }
        return _SingleTokenOutcome.ambiguous(
          reason:
              'Ekspresi "${span.expression}" pada dini hari (00:00–04:59) ambigu terhadap pergantian hari. Pilih tanggal secara manual.',
        );

      case _MatchedDateKind.noonCutoff:
        if (hour >= 10 && hour <= 23) {
          return const _SingleTokenOutcome.resolved(dayOffset: 0);
        }
        return _SingleTokenOutcome.ambiguous(
          reason:
              'Ekspresi "${span.expression}" sebelum pukul 10:00 ambigu (hari ini vs kemarin). Pilih tanggal secara manual.',
        );

      case _MatchedDateKind.afternoonCutoff:
        if (hour >= 15 && hour <= 23) {
          return const _SingleTokenOutcome.resolved(dayOffset: 0);
        }
        return _SingleTokenOutcome.ambiguous(
          reason:
              'Ekspresi "${span.expression}" sebelum pukul 15:00 ambigu (hari ini vs kemarin). Pilih tanggal secara manual.',
        );

      case _MatchedDateKind.lastNightCutoff:
        if (hour >= 5 && hour <= 17) {
          return const _SingleTokenOutcome.resolved(dayOffset: -1);
        }
        return _SingleTokenOutcome.ambiguous(
          reason:
              'Ekspresi "${span.expression}" di luar pukul 05:00–17:59 ambigu terhadap malam ini vs kemarin malam. Pilih tanggal secara manual.',
        );

      case _MatchedDateKind.alwaysAmbiguousSemalam:
        return const _SingleTokenOutcome.ambiguous(
          reason:
              'Kata "semalam" ambigu (kemarin vs tadi malam). Pilih tanggal secara manual.',
        );

      case _MatchedDateKind.alwaysAmbiguousPastWeek:
        return _SingleTokenOutcome.ambiguous(
          reason:
              'Ekspresi "${span.expression}" merujuk rentang pekan lalu dan tidak spesifik ke satu hari. Pilih tanggal secara manual.',
        );

      case _MatchedDateKind.alwaysAmbiguousPastPeriod:
        return _SingleTokenOutcome.ambiguous(
          reason:
              'Ekspresi "${span.expression}" merujuk rentang waktu lampau dan tidak spesifik ke satu hari. Pilih tanggal secara manual.',
        );

      case _MatchedDateKind.alwaysAmbiguousFutureWeek:
        return _SingleTokenOutcome.ambiguous(
          isFutureDate: true,
          reason:
              'Ekspresi masa depan "${span.expression}" tidak merujuk satu tanggal spesifik. Pilih tanggal secara manual.',
        );

      case _MatchedDateKind.alwaysAmbiguousWeekday:
        return _SingleTokenOutcome.ambiguous(
          isFutureDate: span.expression.contains('depan') ||
              span.expression.contains('mendatang') ||
              span.expression.contains('next'),
          reason:
              'Ekspresi hari "${span.expression}" perlu konfirmasi tanggal kalender. Pilih tanggal secara manual.',
        );

      case _MatchedDateKind.alwaysAmbiguousMonthDayLastMonth:
        final int? parsedDay =
            int.tryParse(_extractDayNumRegex.firstMatch(span.expression)?.group(0) ?? '');
        if (parsedDay == null || parsedDay < 1 || parsedDay > 31) {
          return _SingleTokenOutcome.ambiguous(
            reason:
                'Tanggal "${span.expression}" tidak valid. Pilih tanggal yang benar secara manual.',
          );
        }
        final DateTime prevMonthAnchor =
            DateTime.utc(refWall.year, refWall.month - 1, 1);
        final int daysInPrevMonth =
            DateTime.utc(prevMonthAnchor.year, prevMonthAnchor.month + 1, 0).day;
        if (parsedDay > daysInPrevMonth) {
          return _SingleTokenOutcome.ambiguous(
            reason:
                'Tanggal $parsedDay tidak tersedia pada bulan lalu ($daysInPrevMonth hari). Pilih tanggal secara manual.',
          );
        }
        return _SingleTokenOutcome.ambiguous(
          reason:
              'Ekspresi "${span.expression}" memerlukan konfirmasi tanggal kalender sebelum disimpan.',
          suggestedDate: DateTime.fromMillisecondsSinceEpoch(
            DateTime.utc(prevMonthAnchor.year, prevMonthAnchor.month, parsedDay, 12)
                    .millisecondsSinceEpoch -
                offsetMin * 60000,
            isUtc: true,
          ),
        );

      case _MatchedDateKind.alwaysAmbiguousMonthDay:
        final int? parsedDay =
            int.tryParse(_extractDayNumRegex.firstMatch(span.expression)?.group(0) ?? '');
        final int daysInCurrentMonth =
            DateTime.utc(refWall.year, refWall.month + 1, 0).day;
        final DateTime? suggestion = (parsedDay != null &&
                parsedDay >= 1 &&
                parsedDay <= daysInCurrentMonth)
            ? DateTime.fromMillisecondsSinceEpoch(
                DateTime.utc(refWall.year, refWall.month, parsedDay, 12)
                        .millisecondsSinceEpoch -
                    offsetMin * 60000,
                isUtc: true,
              )
            : null;
        return _SingleTokenOutcome.ambiguous(
          reason:
              'Ekspresi "${span.expression}" tanpa bulan/tahun yang lengkap bersifat ambigu. Pilih tanggal secara manual.',
          suggestedDate: suggestion,
        );
    }
  }
}

class _SingleTokenOutcome {
  final int? dayOffset;
  final bool isAmbiguous;
  final bool isFutureDate;
  final String? ambiguityReason;
  final DateTime? suggestedDate;

  const _SingleTokenOutcome.resolved({
    required int this.dayOffset,
    this.isFutureDate = false,
  })  : isAmbiguous = false,
        ambiguityReason = null,
        suggestedDate = null;

  const _SingleTokenOutcome.ambiguous({
    required String reason,
    this.isFutureDate = false,
    this.suggestedDate,
  })  : dayOffset = null,
        isAmbiguous = true,
        ambiguityReason = reason;
}
