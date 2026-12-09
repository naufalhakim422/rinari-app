/// Context scoring foundation, input/output contracts, and UTF-16 source-to-
/// normalized context window mapping for Quick Capture B1 Phase 2.3 (Substep A1).
///
/// Substep 2.3-A1 establishes the immutable input/output contracts and exact
/// UTF-16 context mapping over [AmountCandidateExtractor] outputs without
/// implementing full context rules, Pure Rule-Priority tier ranking, tie
/// resolution, arithmetic, parser integration, or database writes.
library;

import 'amount_candidate_extractor.dart';
import 'multilingual_normalizer.dart';

/// Semantic contextual role assigned to an extracted candidate token.
enum CandidateRole {
  unclassified,
  primaryAmount,
  explicitTotal,
  unitPrice,
  quantity,
  descriptor,
  discountBase,
  discountAmount,
  percentageDiscount,
  alternativeCandidate,
  invalidDiagnostic,
}

/// Deterministic structural/linguistic context signal flags (non-weighted).
enum ContextFeatureFlag {
  validFoundationInput,
  normalizedContextMapped,
  invalidCandidateToken,
  overlappingCandidateSpan,
}

/// Segment-level conflict classification for [ContextScoringResult].
enum ScoringConflictKind {
  none,
  multiNominalAlternative,
  crossCurrencyConflict,
  binaryMinusAmbiguous,
  discountConfirmationRequired,
  percentageDiscountUnsupported,
  unitMultiplierRequired,
  unitMultiplierQtyExceeded,
  multiQuantitySharedPrice,
  invalidCandidatePresent,
  noValidCandidate,
  overlappingCandidateSpans,
}

/// Deterministic next-action guidance returned to downstream Phase 2.4.
enum ScoringNextAction {
  awaitContextRuleEvaluation,
  selectSingleCandidate,
  resolveUnitMultiplicationInPhase24,
  resolveDiscountInPhase24,
  requestUserCandidateChoice,
  requestUserManualClarification,
  treatAsNonMonetaryNote,
}

/// Stable diagnostic and structural reason codes for [ContextScoringResult].
enum ScoringReasonCode {
  a1FoundationInputValidated,
  emptySourceInput,
  noCandidatesProvided,
  normalizedContextMapped,
  invalidCandidateExcluded,
  overlappingCandidateSpans,
}

/// Failure category when projecting a source `[start, end)` span onto
/// [NormalizedSourceText].
enum SpanMappingErrorKind {
  none,
  outOfRange,
  invalidRange,
  zeroLength,
  surrogateSplit,
  rawTextMismatch,
  unmappableToNormalized,
}

/// Optional caller-supplied clause metadata from future Phase 2.4 segmentation.
class ClauseContextMetadata {
  final int segmentIndex;
  final int totalSegments;
  final bool isFromMultiClauseSplit;

  const ClauseContextMetadata({
    this.segmentIndex = 0,
    this.totalSegments = 1,
    this.isFromMultiClauseSplit = false,
  })  : assert(segmentIndex >= 0, 'segmentIndex must be non-negative'),
        assert(totalSegments >= 1, 'totalSegments must be at least 1'),
        assert(
          segmentIndex < totalSegments,
          'segmentIndex must be less than totalSegments',
        );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ClauseContextMetadata &&
          runtimeType == other.runtimeType &&
          segmentIndex == other.segmentIndex &&
          totalSegments == other.totalSegments &&
          isFromMultiClauseSplit == other.isFromMultiClauseSplit;

  @override
  int get hashCode =>
      Object.hash(segmentIndex, totalSegments, isFromMultiClauseSplit);

  @override
  String toString() =>
      'ClauseContextMetadata(segmentIndex: $segmentIndex, totalSegments: $totalSegments, isFromMultiClauseSplit: $isFromMultiClauseSplit)';
}

/// Immutable result of projecting a UTF-16 source span `[sourceStart, sourceEnd)`
/// onto [NormalizedSourceText.normalizedText].
///
/// [sourceStart] and [sourceEnd] always preserve the exact requested UTF-16
/// offsets in `sourceText`, while [mappedSourceStart] and [mappedSourceEnd]
/// record the back-projection of the matched normalized cluster (for instance,
/// when a manual span targets only an Arabic combining harakat attached to its
/// preceding consonant inside [NormalizedSourceText], [mappedSourceStart]
/// expands to the start of that consonant cluster).
class NormalizedSpanMapping {
  final bool isValid;
  final int sourceStart;
  final int sourceEnd;
  final int? normStart;
  final int? normEnd;
  final String? normalizedSlice;
  final int? mappedSourceStart;
  final int? mappedSourceEnd;
  final SpanMappingErrorKind errorKind;
  final String? errorMessage;

  const NormalizedSpanMapping._({
    required this.isValid,
    required this.sourceStart,
    required this.sourceEnd,
    required this.normStart,
    required this.normEnd,
    required this.normalizedSlice,
    required this.mappedSourceStart,
    required this.mappedSourceEnd,
    required this.errorKind,
    required this.errorMessage,
  });

  const NormalizedSpanMapping.valid({
    required int sourceStart,
    required int sourceEnd,
    required int normStart,
    required int normEnd,
    required String normalizedSlice,
    required int mappedSourceStart,
    required int mappedSourceEnd,
  }) : this._(
          isValid: true,
          sourceStart: sourceStart,
          sourceEnd: sourceEnd,
          normStart: normStart,
          normEnd: normEnd,
          normalizedSlice: normalizedSlice,
          mappedSourceStart: mappedSourceStart,
          mappedSourceEnd: mappedSourceEnd,
          errorKind: SpanMappingErrorKind.none,
          errorMessage: null,
        );

  const NormalizedSpanMapping.invalid({
    required int sourceStart,
    required int sourceEnd,
    required SpanMappingErrorKind errorKind,
    required String errorMessage,
  }) : this._(
          isValid: false,
          sourceStart: sourceStart,
          sourceEnd: sourceEnd,
          normStart: null,
          normEnd: null,
          normalizedSlice: null,
          mappedSourceStart: null,
          mappedSourceEnd: null,
          errorKind: errorKind,
          errorMessage: errorMessage,
        );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NormalizedSpanMapping &&
          runtimeType == other.runtimeType &&
          isValid == other.isValid &&
          sourceStart == other.sourceStart &&
          sourceEnd == other.sourceEnd &&
          normStart == other.normStart &&
          normEnd == other.normEnd &&
          normalizedSlice == other.normalizedSlice &&
          mappedSourceStart == other.mappedSourceStart &&
          mappedSourceEnd == other.mappedSourceEnd &&
          errorKind == other.errorKind &&
          errorMessage == other.errorMessage;

  @override
  int get hashCode => Object.hash(
        isValid,
        sourceStart,
        sourceEnd,
        normStart,
        normEnd,
        normalizedSlice,
        mappedSourceStart,
        mappedSourceEnd,
        errorKind,
        errorMessage,
      );

  @override
  String toString() =>
      'NormalizedSpanMapping(isValid: $isValid, source: [$sourceStart, $sourceEnd), norm: [$normStart, $normEnd), errorKind: $errorKind)';
}

/// Immutable bounded left/right normalized context slices around a candidate.
class CandidateContextWindow {
  static const int defaultMaxWindowCodeUnits = 80;

  final NormalizedSpanMapping spanMapping;
  final String leftNormalizedContext;
  final String rightNormalizedContext;
  final String leftKeywordWindow;
  final String rightKeywordWindow;

  const CandidateContextWindow({
    required this.spanMapping,
    required this.leftNormalizedContext,
    required this.rightNormalizedContext,
    required this.leftKeywordWindow,
    required this.rightKeywordWindow,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CandidateContextWindow &&
          runtimeType == other.runtimeType &&
          spanMapping == other.spanMapping &&
          leftNormalizedContext == other.leftNormalizedContext &&
          rightNormalizedContext == other.rightNormalizedContext &&
          leftKeywordWindow == other.leftKeywordWindow &&
          rightKeywordWindow == other.rightKeywordWindow;

  @override
  int get hashCode => Object.hash(
        spanMapping,
        leftNormalizedContext,
        rightNormalizedContext,
        leftKeywordWindow,
        rightKeywordWindow,
      );

  @override
  String toString() =>
      'CandidateContextWindow(spanMapping: $spanMapping, left: "$leftNormalizedContext", right: "$rightNormalizedContext")';
}

/// Maps source UTF-16 `[start, end)` spans onto [NormalizedSourceText] using
/// [NormalizedSourceText.normToSourceStart] and
/// [NormalizedSourceText.normToSourceEnd] without relying on naive substring scans.
class NormalizedContextMapper {
  NormalizedContextMapper._();

  static bool _isHighSurrogate(int codeUnit) =>
      codeUnit >= 0xD800 && codeUnit <= 0xDBFF;

  static bool _isLowSurrogate(int codeUnit) =>
      codeUnit >= 0xDC00 && codeUnit <= 0xDFFF;

  static bool _splitsSurrogateBoundary(String text, int index) {
    if (index <= 0 || index >= text.length) {
      return false;
    }
    return _isHighSurrogate(text.codeUnitAt(index - 1)) &&
        _isLowSurrogate(text.codeUnitAt(index));
  }

  /// Maps UTF-16 interval `[start, end)` in [normalized.sourceText] to the exact
  /// corresponding UTF-16 range inside [normalized.normalizedText].
  ///
  /// Invalid, out-of-range, zero-length, surrogate-splitting, raw-mismatched, or
  /// unmappable spans return [NormalizedSpanMapping.invalid] rather than
  /// fabricating or silently clamping a range.
  static NormalizedSpanMapping mapSourceSpan(
    NormalizedSourceText normalized,
    int start,
    int end, {
    String? expectedRawText,
  }) {
    final String sourceText = normalized.sourceText;
    final int sourceLen = sourceText.length;

    if (start < 0 || start > sourceLen || end < 0 || end > sourceLen) {
      return NormalizedSpanMapping.invalid(
        sourceStart: start,
        sourceEnd: end,
        errorKind: SpanMappingErrorKind.outOfRange,
        errorMessage:
            'Span [$start, $end) is out of range for sourceText of length $sourceLen.',
      );
    }

    if (start > end) {
      return NormalizedSpanMapping.invalid(
        sourceStart: start,
        sourceEnd: end,
        errorKind: SpanMappingErrorKind.invalidRange,
        errorMessage: 'Span [$start, $end) has start > end.',
      );
    }

    if (start == end) {
      return NormalizedSpanMapping.invalid(
        sourceStart: start,
        sourceEnd: end,
        errorKind: SpanMappingErrorKind.zeroLength,
        errorMessage: 'Span [$start, $end) must be non-empty.',
      );
    }

    if (_splitsSurrogateBoundary(sourceText, start) ||
        _splitsSurrogateBoundary(sourceText, end)) {
      return NormalizedSpanMapping.invalid(
        sourceStart: start,
        sourceEnd: end,
        errorKind: SpanMappingErrorKind.surrogateSplit,
        errorMessage: 'Span [$start, $end) splits a UTF-16 surrogate pair.',
      );
    }

    if (expectedRawText != null &&
        sourceText.substring(start, end) != expectedRawText) {
      return NormalizedSpanMapping.invalid(
        sourceStart: start,
        sourceEnd: end,
        errorKind: SpanMappingErrorKind.rawTextMismatch,
        errorMessage:
            'expectedRawText "$expectedRawText" does not match sourceText.substring($start, $end).',
      );
    }

    if (normalized.isEmpty) {
      return NormalizedSpanMapping.invalid(
        sourceStart: start,
        sourceEnd: end,
        errorKind: SpanMappingErrorKind.unmappableToNormalized,
        errorMessage:
            'Normalized text is empty; span [$start, $end) contains no mappable characters.',
      );
    }

    final List<int> starts = normalized.normToSourceStart;
    final List<int> ends = normalized.normToSourceEnd;
    final int normLen = normalized.normalizedLength;

    // Lower bound: first normalized index `i` whose source end > start.
    int low = 0;
    int high = normLen;
    while (low < high) {
      final int mid = (low + high) >> 1;
      if (ends[mid] <= start) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    final int normStart = low;

    if (normStart >= normLen || starts[normStart] >= end) {
      return NormalizedSpanMapping.invalid(
        sourceStart: start,
        sourceEnd: end,
        errorKind: SpanMappingErrorKind.unmappableToNormalized,
        errorMessage:
            'Span [$start, $end) has no corresponding code units in normalizedText.',
      );
    }

    // Upper bound: first normalized index `i >= normStart` whose source start >= end.
    int endLow = normStart;
    int endHigh = normLen;
    while (endLow < endHigh) {
      final int mid = (endLow + endHigh) >> 1;
      if (starts[mid] < end) {
        endLow = mid + 1;
      } else {
        endHigh = mid;
      }
    }
    final int normEnd = endLow;

    if (normEnd <= normStart) {
      return NormalizedSpanMapping.invalid(
        sourceStart: start,
        sourceEnd: end,
        errorKind: SpanMappingErrorKind.unmappableToNormalized,
        errorMessage:
            'Span [$start, $end) collapsed to an empty normalized range.',
      );
    }

    final String normText = normalized.normalizedText;
    if (_splitsSurrogateBoundary(normText, normStart) ||
        _splitsSurrogateBoundary(normText, normEnd)) {
      return NormalizedSpanMapping.invalid(
        sourceStart: start,
        sourceEnd: end,
        errorKind: SpanMappingErrorKind.surrogateSplit,
        errorMessage:
            'Mapped normalized span [$normStart, $normEnd) splits a UTF-16 surrogate pair.',
      );
    }

    final SourceSpan backProjected =
        normalized.mapToSourceSpan(normStart, normEnd);

    return NormalizedSpanMapping.valid(
      sourceStart: start,
      sourceEnd: end,
      normStart: normStart,
      normEnd: normEnd,
      normalizedSlice: normText.substring(normStart, normEnd),
      mappedSourceStart: backProjected.start,
      mappedSourceEnd: backProjected.end,
    );
  }

  /// Extracts bounded normalized context slices on the left and right of
  /// [spanMapping] without modifying source candidate spans.
  static CandidateContextWindow extractContextWindow(
    NormalizedSourceText normalized,
    NormalizedSpanMapping spanMapping, {
    int maxWindowCodeUnits = CandidateContextWindow.defaultMaxWindowCodeUnits,
  }) {
    if (maxWindowCodeUnits <= 0) {
      throw RangeError.value(
        maxWindowCodeUnits,
        'maxWindowCodeUnits',
        'Must be positive.',
      );
    }
    if (!spanMapping.isValid ||
        spanMapping.normStart == null ||
        spanMapping.normEnd == null) {
      throw ArgumentError.value(
        spanMapping,
        'spanMapping',
        'Cannot extract context window from an invalid NormalizedSpanMapping.',
      );
    }

    final String normText = normalized.normalizedText;
    final int normStart = spanMapping.normStart!;
    final int normEnd = spanMapping.normEnd!;

    int leftStart = normStart - maxWindowCodeUnits;
    if (leftStart < 0) {
      leftStart = 0;
    } else if (_splitsSurrogateBoundary(normText, leftStart)) {
      leftStart += 1;
    }

    int rightEnd = normEnd + maxWindowCodeUnits;
    if (rightEnd > normText.length) {
      rightEnd = normText.length;
    } else if (_splitsSurrogateBoundary(normText, rightEnd)) {
      rightEnd -= 1;
    }

    final String leftRaw = normText.substring(leftStart, normStart);
    final String rightRaw = normText.substring(normEnd, rightEnd);

    return CandidateContextWindow(
      spanMapping: spanMapping,
      leftNormalizedContext: leftRaw,
      rightNormalizedContext: rightRaw,
      leftKeywordWindow:
          MultilingualNormalizer.normalizeForKeywordMatch(leftRaw),
      rightKeywordWindow:
          MultilingualNormalizer.normalizeForKeywordMatch(rightRaw),
    );
  }
}

/// Per-candidate evaluation record preserving the original Phase 2.1/2.2
/// [ExtractedAmountCandidate] without mutating its spans or numeric fields.
class ScoredAmountCandidate {
  final ExtractedAmountCandidate candidate;
  final String candidateId;
  final CandidateRole role;
  final bool isValid;
  final bool eligibleForSelection;
  final int priorityTier;
  final List<ContextFeatureFlag> contextRelevance;
  final int rank;
  final List<ScoringReasonCode> reasonCodes;
  final CandidateContextWindow? contextWindow;

  ScoredAmountCandidate({
    required this.candidate,
    required this.candidateId,
    required this.role,
    required this.isValid,
    required this.eligibleForSelection,
    required this.priorityTier,
    required List<ContextFeatureFlag> contextRelevance,
    required this.rank,
    required List<ScoringReasonCode> reasonCodes,
    this.contextWindow,
  })  : contextRelevance =
            List<ContextFeatureFlag>.unmodifiable(contextRelevance),
        reasonCodes = List<ScoringReasonCode>.unmodifiable(reasonCodes);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ScoredAmountCandidate &&
          runtimeType == other.runtimeType &&
          candidate == other.candidate &&
          candidateId == other.candidateId &&
          role == other.role &&
          isValid == other.isValid &&
          eligibleForSelection == other.eligibleForSelection &&
          priorityTier == other.priorityTier &&
          _listEquals(contextRelevance, other.contextRelevance) &&
          rank == other.rank &&
          _listEquals(reasonCodes, other.reasonCodes) &&
          contextWindow == other.contextWindow;

  @override
  int get hashCode => Object.hash(
        candidate,
        candidateId,
        role,
        isValid,
        eligibleForSelection,
        priorityTier,
        Object.hashAll(contextRelevance),
        rank,
        Object.hashAll(reasonCodes),
        contextWindow,
      );

  @override
  String toString() =>
      'ScoredAmountCandidate(candidateId: $candidateId, role: $role, isValid: $isValid, eligibleForSelection: $eligibleForSelection, priorityTier: $priorityTier, rank: $rank)';
}

/// Immutable Phase 2.3 segment-level evaluation container.
///
/// Separates four independent concepts: validity (`isValid` per candidate),
/// context relevance (`priorityTier` and `contextRelevance`), `confidence`, and
/// `isAmbiguous`. [selectedCandidate] represents only the scorer's identified
/// candidate (never automatically final/DB-saveable) and remains `null` in A1
/// while rule ranking (A2-A4) is not yet implemented.
class ContextScoringResult {
  final String sourceText;
  final String normalizedSourceText;
  final QuickCaptureLanguage? languageHint;
  final ClauseContextMetadata clauseContext;
  final List<ScoredAmountCandidate> rankedCandidates;
  final List<ScoredAmountCandidate> selectableMonetaryCandidates;
  final ScoredAmountCandidate? selectedCandidate;
  final bool isAmbiguous;
  final double confidence;
  final bool hasConflict;
  final ScoringConflictKind conflictKind;
  final List<ScoringReasonCode> reasonCodes;
  final ScoringNextAction recommendedNextAction;

  ContextScoringResult({
    required this.sourceText,
    required this.normalizedSourceText,
    required this.languageHint,
    required this.clauseContext,
    required List<ScoredAmountCandidate> rankedCandidates,
    required List<ScoredAmountCandidate> selectableMonetaryCandidates,
    required this.selectedCandidate,
    required this.isAmbiguous,
    required this.confidence,
    required this.hasConflict,
    required this.conflictKind,
    required List<ScoringReasonCode> reasonCodes,
    required this.recommendedNextAction,
  })  : assert(
          confidence >= 0.0 && confidence <= 1.0,
          'confidence must be within [0.0, 1.0]',
        ),
        assert(
          !isAmbiguous || selectedCandidate == null,
          'selectedCandidate must be null whenever isAmbiguous is true',
        ),
        rankedCandidates =
            List<ScoredAmountCandidate>.unmodifiable(rankedCandidates),
        selectableMonetaryCandidates = List<ScoredAmountCandidate>.unmodifiable(
          selectableMonetaryCandidates,
        ),
        reasonCodes = List<ScoringReasonCode>.unmodifiable(reasonCodes);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ContextScoringResult &&
          runtimeType == other.runtimeType &&
          sourceText == other.sourceText &&
          normalizedSourceText == other.normalizedSourceText &&
          languageHint == other.languageHint &&
          clauseContext == other.clauseContext &&
          _listEquals(rankedCandidates, other.rankedCandidates) &&
          _listEquals(
            selectableMonetaryCandidates,
            other.selectableMonetaryCandidates,
          ) &&
          selectedCandidate == other.selectedCandidate &&
          isAmbiguous == other.isAmbiguous &&
          confidence == other.confidence &&
          hasConflict == other.hasConflict &&
          conflictKind == other.conflictKind &&
          _listEquals(reasonCodes, other.reasonCodes) &&
          recommendedNextAction == other.recommendedNextAction;

  @override
  int get hashCode => Object.hash(
        sourceText,
        normalizedSourceText,
        languageHint,
        clauseContext,
        Object.hashAll(rankedCandidates),
        Object.hashAll(selectableMonetaryCandidates),
        selectedCandidate,
        isAmbiguous,
        confidence,
        hasConflict,
        conflictKind,
        Object.hashAll(reasonCodes),
        recommendedNextAction,
      );

  @override
  String toString() =>
      'ContextScoringResult(candidates: ${rankedCandidates.length}, selectable: ${selectableMonetaryCandidates.length}, selectedCandidate: $selectedCandidate, isAmbiguous: $isAmbiguous, confidence: $confidence, conflictKind: $conflictKind, recommendedNextAction: $recommendedNextAction)';
}

/// Deterministic, offline, stateless context scoring entry point (Phase 2.3).
///
/// Substep 2.3-A1 implements the validated input contract, original-source
/// preservation, UTF-16 normalized context window mapping, basic validity
/// isolation, and foundation output structure.
class AmountContextScorer {
  AmountContextScorer._();

  /// Evaluates [candidates] against the exact original [sourceText] from which
  /// they were extracted.
  ///
  /// Throws [RangeError] or [ArgumentError] if any candidate's UTF-16 span or
  /// `rawText` violates the [sourceText] contract.
  static ContextScoringResult score({
    required String sourceText,
    required List<ExtractedAmountCandidate> candidates,
    QuickCaptureLanguage? languageHint,
    ClauseContextMetadata? clauseContext,
  }) {
    final ClauseContextMetadata effectiveClause =
        clauseContext ?? const ClauseContextMetadata();
    final NormalizedSourceText normalized =
        NormalizedSourceText.fromSource(sourceText);

    if (candidates.isEmpty) {
      final List<ScoringReasonCode> emptyReasons = sourceText.trim().isEmpty
          ? const <ScoringReasonCode>[
              ScoringReasonCode.emptySourceInput,
              ScoringReasonCode.noCandidatesProvided,
            ]
          : const <ScoringReasonCode>[
              ScoringReasonCode.noCandidatesProvided,
            ];

      return ContextScoringResult(
        sourceText: sourceText,
        normalizedSourceText: normalized.normalizedText,
        languageHint: languageHint,
        clauseContext: effectiveClause,
        rankedCandidates: const <ScoredAmountCandidate>[],
        selectableMonetaryCandidates: const <ScoredAmountCandidate>[],
        selectedCandidate: null,
        isAmbiguous: false,
        confidence: 0.0,
        hasConflict: false,
        conflictKind: ScoringConflictKind.none,
        reasonCodes: emptyReasons,
        recommendedNextAction: ScoringNextAction.treatAsNonMonetaryNote,
      );
    }

    // Validate all candidate boundaries against sourceText before any windowing.
    for (int i = 0; i < candidates.length; i++) {
      final ExtractedAmountCandidate c = candidates[i];
      if (c.start < 0 || c.start > sourceText.length) {
        throw RangeError.range(
            c.start, 0, sourceText.length, 'candidates[$i].start');
      }
      if (c.end < c.start || c.end > sourceText.length) {
        throw RangeError.range(
            c.end, c.start, sourceText.length, 'candidates[$i].end');
      }
      if (c.start == c.end) {
        throw ArgumentError.value(
          c.end,
          'candidates[$i].end',
          'Candidate span [${c.start}, ${c.end}) must be non-empty.',
        );
      }
      final String actualRaw = sourceText.substring(c.start, c.end);
      if (c.rawText != actualRaw) {
        throw ArgumentError.value(
          c.rawText,
          'candidates[$i].rawText',
          'Candidate rawText does not match sourceText.substring(${c.start}, ${c.end}).',
        );
      }
    }

    // Detect overlapping spans deterministically using a running maximum end
    // index so multi-level/nested overlaps (e.g. [0,10), [2,4), [6,8)) flag
    // every participating candidate while leaving touching spans [0,4), [4,8)
    // unaffected and preserving all original candidate spans untouched.
    final List<int> indexedOrder =
        List<int>.generate(candidates.length, (i) => i)
          ..sort((int a, int b) {
            final int byStart =
                candidates[a].start.compareTo(candidates[b].start);
            if (byStart != 0) return byStart;
            return candidates[a].end.compareTo(candidates[b].end);
          });

    final Set<int> overlappingIndices = <int>{};
    int maxEndIdx = indexedOrder[0];
    for (int pos = 1; pos < indexedOrder.length; pos++) {
      final int currIdx = indexedOrder[pos];
      if (candidates[currIdx].start < candidates[maxEndIdx].end) {
        overlappingIndices.add(maxEndIdx);
        overlappingIndices.add(currIdx);
      }
      if (candidates[currIdx].end > candidates[maxEndIdx].end) {
        maxEndIdx = currIdx;
      }
    }
    final bool hasOverlap = overlappingIndices.isNotEmpty;

    final List<ScoredAmountCandidate> scoredCandidates =
        <ScoredAmountCandidate>[];
    final List<ScoredAmountCandidate> selectable = <ScoredAmountCandidate>[];
    bool anyValidCandidate = false;
    bool anyInvalidCandidate = false;

    for (int pos = 0; pos < indexedOrder.length; pos++) {
      final int originalIndex = indexedOrder[pos];
      final ExtractedAmountCandidate c = candidates[originalIndex];
      final NormalizedSpanMapping spanMapping =
          NormalizedContextMapper.mapSourceSpan(
        normalized,
        c.start,
        c.end,
        expectedRawText: c.rawText,
      );

      final CandidateContextWindow? window = spanMapping.isValid
          ? NormalizedContextMapper.extractContextWindow(
              normalized, spanMapping)
          : null;

      final bool candidateValid = c.isValid && !c.isNegative;
      final bool isPercentage =
          c.kind == CandidateTokenKind.percentage || c.isPercentage;

      if (!candidateValid) {
        anyInvalidCandidate = true;
      } else {
        anyValidCandidate = true;
      }

      final CandidateRole initialRole;
      final bool eligible;
      final int tier;
      if (!candidateValid) {
        initialRole = CandidateRole.invalidDiagnostic;
        eligible = false;
        tier = 4;
      } else if (isPercentage) {
        initialRole = CandidateRole.percentageDiscount;
        eligible = false;
        tier = 3;
      } else {
        initialRole = CandidateRole.unclassified;
        eligible = true;
        tier = 0;
      }

      final List<ContextFeatureFlag> relevance = <ContextFeatureFlag>[
        ContextFeatureFlag.validFoundationInput,
        if (spanMapping.isValid) ContextFeatureFlag.normalizedContextMapped,
        if (!candidateValid) ContextFeatureFlag.invalidCandidateToken,
        if (overlappingIndices.contains(originalIndex))
          ContextFeatureFlag.overlappingCandidateSpan,
      ];

      final List<ScoringReasonCode> candReasons = <ScoringReasonCode>[
        ScoringReasonCode.a1FoundationInputValidated,
        if (spanMapping.isValid) ScoringReasonCode.normalizedContextMapped,
        if (!candidateValid) ScoringReasonCode.invalidCandidateExcluded,
        if (overlappingIndices.contains(originalIndex))
          ScoringReasonCode.overlappingCandidateSpans,
      ];

      final ScoredAmountCandidate scored = ScoredAmountCandidate(
        candidate: c,
        candidateId: 'cand_${c.start}_${c.end}_${c.kind.name}',
        role: initialRole,
        isValid: candidateValid,
        eligibleForSelection: eligible,
        priorityTier: tier,
        contextRelevance: relevance,
        rank: pos + 1,
        reasonCodes: candReasons,
        contextWindow: window,
      );

      scoredCandidates.add(scored);
      if (eligible) {
        selectable.add(scored);
      }
    }

    final bool noEligibleCandidates = selectable.isEmpty;
    final ScoringConflictKind conflictKind;
    final bool hasConflict;
    final bool isAmbiguous;
    final ScoringNextAction nextAction;

    if (hasOverlap) {
      conflictKind = ScoringConflictKind.overlappingCandidateSpans;
      hasConflict = true;
      isAmbiguous = true;
      nextAction = ScoringNextAction.requestUserManualClarification;
    } else if (!anyValidCandidate && anyInvalidCandidate) {
      conflictKind = ScoringConflictKind.noValidCandidate;
      hasConflict = true;
      isAmbiguous = true;
      nextAction = ScoringNextAction.requestUserManualClarification;
    } else if (noEligibleCandidates) {
      conflictKind = ScoringConflictKind.none;
      hasConflict = false;
      isAmbiguous = false;
      nextAction = ScoringNextAction.awaitContextRuleEvaluation;
    } else {
      conflictKind = anyInvalidCandidate
          ? ScoringConflictKind.invalidCandidatePresent
          : ScoringConflictKind.none;
      hasConflict = anyInvalidCandidate;
      isAmbiguous = false;
      nextAction = ScoringNextAction.awaitContextRuleEvaluation;
    }

    final List<ScoringReasonCode> resultReasons = <ScoringReasonCode>[
      ScoringReasonCode.a1FoundationInputValidated,
      if (scoredCandidates.any((s) => s.contextWindow != null))
        ScoringReasonCode.normalizedContextMapped,
      if (anyInvalidCandidate) ScoringReasonCode.invalidCandidateExcluded,
      if (hasOverlap) ScoringReasonCode.overlappingCandidateSpans,
    ];

    return ContextScoringResult(
      sourceText: sourceText,
      normalizedSourceText: normalized.normalizedText,
      languageHint: languageHint,
      clauseContext: effectiveClause,
      rankedCandidates: scoredCandidates,
      selectableMonetaryCandidates: selectable,
      // A1 does not implement rule-priority selection; never pre-select a final amount.
      selectedCandidate: null,
      isAmbiguous: isAmbiguous,
      confidence: 0.0,
      hasConflict: hasConflict,
      conflictKind: conflictKind,
      reasonCodes: resultReasons,
      recommendedNextAction: nextAction,
    );
  }

  /// Convenience wrapper that extracts candidates from [sourceText] using
  /// [AmountCandidateExtractor.extract] and delegates to [score].
  static ContextScoringResult extractAndScore(
    String sourceText, {
    QuickCaptureLanguage? languageHint,
    ClauseContextMetadata? clauseContext,
  }) {
    final List<ExtractedAmountCandidate> extracted =
        AmountCandidateExtractor.extract(sourceText);
    return score(
      sourceText: sourceText,
      candidates: extracted,
      languageHint: languageHint,
      clauseContext: clauseContext,
    );
  }
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (int i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
