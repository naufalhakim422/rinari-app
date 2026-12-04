/// Internal lexical candidate token contract and UTF-16 source mapping for
/// Quick Capture B1 Phase 2 (Candidate Extraction).
///
/// Phase 2.1 defines the immutable internal data contract only. It intentionally
/// avoids importing `quick_capture_parser.dart` (no circular dependency) and
/// does not implement regex scanning, context scoring, or arithmetic solving.
library;

/// Lexical source of currency metadata attached locally to an extracted token.
///
/// Kept internal to `amount_candidate_extractor.dart` to decouple lexical
/// extraction from the Phase 1 public `CurrencySource` contract until Phase 2.4.
enum ExtractedCurrencySource {
  none,
  explicit,
  contextualId,
}

/// Initial lexical classification of an extracted candidate token.
enum CandidateTokenKind {
  integer,
  decimal,
  scaledNumber,
  percentage,
  currencyQualifiedNumber,
  unsupportedNumericToken,
}

/// Supported numeric scale multipliers across Indonesian/English and CJK.
enum CandidateScaleKind {
  none(1.0),
  slangId(1.0),
  ribu(1000.0),
  juta(1000000.0),
  cjkQian(1000.0),
  cjkWan(10000.0),
  cjkYi(100000000.0);

  final double multiplier;
  const CandidateScaleKind(this.multiplier);
}

/// Grouping and decimal separator convention detected on the raw token.
enum NumericGroupingStyle {
  none,
  dotThousands,
  commaThousands,
  dotDecimal,
  commaDecimal,
  mixedThousandsDotDecimal,
  mixedThousandsCommaDecimal,
  malformed,
}

/// Immutable scale metadata attached to an [ExtractedAmountCandidate].
class CandidateScale {
  static const CandidateScale none = CandidateScale(
    kind: CandidateScaleKind.none,
    multiplier: 1.0,
  );

  final CandidateScaleKind kind;
  final double multiplier;
  final String? rawScaleText;

  const CandidateScale({
    required this.kind,
    required this.multiplier,
    this.rawScaleText,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CandidateScale &&
          runtimeType == other.runtimeType &&
          kind == other.kind &&
          multiplier == other.multiplier &&
          rawScaleText == other.rawScaleText;

  @override
  int get hashCode => Object.hash(kind, multiplier, rawScaleText);

  @override
  String toString() =>
      'CandidateScale(kind: $kind, multiplier: $multiplier, rawScaleText: $rawScaleText)';
}

/// Immutable UTF-16 code-unit interval `[start, end)` in an input string.
class SourceSpan {
  final int start;
  final int end;

  const SourceSpan({
    required this.start,
    required this.end,
  });

  int get length => end - start;

  String slice(String sourceText) => sourceText.substring(start, end);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SourceSpan &&
          runtimeType == other.runtimeType &&
          start == other.start &&
          end == other.end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'SourceSpan(start: $start, end: $end)';
}

/// Immutable internal representation of a numeric/monetary candidate token.
///
/// Uses a private `const` generative constructor behind the release-safe
/// [ExtractedAmountCandidate.create] factory so span and invariant checks are
/// enforced identically in debug and release builds.
class ExtractedAmountCandidate {
  final int start;
  final int end;
  final String rawText;
  final double? parsedValue;
  final double? normalizedValue;
  final CandidateTokenKind kind;
  final bool isPercentage;
  final String? currencyCode;
  final ExtractedCurrencySource currencySource;
  final CandidateScale scale;
  final bool hasUnsupportedFraction;
  final String? fractionalPart;
  final bool isNegative;
  final NumericGroupingStyle groupingStyle;
  final bool isValid;
  final String? invalidReason;

  const ExtractedAmountCandidate._({
    required this.start,
    required this.end,
    required this.rawText,
    required this.parsedValue,
    required this.normalizedValue,
    required this.kind,
    required this.isPercentage,
    required this.currencyCode,
    required this.currencySource,
    required this.scale,
    required this.hasUnsupportedFraction,
    required this.fractionalPart,
    required this.isNegative,
    required this.groupingStyle,
    required this.isValid,
    required this.invalidReason,
  });

  /// Constructs an immutable [ExtractedAmountCandidate] after enforcing all
  /// span, raw-slice, numeric, currency, and token consistency invariants.
  factory ExtractedAmountCandidate.create({
    required String sourceText,
    required int start,
    required int end,
    required String rawText,
    double? parsedValue,
    double? normalizedValue,
    required CandidateTokenKind kind,
    bool isPercentage = false,
    String? currencyCode,
    ExtractedCurrencySource currencySource = ExtractedCurrencySource.none,
    CandidateScale scale = CandidateScale.none,
    bool hasUnsupportedFraction = false,
    String? fractionalPart,
    bool isNegative = false,
    NumericGroupingStyle groupingStyle = NumericGroupingStyle.none,
    bool isValid = true,
    String? invalidReason,
  }) {
    if (start < 0 || start > sourceText.length) {
      throw RangeError.range(start, 0, sourceText.length, 'start');
    }
    if (end < start || end > sourceText.length) {
      throw RangeError.range(end, start, sourceText.length, 'end');
    }
    if (start == end) {
      throw ArgumentError.value(
        end,
        'end',
        'Candidate span [$start, $end) must be non-empty (start < end).',
      );
    }

    final expectedRaw = sourceText.substring(start, end);
    if (rawText != expectedRaw) {
      throw ArgumentError.value(
        rawText,
        'rawText',
        'Must equal sourceText.substring($start, $end) ("$expectedRaw").',
      );
    }

    if (!scale.multiplier.isFinite || scale.multiplier <= 0) {
      throw ArgumentError.value(
        scale.multiplier,
        'scale.multiplier',
        'Scale multiplier must be finite and positive.',
      );
    }

    if (currencyCode != null && currencyCode.trim().isEmpty) {
      throw ArgumentError.value(
        currencyCode,
        'currencyCode',
        'currencyCode cannot be blank when non-null.',
      );
    }

    if ((currencyCode == null) !=
        (currencySource == ExtractedCurrencySource.none)) {
      throw ArgumentError(
        'currencyCode and currencySource must agree: non-null currencyCode requires non-none currencySource.',
      );
    }

    if (kind == CandidateTokenKind.percentage) {
      if (!isPercentage) {
        throw ArgumentError.value(
          isPercentage,
          'isPercentage',
          'Percentage candidate must set isPercentage = true.',
        );
      }
      if (currencyCode != null ||
          currencySource != ExtractedCurrencySource.none) {
        throw ArgumentError(
          'Percentage candidate must not carry currencyCode or non-none currencySource.',
        );
      }
    } else if (isPercentage &&
        kind != CandidateTokenKind.unsupportedNumericToken) {
      throw ArgumentError.value(
        isPercentage,
        'isPercentage',
        'Only percentage or unsupportedNumericToken candidates may set isPercentage = true.',
      );
    }

    if ((kind == CandidateTokenKind.unsupportedNumericToken || isNegative) &&
        isValid) {
      throw ArgumentError.value(
        isValid,
        'isValid',
        'Negative or unsupported candidates must set isValid = false.',
      );
    }

    if (!isValid) {
      if (invalidReason == null || invalidReason.trim().isEmpty) {
        throw ArgumentError.value(
          invalidReason,
          'invalidReason',
          'Invalid candidates must provide a non-empty invalidReason.',
        );
      }
    } else {
      if (parsedValue == null || !parsedValue.isFinite) {
        throw ArgumentError.value(
          parsedValue,
          'parsedValue',
          'Valid candidates must have a finite non-null parsedValue.',
        );
      }
      if (normalizedValue == null || !normalizedValue.isFinite) {
        throw ArgumentError.value(
          normalizedValue,
          'normalizedValue',
          'Valid candidates must have a finite non-null normalizedValue.',
        );
      }
    }

    if (!hasUnsupportedFraction && fractionalPart != null) {
      throw ArgumentError.value(
        fractionalPart,
        'fractionalPart',
        'fractionalPart must be null when hasUnsupportedFraction is false.',
      );
    }

    return ExtractedAmountCandidate._(
      start: start,
      end: end,
      rawText: rawText,
      parsedValue: parsedValue,
      normalizedValue: normalizedValue,
      kind: kind,
      isPercentage: isPercentage,
      currencyCode: currencyCode,
      currencySource: currencySource,
      scale: scale,
      hasUnsupportedFraction: hasUnsupportedFraction,
      fractionalPart: fractionalPart,
      isNegative: isNegative,
      groupingStyle: groupingStyle,
      isValid: isValid,
      invalidReason: invalidReason,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ExtractedAmountCandidate &&
          runtimeType == other.runtimeType &&
          start == other.start &&
          end == other.end &&
          rawText == other.rawText &&
          parsedValue == other.parsedValue &&
          normalizedValue == other.normalizedValue &&
          kind == other.kind &&
          isPercentage == other.isPercentage &&
          currencyCode == other.currencyCode &&
          currencySource == other.currencySource &&
          scale == other.scale &&
          hasUnsupportedFraction == other.hasUnsupportedFraction &&
          fractionalPart == other.fractionalPart &&
          isNegative == other.isNegative &&
          groupingStyle == other.groupingStyle &&
          isValid == other.isValid &&
          invalidReason == other.invalidReason;

  @override
  int get hashCode => Object.hash(
        start,
        end,
        rawText,
        parsedValue,
        normalizedValue,
        kind,
        isPercentage,
        currencyCode,
        currencySource,
        scale,
        hasUnsupportedFraction,
        fractionalPart,
        isNegative,
        groupingStyle,
        isValid,
        invalidReason,
      );

  @override
  String toString() =>
      'ExtractedAmountCandidate(start: $start, end: $end, rawText: $rawText, parsedValue: $parsedValue, normalizedValue: $normalizedValue, kind: $kind, isPercentage: $isPercentage, currencyCode: $currencyCode, currencySource: $currencySource, scale: $scale, hasUnsupportedFraction: $hasUnsupportedFraction, fractionalPart: $fractionalPart, isNegative: $isNegative, groupingStyle: $groupingStyle, isValid: $isValid, invalidReason: $invalidReason)';
}

/// Immutable source-to-normalized text projection with exact UTF-16 code-unit
/// span mapping back into [sourceText].
class NormalizedSourceText {
  static final RegExp _whitespaceRegex = RegExp(r'\s');

  final String sourceText;
  final String normalizedText;
  final List<int> _normToSourceStart;
  final List<int> _normToSourceEnd;

  const NormalizedSourceText._({
    required this.sourceText,
    required this.normalizedText,
    required List<int> normToSourceStart,
    required List<int> normToSourceEnd,
  })  : _normToSourceStart = normToSourceStart,
        _normToSourceEnd = normToSourceEnd;

  /// Builds an immutable [NormalizedSourceText] from [sourceText].
  ///
  /// Whitespace-only or empty input produces `normalizedText == ""` and empty
  /// unmodifiable mapping lists without throwing.
  factory NormalizedSourceText.fromSource(String sourceText) {
    if (sourceText.isEmpty) {
      return NormalizedSourceText._(
        sourceText: sourceText,
        normalizedText: '',
        normToSourceStart: List<int>.unmodifiable(const <int>[]),
        normToSourceEnd: List<int>.unmodifiable(const <int>[]),
      );
    }

    final buffer = StringBuffer();
    final starts = <int>[];
    final ends = <int>[];

    int utf16Index = 0;
    int? pendingWsStart;
    int? pendingWsEnd;
    bool hasEmittedAny = false;

    for (final rune in sourceText.runes) {
      final int unitLength = rune > 0xFFFF ? 2 : 1;
      final int runeStart = utf16Index;
      final int runeEnd = utf16Index + unitLength;
      utf16Index = runeEnd;

      if (_isBidiMark(rune)) {
        continue;
      }

      if (_isArabicDiacriticOrTatweel(rune)) {
        // Attach trailing harakat/tatweel to the preceding non-whitespace character
        // so source spans retain the full accented word in [start, end).
        if (hasEmittedAny && pendingWsStart == null && ends.isNotEmpty) {
          ends[ends.length - 1] = runeEnd;
        }
        continue;
      }

      if (_isWhitespaceRune(rune)) {
        if (hasEmittedAny) {
          pendingWsStart ??= runeStart;
          pendingWsEnd = runeEnd;
        }
        continue;
      }

      if (pendingWsStart != null) {
        buffer.write(' ');
        starts.add(pendingWsStart);
        ends.add(pendingWsEnd!);
        pendingWsStart = null;
        pendingWsEnd = null;
      }

      final int mappedRune = _mapRuneForParsing(rune);
      buffer.writeCharCode(mappedRune);

      // Keep mapping length aligned 1:1 with UTF-16 code units in normalizedText.
      final int emittedUnits = mappedRune > 0xFFFF ? 2 : 1;
      for (int i = 0; i < emittedUnits; i++) {
        starts.add(runeStart);
        ends.add(runeEnd);
      }
      hasEmittedAny = true;
    }

    final normalized = buffer.toString();
    if (normalized.isEmpty) {
      return NormalizedSourceText._(
        sourceText: sourceText,
        normalizedText: '',
        normToSourceStart: List<int>.unmodifiable(const <int>[]),
        normToSourceEnd: List<int>.unmodifiable(const <int>[]),
      );
    }

    return NormalizedSourceText._(
      sourceText: sourceText,
      normalizedText: normalized,
      normToSourceStart: List<int>.unmodifiable(starts),
      normToSourceEnd: List<int>.unmodifiable(ends),
    );
  }

  /// Unmodifiable list mapping each UTF-16 index in [normalizedText] to its
  /// inclusive start offset in [sourceText].
  List<int> get normToSourceStart => _normToSourceStart;

  /// Unmodifiable list mapping each UTF-16 index in [normalizedText] to its
  /// exclusive end offset in [sourceText].
  List<int> get normToSourceEnd => _normToSourceEnd;

  bool get isEmpty => normalizedText.isEmpty;

  bool get isNotEmpty => normalizedText.isNotEmpty;

  int get sourceLength => sourceText.length;

  int get normalizedLength => normalizedText.length;

  /// Maps a non-empty normalized UTF-16 interval `[normStart, normEnd)` back
  /// to the exact [SourceSpan] in [sourceText].
  SourceSpan mapToSourceSpan(int normStart, int normEnd) {
    if (normStart < 0 || normStart > normalizedText.length) {
      throw RangeError.range(normStart, 0, normalizedText.length, 'normStart');
    }
    if (normEnd < normStart || normEnd > normalizedText.length) {
      throw RangeError.range(
        normEnd,
        normStart,
        normalizedText.length,
        'normEnd',
      );
    }
    if (normStart == normEnd) {
      throw ArgumentError.value(
        normEnd,
        'normEnd',
        'Normalized span [$normStart, $normEnd) must be non-empty.',
      );
    }

    return SourceSpan(
      start: _normToSourceStart[normStart],
      end: _normToSourceEnd[normEnd - 1],
    );
  }

  static bool _isBidiMark(int rune) =>
      rune == 0x200E ||
      rune == 0x200F ||
      (rune >= 0x202A && rune <= 0x202E) ||
      (rune >= 0x2066 && rune <= 0x2069);

  static bool _isArabicDiacriticOrTatweel(int rune) =>
      (rune >= 0x064B && rune <= 0x065F) || rune == 0x0670 || rune == 0x0640;

  static bool _isWhitespaceRune(int rune) {
    if (rune <= 0x7F) {
      return rune == 0x20 || (rune >= 0x09 && rune <= 0x0D);
    }
    return _whitespaceRegex.hasMatch(String.fromCharCode(rune));
  }

  static int _mapRuneForParsing(int rune) {
    if (rune >= 0x0660 && rune <= 0x0669) {
      return 0x30 + (rune - 0x0660); // Arabic-Indic ٠-٩ -> 0-9
    }
    if (rune >= 0x06F0 && rune <= 0x06F9) {
      return 0x30 + (rune - 0x06F0); // Eastern Arabic-Indic ۰-۹ -> 0-9
    }
    if (rune >= 0xFF10 && rune <= 0xFF19) {
      return 0x30 + (rune - 0xFF10); // Fullwidth ０-９ -> 0-9
    }
    if (rune == 0x066B || rune == 0xFF0E) {
      return 0x2E; // '.'
    }
    if (rune == 0x066C || rune == 0xFF0C) {
      return 0x2C; // ','
    }
    if (rune == 0xFFE5) {
      return 0xA5; // '¥'
    }
    return rune;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NormalizedSourceText &&
          runtimeType == other.runtimeType &&
          sourceText == other.sourceText &&
          normalizedText == other.normalizedText;

  @override
  int get hashCode => Object.hash(sourceText, normalizedText);

  @override
  String toString() =>
      'NormalizedSourceText(sourceLength: $sourceLength, normalizedLength: $normalizedLength)';
}
