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

/// Deterministic, offline candidate token extractor for Quick Capture (B1 Phase 2.2).
///
/// Extracts numeric, scaled, percentage, local currency-qualified, and invalid
/// candidate tokens from arbitrary multilingual input while projecting exact
/// `[start, end)` UTF-16 spans back onto the original [sourceText].
///
/// Intentionally does not select final transaction amounts (Phase 2.3) and does
/// not convert to or modify Phase 1 public `AmountCandidate`/`ParsedItem` contracts (Phase 2.4).
class AmountCandidateExtractor {
  AmountCandidateExtractor._();

  // Strictly linear (no nested quantifiers) digit+separator core scanner.
  static final RegExp _numberCoreRegex = RegExp(r'\d+(?:[.,]+\d+)*');
  static final RegExp _repeatedSeparatorRegex = RegExp(r'[.,]{2,}');
  static final RegExp _plainDigitsRegex = RegExp(r'^\d+$');
  static final RegExp _dotThousandsRegex =
      RegExp(r'^[1-9]\d{0,2}(?:\.\d{3})+$');
  static final RegExp _commaThousandsRegex =
      RegExp(r'^[1-9]\d{0,2}(?:,\d{3})+$');
  static final RegExp _singleDotDecimalRegex = RegExp(r'^\d+\.\d+$');
  static final RegExp _singleCommaDecimalRegex = RegExp(r'^\d+,\d+$');

  // Approved scale suffixes: rb, ribu, jt, juta, digit-attached k, and CJK 千/万/億/亿.
  // Anchored via `matchAsPrefix(text, cursor)` — do NOT prefix with `^`, which
  // in Dart RegExp only matches index 0 rather than the cursor offset (F-22A-01).
  // Deferred by product decision: noceng, pego, 萬, rts.
  static final RegExp _leadingScaleRegex = RegExp(
    r'(?:(?<=\d)(k)(?![A-Za-z0-9_])| *(?:(rb|ribu|jt|juta)(?![A-Za-z0-9_])|(千|万|億|亿)))',
    caseSensitive: false,
  );

  // Ratified standalone Indonesian slang aliases (2.2-D). noceng/pego remain deferred.
  static final RegExp _slangIdRegex = RegExp(
    r'(?<![A-Za-z0-9_])(seceng|ceban|gocap)(?![A-Za-z0-9_])',
    caseSensitive: false,
  );

  // Used with `matchAsPrefix(text, coreEnd)` (F-22A-04 zero-substring scan).
  static final RegExp _leadingPercentageRegex = RegExp(
    r' *(?:[%％٪]|(?:persen|percent)(?![A-Za-z0-9_]))',
    caseSensitive: false,
  );

  static final RegExp _japaneseContextRegex = RegExp(
    r'[\u3040-\u309F\u30A0-\u30FF\u31F0-\u31FF]|円|日元|(?<![A-Za-z])(?:JPY|yen)(?![A-Za-z])',
    caseSensitive: false,
  );
  static final RegExp _explicitCnyCueRegex = RegExp(
    r'人民币|(?<![A-Za-z])CN¥|(?<![A-Za-z])(?:CNY|RMB)(?![A-Za-z])',
    caseSensitive: false,
  );
  static final RegExp _foreignCjkDollarCueRegex = RegExp(
    r'新币|新加坡|港币|港元|香港|台币|新台币|台湾|澳元|加元|韩元',
  );
  static final RegExp _bareYenPrefixTailRegex = RegExp(r'¥ *$');
  static final RegExp _bareYenSuffixHeadRegex = RegExp(r' *¥');
  static final RegExp _contextualYuanSuffixHeadRegex =
      RegExp(r' *元(?![旦素老帅首])');

  static bool _hasNonScaleChineseHanzi(String normalizedText) {
    const ignoredChars = '千万億亿元円';
    for (int i = 0; i < normalizedText.length; i++) {
      final int code = normalizedText.codeUnitAt(i);
      if (code >= 0x4E00 && code <= 0x9FFF) {
        if (!ignoredChars.contains(normalizedText[i])) {
          return true;
        }
      }
    }
    return false;
  }

  static String _stripExplicitCnPrefixYen(String normalizedText) {
    return normalizedText.replaceAll(
      RegExp(r'(?<![A-Za-z])CN¥', caseSensitive: false),
      ' ',
    );
  }

  /// Resolves bare `¥` (after normalizing fullwidth `￥` -> `¥`, excluding `CN¥`)
  /// using segment context. Returns `'JPY'`, `'CNY'`, or `null` when ambiguous.
  static String? resolveBareYenCurrency(String normalizedText) {
    if (!_stripExplicitCnPrefixYen(normalizedText).contains('¥')) {
      return null;
    }
    final bool hasJa = _japaneseContextRegex.hasMatch(normalizedText);
    final bool hasExplicitCny = _explicitCnyCueRegex.hasMatch(normalizedText);
    final bool hasZhHanzi = _hasNonScaleChineseHanzi(normalizedText);
    final bool hasForeignCjk =
        _foreignCjkDollarCueRegex.hasMatch(normalizedText);

    if (hasJa && !hasExplicitCny) {
      return 'JPY';
    }
    if (!hasJa && !hasForeignCjk && (hasExplicitCny || hasZhHanzi)) {
      return 'CNY';
    }
    return null;
  }

  static bool _hasReliableChineseContextForYuan(String normalizedText) {
    final bool hasJa = _japaneseContextRegex.hasMatch(normalizedText);
    final bool hasForeignCjk =
        _foreignCjkDollarCueRegex.hasMatch(normalizedText);
    if (hasJa || hasForeignCjk) {
      return false;
    }
    return _explicitCnyCueRegex.hasMatch(normalizedText) ||
        _hasNonScaleChineseHanzi(normalizedText);
  }

  /// True when [sourceText] contains a bare `¥`/`￥` symbol without clear
  /// Japanese or Chinese/CNY disambiguating context (or with conflicting cues).
  static bool hasAmbiguousCurrencySymbol(String sourceText) {
    final norm = NormalizedSourceText.fromSource(sourceText);
    if (norm.isEmpty) return false;
    if (!_stripExplicitCnPrefixYen(norm.normalizedText).contains('¥')) {
      return false;
    }
    return resolveBareYenCurrency(norm.normalizedText) == null;
  }

  // Explicit currency prefixes ordered so `CN¥`/`CNY`/`RMB` and `S$` take
  // precedence over bare/generic tokens. Bare `¥` is intentionally omitted here
  // and resolved strictly via contextual [resolveBareYenCurrency].
  static final List<({String code, RegExp tailRegex})> _prefixCurrencyRules = [
    (
      code: 'CNY',
      tailRegex: RegExp(
        r'(?:(?<![A-Za-z])(?:CNY|RMB)(?![A-Za-z])|(?<![A-Za-z])CN¥|人民币) *$',
        caseSensitive: false,
      ),
    ),
    (
      code: 'SGD',
      tailRegex: RegExp(r'(?<![A-Za-z])(?:SGD(?![A-Za-z])|S\$) *$',
          caseSensitive: false),
    ),
    (
      code: 'MYR',
      tailRegex: RegExp(r'(?<![A-Za-z])(?:MYR|RM)(?![A-Za-z])\.? *$',
          caseSensitive: false),
    ),
    (
      code: 'JPY',
      tailRegex:
          RegExp(r'(?<![A-Za-z])JPY(?![A-Za-z]) *$', caseSensitive: false),
    ),
    (
      code: 'SAR',
      tailRegex:
          RegExp(r'(?<![A-Za-z])SAR(?![A-Za-z]) *$', caseSensitive: false),
    ),
    (
      code: 'EUR',
      tailRegex: RegExp(r'(?:(?<![A-Za-z])EUR(?![A-Za-z])|€) *$',
          caseSensitive: false),
    ),
    (
      code: 'USD',
      tailRegex: RegExp(
          r'(?:(?<![A-Za-z])USD(?![A-Za-z])|(?<![A-Za-z])US\$|(?<![A-Za-z])\$) *$',
          caseSensitive: false),
    ),
    (
      code: 'IDR',
      tailRegex: RegExp(r'(?<![A-Za-z0-9_])(?:IDR|Rp)(?![A-Za-z0-9_])\.? *$',
          caseSensitive: false),
    ),
  ];

  // Explicit currency suffixes used with `matchAsPrefix(text, bodyEnd)` (F-22A-04).
  // Bare `¥` and standalone `元` are handled contextually after these rules so
  // `3亿元` keeps its large-number meaning and longer compounds (`新加坡元`,
  // `新元`, `美元`, `欧元`, `日元`) always win first.
  static final List<({String code, RegExp headRegex})> _suffixCurrencyRules = [
    (
      code: 'CNY',
      headRegex: RegExp(
        r' *(?:(?:CNY|RMB|yuan)(?![A-Za-z0-9_])|(?<![A-Za-z])CN¥|人民币)',
        caseSensitive: false,
      ),
    ),
    (
      code: 'SGD',
      headRegex: RegExp(
        r' *(?:(?:SGD|dolar +singapura|singapore +dollars?)(?![A-Za-z0-9_])|S\$|新币|新加坡元|新元|シンガポールドル|دولار +سنغافوري(?=$|[\s.,!?;:،؛]))',
        caseSensitive: false,
      ),
    ),
    (
      code: 'MYR',
      headRegex: RegExp(
        r' *(?:(?:MYR|RM|ringgit)(?![A-Za-z0-9_])|令吉|马币|リンギット|رينغيت(?=$|[\s.,!?;:،؛]))',
        caseSensitive: false,
      ),
    ),
    (
      code: 'JPY',
      headRegex: RegExp(
        r' *(?:(?:JPY|yen)(?![A-Za-z0-9_])|円|日元|ين(?=$|[\s.,!?;:،؛]))',
        caseSensitive: false,
      ),
    ),
    (
      code: 'SAR',
      headRegex: RegExp(
        r' *(?:(?:SAR|riyals?)(?![A-Za-z0-9_])|リヤル|(?:ريالات|ريالا|ريال)(?=$|[\s.,!?;:،؛]))',
        caseSensitive: false,
      ),
    ),
    (
      code: 'EUR',
      headRegex: RegExp(
        r' *(?:(?:EUR|euros?)(?![A-Za-z0-9_])|€|欧元|ユーロ|يورو(?=$|[\s.,!?;:،؛]))',
        caseSensitive: false,
      ),
    ),
    (
      code: 'USD',
      headRegex: RegExp(
        r' *(?:(?:USD|us +dollars?|dollars?|dolar)(?![A-Za-z0-9_])|US\$|\$|美元|美金|ドル|(?:دولارات|دولار)(?=$|[\s.,!?;:،؛]))',
        caseSensitive: false,
      ),
    ),
    (
      code: 'IDR',
      headRegex: RegExp(
        r' *(?:(?:IDR|Rp|rupiah)(?![A-Za-z0-9_])|印尼盾|ルピア|روبية(?=$|[\s.,!?;:،؛]))',
        caseSensitive: false,
      ),
    ),
  ];

  /// Extracts all candidate numeric/monetary tokens from [sourceText] in
  /// deterministic source order.
  ///
  /// Returns an empty unmodifiable list for empty or whitespace-only input.
  static List<ExtractedAmountCandidate> extract(String sourceText) {
    final norm = NormalizedSourceText.fromSource(sourceText);
    if (norm.isEmpty) {
      return List<ExtractedAmountCandidate>.unmodifiable(
        const <ExtractedAmountCandidate>[],
      );
    }

    final text = norm.normalizedText;
    final String? bareYenCurrency = resolveBareYenCurrency(text);
    final bool allowContextualYuan = _hasReliableChineseContextForYuan(text);
    final coreSeeds = <({int start, int end, String rawText, bool isSlang})>[
      for (final m in _numberCoreRegex.allMatches(text))
        (start: m.start, end: m.end, rawText: m.group(0)!, isSlang: false),
      for (final m in _slangIdRegex.allMatches(text))
        (start: m.start, end: m.end, rawText: m.group(0)!, isSlang: true),
    ]..sort((a, b) {
        final cmp = a.start.compareTo(b.start);
        return cmp != 0 ? cmp : a.end.compareTo(b.end);
      });

    final draftTokens = <_RawTokenDraft>[];

    for (final seed in coreSeeds) {
      final int coreStart = seed.start;
      final int coreEnd = seed.end;
      final String rawCore = seed.rawText;

      // 1. Parse numeric core / slang value first so decimal tokens (`1.5k`)
      // do not match integer-attached `k` shorthand (unratified in 2.2-D).
      final _ParsedNumberCore parsedCore =
          seed.isSlang ? _parseSlangCore(rawCore) : _parseNumericCore(rawCore);

      // 2. Check scale(s) immediately following the numeric core (slang tokens
      // encode both their value and `slangId` scale directly).
      final _ScaleMatchResult scaleResult = seed.isSlang
          ? _ScaleMatchResult(
              scale: CandidateScale(
                kind: CandidateScaleKind.slangId,
                multiplier: CandidateScaleKind.slangId.multiplier,
                rawScaleText: rawCore,
              ),
              scaleCount: 1,
              afterScaleEnd: coreEnd,
            )
          : _matchScales(
              text,
              coreEnd,
              allowAttachedK: parsedCore.isValid &&
                  !_isDecimalGrouping(parsedCore.groupingStyle),
            );

      // 3. Check percentage marker only when no scale suffix/slang was consumed.
      int percentageEnd = coreEnd;
      bool isPercentage = false;
      if (!seed.isSlang && scaleResult.scaleCount == 0) {
        final pctMatch = _leadingPercentageRegex.matchAsPrefix(text, coreEnd);
        if (pctMatch != null) {
          isPercentage = true;
          percentageEnd = pctMatch.end;
        }
      }

      // 4. Check unary minus directly attached before coreStart, distinguishing
      // subtraction (`200rb -50rb`, `200rb - 50rb`) and ranges (`300-350rb`).
      int normStart = coreStart;
      bool isUnaryNegative = false;
      if (coreStart > 0 && text[coreStart - 1] == '-') {
        final int minusIdx = coreStart - 1;
        final bool precededByLeftToken = draftTokens.isNotEmpty &&
            _isOnlyHorizontalSpaces(text, draftTokens.last.tokenEnd, minusIdx);
        final bool precededByBoundaryOrSpace = minusIdx == 0 ||
            _isUnaryMinusBoundaryChar(text.codeUnitAt(minusIdx - 1));
        if (!precededByLeftToken && precededByBoundaryOrSpace) {
          isUnaryNegative = true;
          normStart = minusIdx;
        }
      }

      final int bodyEnd =
          isPercentage ? percentageEnd : scaleResult.afterScaleEnd;

      // 5. Try explicit currency prefix binding before normStart (skipped for
      // percentages and unary negative tokens). If the previous token had a
      // provisional suffix currency (`2 JPY 500`, `2rb JPY 500`), scan from
      // `bodyEnd` so the shared currency token can re-bind as a right-hand prefix (F-22A-02).
      String? explicitCurrency;
      int finalStart = normStart;
      int finalEnd = bodyEnd;
      int currencyClaimStart = -1;
      int currencyClaimEnd = -1;

      if (!isPercentage &&
          !isUnaryNegative &&
          !scaleResult.hasStackedScales &&
          parsedCore.isValid) {
        final int prevBound;
        if (draftTokens.isEmpty) {
          prevBound = 0;
        } else {
          final prev = draftTokens.last;
          prevBound =
              prev.suffixCurrencyClaimStart >= 0 ? prev.bodyEnd : prev.tokenEnd;
        }
        if (normStart > prevBound) {
          final int windowStart =
              normStart - 64 > prevBound ? normStart - 64 : prevBound;
          final prefix = _matchPrefixCurrency(
            text.substring(windowStart, normStart),
            bareYenCurrency: bareYenCurrency,
          );
          if (prefix != null) {
            final int candidateClaimStart = windowStart + prefix.relativeStart;
            if (candidateClaimStart >= prevBound) {
              explicitCurrency = prefix.code;
              currencyClaimStart = candidateClaimStart;
              currencyClaimEnd = normStart;
              finalStart = currencyClaimStart;

              // Spec priority rule ("2 JPY 500"): revoke provisional suffix
              // from the left-hand token when claimed as right-hand prefix.
              if (draftTokens.isNotEmpty) {
                final prev = draftTokens.last;
                if (prev.suffixCurrencyClaimStart >= 0 &&
                    prev.suffixCurrencyClaimStart == currencyClaimStart) {
                  draftTokens[draftTokens.length - 1] =
                      prev.withoutSuffixCurrency();
                }
              }
            }
          }
        }
      }

      // 6. If no explicit prefix currency was bound, check explicit currency suffix.
      int suffixCurrStart = -1;
      if (explicitCurrency == null &&
          !isPercentage &&
          !isUnaryNegative &&
          !scaleResult.hasStackedScales &&
          parsedCore.isValid) {
        final suffix = _matchSuffixCurrency(
          text,
          bodyEnd,
          bareYenCurrency: bareYenCurrency,
          allowContextualYuan: allowContextualYuan &&
              scaleResult.scale.kind != CandidateScaleKind.cjkYi &&
              scaleResult.scale.kind != CandidateScaleKind.cjkWan &&
              scaleResult.scale.kind != CandidateScaleKind.cjkQian,
        );
        if (suffix != null) {
          explicitCurrency = suffix.code;
          suffixCurrStart = suffix.claimStart;
          finalEnd = suffix.matchEnd;
        }
      }

      draftTokens.add(
        _RawTokenDraft(
          normStart: finalStart,
          normEnd: finalEnd,
          coreEnd: coreEnd,
          bodyEnd: bodyEnd,
          tokenEnd: finalEnd,
          rawCore: rawCore,
          parsedCore: parsedCore,
          scale: scaleResult.scale,
          hasStackedScales: scaleResult.hasStackedScales,
          isPercentage: isPercentage,
          isUnaryNegative: isUnaryNegative,
          explicitCurrencyCode: explicitCurrency,
          suffixCurrencyClaimStart: suffixCurrStart,
          prefixCurrencyClaimEnd: currencyClaimEnd,
        ),
      );
    }

    if (draftTokens.isEmpty) {
      return List<ExtractedAmountCandidate>.unmodifiable(
        const <ExtractedAmountCandidate>[],
      );
    }

    // 7. Resolve any interval overlaps deterministically & map spans.
    final resolved = _resolveOverlaps(draftTokens);

    final candidates = <ExtractedAmountCandidate>[];
    for (final token in resolved) {
      final span = norm.mapToSourceSpan(token.normStart, token.normEnd);
      final rawText = span.slice(sourceText);
      candidates.add(
        _buildCandidate(
          sourceText: sourceText,
          span: span,
          rawText: rawText,
          token: token,
        ),
      );
    }

    return List<ExtractedAmountCandidate>.unmodifiable(candidates);
  }

  static _ScaleMatchResult _matchScales(
    String text,
    int startPos, {
    required bool allowAttachedK,
  }) {
    int cursor = startPos;
    CandidateScale firstScale = CandidateScale.none;
    int scaleCount = 0;

    while (cursor < text.length) {
      final match = _leadingScaleRegex.matchAsPrefix(text, cursor);
      if (match == null) {
        break;
      }
      if (match.group(1) != null && !allowAttachedK) {
        break;
      }
      final String? rawToken =
          match.group(1) ?? match.group(2) ?? match.group(3);
      if (rawToken == null) {
        break;
      }
      if (scaleCount == 0) {
        firstScale = _createScale(rawToken);
      }
      scaleCount++;
      cursor = match.end;
    }

    return _ScaleMatchResult(
      scale: scaleCount == 1 ? firstScale : CandidateScale.none,
      scaleCount: scaleCount,
      afterScaleEnd: cursor,
    );
  }

  static CandidateScale _createScale(String rawToken) {
    final lower = rawToken.toLowerCase();
    if (lower == 'k' || lower == 'rb' || lower == 'ribu') {
      return CandidateScale(
        kind: CandidateScaleKind.ribu,
        multiplier: CandidateScaleKind.ribu.multiplier,
        rawScaleText: rawToken,
      );
    }
    if (lower == 'jt' || lower == 'juta') {
      return CandidateScale(
        kind: CandidateScaleKind.juta,
        multiplier: CandidateScaleKind.juta.multiplier,
        rawScaleText: rawToken,
      );
    }
    if (rawToken == '千') {
      return CandidateScale(
        kind: CandidateScaleKind.cjkQian,
        multiplier: CandidateScaleKind.cjkQian.multiplier,
        rawScaleText: rawToken,
      );
    }
    if (rawToken == '万') {
      return CandidateScale(
        kind: CandidateScaleKind.cjkWan,
        multiplier: CandidateScaleKind.cjkWan.multiplier,
        rawScaleText: rawToken,
      );
    }
    // Both Traditional 億 and Simplified 亿 map to 1e8 (OQ-P2-3).
    return CandidateScale(
      kind: CandidateScaleKind.cjkYi,
      multiplier: CandidateScaleKind.cjkYi.multiplier,
      rawScaleText: rawToken,
    );
  }

  static ({String code, int relativeStart})? _matchPrefixCurrency(
    String leftSlice, {
    String? bareYenCurrency,
  }) {
    for (final rule in _prefixCurrencyRules) {
      final match = rule.tailRegex.firstMatch(leftSlice);
      if (match != null) {
        return (code: rule.code, relativeStart: match.start);
      }
    }
    if (bareYenCurrency != null) {
      final yenMatch = _bareYenPrefixTailRegex.firstMatch(leftSlice);
      if (yenMatch != null) {
        return (code: bareYenCurrency, relativeStart: yenMatch.start);
      }
    }
    return null;
  }

  static ({
    String code,
    int claimStart,
    int matchEnd,
  })? _matchSuffixCurrency(
    String text,
    int bodyEnd, {
    String? bareYenCurrency,
    bool allowContextualYuan = false,
  }) {
    if (bodyEnd >= text.length) return null;
    for (final rule in _suffixCurrencyRules) {
      final match = rule.headRegex.matchAsPrefix(text, bodyEnd);
      if (match != null) {
        int firstNonSpace = bodyEnd;
        while (firstNonSpace < match.end &&
            text.codeUnitAt(firstNonSpace) == 0x20) {
          firstNonSpace++;
        }
        return (
          code: rule.code,
          claimStart: firstNonSpace,
          matchEnd: match.end,
        );
      }
    }
    if (bareYenCurrency != null) {
      final yenMatch = _bareYenSuffixHeadRegex.matchAsPrefix(text, bodyEnd);
      if (yenMatch != null) {
        int firstNonSpace = bodyEnd;
        while (firstNonSpace < yenMatch.end &&
            text.codeUnitAt(firstNonSpace) == 0x20) {
          firstNonSpace++;
        }
        return (
          code: bareYenCurrency,
          claimStart: firstNonSpace,
          matchEnd: yenMatch.end,
        );
      }
    }
    if (allowContextualYuan) {
      final yuanMatch =
          _contextualYuanSuffixHeadRegex.matchAsPrefix(text, bodyEnd);
      if (yuanMatch != null) {
        int firstNonSpace = bodyEnd;
        while (firstNonSpace < yuanMatch.end &&
            text.codeUnitAt(firstNonSpace) == 0x20) {
          firstNonSpace++;
        }
        return (
          code: 'CNY',
          claimStart: firstNonSpace,
          matchEnd: yuanMatch.end,
        );
      }
    }
    return null;
  }

  static bool _isOnlyHorizontalSpaces(String text, int start, int end) {
    for (int i = start; i < end; i++) {
      if (text.codeUnitAt(i) != 0x20) {
        return false;
      }
    }
    return true;
  }

  static bool _isUnaryMinusBoundaryChar(int codeUnit) {
    return codeUnit == 0x20 || // ' '
        codeUnit == 0x28 || // '('
        codeUnit == 0x5B || // '['
        codeUnit == 0x2C || // ','
        codeUnit == 0x3A || // ':'
        codeUnit == 0x40; // '@'
  }

  static _ParsedNumberCore _parseSlangCore(String rawSlang) {
    final double val = switch (rawSlang.toLowerCase()) {
      'seceng' => 1000.0,
      'ceban' => 10000.0,
      'gocap' => 50000.0,
      _ => throw ArgumentError.value(rawSlang, 'rawSlang', 'Unsupported slang'),
    };
    return _ParsedNumberCore.valid(
      parsedValue: val,
      groupingStyle: NumericGroupingStyle.none,
    );
  }

  static _ParsedNumberCore _parseNumericCore(String rawCore) {
    if (_repeatedSeparatorRegex.hasMatch(rawCore)) {
      return const _ParsedNumberCore.invalid(
        groupingStyle: NumericGroupingStyle.malformed,
        invalidReason: 'Repeated numeric separators.',
      );
    }

    if (_plainDigitsRegex.hasMatch(rawCore)) {
      final value = double.tryParse(rawCore);
      if (value == null || !value.isFinite) {
        return const _ParsedNumberCore.invalid(
          groupingStyle: NumericGroupingStyle.none,
          invalidReason: 'Numeric value overflows finite double range.',
        );
      }
      return _ParsedNumberCore.valid(
        parsedValue: value,
        groupingStyle: NumericGroupingStyle.none,
      );
    }

    final bool hasDot = rawCore.contains('.');
    final bool hasComma = rawCore.contains(',');

    if (hasDot && hasComma) {
      final int lastDot = rawCore.lastIndexOf('.');
      final int lastComma = rawCore.lastIndexOf(',');
      if (lastDot > lastComma) {
        final String prefix = rawCore.substring(0, lastDot);
        final String decTail = rawCore.substring(lastDot + 1);
        if (prefix.contains('.') ||
            !_commaThousandsRegex.hasMatch(prefix) ||
            !_plainDigitsRegex.hasMatch(decTail)) {
          return const _ParsedNumberCore.invalid(
            groupingStyle: NumericGroupingStyle.malformed,
            invalidReason: 'Malformed mixed thousands and decimal separators.',
          );
        }
        final String normalized = '${prefix.replaceAll(',', '')}.$decTail';
        final double? value = double.tryParse(normalized);
        if (value == null || !value.isFinite) {
          return const _ParsedNumberCore.invalid(
            groupingStyle: NumericGroupingStyle.mixedThousandsDotDecimal,
            invalidReason: 'Numeric value overflows finite double range.',
          );
        }
        return _ParsedNumberCore.valid(
          parsedValue: value,
          groupingStyle: NumericGroupingStyle.mixedThousandsDotDecimal,
          rawFractionDigits: decTail,
        );
      } else {
        final String prefix = rawCore.substring(0, lastComma);
        final String decTail = rawCore.substring(lastComma + 1);
        if (prefix.contains(',') ||
            !_dotThousandsRegex.hasMatch(prefix) ||
            !_plainDigitsRegex.hasMatch(decTail)) {
          return const _ParsedNumberCore.invalid(
            groupingStyle: NumericGroupingStyle.malformed,
            invalidReason: 'Malformed mixed thousands and decimal separators.',
          );
        }
        final String normalized = '${prefix.replaceAll('.', '')}.$decTail';
        final double? value = double.tryParse(normalized);
        if (value == null || !value.isFinite) {
          return const _ParsedNumberCore.invalid(
            groupingStyle: NumericGroupingStyle.mixedThousandsCommaDecimal,
            invalidReason: 'Numeric value overflows finite double range.',
          );
        }
        return _ParsedNumberCore.valid(
          parsedValue: value,
          groupingStyle: NumericGroupingStyle.mixedThousandsCommaDecimal,
          rawFractionDigits: decTail,
        );
      }
    }

    if (hasDot) {
      if (_dotThousandsRegex.hasMatch(rawCore)) {
        final double? value = double.tryParse(rawCore.replaceAll('.', ''));
        if (value == null || !value.isFinite) {
          return const _ParsedNumberCore.invalid(
            groupingStyle: NumericGroupingStyle.dotThousands,
            invalidReason: 'Numeric value overflows finite double range.',
          );
        }
        return _ParsedNumberCore.valid(
          parsedValue: value,
          groupingStyle: NumericGroupingStyle.dotThousands,
        );
      }
      if (_singleDotDecimalRegex.hasMatch(rawCore)) {
        final String decTail = rawCore.substring(rawCore.indexOf('.') + 1);
        final double? value = double.tryParse(rawCore);
        if (value == null || !value.isFinite) {
          return const _ParsedNumberCore.invalid(
            groupingStyle: NumericGroupingStyle.dotDecimal,
            invalidReason: 'Numeric value overflows finite double range.',
          );
        }
        return _ParsedNumberCore.valid(
          parsedValue: value,
          groupingStyle: NumericGroupingStyle.dotDecimal,
          rawFractionDigits: decTail,
        );
      }
      return const _ParsedNumberCore.invalid(
        groupingStyle: NumericGroupingStyle.malformed,
        invalidReason: 'Malformed dot-separated number.',
      );
    }

    // Only comma present.
    if (_commaThousandsRegex.hasMatch(rawCore)) {
      final double? value = double.tryParse(rawCore.replaceAll(',', ''));
      if (value == null || !value.isFinite) {
        return const _ParsedNumberCore.invalid(
          groupingStyle: NumericGroupingStyle.commaThousands,
          invalidReason: 'Numeric value overflows finite double range.',
        );
      }
      return _ParsedNumberCore.valid(
        parsedValue: value,
        groupingStyle: NumericGroupingStyle.commaThousands,
      );
    }
    if (_singleCommaDecimalRegex.hasMatch(rawCore)) {
      final String decTail = rawCore.substring(rawCore.indexOf(',') + 1);
      final double? value = double.tryParse(rawCore.replaceAll(',', '.'));
      if (value == null || !value.isFinite) {
        return const _ParsedNumberCore.invalid(
          groupingStyle: NumericGroupingStyle.commaDecimal,
          invalidReason: 'Numeric value overflows finite double range.',
        );
      }
      return _ParsedNumberCore.valid(
        parsedValue: value,
        groupingStyle: NumericGroupingStyle.commaDecimal,
        rawFractionDigits: decTail,
      );
    }

    return const _ParsedNumberCore.invalid(
      groupingStyle: NumericGroupingStyle.malformed,
      invalidReason: 'Malformed comma-separated number.',
    );
  }

  /// Resolves overlapping interval drafts in `O(K log K)` by partitioning into
  /// non-overlapping sweep components first and applying priority/length/start
  /// resolution only inside conflicting multi-token components (F-22A-04).
  static List<_RawTokenDraft> _resolveOverlaps(List<_RawTokenDraft> drafts) {
    if (drafts.length <= 1) {
      return List<_RawTokenDraft>.from(drafts);
    }

    final sortedByStart = List<_RawTokenDraft>.from(drafts)
      ..sort((a, b) {
        final cmpStart = a.normStart.compareTo(b.normStart);
        return cmpStart != 0 ? cmpStart : a.normEnd.compareTo(b.normEnd);
      });

    final result = <_RawTokenDraft>[];
    int componentStartIdx = 0;
    int componentMaxEnd = sortedByStart.first.normEnd;

    void resolveComponent(int fromIdx, int toIdxExclusive) {
      if (toIdxExclusive - fromIdx == 1) {
        result.add(sortedByStart[fromIdx]);
        return;
      }

      final component = sortedByStart.sublist(fromIdx, toIdxExclusive)
        ..sort((a, b) {
          final cmpPriority = b.overlapPriority.compareTo(a.overlapPriority);
          if (cmpPriority != 0) return cmpPriority;
          final cmpLen = b.spanLength.compareTo(a.spanLength);
          if (cmpLen != 0) return cmpLen;
          return a.normStart.compareTo(b.normStart);
        });

      final accepted = <_RawTokenDraft>[];
      for (final candidate in component) {
        final bool overlaps = accepted.any(
          (existing) =>
              existing.normStart < candidate.normEnd &&
              candidate.normStart < existing.normEnd,
        );
        if (!overlaps) {
          accepted.add(candidate);
        }
      }
      accepted.sort((a, b) {
        final cmpStart = a.normStart.compareTo(b.normStart);
        return cmpStart != 0 ? cmpStart : a.normEnd.compareTo(b.normEnd);
      });
      result.addAll(accepted);
    }

    for (int i = 1; i < sortedByStart.length; i++) {
      final current = sortedByStart[i];
      if (current.normStart < componentMaxEnd) {
        if (current.normEnd > componentMaxEnd) {
          componentMaxEnd = current.normEnd;
        }
      } else {
        resolveComponent(componentStartIdx, i);
        componentStartIdx = i;
        componentMaxEnd = current.normEnd;
      }
    }
    resolveComponent(componentStartIdx, sortedByStart.length);

    return result;
  }

  static ExtractedAmountCandidate _buildCandidate({
    required String sourceText,
    required SourceSpan span,
    required String rawText,
    required _RawTokenDraft token,
  }) {
    if (token.hasStackedScales) {
      return ExtractedAmountCandidate.create(
        sourceText: sourceText,
        start: span.start,
        end: span.end,
        rawText: rawText,
        kind: CandidateTokenKind.unsupportedNumericToken,
        groupingStyle: NumericGroupingStyle.malformed,
        isValid: false,
        invalidReason: 'Conflicting stacked scale suffixes.',
      );
    }

    if (!token.parsedCore.isValid) {
      return ExtractedAmountCandidate.create(
        sourceText: sourceText,
        start: span.start,
        end: span.end,
        rawText: rawText,
        kind: CandidateTokenKind.unsupportedNumericToken,
        isPercentage: token.isPercentage,
        isNegative: token.isUnaryNegative,
        groupingStyle: token.parsedCore.groupingStyle,
        isValid: false,
        invalidReason:
            token.parsedCore.invalidReason ?? 'Invalid numeric token.',
      );
    }

    final double baseVal = token.parsedCore.parsedValue!;

    if (token.isUnaryNegative) {
      final double signedParsed = -baseVal;
      final double signedNormalized = -(baseVal * token.scale.multiplier);
      return ExtractedAmountCandidate.create(
        sourceText: sourceText,
        start: span.start,
        end: span.end,
        rawText: rawText,
        parsedValue: signedParsed.isFinite ? signedParsed : null,
        normalizedValue: signedNormalized.isFinite ? signedNormalized : null,
        kind: CandidateTokenKind.unsupportedNumericToken,
        isPercentage: token.isPercentage,
        scale: token.scale,
        isNegative: true,
        groupingStyle: token.parsedCore.groupingStyle,
        isValid: false,
        invalidReason: 'Unary negative amounts are not supported.',
      );
    }

    if (token.isPercentage) {
      final bool hasFrac = (baseVal - baseVal.roundToDouble()).abs() > 1e-6;
      return ExtractedAmountCandidate.create(
        sourceText: sourceText,
        start: span.start,
        end: span.end,
        rawText: rawText,
        parsedValue: baseVal,
        normalizedValue: baseVal,
        kind: CandidateTokenKind.percentage,
        isPercentage: true,
        hasUnsupportedFraction: hasFrac,
        fractionalPart: hasFrac
            ? _formatFractionalPart(
                value: baseVal,
                rawDigits: token.parsedCore.rawFractionDigits,
                isScaled: false,
              )
            : null,
        groupingStyle: token.parsedCore.groupingStyle,
      );
    }

    final double normalizedVal = baseVal * token.scale.multiplier;
    if (!normalizedVal.isFinite) {
      return ExtractedAmountCandidate.create(
        sourceText: sourceText,
        start: span.start,
        end: span.end,
        rawText: rawText,
        kind: CandidateTokenKind.unsupportedNumericToken,
        scale: token.scale,
        groupingStyle: token.parsedCore.groupingStyle,
        isValid: false,
        invalidReason: 'Normalized value overflows finite double range.',
      );
    }

    final bool hasFrac =
        (normalizedVal - normalizedVal.roundToDouble()).abs() > 1e-6;
    final String? fracPart = hasFrac
        ? _formatFractionalPart(
            value: normalizedVal,
            rawDigits: token.parsedCore.rawFractionDigits,
            isScaled: token.scale.kind != CandidateScaleKind.none,
          )
        : null;

    String? resolvedCurrency = token.explicitCurrencyCode;
    ExtractedCurrencySource resolvedCurrencySource = resolvedCurrency != null
        ? ExtractedCurrencySource.explicit
        : ExtractedCurrencySource.none;

    if (resolvedCurrency == null &&
        (token.scale.kind == CandidateScaleKind.ribu ||
            token.scale.kind == CandidateScaleKind.juta ||
            token.scale.kind == CandidateScaleKind.slangId)) {
      resolvedCurrency = 'IDR';
      resolvedCurrencySource = ExtractedCurrencySource.contextualId;
    }

    final CandidateTokenKind kind;
    if (token.explicitCurrencyCode != null) {
      kind = CandidateTokenKind.currencyQualifiedNumber;
    } else if (token.scale.kind != CandidateScaleKind.none) {
      kind = CandidateTokenKind.scaledNumber;
    } else if (_isDecimalGrouping(token.parsedCore.groupingStyle)) {
      kind = CandidateTokenKind.decimal;
    } else {
      kind = CandidateTokenKind.integer;
    }

    return ExtractedAmountCandidate.create(
      sourceText: sourceText,
      start: span.start,
      end: span.end,
      rawText: rawText,
      parsedValue: baseVal,
      normalizedValue: normalizedVal,
      kind: kind,
      currencyCode: resolvedCurrency,
      currencySource: resolvedCurrencySource,
      scale: token.scale,
      hasUnsupportedFraction: hasFrac,
      fractionalPart: fracPart,
      groupingStyle: token.parsedCore.groupingStyle,
    );
  }

  static bool _isDecimalGrouping(NumericGroupingStyle style) =>
      style == NumericGroupingStyle.dotDecimal ||
      style == NumericGroupingStyle.commaDecimal ||
      style == NumericGroupingStyle.mixedThousandsDotDecimal ||
      style == NumericGroupingStyle.mixedThousandsCommaDecimal;

  static String _formatFractionalPart({
    required double value,
    required String? rawDigits,
    required bool isScaled,
  }) {
    if (!isScaled && rawDigits != null && rawDigits.isNotEmpty) {
      return '.$rawDigits';
    }
    final fixed = value.toStringAsFixed(6);
    final dotIdx = fixed.indexOf('.');
    if (dotIdx < 0) return '.00';
    String tail = fixed.substring(dotIdx + 1);
    while (tail.length > 2 && tail.endsWith('0')) {
      tail = tail.substring(0, tail.length - 1);
    }
    return '.$tail';
  }
}

class _ScaleMatchResult {
  final CandidateScale scale;
  final int scaleCount;
  final int afterScaleEnd;

  const _ScaleMatchResult({
    required this.scale,
    required this.scaleCount,
    required this.afterScaleEnd,
  });

  bool get hasStackedScales => scaleCount > 1;
}

class _ParsedNumberCore {
  final double? parsedValue;
  final NumericGroupingStyle groupingStyle;
  final String? rawFractionDigits;
  final bool isValid;
  final String? invalidReason;

  const _ParsedNumberCore.valid({
    required this.parsedValue,
    required this.groupingStyle,
    this.rawFractionDigits,
  })  : isValid = true,
        invalidReason = null;

  const _ParsedNumberCore.invalid({
    required this.groupingStyle,
    required this.invalidReason,
  })  : parsedValue = null,
        rawFractionDigits = null,
        isValid = false;
}

class _RawTokenDraft {
  final int normStart;
  final int normEnd;
  final int coreEnd;
  final int bodyEnd;
  final int tokenEnd;
  final String rawCore;
  final _ParsedNumberCore parsedCore;
  final CandidateScale scale;
  final bool hasStackedScales;
  final bool isPercentage;
  final bool isUnaryNegative;
  final String? explicitCurrencyCode;
  final int suffixCurrencyClaimStart;
  final int prefixCurrencyClaimEnd;

  const _RawTokenDraft({
    required this.normStart,
    required this.normEnd,
    required this.coreEnd,
    required this.bodyEnd,
    required this.tokenEnd,
    required this.rawCore,
    required this.parsedCore,
    required this.scale,
    required this.hasStackedScales,
    required this.isPercentage,
    required this.isUnaryNegative,
    required this.explicitCurrencyCode,
    required this.suffixCurrencyClaimStart,
    required this.prefixCurrencyClaimEnd,
  });

  int get spanLength => normEnd - normStart;

  int get overlapPriority {
    if (hasStackedScales || !parsedCore.isValid || isUnaryNegative) return 7;
    if (isPercentage) return 6;
    if (explicitCurrencyCode != null && scale.kind != CandidateScaleKind.none) {
      return 5;
    }
    if (scale.kind != CandidateScaleKind.none) return 4;
    if (explicitCurrencyCode != null) return 3;
    if (parsedCore.groupingStyle == NumericGroupingStyle.dotDecimal ||
        parsedCore.groupingStyle == NumericGroupingStyle.commaDecimal ||
        parsedCore.groupingStyle ==
            NumericGroupingStyle.mixedThousandsDotDecimal ||
        parsedCore.groupingStyle ==
            NumericGroupingStyle.mixedThousandsCommaDecimal) {
      return 2;
    }
    return 1;
  }

  _RawTokenDraft withoutSuffixCurrency() {
    return _RawTokenDraft(
      normStart: normStart,
      normEnd: bodyEnd,
      coreEnd: coreEnd,
      bodyEnd: bodyEnd,
      tokenEnd: bodyEnd,
      rawCore: rawCore,
      parsedCore: parsedCore,
      scale: scale,
      hasStackedScales: hasStackedScales,
      isPercentage: isPercentage,
      isUnaryNegative: isUnaryNegative,
      explicitCurrencyCode: null,
      suffixCurrencyClaimStart: -1,
      prefixCurrencyClaimEnd: prefixCurrencyClaimEnd,
    );
  }
}
