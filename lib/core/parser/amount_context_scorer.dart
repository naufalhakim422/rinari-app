/// Context scoring foundation, input/output contracts, UTF-16 source-to-
/// normalized context window mapping, and bounded multilingual feature
/// extraction for Quick Capture B1 Phase 2.3 (Substeps A1 & A2).
///
/// Substep 2.3-A1 establishes the immutable input/output contracts and exact
/// UTF-16 context mapping over [AmountCandidateExtractor] outputs.
/// Substep 2.3-A2 adds inter-candidate bounded context windowing and
/// deterministic, non-weighted multilingual feature signal extraction without
/// implementing Pure Rule-Priority ranking selection (A3), transaction
/// resolution/safeguards (A4), arithmetic, parser integration, or database writes.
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
  explicitTotalCue,
  unitPriceOperatorCue,
  explicitDiscountCue,
  descriptorPrefixCue,
  quantityNounOrOperatorCue,
  quantityMultiplierAboveLimit,
  transactionVerbCue,
  binaryMinusCue,
  alternativeConnectorCue,
  explicitCurrencyOrScale,
  invalidInMonetarySlot,
  multiQuantityPattern,
  crossCurrencyConflictCue,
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
  classifiedAsPrimaryAmount,
  classifiedAsExplicitTotal,
  classifiedAsUnitPrice,
  classifiedAsQuantity,
  classifiedAsDescriptor,
  classifiedAsDiscountBase,
  classifiedAsDiscountAmount,
  classifiedAsPercentageDiscount,
  classifiedAsAlternative,
  explicitStatedResult,
  relationUnitPriceQuantity,
  relationDiscountBaseAmount,
  relationDiscountBasePercentage,
  conflictCrossCurrency,
  conflictBinaryMinus,
  conflictUnitMultiplierQtyExceeded,
  conflictMultiQuantitySharedPrice,
  conflictDiscountConfirmationRequired,
  conflictPercentageDiscountWithoutBase,
  ambiguousTopTierTie,
  ambiguousAlternativeCandidates,
  ambiguousUnclearTotalReference,
  ambiguousMultiItemUnitPrices,
  resolvedSingleMonetaryCandidate,
  resolvedExplicitTotalOverUnitPrice,
  resolvedUnitPriceTargetForMultiplication,
  resolutionDeferredNoSelectableCandidate,
  nextActionAwaitRuleEvaluation,
  nextActionSelectSingleCandidate,
  nextActionResolveUnitMultiplicationInPhase24,
  nextActionResolveDiscountInPhase24,
  nextActionRequestUserCandidateChoice,
  nextActionRequestUserManualClarification,
  nextActionTreatAsNonMonetaryNote,
}

/// Structural non-arithmetic link kind between two classified candidates.
enum CandidateRelationKind {
  unitPriceQuantity,
  discountBaseAmount,
  discountBasePercentage,
}

/// Immutable structural metadata linking two classified candidates by ID.
class CandidateRelationLink {
  final CandidateRelationKind kind;
  final String primaryCandidateId;
  final String secondaryCandidateId;
  final ScoringReasonCode reasonCode;

  const CandidateRelationLink({
    required this.kind,
    required this.primaryCandidateId,
    required this.secondaryCandidateId,
    required this.reasonCode,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CandidateRelationLink &&
          runtimeType == other.runtimeType &&
          kind == other.kind &&
          primaryCandidateId == other.primaryCandidateId &&
          secondaryCandidateId == other.secondaryCandidateId &&
          reasonCode == other.reasonCode;

  @override
  int get hashCode => Object.hash(
        kind,
        primaryCandidateId,
        secondaryCandidateId,
        reasonCode,
      );

  @override
  String toString() =>
      'CandidateRelationLink(kind: $kind, primaryCandidateId: $primaryCandidateId, secondaryCandidateId: $secondaryCandidateId, reasonCode: $reasonCode)';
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
///
/// [leftNormalizedContext] and [rightNormalizedContext] preserve the A1
/// `maxWindowCodeUnits` (default 80 UTF-16 code units) contract for full
/// backward compatibility, while [boundedLeftNormalizedContext] and
/// [boundedRightNormalizedContext] clamp slices at adjacent non-overlapping
/// candidate boundaries (Substep 2.3-A2).
class CandidateContextWindow {
  static const int defaultMaxWindowCodeUnits = 80;

  final NormalizedSpanMapping spanMapping;
  final String leftNormalizedContext;
  final String rightNormalizedContext;
  final String leftKeywordWindow;
  final String rightKeywordWindow;
  final String? _boundedLeftNormalizedContext;
  final String? _boundedRightNormalizedContext;
  final String? _boundedLeftKeywordWindow;
  final String? _boundedRightKeywordWindow;

  const CandidateContextWindow({
    required this.spanMapping,
    required this.leftNormalizedContext,
    required this.rightNormalizedContext,
    required this.leftKeywordWindow,
    required this.rightKeywordWindow,
    String? boundedLeftNormalizedContext,
    String? boundedRightNormalizedContext,
    String? boundedLeftKeywordWindow,
    String? boundedRightKeywordWindow,
  })  : _boundedLeftNormalizedContext = boundedLeftNormalizedContext,
        _boundedRightNormalizedContext = boundedRightNormalizedContext,
        _boundedLeftKeywordWindow = boundedLeftKeywordWindow,
        _boundedRightKeywordWindow = boundedRightKeywordWindow;

  /// Inter-candidate bounded left normalized slice (falls back to
  /// [leftNormalizedContext] when constructed directly without neighbor bounds).
  String get boundedLeftNormalizedContext =>
      _boundedLeftNormalizedContext ?? leftNormalizedContext;

  /// Inter-candidate bounded right normalized slice (falls back to
  /// [rightNormalizedContext] when constructed directly without neighbor bounds).
  String get boundedRightNormalizedContext =>
      _boundedRightNormalizedContext ?? rightNormalizedContext;

  /// Keyword-normalized form of [boundedLeftNormalizedContext].
  String get boundedLeftKeywordWindow =>
      _boundedLeftKeywordWindow ?? leftKeywordWindow;

  /// Keyword-normalized form of [boundedRightNormalizedContext].
  String get boundedRightKeywordWindow =>
      _boundedRightKeywordWindow ?? rightKeywordWindow;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CandidateContextWindow &&
          runtimeType == other.runtimeType &&
          spanMapping == other.spanMapping &&
          leftNormalizedContext == other.leftNormalizedContext &&
          rightNormalizedContext == other.rightNormalizedContext &&
          leftKeywordWindow == other.leftKeywordWindow &&
          rightKeywordWindow == other.rightKeywordWindow &&
          boundedLeftNormalizedContext == other.boundedLeftNormalizedContext &&
          boundedRightNormalizedContext ==
              other.boundedRightNormalizedContext &&
          boundedLeftKeywordWindow == other.boundedLeftKeywordWindow &&
          boundedRightKeywordWindow == other.boundedRightKeywordWindow;

  @override
  int get hashCode => Object.hash(
        spanMapping,
        leftNormalizedContext,
        rightNormalizedContext,
        leftKeywordWindow,
        rightKeywordWindow,
        boundedLeftNormalizedContext,
        boundedRightNormalizedContext,
        boundedLeftKeywordWindow,
        boundedRightKeywordWindow,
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
  ///
  /// When [minLeftNormBound] or [maxRightNormBound] is supplied (Substep A2),
  /// [CandidateContextWindow.boundedLeftNormalizedContext] and
  /// [CandidateContextWindow.boundedRightNormalizedContext] additionally clamp
  /// to those neighbor boundaries while preserving the A1 80-code-unit contract
  /// on `leftNormalizedContext` and `rightNormalizedContext`.
  static CandidateContextWindow extractContextWindow(
    NormalizedSourceText normalized,
    NormalizedSpanMapping spanMapping, {
    int maxWindowCodeUnits = CandidateContextWindow.defaultMaxWindowCodeUnits,
    int? minLeftNormBound,
    int? maxRightNormBound,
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
    final String leftKeyword =
        MultilingualNormalizer.normalizeForKeywordMatch(leftRaw);
    final String rightKeyword =
        MultilingualNormalizer.normalizeForKeywordMatch(rightRaw);

    int boundedLeftStart = leftStart;
    if (minLeftNormBound != null && minLeftNormBound > boundedLeftStart) {
      boundedLeftStart =
          minLeftNormBound <= normStart ? minLeftNormBound : normStart;
      if (boundedLeftStart < normStart &&
          _splitsSurrogateBoundary(normText, boundedLeftStart)) {
        boundedLeftStart += 1;
      }
    }

    int boundedRightEnd = rightEnd;
    if (maxRightNormBound != null && maxRightNormBound < boundedRightEnd) {
      boundedRightEnd =
          maxRightNormBound >= normEnd ? maxRightNormBound : normEnd;
      if (boundedRightEnd > normEnd &&
          _splitsSurrogateBoundary(normText, boundedRightEnd)) {
        boundedRightEnd -= 1;
      }
    }

    final String boundedLeftRaw = boundedLeftStart == leftStart
        ? leftRaw
        : normText.substring(boundedLeftStart, normStart);
    final String boundedRightRaw = boundedRightEnd == rightEnd
        ? rightRaw
        : normText.substring(normEnd, boundedRightEnd);

    return CandidateContextWindow(
      spanMapping: spanMapping,
      leftNormalizedContext: leftRaw,
      rightNormalizedContext: rightRaw,
      leftKeywordWindow: leftKeyword,
      rightKeywordWindow: rightKeyword,
      boundedLeftNormalizedContext: boundedLeftRaw,
      boundedRightNormalizedContext: boundedRightRaw,
      boundedLeftKeywordWindow: boundedLeftStart == leftStart
          ? leftKeyword
          : MultilingualNormalizer.normalizeForKeywordMatch(boundedLeftRaw),
      boundedRightKeywordWindow: boundedRightEnd == rightEnd
          ? rightKeyword
          : MultilingualNormalizer.normalizeForKeywordMatch(boundedRightRaw),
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
/// candidate (never automatically final/DB-saveable) and remains `null` until
/// conflict/ambiguity resolution (Substep 2.3-A4) is implemented.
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
  final List<ContextFeatureFlag> segmentFeatureFlags;
  final List<CandidateRelationLink> candidateRelations;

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
    List<ContextFeatureFlag> segmentFeatureFlags = const <ContextFeatureFlag>[],
    List<CandidateRelationLink> candidateRelations =
        const <CandidateRelationLink>[],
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
        reasonCodes = List<ScoringReasonCode>.unmodifiable(reasonCodes),
        segmentFeatureFlags =
            List<ContextFeatureFlag>.unmodifiable(segmentFeatureFlags),
        candidateRelations =
            List<CandidateRelationLink>.unmodifiable(candidateRelations);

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
          recommendedNextAction == other.recommendedNextAction &&
          _listEquals(segmentFeatureFlags, other.segmentFeatureFlags) &&
          _listEquals(candidateRelations, other.candidateRelations);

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
        Object.hashAll(segmentFeatureFlags),
        Object.hashAll(candidateRelations),
      );

  @override
  String toString() =>
      'ContextScoringResult(candidates: ${rankedCandidates.length}, selectable: ${selectableMonetaryCandidates.length}, selectedCandidate: $selectedCandidate, isAmbiguous: $isAmbiguous, confidence: $confidence, conflictKind: $conflictKind, recommendedNextAction: $recommendedNextAction, relations: ${candidateRelations.length})';
}

class _ContextFeatureExtractor {
  _ContextFeatureExtractor._();

  static const String _arNotWord = r'[^\u0621-\u064a\u0671-\u06d30-9a-z_]';

  static RegExp _latinToken(String pattern) =>
      RegExp('(?:^|[^a-z0-9_])(?:$pattern)(?=\$|[^a-z0-9_])');

  static RegExp _arabicToken(String pattern) => RegExp(
        '(?:^|$_arNotWord)(?:و|ف|ل|ب|ك)?(?:ال)?(?:$pattern)(?=\$|$_arNotWord)',
      );

  static final RegExp _descriptorLeftTailLatin = RegExp(
    r'(?:^|[^a-z0-9_])(?:kamar|bilik|nomor|nombor|no|ukuran|size|saiz|kode|kod|code|pin|lantai|tingkat|floor|blok|block|rt|rw|meja|table|kursi|kerusi|chair|seat|gate|tanggal|tgl|tarikh|date|bulan|month|tahun|year|antrian|urut|absen|plat|seri|versi|version|ver|room|number|num|id|ref|ext)[\s:#.\-\(]*$',
  );
  static final RegExp _descriptorLeftTailClockLatin = RegExp(
    r'(?:^|[^a-z0-9_])(?:jam|pukul|hour)[\s:#.\-\(]*$',
  );
  static final RegExp _clockJamGapOnlyRegex = RegExp(
    r'^\s*(?:jam|hours?)[\s:#.\-\(]*$',
  );
  static final RegExp _precededByDurationWordClockRegex = RegExp(
    r'(?:^|[^a-z0-9_])(?:sejam|(?:satu|dua|tiga|empat|lima|enam|tujuh|delapan|sembilan|sepuluh|sebelas|duabelas|dua\s+belas|setengah|seperempat|beberapa|one|two|three|four|five|six|seven|eight|nine|ten|half|couple\s+of)\s+(?:jam|hours?))[\s:#.\-\(]*$',
  );
  static final RegExp _descriptorLeftTailCjk = RegExp(
    r'(?:第|番号|部屋|サイズ|コード|房间|房号|编号|号码|尺码)[\s:：#.\-]*$',
  );
  static final RegExp _descriptorLeftTailAr = RegExp(
    '(?:^|$_arNotWord)(?:و|ف|ل|ب|ك)?(?:ال)?(?:رقم|غرفة|طابق|دور|طاولة|حجم|مقاس|رمز|تاريخ|سنة|شهر|يوم|ساعة)[\\s:：#.\\-\\(]*\$',
  );
  static final RegExp _descriptorRightHeadCjk = RegExp(
    r'^\s*(?:号室|号楼|房间|号|階|番地|番|丁目|年|月|日|時|歳|岁|楼|层|码|点)',
  );
  static final RegExp _descriptorRightHeadTemporalDayLatin = RegExp(
    r'^\s*(?:hari|days?)\s+(?:yang\s+)?(?:lalu|lepas|kemarin|lagi|depan|mendatang|kedepan|ke\s+depan|terakhir|berikutnya|ago|later|from\s+now|before|after)(?=$|[^a-z0-9_])',
  );
  static final RegExp _descriptorRightHeadTemporalPeriodLatin = RegExp(
    r'^\s*(?:minggu|pekan|bulan|tahun|weeks?|months?|years?)(?!\s+ini(?=$|[^a-z0-9_]))(?:\s+(?:yang\s+)?(?:lalu|lepas|kemarin|lagi|depan|mendatang|kedepan|ke\s+depan|terakhir|berikutnya|ago|later|from\s+now|before|after))(?=$|[^a-z0-9_])|^\s*(?:jam|menit|detik|hours?|minutes?|seconds?|hrs?|mins?)(?=$|[^a-z0-9_])',
  );
  static final RegExp _descriptorRightHeadTemporalPeriodAr = RegExp(
    '(?:^|\\s)(?:ايام|يوم|اسابيع|اسبوع|اشهر|شهر|سنوات|سنة|ساعات|ساعة|دقائق|دقيقة)\\s+(?:مضت|ماضية|سابقة|قادمة|قبل|بعد)(?=\$|$_arNotWord)',
  );

  static final RegExp _explicitTotalLeftTailLatin = RegExp(
    r'(?:^|[^a-z0-9_])(?:grand\s+total|totaling|totalling|totalnya|total|subtotal|sejumlah|jumlahnya|jumlah|sebesar|senilai|jadi|sum|all\s+in)(?:\s+(?:harga|bayar|tagihan|belanja|semua|sebesar|senilai|adalah|yaitu|yakni|amount|is|of|was|equals))?[\s:=\-\(#]*$',
  );
  static final RegExp _explicitTotalLeftTailCjk = RegExp(
    r'(?:合計|総計|総額|小計|トータル|合计|总计|总额|小计|共计|总共|一共|(?:^|[\s，,。:：;；!！?？\-\(\)])(?:計|共))(?:は|が|で|为|是)?[\s:：=\-（\(]*$',
  );
  static final RegExp _explicitTotalLeftTailAr = RegExp(
    '(?:^|$_arNotWord)(?:و|ف|ل|ب|ك)?(?:ال)?(?:مجموع|اجمالي|مبلغ|جملة|كل)(?:\\s+(?:هو|هي|تبلغ|يبلغ))?[\\s:：=\\-\\(]*\$',
  );
  static final RegExp _explicitTotalRightHeadLatin = RegExp(
    r'^[\s:=\-\)]*(?:grand\s+total|total|subtotal)(?=$|[^a-z0-9_])',
  );

  static final RegExp _unitPriceLeftTailSymbol = RegExp(r'(?:@|×)\s*$');
  static final RegExp _unitPriceLeftTailLatin = RegExp(
    r'(?:^|[^a-z0-9_])(?:masing-masing|masing\s+masing|harga\s+satuan|satuan|per\s+unit|per\s+item|per\s+pcs|per\s+buah|per\s+botol|per|tiap|setiap|each|apiece)[\s:]*$',
  );
  static final RegExp _unitPriceLeftTailCjk = RegExp(
    r'(?:単価|各|1個|1つ|单价|每个|每件|每瓶|每份|每张|每袋|每盒|每本)[\s:：]*$',
  );
  static final RegExp _unitPriceLeftTailAr = RegExp(
    '(?:^|$_arNotWord)(?:للوحدة|للكل|لكل\\s+واحدة|لكل\\s+قطعة|لكل\\s+حبة|لكل|للقطعة|سعر\\s+الوحدة|سعر\\s+القطعة|سعر\\s+الحبة|الواحدة)[\\s:：]*\$',
  );
  static final RegExp _unitPriceRightHead = RegExp(
    '^\\s*(?:each(?=\$|[^a-z0-9_])|apiece(?=\$|[^a-z0-9_])|masing-masing(?=\$|[^a-z0-9_])|masing\\s+masing(?=\$|[^a-z0-9_])|per\\s+(?:unit|item|pcs|buah|botol|box|pack|kg|gr|gram|liter|ml)(?=\$|[^a-z0-9_])|/\\s*(?:unit|pcs|pc|item|buah|botol|kg|gr|g|l|ml)(?=\$|[^a-z0-9_])|(?:[元块塊])?/\\s*[個个件本枚袋箱瓶份张張杯]|毎|للوحدة(?=\$|$_arNotWord)|للقطعة(?=\$|$_arNotWord)|لكل\\s+واحدة(?=\$|$_arNotWord))',
  );

  static final RegExp _discountLatin = _latinToken(
    r'diskon|potongan|potong\s+harga|cashback|hemat|diskaun|discount|disc|rebate|rebat',
  );
  static final RegExp _discountOffRightHead = RegExp(
    r'^\s*off(?=$|[^a-z0-9_])',
  );
  static final RegExp _discountOffLeftPercent = RegExp(
    r'(?:%|percent)\s+off[\s:=\-]*$',
  );
  static final RegExp _discountCjk = RegExp(
    r'割引|値引き|オフ|キャッシュバック|折扣|优惠|满减|减价',
  );
  static final RegExp _discountAr = _arabicToken(r'خصم|تخفيض|حسم');

  static final RegExp _txVerbLatin = _latinToken(
    r'beli|membeli|beliin|belikan|bayar|membayar|bayarin|transfer|transferred|tf|trf|terima|menerima|diterima|dapat|dapet|gaji|gajian|belanja|perbelanjaan|jajan|makan|minum|sewa|menyewa|kirim|mengirim|kasih|ngasih|beri|memberi|cicil|tagihan|pengeluaran|pendapatan|bayaran|pulangkan|habis|habiskan|pesan|pesen|buy|bought|purchase|purchased|pay|paid|paid\s+back|repaid|spend|spent|receive|received|earn|earned|salary|income|expense|order|ordered|rent|ate|shopping',
  );
  static final RegExp _txVerbCjk = RegExp(
    r'買った|買う|払った|払う|支払った|支払い|支払|使った|使う|入金|振込|振り込まれ|受け取った|給料|給与|収入|支出|購入|買い物|出費|买了|买|付了|付款|支付|花了|花费|消费|转账|汇款|收到|入账|进账|工资|薪水|薪资|收入|支出|购物|报销',
  );
  static final RegExp _txVerbAr = _arabicToken(
    r'دفعت|دفع|انفقت|انفق|اشتريت|اشتري|شراء|صرف|صرفت|استلمت|وصلني|حولت|تحويل|حوالة|راتب|دخل|مصروف|تسوق|فاتورة|ايجار',
  );

  static final RegExp _kurangLebihLatin = _latinToken(r'kurang\s+lebih');
  static final RegExp _kurangWordLatin = _latinToken(r'kurang');
  static final RegExp _binaryMinusSymbol =
      RegExp(r'(?:^|\s)[-–—]|[-–—](?:\s|$)');

  static final RegExp _altPairLatin = _latinToken(
    r'atau|or|antara|sekitar|kurang\s+lebih|kira-kira|approx|approximately|around|about|vs',
  );
  static final RegExp _altPairAr = _arabicToken(r'او|ام|حوالي|تقريبا');
  static final RegExp _altPairCjk = RegExp(
    r'または|あるいは|約|くらい|ぐらい|或者|还是|大约|左右|或|(?<=[^\d]|^)か(?=$|[^\d])',
  );
  static final RegExp _altPrefixLeftTail = RegExp(
    r'(?:(?:^|[^a-z0-9_])(?:sekitar|kurang\s+lebih|kira-kira|antara|approx|approximately|around|about)[\s:=]*$)|(?:(?:حوالي|تقريبا|約|大约|大概)[\s:：]*$)',
  );
  static final RegExp _altRightQuestion = RegExp(r'^\s*[?？؟]');

  static final RegExp _quantityClassifierHead = RegExp(
    '^\\s*(?:(?:botol|roti|susu|buah|biji|pcs|pc|pack|pak|dus|kardus|box|kotak|bungkus|bks|gelas|porsi|cup|cups|piring|mangkok|item|items|unit|units|barang|orang|org|lembar|ekor|ikat|kg|gr|gram|liter|ml|meter|stiker|tiket|karcis|paket|kopi|teh|nasi|mie|mi|bakso|soto|bubur|ayam|bebek|ikan|sate|telur|kue|donat|burger|pizza|sushi|gorengan|jus|air|es|minuman|makanan|snack|jajanan|jajan|baju|kaos|kemeja|celana|jaket|sepatu|sandal|tas|topi|buku|pulpen|pensil|sabun|shampo|sampo|pasta|odol|tisu|tissue|token|voucher|kuota|galon|tabung|lauk|sayur|mangga|apel|jeruk|pisang|bottle|bottles|piece|pieces|boxes|packs|bag|bags|stick|sticks|sticker|stickers|ticket|tickets|book|books|glass|glasses|serving|servings|bread|milk|coffee|coffees|tea|teas|drink|drinks|beverage|beverages|meal|meals|dish|dishes|noodle|noodles|egg|eggs|cake|cakes|donut|donuts|sandwich|sandwiches|shirt|shirts|pant|pants|shoe|shoes|bag|bags|pen|pens|pencil|pencils|snack|snacks|apple|apples)(?=\$|[^a-z0-9_])|(?:個|本|枚|杯|冊|台|人|つ|袋|箱|回|个|瓶|张|件|盒|双|条|位|份)|(?:زجاجة|حبة|قطعة|قطع|علبة|كيس|كوب|اكواب|كتاب|كتب|تذكرة|تذاكر|وحدة|وحدات|اشخاص|ملصق|ملصقات)(?=\$|$_arNotWord))',
  );
  static final RegExp _monetarySlotCueLatin = _latinToken(
    r'harga|price|bayar|pay|paid|total|subtotal|jumlah|diskon|discount|disc|rp|idr|usd|sgd|myr|jpy|sar|eur|rm|nominal|senilai|sebesar|cost|fee|bill|tagihan',
  );

  static bool hasDescriptorCue(
    String leftKw,
    String rightKw, {
    ExtractedAmountCandidate? candidate,
    String? unboundedLeftKw,
    bool leftNeighborIsDurationDescriptor = false,
  }) {
    if (_descriptorLeftTailLatin.hasMatch(leftKw) ||
        _descriptorLeftTailCjk.hasMatch(leftKw) ||
        _descriptorLeftTailAr.hasMatch(leftKw) ||
        _descriptorRightHeadCjk.hasMatch(rightKw)) {
      return true;
    }
    if (_descriptorLeftTailClockLatin.hasMatch(leftKw)) {
      final bool leftClaimedAsDuration = leftNeighborIsDurationDescriptor &&
          _clockJamGapOnlyRegex.hasMatch(leftKw);
      final bool precededByWordDuration = unboundedLeftKw != null &&
          _precededByDurationWordClockRegex.hasMatch(unboundedLeftKw);
      if (!leftClaimedAsDuration && !precededByWordDuration) {
        return true;
      }
    }
    if (candidate != null &&
        candidate.isValid &&
        !candidate.isNegative &&
        !candidate.isPercentage &&
        candidate.currencySource == ExtractedCurrencySource.none &&
        candidate.currencyCode == null &&
        candidate.scale.kind == CandidateScaleKind.none) {
      final double? val = candidate.normalizedValue;
      if (val != null && val >= 1.0 && val == val.truncateToDouble()) {
        if (val <= 366.0 &&
            _descriptorRightHeadTemporalDayLatin.hasMatch(rightKw)) {
          return true;
        }
        if (val <= 120.0 &&
            (_descriptorRightHeadTemporalPeriodLatin.hasMatch(rightKw) ||
                _descriptorRightHeadTemporalPeriodAr.hasMatch(rightKw))) {
          return true;
        }
      }
    }
    return false;
  }

  static bool hasExplicitTotalCue(
    String leftKw,
    String rightKw, {
    required bool hasDescriptor,
  }) {
    if (hasDescriptor) return false;
    return _explicitTotalLeftTailLatin.hasMatch(leftKw) ||
        _explicitTotalLeftTailCjk.hasMatch(leftKw) ||
        _explicitTotalLeftTailAr.hasMatch(leftKw) ||
        _explicitTotalRightHeadLatin.hasMatch(rightKw);
  }

  static bool hasUnitPriceOperatorCue(
    String leftKw,
    String rightKw, {
    required bool hasValidLeftNeighbor,
    required bool leftNeighborIsPercentage,
    required bool currentIsValidNonPercentage,
  }) {
    if (!currentIsValidNonPercentage) return false;
    if (_unitPriceLeftTailSymbol.hasMatch(leftKw) ||
        _unitPriceLeftTailLatin.hasMatch(leftKw) ||
        _unitPriceLeftTailCjk.hasMatch(leftKw) ||
        _unitPriceLeftTailAr.hasMatch(leftKw) ||
        _unitPriceRightHead.hasMatch(rightKw)) {
      return true;
    }
    // ASCII 'x' is accepted ONLY when directly framed between two valid
    // non-percentage candidates (e.g. '3 x 5000' or '3x5000', never 'X100').
    if (hasValidLeftNeighbor &&
        !leftNeighborIsPercentage &&
        leftKw.trim() == 'x') {
      return true;
    }
    return false;
  }

  static bool hasExplicitDiscountCue(String leftKw, String rightKw) {
    final String leftClause = _sliceAfterLastClauseSeparator(leftKw);
    final String rightClause = _sliceBeforeFirstClauseSeparator(rightKw);
    return _matchesDiscount(leftClause) ||
        _matchesDiscount(rightClause) ||
        _discountOffLeftPercent.hasMatch(leftClause) ||
        _discountOffRightHead.hasMatch(rightClause);
  }

  static bool _matchesDiscount(String text) {
    if (text.isEmpty) return false;
    return _discountLatin.hasMatch(text) ||
        _discountCjk.hasMatch(text) ||
        _discountAr.hasMatch(text);
  }

  static bool hasTransactionVerbCue(String leftKw, String rightKw) {
    final String leftClause = _sliceAfterLastClauseSeparator(leftKw);
    final String rightClause = _sliceBeforeFirstClauseSeparator(rightKw);
    return _txVerbLatin.hasMatch(leftClause) ||
        _txVerbCjk.hasMatch(leftClause) ||
        _txVerbAr.hasMatch(leftClause) ||
        _txVerbCjk.hasMatch(rightClause);
  }

  static bool isBinaryMinusGap(
    String gapKw, {
    required bool hasDiscountCue,
  }) {
    if (gapKw.isEmpty) return false;
    if (_binaryMinusSymbol.hasMatch(gapKw)) return true;
    if (!hasDiscountCue &&
        !_kurangLebihLatin.hasMatch(gapKw) &&
        _kurangWordLatin.hasMatch(gapKw)) {
      return true;
    }
    return false;
  }

  static bool isAlternativeGap(String gapKw) {
    if (gapKw.isEmpty) return false;
    if (_altPairLatin.hasMatch(gapKw) ||
        _altPairAr.hasMatch(gapKw) ||
        _altPairCjk.hasMatch(gapKw)) {
      return true;
    }
    return gapKw.contains('?') ||
        gapKw.contains('？') ||
        gapKw.contains('؟') ||
        gapKw.contains('~') ||
        gapKw.contains('±') ||
        gapKw.contains('/');
  }

  static bool hasSingleAlternativePrefixOrSuffix(
      String leftKw, String rightKw) {
    return _altPrefixLeftTail.hasMatch(leftKw) ||
        _altRightQuestion.hasMatch(rightKw);
  }

  static bool hasQuantityPattern({
    required ExtractedAmountCandidate candidate,
    required String rightKw,
    required bool hasDescriptor,
    required bool hasExplicitTotal,
    required bool hasUnitPriceLeft,
    required bool hasBinaryMinus,
    required bool hasAlternativeConnector,
    required bool rightNeighborIsUnitPrice,
  }) {
    if (!candidate.isValid ||
        candidate.isNegative ||
        candidate.isPercentage ||
        candidate.currencySource != ExtractedCurrencySource.none ||
        candidate.currencyCode != null ||
        candidate.scale.kind != CandidateScaleKind.none ||
        candidate.hasUnsupportedFraction) {
      return false;
    }
    if (hasDescriptor ||
        hasExplicitTotal ||
        hasUnitPriceLeft ||
        hasBinaryMinus ||
        hasAlternativeConnector) {
      return false;
    }
    final double? val = candidate.normalizedValue;
    if (val == null || val < 1.0 || val != val.truncateToDouble()) {
      return false;
    }
    if (rightNeighborIsUnitPrice) return true;
    if (_quantityClassifierHead.hasMatch(rightKw)) return true;
    return false;
  }

  static bool hasMonetarySlotCue(String leftKw) {
    final String leftClause = _sliceAfterLastClauseSeparator(leftKw);
    return _monetarySlotCueLatin.hasMatch(leftClause) ||
        _discountCjk.hasMatch(leftClause) ||
        _discountAr.hasMatch(leftClause) ||
        _txVerbCjk.hasMatch(leftClause) ||
        _txVerbAr.hasMatch(leftClause) ||
        _explicitTotalLeftTailCjk.hasMatch(leftClause) ||
        _explicitTotalLeftTailAr.hasMatch(leftClause) ||
        _unitPriceLeftTailSymbol.hasMatch(leftClause) ||
        _unitPriceLeftTailCjk.hasMatch(leftClause) ||
        _unitPriceLeftTailAr.hasMatch(leftClause);
  }

  static String _sliceAfterLastClauseSeparator(String text) {
    final int idx = text.lastIndexOf(RegExp(r'[+;؛\n]'));
    if (idx < 0) return text;
    return text.substring(idx + 1);
  }

  static String _sliceBeforeFirstClauseSeparator(String text) {
    final int idx = text.indexOf(RegExp(r'[+;؛\n]'));
    if (idx < 0) return text;
    return text.substring(0, idx);
  }
}

class _ClassificationOutput {
  final List<String> candidateIds;
  final List<CandidateRole> roles;
  final List<Set<ScoringReasonCode>> candidateReasons;
  final List<CandidateRelationLink> relations;

  const _ClassificationOutput({
    required this.candidateIds,
    required this.roles,
    required this.candidateReasons,
    required this.relations,
  });
}

/// Deterministic, non-arithmetic candidate role classifier and structural
/// relation builder (Substep 2.3-A3-A).
class _CandidateClassifier {
  _CandidateClassifier._();

  static final RegExp _hardClauseSeparator = RegExp(r'[+;؛\n]');

  static final RegExp _statedResultLeftTailLatin = RegExp(
    r'(?:^|[^a-z0-9_])(?:jadi|jadinya|sisa|sisanya|tinggal|hasil|hasilnya|total|totalnya|jumlah|jumlahnya|sehingga|sama\s+dengan|equals|result|remaining|left|balance)[\s:=]*$|(?:=[\s]*)$',
  );
  static final RegExp _statedResultLeftTailCjk = RegExp(
    r'(?:残り|残高|合計|総計|小計|结果|剩余|等于|一共)[\s:：=]*$',
  );
  static final RegExp _statedResultLeftTailAr = RegExp(
    '(?:^|${_ContextFeatureExtractor._arNotWord})(?:و|ف|ل|ب|ك)?(?:ال)?(?:باقي|ناتج|مجموع|اجمالي|يساوي)[\\s:：=]*\$',
  );

  static final RegExp _discountBasePrepositionGapLatin = RegExp(
    r'(?:^|[^a-z0-9_])(?:dari\s+harga|dari|from|of|untuk|buat|off)(?=$|[^a-z0-9_])',
  );
  static final RegExp _discountBasePrepositionGapAr = RegExp(
    '(?:^|${_ContextFeatureExtractor._arNotWord})(?:من|عن|على)(?=\$|${_ContextFeatureExtractor._arNotWord})',
  );
  static final RegExp _discountBasePrepositionGapCjk = RegExp(r'(?:から|の|原价)');

  static bool _hasLeftDiscountIntro(String leftKw) {
    final String clause =
        _ContextFeatureExtractor._sliceAfterLastClauseSeparator(leftKw);
    return _ContextFeatureExtractor._matchesDiscount(clause) ||
        _ContextFeatureExtractor._discountOffLeftPercent.hasMatch(clause);
  }

  static bool _hasRightDiscountSuffix(String rightKw) {
    final String clause =
        _ContextFeatureExtractor._sliceBeforeFirstClauseSeparator(rightKw);
    return _ContextFeatureExtractor._discountOffRightHead.hasMatch(clause);
  }

  static bool _hasBasePreposition(String gapKw) {
    if (_hardClauseSeparator.hasMatch(gapKw)) return false;
    return _discountBasePrepositionGapLatin.hasMatch(gapKw) ||
        _discountBasePrepositionGapAr.hasMatch(gapKw) ||
        _discountBasePrepositionGapCjk.hasMatch(gapKw);
  }

  static bool _hasStatedResultConnector(String leftKw) {
    if (_hardClauseSeparator.hasMatch(leftKw)) return false;
    return _statedResultLeftTailLatin.hasMatch(leftKw) ||
        _statedResultLeftTailCjk.hasMatch(leftKw) ||
        _statedResultLeftTailAr.hasMatch(leftKw);
  }

  static bool _hasLeftExplicitTotalIntro(String leftKw) {
    return _ContextFeatureExtractor._explicitTotalLeftTailLatin
            .hasMatch(leftKw) ||
        _ContextFeatureExtractor._explicitTotalLeftTailCjk.hasMatch(leftKw) ||
        _ContextFeatureExtractor._explicitTotalLeftTailAr.hasMatch(leftKw);
  }

  static bool _isEffectiveExplicitTotal({
    required int pos,
    required List<CandidateContextWindow?> windows,
    required List<Set<ContextFeatureFlag>> featureSets,
    required List<int?> rightNeighborPos,
    required List<bool> validFlags,
    required List<bool> pctFlags,
  }) {
    if (!featureSets[pos].contains(ContextFeatureFlag.explicitTotalCue)) {
      return false;
    }
    final String leftKw = windows[pos]?.boundedLeftKeywordWindow ?? '';
    if (_hasLeftExplicitTotalIntro(leftKw)) {
      return true;
    }
    // `explicitTotalCue` came only from right-hand window (e.g. `5000 total 10000`).
    // If a valid right neighbor in the same clause owns that total prefix on its
    // left window (`total 10000`), do not steal the role for the left candidate.
    final int? rightPos = rightNeighborPos[pos];
    if (rightPos != null && validFlags[rightPos] && !pctFlags[rightPos]) {
      final String rightRawGap =
          windows[pos]?.boundedRightNormalizedContext ?? '';
      final String rightLeftKw =
          windows[rightPos]?.boundedLeftKeywordWindow ?? '';
      if (!_hardClauseSeparator.hasMatch(rightRawGap) &&
          _hasLeftExplicitTotalIntro(rightLeftKw)) {
        return false;
      }
    }
    return true;
  }

  static _ClassificationOutput classify({
    required List<ExtractedAmountCandidate> candidates,
    required List<int> indexedOrder,
    required List<CandidateContextWindow?> windows,
    required List<Set<ContextFeatureFlag>> featureSets,
    required List<bool> validFlags,
    required List<bool> pctFlags,
    required List<int?> leftNeighborPos,
    required List<int?> rightNeighborPos,
  }) {
    final int n = indexedOrder.length;
    final Map<String, int> baseIdCounts = <String, int>{};
    final List<String> baseIds = List<String>.generate(n, (int pos) {
      final ExtractedAmountCandidate c = candidates[indexedOrder[pos]];
      final String baseId = 'cand_${c.start}_${c.end}_${c.kind.name}';
      baseIdCounts[baseId] = (baseIdCounts[baseId] ?? 0) + 1;
      return baseId;
    }, growable: false);

    final Map<String, int> baseIdSeen = <String, int>{};
    final List<String> candidateIds = List<String>.generate(n, (int pos) {
      final String baseId = baseIds[pos];
      if ((baseIdCounts[baseId] ?? 0) <= 1) {
        return baseId;
      }
      final int occ = (baseIdSeen[baseId] ?? 0) + 1;
      baseIdSeen[baseId] = occ;
      return '$baseId#$occ';
    }, growable: false);

    final List<CandidateRole> roles =
        List<CandidateRole>.filled(n, CandidateRole.unclassified);
    final List<Set<ScoringReasonCode>> candidateReasons =
        List<Set<ScoringReasonCode>>.generate(
      n,
      (_) => <ScoringReasonCode>{},
      growable: false,
    );
    final Set<int> statedResultPositions = <int>{};
    final List<CandidateRelationLink> relations = <CandidateRelationLink>[];
    final Set<int> pairedDiscountPositions = <int>{};
    final Set<int> pairedQuantityPositions = <int>{};

    // Step 1: Invalid, percentage, descriptor, and quantity roles.
    for (int pos = 0; pos < n; pos++) {
      final Set<ContextFeatureFlag> flags = featureSets[pos];
      if (!validFlags[pos]) {
        roles[pos] = CandidateRole.invalidDiagnostic;
      } else if (pctFlags[pos]) {
        roles[pos] = CandidateRole.percentageDiscount;
      } else if (flags.contains(ContextFeatureFlag.descriptorPrefixCue)) {
        roles[pos] = CandidateRole.descriptor;
      } else if (flags.contains(ContextFeatureFlag.quantityNounOrOperatorCue) ||
          flags.contains(ContextFeatureFlag.quantityMultiplierAboveLimit)) {
        roles[pos] = CandidateRole.quantity;
      }
    }

    // Step 2: Stated result after binary minus operands (OQ-A3-2).
    for (int pos = 0; pos < n; pos++) {
      if (roles[pos] != CandidateRole.unclassified) continue;
      final int? leftPos = leftNeighborPos[pos];
      final int? left2Pos = leftPos == null ? null : leftNeighborPos[leftPos];
      if (leftPos == null || left2Pos == null) continue;
      if (!validFlags[leftPos] ||
          pctFlags[leftPos] ||
          !validFlags[left2Pos] ||
          pctFlags[left2Pos]) {
        continue;
      }
      if (!featureSets[leftPos].contains(ContextFeatureFlag.binaryMinusCue) ||
          !featureSets[left2Pos].contains(ContextFeatureFlag.binaryMinusCue)) {
        continue;
      }
      final String gapKw = windows[pos]?.boundedLeftKeywordWindow ?? '';
      if (_hasStatedResultConnector(gapKw)) {
        roles[pos] = CandidateRole.primaryAmount;
        statedResultPositions.add(pos);
      }
    }

    // Step 3a: Direct discount amount classification (D1 / D2).
    for (int pos = 0; pos < n; pos++) {
      if (roles[pos] != CandidateRole.unclassified) continue;
      final String leftKw = windows[pos]?.boundedLeftKeywordWindow ?? '';
      final String rightKw = windows[pos]?.boundedRightKeywordWindow ?? '';
      if (_hasLeftDiscountIntro(leftKw) || _hasRightDiscountSuffix(rightKw)) {
        roles[pos] = CandidateRole.discountAmount;
      }
    }

    // Step 3b: Pair discountAmount / percentageDiscount with discountBase (D1, D2, D4).
    for (int pos = 0; pos < n; pos++) {
      final CandidateRole role = roles[pos];
      if (role != CandidateRole.discountAmount &&
          role != CandidateRole.percentageDiscount) {
        continue;
      }
      final CandidateRelationKind relKind = role == CandidateRole.discountAmount
          ? CandidateRelationKind.discountBaseAmount
          : CandidateRelationKind.discountBasePercentage;
      final ScoringReasonCode relReason = role == CandidateRole.discountAmount
          ? ScoringReasonCode.relationDiscountBaseAmount
          : ScoringReasonCode.relationDiscountBasePercentage;

      // Case D1 / D4: <base> <discountCue> <discount>
      final int? leftPos = leftNeighborPos[pos];
      final String leftRawGap =
          windows[pos]?.boundedLeftNormalizedContext ?? '';
      final String leftKwGap = windows[pos]?.boundedLeftKeywordWindow ?? '';
      if (leftPos != null &&
          !_hardClauseSeparator.hasMatch(leftRawGap) &&
          _hasLeftDiscountIntro(leftKwGap) &&
          roles[leftPos] == CandidateRole.unclassified &&
          !featureSets[leftPos].contains(ContextFeatureFlag.explicitTotalCue) &&
          !featureSets[leftPos]
              .contains(ContextFeatureFlag.alternativeConnectorCue) &&
          !pairedDiscountPositions.contains(leftPos)) {
        roles[leftPos] = CandidateRole.discountBase;
        pairedDiscountPositions.add(leftPos);
        pairedDiscountPositions.add(pos);
        relations.add(
          CandidateRelationLink(
            kind: relKind,
            primaryCandidateId: candidateIds[leftPos],
            secondaryCandidateId: candidateIds[pos],
            reasonCode: relReason,
          ),
        );
        candidateReasons[leftPos].add(relReason);
        candidateReasons[pos].add(relReason);
        continue;
      }

      // Case D2: <discount> dari/from <base>
      final int? rightPos = rightNeighborPos[pos];
      if (rightPos != null &&
          roles[rightPos] == CandidateRole.unclassified &&
          !featureSets[rightPos]
              .contains(ContextFeatureFlag.explicitTotalCue) &&
          !featureSets[rightPos]
              .contains(ContextFeatureFlag.alternativeConnectorCue) &&
          !pairedDiscountPositions.contains(rightPos)) {
        final String rightRawGap =
            windows[rightPos]?.boundedLeftNormalizedContext ?? '';
        final String rightKwGap =
            windows[rightPos]?.boundedLeftKeywordWindow ?? '';
        if (!_hardClauseSeparator.hasMatch(rightRawGap) &&
            _hasBasePreposition(rightKwGap)) {
          roles[rightPos] = CandidateRole.discountBase;
          pairedDiscountPositions.add(rightPos);
          pairedDiscountPositions.add(pos);
          relations.add(
            CandidateRelationLink(
              kind: relKind,
              primaryCandidateId: candidateIds[rightPos],
              secondaryCandidateId: candidateIds[pos],
              reasonCode: relReason,
            ),
          );
          candidateReasons[rightPos].add(relReason);
          candidateReasons[pos].add(relReason);
        }
      }
    }

    // Step 4: Explicit total, unit price, alternative, and primary monetary roles.
    for (int pos = 0; pos < n; pos++) {
      if (roles[pos] != CandidateRole.unclassified) continue;
      final Set<ContextFeatureFlag> flags = featureSets[pos];
      if (_isEffectiveExplicitTotal(
        pos: pos,
        windows: windows,
        featureSets: featureSets,
        rightNeighborPos: rightNeighborPos,
        validFlags: validFlags,
        pctFlags: pctFlags,
      )) {
        roles[pos] = CandidateRole.explicitTotal;
      } else if (flags.contains(ContextFeatureFlag.unitPriceOperatorCue)) {
        roles[pos] = CandidateRole.unitPrice;
      } else if (flags.contains(ContextFeatureFlag.alternativeConnectorCue)) {
        roles[pos] = CandidateRole.alternativeCandidate;
      } else {
        roles[pos] = CandidateRole.primaryAmount;
      }
    }

    // Step 5: Link unitPrice <-> quantity relations without multiplication.
    for (int pos = 0; pos < n; pos++) {
      if (roles[pos] != CandidateRole.unitPrice) continue;
      final int? leftPos = leftNeighborPos[pos];
      final String leftRawGap =
          windows[pos]?.boundedLeftNormalizedContext ?? '';
      if (leftPos != null &&
          roles[leftPos] == CandidateRole.quantity &&
          !_hardClauseSeparator.hasMatch(leftRawGap) &&
          !pairedQuantityPositions.contains(leftPos)) {
        pairedQuantityPositions.add(leftPos);
        relations.add(
          CandidateRelationLink(
            kind: CandidateRelationKind.unitPriceQuantity,
            primaryCandidateId: candidateIds[pos],
            secondaryCandidateId: candidateIds[leftPos],
            reasonCode: ScoringReasonCode.relationUnitPriceQuantity,
          ),
        );
        candidateReasons[pos].add(ScoringReasonCode.relationUnitPriceQuantity);
        candidateReasons[leftPos]
            .add(ScoringReasonCode.relationUnitPriceQuantity);
        continue;
      }

      final int? rightPos = rightNeighborPos[pos];
      final String rightRawGap =
          windows[pos]?.boundedRightNormalizedContext ?? '';
      if (rightPos != null &&
          roles[rightPos] == CandidateRole.quantity &&
          !_hardClauseSeparator.hasMatch(rightRawGap) &&
          !pairedQuantityPositions.contains(rightPos)) {
        final int? afterRight = rightNeighborPos[rightPos];
        final bool rightBelongsToNextUnit =
            afterRight != null && roles[afterRight] == CandidateRole.unitPrice;
        if (!rightBelongsToNextUnit) {
          pairedQuantityPositions.add(rightPos);
          relations.add(
            CandidateRelationLink(
              kind: CandidateRelationKind.unitPriceQuantity,
              primaryCandidateId: candidateIds[pos],
              secondaryCandidateId: candidateIds[rightPos],
              reasonCode: ScoringReasonCode.relationUnitPriceQuantity,
            ),
          );
          candidateReasons[pos]
              .add(ScoringReasonCode.relationUnitPriceQuantity);
          candidateReasons[rightPos]
              .add(ScoringReasonCode.relationUnitPriceQuantity);
        }
      }
    }

    // Step 6: Attach additive classification reason codes per candidate.
    for (int pos = 0; pos < n; pos++) {
      final ScoringReasonCode? roleReason = switch (roles[pos]) {
        CandidateRole.primaryAmount =>
          ScoringReasonCode.classifiedAsPrimaryAmount,
        CandidateRole.explicitTotal =>
          ScoringReasonCode.classifiedAsExplicitTotal,
        CandidateRole.unitPrice => ScoringReasonCode.classifiedAsUnitPrice,
        CandidateRole.quantity => ScoringReasonCode.classifiedAsQuantity,
        CandidateRole.descriptor => ScoringReasonCode.classifiedAsDescriptor,
        CandidateRole.discountBase =>
          ScoringReasonCode.classifiedAsDiscountBase,
        CandidateRole.discountAmount =>
          ScoringReasonCode.classifiedAsDiscountAmount,
        CandidateRole.percentageDiscount =>
          ScoringReasonCode.classifiedAsPercentageDiscount,
        CandidateRole.alternativeCandidate =>
          ScoringReasonCode.classifiedAsAlternative,
        CandidateRole.invalidDiagnostic || CandidateRole.unclassified => null,
      };
      if (roleReason != null) {
        candidateReasons[pos].add(roleReason);
      }
      if (statedResultPositions.contains(pos)) {
        candidateReasons[pos].add(ScoringReasonCode.explicitStatedResult);
      }
    }

    return _ClassificationOutput(
      candidateIds: candidateIds,
      roles: roles,
      candidateReasons: candidateReasons,
      relations: relations,
    );
  }
}

class _A4Resolution {
  final ScoredAmountCandidate? selectedCandidate;
  final bool isAmbiguous;
  final double confidence;
  final bool hasConflict;
  final ScoringConflictKind conflictKind;
  final ScoringNextAction recommendedNextAction;
  final List<ScoringReasonCode> decisionReasons;

  const _A4Resolution({
    required this.selectedCandidate,
    required this.isAmbiguous,
    required this.confidence,
    required this.hasConflict,
    required this.conflictKind,
    required this.recommendedNextAction,
    required this.decisionReasons,
  });
}

/// Deterministic post-ranking conflict detection, same-tier tie handling,
/// ambiguity gating, candidate selection, and discrete confidence telemetry
/// (Substep 2.3-A4-A). Zero arithmetic, zero DB/UI side effects.
class _A4DecisionResolver {
  _A4DecisionResolver._();

  static const double _confidenceUnresolvedOrAmbiguous = 0.0;
  static const double _confidenceDeferredUnitTarget = 0.60;
  static const double _confidenceSinglePrimaryClear = 0.85;
  static const double _confidenceExplicitTotalClear = 1.0;

  static _A4Resolution _ambiguous({
    required bool hasConflict,
    required ScoringConflictKind conflictKind,
    required ScoringNextAction nextAction,
    required List<ScoringReasonCode> reasons,
  }) {
    return _A4Resolution(
      selectedCandidate: null,
      isAmbiguous: true,
      confidence: _confidenceUnresolvedOrAmbiguous,
      hasConflict: hasConflict,
      conflictKind: conflictKind,
      recommendedNextAction: nextAction,
      decisionReasons: reasons,
    );
  }

  static _A4Resolution resolve({
    required bool hasOverlap,
    required bool anyValidCandidate,
    required bool anyInvalidCandidate,
    required bool anyPercentage,
    required Set<ContextFeatureFlag> segmentFlags,
    required List<Set<ContextFeatureFlag>> featureSets,
    required List<bool> validFlags,
    required List<ScoredAmountCandidate> scoredCandidates,
    required List<ScoredAmountCandidate> selectable,
    required List<CandidateRelationLink> relations,
  }) {
    // Gate 1: Overlapping candidate spans require manual clarification.
    if (hasOverlap) {
      return _ambiguous(
        hasConflict: true,
        conflictKind: ScoringConflictKind.overlappingCandidateSpans,
        nextAction: ScoringNextAction.requestUserManualClarification,
        reasons: const <ScoringReasonCode>[
          ScoringReasonCode.nextActionRequestUserManualClarification,
        ],
      );
    }

    // Gate 2: No valid candidates present.
    if (!anyValidCandidate && anyInvalidCandidate) {
      return _ambiguous(
        hasConflict: true,
        conflictKind: ScoringConflictKind.noValidCandidate,
        nextAction: ScoringNextAction.requestUserManualClarification,
        reasons: const <ScoringReasonCode>[
          ScoringReasonCode.nextActionRequestUserManualClarification,
        ],
      );
    }

    // Gate 3: Invalid candidate positioned in a monetary/operator slot.
    if (segmentFlags.contains(ContextFeatureFlag.invalidInMonetarySlot)) {
      return _ambiguous(
        hasConflict: true,
        conflictKind: ScoringConflictKind.invalidCandidatePresent,
        nextAction: ScoringNextAction.requestUserManualClarification,
        reasons: const <ScoringReasonCode>[
          ScoringReasonCode.nextActionRequestUserManualClarification,
        ],
      );
    }

    // Gate 4: Cross-currency conflict (zero FX conversion).
    if (segmentFlags.contains(ContextFeatureFlag.crossCurrencyConflictCue)) {
      return _ambiguous(
        hasConflict: true,
        conflictKind: ScoringConflictKind.crossCurrencyConflict,
        nextAction: ScoringNextAction.requestUserCandidateChoice,
        reasons: const <ScoringReasonCode>[
          ScoringReasonCode.conflictCrossCurrency,
          ScoringReasonCode.nextActionRequestUserCandidateChoice,
        ],
      );
    }

    // Gate 5: Discount confirmation and percentage guards (D1, D2, D4, standalone %).
    final bool hasDiscountAmountRelation = relations.any(
      (CandidateRelationLink l) =>
          l.kind == CandidateRelationKind.discountBaseAmount,
    );
    final bool hasDiscountPercentRelation = relations.any(
      (CandidateRelationLink l) =>
          l.kind == CandidateRelationKind.discountBasePercentage,
    );
    if (hasDiscountAmountRelation) {
      return _ambiguous(
        hasConflict: true,
        conflictKind: ScoringConflictKind.discountConfirmationRequired,
        nextAction: ScoringNextAction.resolveDiscountInPhase24,
        reasons: const <ScoringReasonCode>[
          ScoringReasonCode.conflictDiscountConfirmationRequired,
          ScoringReasonCode.nextActionResolveDiscountInPhase24,
        ],
      );
    }
    if (hasDiscountPercentRelation) {
      return _ambiguous(
        hasConflict: true,
        conflictKind: ScoringConflictKind.discountConfirmationRequired,
        nextAction: ScoringNextAction.requestUserManualClarification,
        reasons: const <ScoringReasonCode>[
          ScoringReasonCode.conflictDiscountConfirmationRequired,
          ScoringReasonCode.nextActionRequestUserManualClarification,
        ],
      );
    }
    final bool hasUnpairedDiscountAmount = scoredCandidates.any(
      (ScoredAmountCandidate s) =>
          s.role == CandidateRole.discountAmount ||
          s.role == CandidateRole.discountBase,
    );
    if (hasUnpairedDiscountAmount) {
      return _ambiguous(
        hasConflict: true,
        conflictKind: ScoringConflictKind.discountConfirmationRequired,
        nextAction: ScoringNextAction.requestUserManualClarification,
        reasons: const <ScoringReasonCode>[
          ScoringReasonCode.conflictDiscountConfirmationRequired,
          ScoringReasonCode.nextActionRequestUserManualClarification,
        ],
      );
    }
    if (anyPercentage) {
      return _ambiguous(
        hasConflict: true,
        conflictKind: ScoringConflictKind.percentageDiscountUnsupported,
        nextAction: ScoringNextAction.requestUserManualClarification,
        reasons: const <ScoringReasonCode>[
          ScoringReasonCode.conflictPercentageDiscountWithoutBase,
          ScoringReasonCode.nextActionRequestUserManualClarification,
        ],
      );
    }

    // Gate 6: Binary minus without discount cue (including explicit stated result).
    bool hasBinaryMinusCue = false;
    bool hasQtyAboveLimit = false;
    for (int pos = 0; pos < featureSets.length; pos++) {
      if (!validFlags[pos]) continue;
      if (featureSets[pos].contains(ContextFeatureFlag.binaryMinusCue)) {
        hasBinaryMinusCue = true;
      }
      if (featureSets[pos]
          .contains(ContextFeatureFlag.quantityMultiplierAboveLimit)) {
        hasQtyAboveLimit = true;
      }
    }
    if (hasBinaryMinusCue) {
      return _ambiguous(
        hasConflict: true,
        conflictKind: ScoringConflictKind.binaryMinusAmbiguous,
        nextAction: ScoringNextAction.requestUserManualClarification,
        reasons: const <ScoringReasonCode>[
          ScoringReasonCode.conflictBinaryMinus,
          ScoringReasonCode.nextActionRequestUserManualClarification,
        ],
      );
    }

    // Gate 7: Explicit alternative connector or alternative role.
    final bool hasAlternative = scoredCandidates.any(
      (ScoredAmountCandidate s) => s.role == CandidateRole.alternativeCandidate,
    );
    if (hasAlternative) {
      return _ambiguous(
        hasConflict: true,
        conflictKind: ScoringConflictKind.multiNominalAlternative,
        nextAction: ScoringNextAction.requestUserCandidateChoice,
        reasons: const <ScoringReasonCode>[
          ScoringReasonCode.ambiguousAlternativeCandidates,
          ScoringReasonCode.nextActionRequestUserCandidateChoice,
        ],
      );
    }

    // Gate 8: Quantity multiplier above safe upper limit (> 1000).
    if (hasQtyAboveLimit) {
      return _ambiguous(
        hasConflict: true,
        conflictKind: ScoringConflictKind.unitMultiplierQtyExceeded,
        nextAction: ScoringNextAction.requestUserManualClarification,
        reasons: const <ScoringReasonCode>[
          ScoringReasonCode.conflictUnitMultiplierQtyExceeded,
          ScoringReasonCode.nextActionRequestUserManualClarification,
        ],
      );
    }

    // Gate 9: No selectable monetary candidate (only descriptor/quantity +/- isolated invalid).
    if (selectable.isEmpty) {
      return _ambiguous(
        hasConflict: anyInvalidCandidate,
        conflictKind: anyInvalidCandidate
            ? ScoringConflictKind.invalidCandidatePresent
            : ScoringConflictKind.none,
        nextAction: ScoringNextAction.requestUserManualClarification,
        reasons: const <ScoringReasonCode>[
          ScoringReasonCode.resolutionDeferredNoSelectableCandidate,
          ScoringReasonCode.nextActionRequestUserManualClarification,
        ],
      );
    }

    // Gate 10: Multi-quantity pattern (distinguish single Tier 1 explicitTotal,
    // separate unitPrices, and OQ-1 shared price).
    final List<ScoredAmountCandidate> tier1 = selectable
        .where((ScoredAmountCandidate s) => s.priorityTier == 1)
        .toList(growable: false);
    final List<ScoredAmountCandidate> tier2 = selectable
        .where((ScoredAmountCandidate s) => s.priorityTier == 2)
        .toList(growable: false);
    final List<ScoredAmountCandidate> unitPrices = tier2
        .where((ScoredAmountCandidate s) => s.role == CandidateRole.unitPrice)
        .toList(growable: false);

    if (segmentFlags.contains(ContextFeatureFlag.multiQuantityPattern)) {
      if (unitPrices.length >= 2 && tier1.isEmpty) {
        return _ambiguous(
          hasConflict: true,
          conflictKind: ScoringConflictKind.multiNominalAlternative,
          nextAction: ScoringNextAction.requestUserManualClarification,
          reasons: const <ScoringReasonCode>[
            ScoringReasonCode.ambiguousMultiItemUnitPrices,
            ScoringReasonCode.nextActionRequestUserManualClarification,
          ],
        );
      }
      if (tier1.isEmpty) {
        return _ambiguous(
          hasConflict: true,
          conflictKind: ScoringConflictKind.multiQuantitySharedPrice,
          nextAction: ScoringNextAction.requestUserManualClarification,
          reasons: const <ScoringReasonCode>[
            ScoringReasonCode.conflictMultiQuantitySharedPrice,
            ScoringReasonCode.nextActionRequestUserManualClarification,
          ],
        );
      }
    }

    // Gate 11: Tier 1 explicitTotal tie vs clean single Tier 1 selection (including OQ-A4-1).
    if (tier1.isNotEmpty) {
      if (tier1.length >= 2) {
        return _ambiguous(
          hasConflict: true,
          conflictKind: ScoringConflictKind.multiNominalAlternative,
          nextAction: ScoringNextAction.requestUserCandidateChoice,
          reasons: const <ScoringReasonCode>[
            ScoringReasonCode.ambiguousTopTierTie,
            ScoringReasonCode.nextActionRequestUserCandidateChoice,
          ],
        );
      }
      final ScoredAmountCandidate chosen = tier1.single;
      final bool hasUnitRel = relations.any(
        (CandidateRelationLink l) =>
            l.kind == CandidateRelationKind.unitPriceQuantity,
      );
      return _A4Resolution(
        selectedCandidate: chosen,
        isAmbiguous: false,
        confidence: _confidenceExplicitTotalClear,
        hasConflict: anyInvalidCandidate,
        conflictKind: anyInvalidCandidate
            ? ScoringConflictKind.invalidCandidatePresent
            : ScoringConflictKind.none,
        recommendedNextAction: ScoringNextAction.selectSingleCandidate,
        decisionReasons: <ScoringReasonCode>[
          if (hasUnitRel || unitPrices.isNotEmpty)
            ScoringReasonCode.resolvedExplicitTotalOverUnitPrice
          else
            ScoringReasonCode.resolvedSingleMonetaryCandidate,
          ScoringReasonCode.nextActionSelectSingleCandidate,
        ],
      );
    }

    // Gate 12: Tier 2 same-tier tie vs single unitPrice / primaryAmount selection.
    if (tier2.length >= 2) {
      if (unitPrices.length >= 2) {
        return _ambiguous(
          hasConflict: true,
          conflictKind: ScoringConflictKind.multiNominalAlternative,
          nextAction: ScoringNextAction.requestUserManualClarification,
          reasons: const <ScoringReasonCode>[
            ScoringReasonCode.ambiguousMultiItemUnitPrices,
            ScoringReasonCode.nextActionRequestUserManualClarification,
          ],
        );
      }
      return _ambiguous(
        hasConflict: true,
        conflictKind: ScoringConflictKind.multiNominalAlternative,
        nextAction: ScoringNextAction.requestUserCandidateChoice,
        reasons: const <ScoringReasonCode>[
          ScoringReasonCode.ambiguousTopTierTie,
          ScoringReasonCode.nextActionRequestUserCandidateChoice,
        ],
      );
    }

    final ScoredAmountCandidate winner = tier2.single;
    if (winner.role == CandidateRole.unitPrice) {
      final bool hasPairedQty = relations.any(
        (CandidateRelationLink l) =>
            l.kind == CandidateRelationKind.unitPriceQuantity &&
            l.primaryCandidateId == winner.candidateId,
      );
      if (!hasPairedQty) {
        return _ambiguous(
          hasConflict: true,
          conflictKind: ScoringConflictKind.unitMultiplierRequired,
          nextAction: ScoringNextAction.requestUserManualClarification,
          reasons: const <ScoringReasonCode>[
            ScoringReasonCode.resolutionDeferredNoSelectableCandidate,
            ScoringReasonCode.nextActionRequestUserManualClarification,
          ],
        );
      }
      return _A4Resolution(
        selectedCandidate: winner,
        isAmbiguous: false,
        confidence: _confidenceDeferredUnitTarget,
        hasConflict: true,
        conflictKind: anyInvalidCandidate
            ? ScoringConflictKind.invalidCandidatePresent
            : ScoringConflictKind.unitMultiplierRequired,
        recommendedNextAction:
            ScoringNextAction.resolveUnitMultiplicationInPhase24,
        decisionReasons: const <ScoringReasonCode>[
          ScoringReasonCode.resolvedUnitPriceTargetForMultiplication,
          ScoringReasonCode.nextActionResolveUnitMultiplicationInPhase24,
        ],
      );
    }

    return _A4Resolution(
      selectedCandidate: winner,
      isAmbiguous: false,
      confidence: _confidenceSinglePrimaryClear,
      hasConflict: anyInvalidCandidate,
      conflictKind: anyInvalidCandidate
          ? ScoringConflictKind.invalidCandidatePresent
          : ScoringConflictKind.none,
      recommendedNextAction: ScoringNextAction.selectSingleCandidate,
      decisionReasons: const <ScoringReasonCode>[
        ScoringReasonCode.resolvedSingleMonetaryCandidate,
        ScoringReasonCode.nextActionSelectSingleCandidate,
      ],
    );
  }
}

/// Deterministic, offline, stateless context scoring entry point (Phase 2.3).
///
/// Substep 2.3-A1 implements the validated input contract, original-source
/// preservation, UTF-16 normalized context window mapping, basic validity
/// isolation, and foundation output structure.
/// Substep 2.3-A2 adds bounded inter-candidate windowing and non-weighted
/// multilingual context feature signal extraction across ID, MS, EN, JA, ZH, AR.
/// Substep 2.3-A3-A adds semantic [CandidateRole] classification and
/// non-arithmetic [CandidateRelationLink] metadata.
/// Substep 2.3-A3-B activates role-based selection eligibility, pure
/// rule-priority Tier 1-5 assignment, and deterministic ranking.
/// Substep 2.3-A4-A activates conflict detection, same-tier tie handling,
/// ambiguity gating, [selectedCandidate] decision, resolution reason codes,
/// [recommendedNextAction], and discrete [confidence] telemetry (zero arithmetic).
class AmountContextScorer {
  AmountContextScorer._();

  static bool _isEligibleRole(CandidateRole role) {
    return switch (role) {
      CandidateRole.explicitTotal ||
      CandidateRole.unitPrice ||
      CandidateRole.discountBase ||
      CandidateRole.primaryAmount =>
        true,
      CandidateRole.alternativeCandidate ||
      CandidateRole.discountAmount ||
      CandidateRole.percentageDiscount ||
      CandidateRole.quantity ||
      CandidateRole.descriptor ||
      CandidateRole.invalidDiagnostic ||
      CandidateRole.unclassified =>
        false,
    };
  }

  static int _priorityTierForRole(CandidateRole role) {
    return switch (role) {
      CandidateRole.explicitTotal => 1,
      CandidateRole.unitPrice ||
      CandidateRole.discountBase ||
      CandidateRole.primaryAmount =>
        2,
      CandidateRole.alternativeCandidate => 3,
      CandidateRole.discountAmount ||
      CandidateRole.percentageDiscount ||
      CandidateRole.quantity ||
      CandidateRole.descriptor =>
        4,
      CandidateRole.invalidDiagnostic || CandidateRole.unclassified => 5,
    };
  }

  static int _compareBool(bool a, bool b) => a == b ? 0 : (a ? 1 : -1);

  static int _compareNullable<T>(
    T? a,
    T? b,
    int Function(T a, T b) compareNonNull,
  ) {
    if (a == null && b == null) return 0;
    if (a == null) return -1;
    if (b == null) return 1;
    return compareNonNull(a, b);
  }

  /// Total IEEE-754 double comparison distinguishing signed zero and ordering
  /// NaN deterministically without lossy string conversion.
  static int _compareDouble(double a, double b) {
    if (a.isNaN) return b.isNaN ? 0 : 1;
    if (b.isNaN) return -1;
    if (a < b) return -1;
    if (a > b) return 1;
    if (a == 0.0 && a.isNegative != b.isNegative) {
      return a.isNegative ? -1 : 1;
    }
    return 0;
  }

  /// Canonical intrinsic token comparator covering every field of
  /// [ExtractedAmountCandidate]. Never relies on input array position, object
  /// identity, or hash codes.
  static int _compareIntrinsicTokens(
    ExtractedAmountCandidate a,
    ExtractedAmountCandidate b,
  ) {
    final int byStart = a.start.compareTo(b.start);
    if (byStart != 0) return byStart;
    final int byEnd = a.end.compareTo(b.end);
    if (byEnd != 0) return byEnd;
    final int byKind = a.kind.index.compareTo(b.kind.index);
    if (byKind != 0) return byKind;
    final int byRaw = a.rawText.compareTo(b.rawText);
    if (byRaw != 0) return byRaw;
    final int byCurrency = _compareNullable<String>(
      a.currencyCode,
      b.currencyCode,
      (String x, String y) => x.compareTo(y),
    );
    if (byCurrency != 0) return byCurrency;
    final int byCurrencySource =
        a.currencySource.index.compareTo(b.currencySource.index);
    if (byCurrencySource != 0) return byCurrencySource;
    final int byNormalized = _compareNullable<double>(
      a.normalizedValue,
      b.normalizedValue,
      _compareDouble,
    );
    if (byNormalized != 0) return byNormalized;
    final int byParsed = _compareNullable<double>(
      a.parsedValue,
      b.parsedValue,
      _compareDouble,
    );
    if (byParsed != 0) return byParsed;
    final int byScaleKind = a.scale.kind.index.compareTo(b.scale.kind.index);
    if (byScaleKind != 0) return byScaleKind;
    final int byScaleMult =
        _compareDouble(a.scale.multiplier, b.scale.multiplier);
    if (byScaleMult != 0) return byScaleMult;
    final int byScaleText = _compareNullable<String>(
      a.scale.rawScaleText,
      b.scale.rawScaleText,
      (String x, String y) => x.compareTo(y),
    );
    if (byScaleText != 0) return byScaleText;
    final int byValid = _compareBool(a.isValid, b.isValid);
    if (byValid != 0) return byValid;
    final int byNegative = _compareBool(a.isNegative, b.isNegative);
    if (byNegative != 0) return byNegative;
    final int byPercentage = _compareBool(a.isPercentage, b.isPercentage);
    if (byPercentage != 0) return byPercentage;
    final int byGrouping =
        a.groupingStyle.index.compareTo(b.groupingStyle.index);
    if (byGrouping != 0) return byGrouping;
    final int byUnsupportedFrac =
        _compareBool(a.hasUnsupportedFraction, b.hasUnsupportedFraction);
    if (byUnsupportedFrac != 0) return byUnsupportedFrac;
    final int byFracPart = _compareNullable<String>(
      a.fractionalPart,
      b.fractionalPart,
      (String x, String y) => x.compareTo(y),
    );
    if (byFracPart != 0) return byFracPart;
    return _compareNullable<String>(
      a.invalidReason,
      b.invalidReason,
      (String x, String y) => x.compareTo(y),
    );
  }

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
        segmentFeatureFlags: const <ContextFeatureFlag>[],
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
          ..sort((int a, int b) => _compareIntrinsicTokens(
                candidates[a],
                candidates[b],
              ));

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

    // Pass 1 (A1 mapping): map every candidate span before neighbor window clamping.
    final int n = indexedOrder.length;
    final List<NormalizedSpanMapping> spanMappings =
        List<NormalizedSpanMapping>.generate(n, (int pos) {
      final ExtractedAmountCandidate c = candidates[indexedOrder[pos]];
      return NormalizedContextMapper.mapSourceSpan(
        normalized,
        c.start,
        c.end,
        expectedRawText: c.rawText,
      );
    });

    // Pass 2 (A2 bounded windowing): compute disjoint neighbor bounds & windows.
    final List<int?> leftNeighborPos = List<int?>.filled(n, null);
    final List<int?> rightNeighborPos = List<int?>.filled(n, null);
    final List<CandidateContextWindow?> windows =
        List<CandidateContextWindow?>.filled(n, null);

    for (int pos = 0; pos < n; pos++) {
      final NormalizedSpanMapping mapping = spanMappings[pos];
      if (!mapping.isValid) continue;
      final int normStart = mapping.normStart!;
      final int normEnd = mapping.normEnd!;

      int? bestLeftPos;
      int? minLeftBound;
      int? bestRightPos;
      int? maxRightBound;

      for (int j = 0; j < n; j++) {
        if (j == pos || !spanMappings[j].isValid) continue;
        final int otherStart = spanMappings[j].normStart!;
        final int otherEnd = spanMappings[j].normEnd!;
        if (otherEnd <= normStart &&
            (minLeftBound == null || otherEnd > minLeftBound)) {
          minLeftBound = otherEnd;
          bestLeftPos = j;
        }
        if (otherStart >= normEnd &&
            (maxRightBound == null || otherStart < maxRightBound)) {
          maxRightBound = otherStart;
          bestRightPos = j;
        }
      }

      leftNeighborPos[pos] = bestLeftPos;
      rightNeighborPos[pos] = bestRightPos;
      windows[pos] = NormalizedContextMapper.extractContextWindow(
        normalized,
        mapping,
        minLeftNormBound: minLeftBound,
        maxRightNormBound: maxRightBound,
      );
    }

    // Pass 3 (A2 feature extraction): deterministic non-weighted feature signals.
    final List<Set<ContextFeatureFlag>> featureSets =
        List<Set<ContextFeatureFlag>>.generate(
            n, (_) => <ContextFeatureFlag>{});
    final List<bool> validFlags = List<bool>.filled(n, false);
    final List<bool> pctFlags = List<bool>.filled(n, false);
    final List<bool> hasDescriptorFlags = List<bool>.filled(n, false);
    final List<bool> hasTotalFlags = List<bool>.filled(n, false);
    final List<bool> hasUnitLeftFlags = List<bool>.filled(n, false);
    final List<bool> hasDiscountFlags = List<bool>.filled(n, false);
    final List<bool> hasTxVerbFlags = List<bool>.filled(n, false);

    for (int pos = 0; pos < n; pos++) {
      final int originalIndex = indexedOrder[pos];
      final ExtractedAmountCandidate c = candidates[originalIndex];
      final NormalizedSpanMapping mapping = spanMappings[pos];
      final CandidateContextWindow? window = windows[pos];
      final String leftKw = window?.boundedLeftKeywordWindow ?? '';
      final String rightKw = window?.boundedRightKeywordWindow ?? '';

      final bool candidateValid = c.isValid && !c.isNegative;
      final bool isPercentage =
          c.kind == CandidateTokenKind.percentage || c.isPercentage;
      validFlags[pos] = candidateValid;
      pctFlags[pos] = isPercentage;

      final Set<ContextFeatureFlag> flags = featureSets[pos]
        ..add(ContextFeatureFlag.validFoundationInput);
      if (mapping.isValid) {
        flags.add(ContextFeatureFlag.normalizedContextMapped);
      }
      if (!candidateValid) {
        flags.add(ContextFeatureFlag.invalidCandidateToken);
      }
      if (overlappingIndices.contains(originalIndex)) {
        flags.add(ContextFeatureFlag.overlappingCandidateSpan);
      }

      if (candidateValid &&
          !isPercentage &&
          (c.currencySource != ExtractedCurrencySource.none ||
              c.currencyCode != null ||
              c.scale.kind != CandidateScaleKind.none)) {
        flags.add(ContextFeatureFlag.explicitCurrencyOrScale);
      }

      final int? leftPosForDesc = leftNeighborPos[pos];
      final bool leftNeighborIsDurationDescriptor = leftPosForDesc != null &&
          hasDescriptorFlags[leftPosForDesc] &&
          _ContextFeatureExtractor._descriptorRightHeadTemporalPeriodLatin
              .hasMatch(
            windows[leftPosForDesc]?.boundedRightKeywordWindow ?? '',
          );
      final bool hasDescriptor = _ContextFeatureExtractor.hasDescriptorCue(
        leftKw,
        rightKw,
        candidate: c,
        unboundedLeftKw: window?.leftKeywordWindow,
        leftNeighborIsDurationDescriptor: leftNeighborIsDurationDescriptor,
      );
      hasDescriptorFlags[pos] = hasDescriptor;
      if (hasDescriptor) {
        flags.add(ContextFeatureFlag.descriptorPrefixCue);
      }

      final bool hasTotal = _ContextFeatureExtractor.hasExplicitTotalCue(
        leftKw,
        rightKw,
        hasDescriptor: hasDescriptor,
      );
      hasTotalFlags[pos] = hasTotal;
      if (hasTotal) {
        flags.add(ContextFeatureFlag.explicitTotalCue);
      }

      final int? leftPos = leftNeighborPos[pos];
      final bool hasValidLeftNeighbor = leftPos != null && validFlags[leftPos];
      final bool leftIsPct = leftPos != null && pctFlags[leftPos];

      final bool hasUnitOp = _ContextFeatureExtractor.hasUnitPriceOperatorCue(
        leftKw,
        rightKw,
        hasValidLeftNeighbor: hasValidLeftNeighbor,
        leftNeighborIsPercentage: leftIsPct,
        currentIsValidNonPercentage: candidateValid && !isPercentage,
      );
      hasUnitLeftFlags[pos] = hasUnitOp;
      if (hasUnitOp) {
        flags.add(ContextFeatureFlag.unitPriceOperatorCue);
      }

      final bool hasDiscount =
          _ContextFeatureExtractor.hasExplicitDiscountCue(leftKw, rightKw);
      hasDiscountFlags[pos] = hasDiscount;
      if (hasDiscount) {
        flags.add(ContextFeatureFlag.explicitDiscountCue);
      }

      final bool hasTxVerb =
          _ContextFeatureExtractor.hasTransactionVerbCue(leftKw, rightKw);
      hasTxVerbFlags[pos] = hasTxVerb;
      if (hasTxVerb) {
        flags.add(ContextFeatureFlag.transactionVerbCue);
      }

      if (_ContextFeatureExtractor.hasSingleAlternativePrefixOrSuffix(
          leftKw, rightKw)) {
        flags.add(ContextFeatureFlag.alternativeConnectorCue);
      }
    }

    // Pass 3b: Pairwise gap operators (binary minus, alternative connector) & quantities.
    for (int pos = 0; pos < n; pos++) {
      final int? leftPos = leftNeighborPos[pos];
      if (leftPos != null) {
        final int gapLen =
            spanMappings[pos].normStart! - spanMappings[leftPos].normEnd!;
        if (gapLen <= CandidateContextWindow.defaultMaxWindowCodeUnits) {
          final String gapKw = windows[pos]?.boundedLeftKeywordWindow ?? '';
          final bool eitherDiscount =
              hasDiscountFlags[pos] || hasDiscountFlags[leftPos];
          if (_ContextFeatureExtractor.isBinaryMinusGap(
            gapKw,
            hasDiscountCue: eitherDiscount,
          )) {
            featureSets[pos].add(ContextFeatureFlag.binaryMinusCue);
            featureSets[leftPos].add(ContextFeatureFlag.binaryMinusCue);
          }
          if (_ContextFeatureExtractor.isAlternativeGap(gapKw) &&
              !(hasDescriptorFlags[pos] && hasDescriptorFlags[leftPos])) {
            featureSets[pos].add(ContextFeatureFlag.alternativeConnectorCue);
            featureSets[leftPos]
                .add(ContextFeatureFlag.alternativeConnectorCue);
          }
        }
      }
    }

    for (int pos = 0; pos < n; pos++) {
      final int? rightPos = rightNeighborPos[pos];
      final bool rightIsUnit = rightPos != null &&
          hasUnitLeftFlags[rightPos] &&
          !hasDiscountFlags[pos];
      final bool hasBinaryMinus =
          featureSets[pos].contains(ContextFeatureFlag.binaryMinusCue);
      final bool hasAlternative =
          featureSets[pos].contains(ContextFeatureFlag.alternativeConnectorCue);
      final bool isQty = _ContextFeatureExtractor.hasQuantityPattern(
        candidate: candidates[indexedOrder[pos]],
        rightKw: windows[pos]?.boundedRightKeywordWindow ?? '',
        hasDescriptor: hasDescriptorFlags[pos],
        hasExplicitTotal: hasTotalFlags[pos],
        hasUnitPriceLeft: hasUnitLeftFlags[pos],
        hasBinaryMinus: hasBinaryMinus,
        hasAlternativeConnector: hasAlternative,
        rightNeighborIsUnitPrice: rightIsUnit,
      );
      if (isQty) {
        final double qtyVal = candidates[indexedOrder[pos]].normalizedValue!;
        if (qtyVal <= 1000.0) {
          featureSets[pos].add(ContextFeatureFlag.quantityNounOrOperatorCue);
        } else {
          featureSets[pos].add(ContextFeatureFlag.quantityMultiplierAboveLimit);
        }
      }
    }

    // Pass 3c: Monetary-slot invalid checks, multi-quantity pattern, cross-currency.
    final Set<ContextFeatureFlag> segmentFlags = <ContextFeatureFlag>{};
    for (int pos = 0; pos < n; pos++) {
      if (!validFlags[pos]) {
        final String leftKw = windows[pos]?.boundedLeftKeywordWindow ?? '';
        final Set<ContextFeatureFlag> f = featureSets[pos];
        final bool inMonetarySlot =
            f.contains(ContextFeatureFlag.explicitTotalCue) ||
                f.contains(ContextFeatureFlag.explicitDiscountCue) ||
                f.contains(ContextFeatureFlag.unitPriceOperatorCue) ||
                f.contains(ContextFeatureFlag.transactionVerbCue) ||
                f.contains(ContextFeatureFlag.binaryMinusCue) ||
                f.contains(ContextFeatureFlag.alternativeConnectorCue) ||
                _ContextFeatureExtractor.hasMonetarySlotCue(leftKw);
        if (inMonetarySlot) {
          f.add(ContextFeatureFlag.invalidInMonetarySlot);
          segmentFlags.add(ContextFeatureFlag.invalidInMonetarySlot);
        }
      }
    }

    final int qtyCount = featureSets
        .where((f) => f.contains(ContextFeatureFlag.quantityNounOrOperatorCue))
        .length;
    if (qtyCount >= 2) {
      segmentFlags.add(ContextFeatureFlag.multiQuantityPattern);
      for (int pos = 0; pos < n; pos++) {
        if (validFlags[pos] && !pctFlags[pos]) {
          featureSets[pos].add(ContextFeatureFlag.multiQuantityPattern);
        }
      }
    }

    final Set<String> distinctCurrencies = <String>{};
    bool hasIdrScale = false;
    for (int pos = 0; pos < n; pos++) {
      if (!validFlags[pos] || pctFlags[pos]) continue;
      final ExtractedAmountCandidate c = candidates[indexedOrder[pos]];
      if (c.currencyCode != null) {
        distinctCurrencies.add(c.currencyCode!);
      }
      if (!featureSets[pos]
              .contains(ContextFeatureFlag.quantityNounOrOperatorCue) &&
          (c.scale.kind == CandidateScaleKind.ribu ||
              c.scale.kind == CandidateScaleKind.juta ||
              c.scale.kind == CandidateScaleKind.slangId)) {
        hasIdrScale = true;
      }
    }
    final bool hasForeignNonIdr =
        distinctCurrencies.any((String code) => code != 'IDR');
    if (distinctCurrencies.length >= 2 || (hasForeignNonIdr && hasIdrScale)) {
      segmentFlags.add(ContextFeatureFlag.crossCurrencyConflictCue);
      for (int pos = 0; pos < n; pos++) {
        if (!validFlags[pos] || pctFlags[pos]) continue;
        final ExtractedAmountCandidate c = candidates[indexedOrder[pos]];
        if (c.currencyCode != null ||
            c.scale.kind == CandidateScaleKind.ribu ||
            c.scale.kind == CandidateScaleKind.juta ||
            c.scale.kind == CandidateScaleKind.slangId) {
          featureSets[pos].add(ContextFeatureFlag.crossCurrencyConflictCue);
        }
      }
    }

    // Pass 3d (A3-A semantic classification & non-arithmetic relation metadata).
    final _ClassificationOutput classified = _CandidateClassifier.classify(
      candidates: candidates,
      indexedOrder: indexedOrder,
      windows: windows,
      featureSets: featureSets,
      validFlags: validFlags,
      pctFlags: pctFlags,
      leftNeighborPos: leftNeighborPos,
      rightNeighborPos: rightNeighborPos,
    );

    // Pass 4 (A3-B eligibility, pure rule-priority Tier 1-5 & deterministic ordering;
    // A4 selection/conflict/ambiguity resolution gates remain locked).
    final List<bool> eligibleList = List<bool>.filled(n, false);
    final List<int> tierList = List<int>.filled(n, 5);
    final List<List<ContextFeatureFlag>> relevanceList =
        List<List<ContextFeatureFlag>>.filled(
      n,
      const <ContextFeatureFlag>[],
    );
    final List<List<ScoringReasonCode>> candReasonsList =
        List<List<ScoringReasonCode>>.filled(
      n,
      const <ScoringReasonCode>[],
    );
    bool anyValidCandidate = false;
    bool anyInvalidCandidate = false;
    final Set<ScoringReasonCode> aggregatedSegmentA3Reasons =
        <ScoringReasonCode>{};

    for (int pos = 0; pos < n; pos++) {
      final int originalIndex = indexedOrder[pos];
      final NormalizedSpanMapping spanMapping = spanMappings[pos];
      final bool candidateValid = validFlags[pos];

      if (!candidateValid) {
        anyInvalidCandidate = true;
      } else {
        anyValidCandidate = true;
      }

      final CandidateRole assignedRole = classified.roles[pos];
      eligibleList[pos] = candidateValid && _isEligibleRole(assignedRole);
      tierList[pos] = !candidateValid ? 5 : _priorityTierForRole(assignedRole);

      relevanceList[pos] = ContextFeatureFlag.values
          .where((ContextFeatureFlag f) => featureSets[pos].contains(f))
          .toList(growable: false);

      final Set<ScoringReasonCode> candReasonSet = <ScoringReasonCode>{
        ScoringReasonCode.a1FoundationInputValidated,
        if (spanMapping.isValid) ScoringReasonCode.normalizedContextMapped,
        if (!candidateValid) ScoringReasonCode.invalidCandidateExcluded,
        if (overlappingIndices.contains(originalIndex))
          ScoringReasonCode.overlappingCandidateSpans,
        ...classified.candidateReasons[pos],
      };
      aggregatedSegmentA3Reasons.addAll(classified.candidateReasons[pos]);

      candReasonsList[pos] = ScoringReasonCode.values
          .where((ScoringReasonCode r) => candReasonSet.contains(r))
          .toList(growable: false);
    }

    final List<int> rankedPositions = List<int>.generate(n, (i) => i)
      ..sort((int a, int b) {
        final int byTier = tierList[a].compareTo(tierList[b]);
        if (byTier != 0) return byTier;
        final int byToken = _compareIntrinsicTokens(
          candidates[indexedOrder[a]],
          candidates[indexedOrder[b]],
        );
        if (byToken != 0) return byToken;
        return classified.candidateIds[a].compareTo(classified.candidateIds[b]);
      });

    final List<ScoredAmountCandidate> scoredCandidates =
        <ScoredAmountCandidate>[];
    final List<ScoredAmountCandidate> selectable = <ScoredAmountCandidate>[];

    for (int rankIndex = 0; rankIndex < rankedPositions.length; rankIndex++) {
      final int pos = rankedPositions[rankIndex];
      final int originalIndex = indexedOrder[pos];
      final ScoredAmountCandidate scored = ScoredAmountCandidate(
        candidate: candidates[originalIndex],
        candidateId: classified.candidateIds[pos],
        role: classified.roles[pos],
        isValid: validFlags[pos],
        eligibleForSelection: eligibleList[pos],
        priorityTier: tierList[pos],
        contextRelevance: relevanceList[pos],
        rank: rankIndex + 1,
        reasonCodes: candReasonsList[pos],
        contextWindow: windows[pos],
      );

      scoredCandidates.add(scored);
      if (eligibleList[pos]) {
        selectable.add(scored);
      }
    }

    final bool anyPercentage = pctFlags.any((bool p) => p);
    final _A4Resolution resolution = _A4DecisionResolver.resolve(
      hasOverlap: hasOverlap,
      anyValidCandidate: anyValidCandidate,
      anyInvalidCandidate: anyInvalidCandidate,
      anyPercentage: anyPercentage,
      segmentFlags: segmentFlags,
      featureSets: featureSets,
      validFlags: validFlags,
      scoredCandidates: scoredCandidates,
      selectable: selectable,
      relations: classified.relations,
    );

    final Set<ScoringReasonCode> resultReasonSet = <ScoringReasonCode>{
      ScoringReasonCode.a1FoundationInputValidated,
      if (scoredCandidates.any((s) => s.contextWindow != null))
        ScoringReasonCode.normalizedContextMapped,
      if (anyInvalidCandidate) ScoringReasonCode.invalidCandidateExcluded,
      if (hasOverlap) ScoringReasonCode.overlappingCandidateSpans,
      ...aggregatedSegmentA3Reasons,
      ...resolution.decisionReasons,
    };
    final List<ScoringReasonCode> resultReasons = ScoringReasonCode.values
        .where((ScoringReasonCode r) => resultReasonSet.contains(r))
        .toList(growable: false);

    final List<ContextFeatureFlag> orderedSegmentFlags = ContextFeatureFlag
        .values
        .where((ContextFeatureFlag f) => segmentFlags.contains(f))
        .toList(growable: false);

    return ContextScoringResult(
      sourceText: sourceText,
      normalizedSourceText: normalized.normalizedText,
      languageHint: languageHint,
      clauseContext: effectiveClause,
      rankedCandidates: scoredCandidates,
      selectableMonetaryCandidates: selectable,
      selectedCandidate: resolution.selectedCandidate,
      isAmbiguous: resolution.isAmbiguous,
      confidence: resolution.confidence,
      hasConflict: resolution.hasConflict,
      conflictKind: resolution.conflictKind,
      reasonCodes: resultReasons,
      recommendedNextAction: resolution.recommendedNextAction,
      segmentFeatureFlags: orderedSegmentFlags,
      candidateRelations: classified.relations,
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
