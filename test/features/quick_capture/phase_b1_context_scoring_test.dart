import 'package:flutter_test/flutter_test.dart';
import 'package:rinari_app/core/parser/amount_candidate_extractor.dart';
import 'package:rinari_app/core/parser/amount_context_scorer.dart';
import 'package:rinari_app/core/parser/multilingual_normalizer.dart';

void main() {
  group('Group A — Input Contract (Phase 2.3-A1)', () {
    test(
        'A1-IN-01: Original sourceText preserved with spaces and optional hint',
        () {
      const String source = '  Beli   2   botol  10000 ';
      final List<ExtractedAmountCandidate> extracted =
          AmountCandidateExtractor.extract(source);

      final ContextScoringResult resultNullHint = AmountContextScorer.score(
        sourceText: source,
        candidates: extracted,
      );
      final ContextScoringResult resultWithHint = AmountContextScorer.score(
        sourceText: source,
        candidates: extracted,
        languageHint: QuickCaptureLanguage.id,
        clauseContext: const ClauseContextMetadata(
          segmentIndex: 1,
          totalSegments: 2,
          isFromMultiClauseSplit: true,
        ),
      );

      expect(resultNullHint.sourceText, source);
      expect(resultNullHint.normalizedSourceText, 'Beli 2 botol 10000');
      expect(resultNullHint.languageHint, isNull);
      expect(resultNullHint.clauseContext, const ClauseContextMetadata());
      expect(resultNullHint.rankedCandidates.length, 2);
      expect(resultNullHint.selectableMonetaryCandidates.length, 1);
      expect(
          resultNullHint.selectableMonetaryCandidates.single.candidate.rawText,
          '10000');
      expect(resultNullHint.selectedCandidate?.candidate.rawText, '10000');
      expect(resultNullHint.isAmbiguous, isFalse);
      expect(resultNullHint.confidence, 0.85);
      expect(resultNullHint.recommendedNextAction,
          ScoringNextAction.selectSingleCandidate);

      expect(resultWithHint.languageHint, QuickCaptureLanguage.id);
      expect(resultWithHint.clauseContext.segmentIndex, 1);
      expect(resultWithHint.clauseContext.totalSegments, 2);
      expect(resultWithHint.clauseContext.isFromMultiClauseSplit, isTrue);

      // Candidate offsets remain anchored to original sourceText, never normalized,
      // and A3-B ranks Tier 2 primaryAmount ('10000') ahead of Tier 4 quantity ('2').
      expect(resultNullHint.rankedCandidates[0].candidate.start, 20);
      expect(resultNullHint.rankedCandidates[0].candidate.end, 25);
      expect(resultNullHint.rankedCandidates[0].candidate.rawText, '10000');
      expect(
        resultNullHint.rankedCandidates[0].contextWindow?.spanMapping.normStart,
        13,
      );
      expect(
        resultNullHint.rankedCandidates[0].contextWindow?.spanMapping.normEnd,
        18,
      );

      expect(resultNullHint.rankedCandidates[1].candidate.start, 9);
      expect(resultNullHint.rankedCandidates[1].candidate.end, 10);
      expect(resultNullHint.rankedCandidates[1].candidate.rawText, '2');
      expect(
        resultNullHint.rankedCandidates[1].contextWindow?.spanMapping.normStart,
        5,
      );
      expect(
        resultNullHint.rankedCandidates[1].contextWindow?.spanMapping.normEnd,
        6,
      );
    });

    test(
        'A1-IN-02: Empty and whitespace-only sourceText handled deterministically',
        () {
      for (final String src in const ['', '   \t\n  ']) {
        final ContextScoringResult result = AmountContextScorer.extractAndScore(
          src,
        );
        expect(result.sourceText, src);
        expect(result.normalizedSourceText, '');
        expect(result.rankedCandidates, isEmpty);
        expect(result.selectableMonetaryCandidates, isEmpty);
        expect(result.selectedCandidate, isNull);
        expect(result.isAmbiguous, isFalse);
        expect(result.hasConflict, isFalse);
        expect(result.conflictKind, ScoringConflictKind.none);
        expect(result.recommendedNextAction,
            ScoringNextAction.treatAsNonMonetaryNote);
        expect(
          result.reasonCodes,
          containsAll(const [
            ScoringReasonCode.emptySourceInput,
            ScoringReasonCode.noCandidatesProvided,
          ]),
        );
      }
    });

    test(
        'A1-IN-03: Empty candidate list on text note returns non-monetary note',
        () {
      const String src = 'Catatan rapat mingguan tanpa nominal';
      final ContextScoringResult result = AmountContextScorer.score(
        sourceText: src,
        candidates: const <ExtractedAmountCandidate>[],
        languageHint: QuickCaptureLanguage.id,
      );

      expect(result.sourceText, src);
      expect(result.normalizedSourceText, src);
      expect(result.rankedCandidates, isEmpty);
      expect(result.selectableMonetaryCandidates, isEmpty);
      expect(result.selectedCandidate, isNull);
      expect(result.isAmbiguous, isFalse);
      expect(result.hasConflict, isFalse);
      expect(result.recommendedNextAction,
          ScoringNextAction.treatAsNonMonetaryNote);
      expect(result.reasonCodes, [ScoringReasonCode.noCandidatesProvided]);
    });

    test(
        'A1-IN-04: Multiple candidates ordered deterministically with stable IDs',
        () {
      const String src = 'Beli 2 roti 5000 dan susu 10000';
      final List<ExtractedAmountCandidate> extracted =
          AmountCandidateExtractor.extract(src);
      final ContextScoringResult result = AmountContextScorer.score(
        sourceText: src,
        candidates: [extracted[2], extracted[0], extracted[1]],
      );

      expect(result.rankedCandidates.length, 3);
      expect(result.rankedCandidates.map((s) => s.candidate.rawText).toList(),
          ['5000', '10000', '2']);
      expect(result.rankedCandidates.map((s) => s.candidateId).toList(), [
        'cand_12_16_integer',
        'cand_26_31_integer',
        'cand_5_6_integer',
      ]);
      expect(result.rankedCandidates.map((s) => s.rank).toList(), [1, 2, 3]);
    });
  });

  group('Group B — UTF-16 Integrity Across Scripts & Boundaries (Phase 2.3-A1)',
      () {
    test(
        'A1-UTF16-01: Latin, Arabic-Indic, Eastern Arabic-Indic, and fullwidth',
        () {
      const String latin = 'Beli nasi 15000';
      final latinRes = AmountContextScorer.extractAndScore(latin);
      final latinMap =
          latinRes.rankedCandidates.single.contextWindow!.spanMapping;
      expect(latinMap.sourceStart, 10);
      expect(latinMap.sourceEnd, 15);
      expect(latinMap.normStart, 10);
      expect(latinMap.normEnd, 15);
      expect(latinMap.normalizedSlice, '15000');

      const String arIndic = 'دفعت ٢٠ ريالًا';
      final arRes = AmountContextScorer.extractAndScore(arIndic);
      final arCand = arRes.rankedCandidates.single;
      final arMap = arCand.contextWindow!.spanMapping;
      expect(arCand.candidate.start, 5);
      expect(arCand.candidate.end, 14);
      expect(arCand.candidate.rawText, '٢٠ ريالًا');
      expect(arMap.normStart, 5);
      expect(arMap.normEnd, 13);
      expect(arMap.normalizedSlice, '20 ريالا');
      expect(arMap.mappedSourceStart, 5);
      expect(arMap.mappedSourceEnd, 14);

      const String easternAr = 'مبلغ ۱۵۰۰۰ تومان';
      final eastRes = AmountContextScorer.extractAndScore(easternAr);
      final eastCand = eastRes.rankedCandidates.single;
      final eastMap = eastCand.contextWindow!.spanMapping;
      expect(eastCand.candidate.start, 5);
      expect(eastCand.candidate.end, 10);
      expect(eastCand.candidate.rawText, '۱۵۰۰۰');
      expect(eastMap.normStart, 5);
      expect(eastMap.normEnd, 10);
      expect(eastMap.normalizedSlice, '15000');

      const String fullwidth = '１，０００円';
      final fwRes = AmountContextScorer.extractAndScore(fullwidth);
      final fwCand = fwRes.rankedCandidates.single;
      final fwMap = fwCand.contextWindow!.spanMapping;
      expect(fwCand.candidate.start, 0);
      expect(fwCand.candidate.end, 6);
      expect(fwCand.candidate.rawText, '１，０００円');
      expect(fwMap.normStart, 0);
      expect(fwMap.normEnd, 6);
      expect(fwMap.normalizedSlice, '1,000円');
    });

    test(
        'A1-UTF16-02: Arabic harakat and non-Arabic combining marks stay aligned',
        () {
      const String arHarakat = 'أنفقت   ٢٥٠٫٥٠   ريالًا اليوم';
      final arRes = AmountContextScorer.extractAndScore(arHarakat);
      final arCand = arRes.rankedCandidates.single;
      final arWin = arCand.contextWindow!;
      expect(arCand.candidate.start, 8);
      expect(arCand.candidate.end, 23);
      expect(arCand.candidate.rawText, '٢٥٠٫٥٠   ريالًا');
      expect(arWin.spanMapping.normalizedSlice, '250.50 ريالا');
      expect(arWin.leftNormalizedContext, 'أنفقت ');
      expect(arWin.rightNormalizedContext, ' اليوم');

      const String latinCombining = 'Cafe\u0301 25000';
      final combRes = AmountContextScorer.extractAndScore(latinCombining);
      final combCand = combRes.rankedCandidates.single;
      final combWin = combCand.contextWindow!;
      expect(combCand.candidate.start, 6);
      expect(combCand.candidate.end, 11);
      expect(combCand.candidate.rawText, '25000');
      expect(combWin.spanMapping.normStart, 6);
      expect(combWin.spanMapping.normEnd, 11);
      expect(combWin.spanMapping.normalizedSlice, '25000');
      expect(combWin.leftNormalizedContext, 'Cafe\u0301 ');
      expect(combWin.rightNormalizedContext, '');
    });

    test('A1-UTF16-03: Mixed Unicode with bidi mark, emoji, harakat, and CJK',
        () {
      const String mixed = '☕ \u200Fأنفقت   ٢٠   ريالًا  +  １，０００円 + 1.500 rb';
      final ContextScoringResult result =
          AmountContextScorer.extractAndScore(mixed);

      expect(mixed.length, 44);
      expect(result.rankedCandidates.length, 3);

      final c0 = result.rankedCandidates[0];
      expect(c0.candidate.start, 11);
      expect(c0.candidate.end, 22);
      expect(c0.candidate.rawText, '٢٠   ريالًا');
      expect(c0.contextWindow!.spanMapping.normalizedSlice, '20 ريالا');
      expect(c0.contextWindow!.leftNormalizedContext, '☕ أنفقت ');

      final c1 = result.rankedCandidates[1];
      expect(c1.candidate.start, 27);
      expect(c1.candidate.end, 33);
      expect(c1.candidate.rawText, '１，０００円');
      expect(c1.contextWindow!.spanMapping.normalizedSlice, '1,000円');

      final c2 = result.rankedCandidates[2];
      expect(c2.candidate.start, 36);
      expect(c2.candidate.end, 44);
      expect(c2.candidate.rawText, '1.500 rb');
      expect(c2.contextWindow!.spanMapping.normalizedSlice, '1.500 rb');
    });

    test('A1-UTF16-04: Emoji surrogate pairs before, after, and at boundaries',
        () {
      const String surrounded = '🎉😀25000🍔🥤';
      final resSur = AmountContextScorer.extractAndScore(surrounded);
      final candSur = resSur.rankedCandidates.single;
      final winSur = candSur.contextWindow!;

      expect(candSur.candidate.start, 4);
      expect(candSur.candidate.end, 9);
      expect(candSur.candidate.rawText, '25000');
      expect(winSur.spanMapping.normStart, 4);
      expect(winSur.spanMapping.normEnd, 9);
      expect(winSur.spanMapping.normalizedSlice, '25000');
      expect(winSur.leftNormalizedContext, '🎉😀');
      expect(winSur.rightNormalizedContext, '🍔🥤');

      const String atEdges = '12000 dan 8000';
      final resEdges = AmountContextScorer.extractAndScore(atEdges);
      expect(resEdges.rankedCandidates.length, 2);

      final first = resEdges.rankedCandidates[0];
      expect(first.candidate.start, 0);
      expect(first.candidate.end, 5);
      expect(first.contextWindow!.spanMapping.normStart, 0);
      expect(first.contextWindow!.spanMapping.normEnd, 5);
      expect(first.contextWindow!.leftNormalizedContext, '');
      expect(first.contextWindow!.rightNormalizedContext, ' dan 8000');

      final last = resEdges.rankedCandidates[1];
      expect(last.candidate.start, 10);
      expect(last.candidate.end, atEdges.length);
      expect(last.contextWindow!.spanMapping.normStart, 10);
      expect(last.contextWindow!.spanMapping.normEnd, 14);
      expect(last.contextWindow!.leftNormalizedContext, '12000 dan ');
      expect(last.contextWindow!.rightNormalizedContext, '');
    });

    test(
        'A1-UTF16-05: Adversarial emoji+harakat, stacked combining marks, adjacent CJK/JPY, and 1-char edges',
        () {
      // 1. Emoji before and after Arabic harakat candidate.
      // '😀' [0,2), ' ' [2,3), 'دفعت ' [3,8), '٢٠ ريالً' [8,16), ' ' [16,17), '😀' [17,19)
      const String emojiArabic = '😀 دفعت ٢٠ ريالً 😀';
      final emojiArRes = AmountContextScorer.extractAndScore(emojiArabic);
      final emojiArCand = emojiArRes.rankedCandidates.single;
      final emojiArWin = emojiArCand.contextWindow!;
      expect(emojiArCand.candidate.start, 8);
      expect(emojiArCand.candidate.end, 16);
      expect(emojiArCand.candidate.rawText, '٢٠ ريالً');
      expect(emojiArWin.spanMapping.normStart, 8);
      expect(emojiArWin.spanMapping.normEnd, 15);
      expect(emojiArWin.spanMapping.normalizedSlice, '20 ريال');
      expect(emojiArWin.spanMapping.mappedSourceStart, 8);
      expect(emojiArWin.spanMapping.mappedSourceEnd, 16);
      expect(emojiArWin.leftNormalizedContext, '😀 دفعت ');
      expect(emojiArWin.rightNormalizedContext, ' 😀');

      // 2. Trailing Arabic harakat at candidate end stays anchored cleanly.
      // 'دفعت ' [0,5), '٢٠ ريالً' [5,13), ' اليوم' [13,19)
      const String arTrailingHarakat = 'دفعت ٢٠ ريالً اليوم';
      final arTrailRes = AmountContextScorer.extractAndScore(arTrailingHarakat);
      final arTrailCand = arTrailRes.rankedCandidates.single;
      expect(arTrailCand.candidate.start, 5);
      expect(arTrailCand.candidate.end, 13);
      expect(arTrailCand.candidate.rawText, '٢٠ ريالً');
      expect(arTrailCand.contextWindow!.spanMapping.normStart, 5);
      expect(arTrailCand.contextWindow!.spanMapping.normEnd, 12);
      expect(arTrailCand.contextWindow!.spanMapping.normalizedSlice, '20 ريال');
      expect(arTrailCand.contextWindow!.leftNormalizedContext, 'دفعت ');
      expect(arTrailCand.contextWindow!.rightNormalizedContext, ' اليوم');

      // 3. Stacked combining marks before and after numeric token.
      // 'Harga a\u0301\u0327\u0308 ' is 11 UTF-16 code units; '15000' is [11,16); '\u0301?' is [16,18)
      const String stackedMarks = 'Harga a\u0301\u0327\u0308 15000\u0301?';
      final stackedRes = AmountContextScorer.extractAndScore(stackedMarks);
      final stackedCand = stackedRes.rankedCandidates.single;
      expect(stackedCand.candidate.start, 11);
      expect(stackedCand.candidate.end, 16);
      expect(stackedCand.candidate.rawText, '15000');
      expect(stackedCand.contextWindow!.spanMapping.normStart, 11);
      expect(stackedCand.contextWindow!.spanMapping.normEnd, 16);
      expect(stackedCand.contextWindow!.leftNormalizedContext,
          'Harga a\u0301\u0327\u0308 ');
      expect(stackedCand.contextWindow!.rightNormalizedContext, '\u0301?');

      // 4. Two adjacent Unicode candidates without intervening spaces.
      const String adjacentJpy = '1000円2000円';
      final adjRes = AmountContextScorer.extractAndScore(adjacentJpy);
      expect(adjRes.hasConflict, isTrue);
      expect(adjRes.isAmbiguous, isTrue);
      expect(adjRes.conflictKind, ScoringConflictKind.multiNominalAlternative);
      expect(
        adjRes.rankedCandidates.any(
          (s) => s.contextRelevance
              .contains(ContextFeatureFlag.overlappingCandidateSpan),
        ),
        isFalse,
      );
      expect(adjRes.rankedCandidates.length, 2);
      expect(adjRes.rankedCandidates[0].candidate.start, 0);
      expect(adjRes.rankedCandidates[0].candidate.end, 5);
      expect(adjRes.rankedCandidates[0].candidate.rawText, '1000円');
      expect(
          adjRes.rankedCandidates[0].contextWindow!.spanMapping.normStart, 0);
      expect(adjRes.rankedCandidates[0].contextWindow!.spanMapping.normEnd, 5);
      expect(
          adjRes.rankedCandidates[0].contextWindow!.leftNormalizedContext, '');
      expect(adjRes.rankedCandidates[0].contextWindow!.rightNormalizedContext,
          '2000円');

      expect(adjRes.rankedCandidates[1].candidate.start, 5);
      expect(adjRes.rankedCandidates[1].candidate.end, 10);
      expect(adjRes.rankedCandidates[1].candidate.rawText, '2000円');
      expect(
          adjRes.rankedCandidates[1].contextWindow!.spanMapping.normStart, 5);
      expect(adjRes.rankedCandidates[1].contextWindow!.spanMapping.normEnd, 10);
      expect(adjRes.rankedCandidates[1].contextWindow!.leftNormalizedContext,
          '1000円');
      expect(
          adjRes.rankedCandidates[1].contextWindow!.rightNormalizedContext, '');

      // 5. Single-character candidates at exact first and exact last index.
      const String atStart = '5 kopi';
      final startRes = AmountContextScorer.extractAndScore(atStart);
      expect(startRes.rankedCandidates.single.candidate.start, 0);
      expect(startRes.rankedCandidates.single.candidate.end, 1);
      expect(startRes.rankedCandidates.single.candidate.rawText, '5');
      expect(
          startRes.rankedCandidates.single.contextWindow!.leftNormalizedContext,
          '');
      expect(
          startRes
              .rankedCandidates.single.contextWindow!.rightNormalizedContext,
          ' kopi');

      const String atEnd = 'kopi 5';
      final endRes = AmountContextScorer.extractAndScore(atEnd);
      expect(endRes.rankedCandidates.single.candidate.start, 5);
      expect(endRes.rankedCandidates.single.candidate.end, 6);
      expect(endRes.rankedCandidates.single.candidate.rawText, '5');
      expect(
          endRes.rankedCandidates.single.contextWindow!.leftNormalizedContext,
          'kopi ');
      expect(
          endRes.rankedCandidates.single.contextWindow!.rightNormalizedContext,
          '');
    });

    test(
        'A1-UTF16-06: Documented projection behavior for isolated trailing Arabic harakat span (F-79-03)',
        () {
      // 'دفعت ٢٠ ريالً اليوم': 'ل' is [11,12), trailing harakat '\u064B' is [12,13).
      // NormalizedSourceText strips '\u064B' and extends 'ل' normToSourceEnd to 13.
      const String arSrc = 'دفعت ٢٠ ريالً اليوم';
      final NormalizedSourceText norm = NormalizedSourceText.fromSource(arSrc);
      final NormalizedSpanMapping isolatedHarakat =
          NormalizedContextMapper.mapSourceSpan(
        norm,
        12,
        13,
        expectedRawText: '\u064B',
      );

      // Requested source offsets [12,13) are preserved untouched; mappedSourceStart
      // transparently records [11,13) for the host normalized consonant 'ل'.
      expect(isolatedHarakat.isValid, isTrue);
      expect(isolatedHarakat.sourceStart, 12);
      expect(isolatedHarakat.sourceEnd, 13);
      expect(isolatedHarakat.normStart, 11);
      expect(isolatedHarakat.normEnd, 12);
      expect(isolatedHarakat.normalizedSlice, 'ل');
      expect(isolatedHarakat.mappedSourceStart, 11);
      expect(isolatedHarakat.mappedSourceEnd, 13);
    });
  });

  group('Group C — Mapping Integrity & Error Guards (Phase 2.3-A1)', () {
    test(
        'A1-MAP-01: Normalization contraction preserves exact mapped bounds without leaking spaces',
        () {
      const String contracted = '   Bayar   1.500   rb   saja   ';
      final NormalizedSourceText norm =
          NormalizedSourceText.fromSource(contracted);
      final ExtractedAmountCandidate cand =
          AmountCandidateExtractor.extract(contracted).single;

      expect(cand.start, 11);
      expect(cand.end, 21);
      expect(cand.rawText, '1.500   rb');

      final NormalizedSpanMapping map = NormalizedContextMapper.mapSourceSpan(
        norm,
        cand.start,
        cand.end,
        expectedRawText: cand.rawText,
      );

      expect(map.isValid, isTrue);
      expect(map.sourceStart, 11);
      expect(map.sourceEnd, 21);
      expect(map.normStart, 6);
      expect(map.normEnd, 14);
      expect(map.normalizedSlice, '1.500 rb');
      expect(map.mappedSourceStart, 11);
      expect(map.mappedSourceEnd, 21);
      expect(map.errorKind, SpanMappingErrorKind.none);

      final CandidateContextWindow window =
          NormalizedContextMapper.extractContextWindow(norm, map);
      expect(window.leftNormalizedContext, 'Bayar ');
      expect(window.rightNormalizedContext, ' saja');
    });

    test(
        'A1-MAP-02: Surrogate boundary stays intact when context window truncates long text',
        () {
      // 79 ASCII chars + 2-unit emoji immediately before candidate would put a naive
      // -80 cut directly between the high and low surrogates of the emoji.
      final String prefix = '${'a' * 10}😀${'b' * 79}';
      final String src = '$prefix 5000 ${'c' * 79}🍔${'d' * 10}';
      final ContextScoringResult res = AmountContextScorer.extractAndScore(src);
      final CandidateContextWindow win =
          res.rankedCandidates.single.contextWindow!;

      expect(win.spanMapping.normalizedSlice, '5000');
      expect(win.leftNormalizedContext.length, 80);
      expect(win.rightNormalizedContext.length, 80);
      expect(win.leftNormalizedContext, '${'b' * 79} ');
      expect(win.rightNormalizedContext, ' ${'c' * 79}');
    });

    test(
        'A1-MAP-03: Invalid, out-of-range, zero-length, surrogate-split, and unmappable spans rejected safely',
        () {
      const String src = ' \u200F😀 12345 ';
      final NormalizedSourceText norm = NormalizedSourceText.fromSource(src);

      final invalidOrder = NormalizedContextMapper.mapSourceSpan(norm, 6, 4);
      expect(invalidOrder.isValid, isFalse);
      expect(invalidOrder.errorKind, SpanMappingErrorKind.invalidRange);
      expect(invalidOrder.normStart, isNull);
      expect(invalidOrder.normEnd, isNull);

      final negativeStart = NormalizedContextMapper.mapSourceSpan(norm, -1, 4);
      expect(negativeStart.isValid, isFalse);
      expect(negativeStart.errorKind, SpanMappingErrorKind.outOfRange);

      final pastEnd =
          NormalizedContextMapper.mapSourceSpan(norm, 5, src.length + 1);
      expect(pastEnd.isValid, isFalse);
      expect(pastEnd.errorKind, SpanMappingErrorKind.outOfRange);

      final zeroLength = NormalizedContextMapper.mapSourceSpan(norm, 5, 5);
      expect(zeroLength.isValid, isFalse);
      expect(zeroLength.errorKind, SpanMappingErrorKind.zeroLength);

      // Index 2..4 is '😀'; index 3 splits the surrogate pair.
      final surrogateSplit = NormalizedContextMapper.mapSourceSpan(norm, 2, 3);
      expect(surrogateSplit.isValid, isFalse);
      expect(surrogateSplit.errorKind, SpanMappingErrorKind.surrogateSplit);

      // Index [1, 2) is pure '\u200F' which has no characters in normalizedText.
      final unmappableBidi = NormalizedContextMapper.mapSourceSpan(norm, 1, 2);
      expect(unmappableBidi.isValid, isFalse);
      expect(unmappableBidi.errorKind,
          SpanMappingErrorKind.unmappableToNormalized);

      // Leading whitespace [0, 1) is trimmed in normalizedText.
      final unmappableWs = NormalizedContextMapper.mapSourceSpan(norm, 0, 1);
      expect(unmappableWs.isValid, isFalse);
      expect(
          unmappableWs.errorKind, SpanMappingErrorKind.unmappableToNormalized);

      final rawMismatch = NormalizedContextMapper.mapSourceSpan(
        norm,
        5,
        10,
        expectedRawText: '99999',
      );
      expect(rawMismatch.isValid, isFalse);
      expect(rawMismatch.errorKind, SpanMappingErrorKind.rawTextMismatch);

      // extractContextWindow must reject every invalid NormalizedSpanMapping category
      // and non-positive maxWindowCodeUnits without silent clamping.
      for (final NormalizedSpanMapping invalidMap in [
        invalidOrder,
        negativeStart,
        pastEnd,
        zeroLength,
        surrogateSplit,
        unmappableBidi,
        unmappableWs,
        rawMismatch,
      ]) {
        expect(
          () => NormalizedContextMapper.extractContextWindow(norm, invalidMap),
          throwsArgumentError,
        );
      }

      final NormalizedSpanMapping validMap =
          NormalizedContextMapper.mapSourceSpan(norm, 5, 10);
      expect(validMap.isValid, isTrue);
      expect(
        () => NormalizedContextMapper.extractContextWindow(
          norm,
          validMap,
          maxWindowCodeUnits: 0,
        ),
        throwsRangeError,
      );
      expect(
        () => NormalizedContextMapper.extractContextWindow(
          norm,
          validMap,
          maxWindowCodeUnits: -5,
        ),
        throwsRangeError,
      );
    });

    test(
        'A1-MAP-04: AmountContextScorer.score throws on mismatched candidate sourceText',
        () {
      final ExtractedAmountCandidate fromOtherText =
          ExtractedAmountCandidate.create(
        sourceText: 'Bayar 10000000',
        start: 6,
        end: 14,
        rawText: '10000000',
        parsedValue: 10000000.0,
        normalizedValue: 10000000.0,
        kind: CandidateTokenKind.integer,
      );

      expect(
        () => AmountContextScorer.score(
          sourceText: 'Short',
          candidates: [fromOtherText],
        ),
        throwsRangeError,
      );

      final ExtractedAmountCandidate sameLengthDiffContent =
          ExtractedAmountCandidate.create(
        sourceText: 'Bayar 12345',
        start: 6,
        end: 11,
        rawText: '12345',
        parsedValue: 12345.0,
        normalizedValue: 12345.0,
        kind: CandidateTokenKind.integer,
      );

      expect(
        () => AmountContextScorer.score(
          sourceText: 'Bayar 99999',
          candidates: [sameLengthDiffContent],
        ),
        throwsArgumentError,
      );
    });

    test(
        'A1-MAP-05: Overlapping candidates mapped independently and flagged safely',
        () {
      const String src = '12345';
      final ExtractedAmountCandidate left = ExtractedAmountCandidate.create(
        sourceText: src,
        start: 0,
        end: 3,
        rawText: '123',
        parsedValue: 123.0,
        normalizedValue: 123.0,
        kind: CandidateTokenKind.integer,
      );
      final ExtractedAmountCandidate right = ExtractedAmountCandidate.create(
        sourceText: src,
        start: 2,
        end: 5,
        rawText: '345',
        parsedValue: 345.0,
        normalizedValue: 345.0,
        kind: CandidateTokenKind.integer,
      );

      final ContextScoringResult result = AmountContextScorer.score(
        sourceText: src,
        candidates: [left, right],
      );

      expect(result.hasConflict, isTrue);
      expect(result.isAmbiguous, isTrue);
      expect(
          result.conflictKind, ScoringConflictKind.overlappingCandidateSpans);
      expect(result.selectedCandidate, isNull);
      expect(result.recommendedNextAction,
          ScoringNextAction.requestUserManualClarification);
      expect(result.rankedCandidates.length, 2);
      expect(
        result.rankedCandidates[0].contextWindow!.spanMapping.normalizedSlice,
        '123',
      );
      expect(
        result.rankedCandidates[1].contextWindow!.spanMapping.normalizedSlice,
        '345',
      );
      expect(
        result.rankedCandidates[0].contextRelevance,
        contains(ContextFeatureFlag.overlappingCandidateSpan),
      );
      expect(
        result.rankedCandidates[0].reasonCodes,
        contains(ScoringReasonCode.overlappingCandidateSpans),
      );
      expect(
        result.rankedCandidates[1].reasonCodes,
        contains(ScoringReasonCode.overlappingCandidateSpans),
      );
    });

    test(
        'A1-MAP-06: Nested, multi-level, identical, same-start, touching, and disjoint overlap cases (F-79-01)',
        () {
      // 1. Nested spans [0,10), [2,4), [6,8) — all 3 must be flagged overlapping.
      const String nestedSrc = '1234567890';
      final cOuter = ExtractedAmountCandidate.create(
        sourceText: nestedSrc,
        start: 0,
        end: 10,
        rawText: '1234567890',
        parsedValue: 1234567890.0,
        normalizedValue: 1234567890.0,
        kind: CandidateTokenKind.integer,
      );
      final cInner1 = ExtractedAmountCandidate.create(
        sourceText: nestedSrc,
        start: 2,
        end: 4,
        rawText: '34',
        parsedValue: 34.0,
        normalizedValue: 34.0,
        kind: CandidateTokenKind.integer,
      );
      final cInner2 = ExtractedAmountCandidate.create(
        sourceText: nestedSrc,
        start: 6,
        end: 8,
        rawText: '78',
        parsedValue: 78.0,
        normalizedValue: 78.0,
        kind: CandidateTokenKind.integer,
      );

      final ContextScoringResult nestedRes = AmountContextScorer.score(
        sourceText: nestedSrc,
        candidates: [cInner2, cOuter, cInner1],
      );
      expect(nestedRes.isAmbiguous, isTrue);
      expect(nestedRes.hasConflict, isTrue);
      expect(
        nestedRes.conflictKind,
        ScoringConflictKind.overlappingCandidateSpans,
      );
      expect(nestedRes.selectedCandidate, isNull);
      expect(nestedRes.rankedCandidates.length, 3);
      for (final s in nestedRes.rankedCandidates) {
        expect(
          s.contextRelevance,
          contains(ContextFeatureFlag.overlappingCandidateSpan),
        );
        expect(
          s.reasonCodes,
          contains(ScoringReasonCode.overlappingCandidateSpans),
        );
      }

      // 2. Multi-level deeply nested [0,8), [1,7), [2,6).
      const String deepSrc = '12345678';
      final deepRes = AmountContextScorer.score(
        sourceText: deepSrc,
        candidates: [
          ExtractedAmountCandidate.create(
            sourceText: deepSrc,
            start: 0,
            end: 8,
            rawText: '12345678',
            parsedValue: 12345678.0,
            normalizedValue: 12345678.0,
            kind: CandidateTokenKind.integer,
          ),
          ExtractedAmountCandidate.create(
            sourceText: deepSrc,
            start: 1,
            end: 7,
            rawText: '234567',
            parsedValue: 234567.0,
            normalizedValue: 234567.0,
            kind: CandidateTokenKind.integer,
          ),
          ExtractedAmountCandidate.create(
            sourceText: deepSrc,
            start: 2,
            end: 6,
            rawText: '3456',
            parsedValue: 3456.0,
            normalizedValue: 3456.0,
            kind: CandidateTokenKind.integer,
          ),
        ],
      );
      expect(deepRes.isAmbiguous, isTrue);
      expect(deepRes.selectedCandidate, isNull);
      for (final s in deepRes.rankedCandidates) {
        expect(
          s.contextRelevance,
          contains(ContextFeatureFlag.overlappingCandidateSpan),
        );
        expect(
          s.reasonCodes,
          contains(ScoringReasonCode.overlappingCandidateSpans),
        );
      }

      // 3. Two identical spans [1,4), [1,4).
      final dupA = ExtractedAmountCandidate.create(
        sourceText: deepSrc,
        start: 1,
        end: 4,
        rawText: '234',
        parsedValue: 234.0,
        normalizedValue: 234.0,
        kind: CandidateTokenKind.integer,
      );
      final dupB = ExtractedAmountCandidate.create(
        sourceText: deepSrc,
        start: 1,
        end: 4,
        rawText: '234',
        parsedValue: 234.0,
        normalizedValue: 234.0,
        kind: CandidateTokenKind.integer,
      );
      final dupRes = AmountContextScorer.score(
        sourceText: deepSrc,
        candidates: [dupA, dupB],
      );
      expect(dupRes.isAmbiguous, isTrue);
      expect(dupRes.selectedCandidate, isNull);
      expect(
        dupRes.rankedCandidates.every(
          (s) => s.contextRelevance
              .contains(ContextFeatureFlag.overlappingCandidateSpan),
        ),
        isTrue,
      );

      // 4. Same start with different ends [0,5), [0,2) plus later nested [3,4).
      final sameStartShort = ExtractedAmountCandidate.create(
        sourceText: deepSrc,
        start: 0,
        end: 2,
        rawText: '12',
        parsedValue: 12.0,
        normalizedValue: 12.0,
        kind: CandidateTokenKind.integer,
      );
      final sameStartLong = ExtractedAmountCandidate.create(
        sourceText: deepSrc,
        start: 0,
        end: 5,
        rawText: '12345',
        parsedValue: 12345.0,
        normalizedValue: 12345.0,
        kind: CandidateTokenKind.integer,
      );
      final innerTail = ExtractedAmountCandidate.create(
        sourceText: deepSrc,
        start: 3,
        end: 4,
        rawText: '4',
        parsedValue: 4.0,
        normalizedValue: 4.0,
        kind: CandidateTokenKind.integer,
      );
      final sameStartRes = AmountContextScorer.score(
        sourceText: deepSrc,
        candidates: [sameStartLong, sameStartShort, innerTail],
      );
      expect(sameStartRes.isAmbiguous, isTrue);
      expect(sameStartRes.selectedCandidate, isNull);
      expect(sameStartRes.rankedCandidates.map((s) => s.candidate.rawText),
          ['12', '12345', '4']);
      for (final s in sameStartRes.rankedCandidates) {
        expect(
          s.contextRelevance,
          contains(ContextFeatureFlag.overlappingCandidateSpan),
        );
      }

      // 5. Touching boundary spans [0,4) and [4,8) are NOT overlapping.
      final touchLeft = ExtractedAmountCandidate.create(
        sourceText: deepSrc,
        start: 0,
        end: 4,
        rawText: '1234',
        parsedValue: 1234.0,
        normalizedValue: 1234.0,
        kind: CandidateTokenKind.integer,
      );
      final touchRight = ExtractedAmountCandidate.create(
        sourceText: deepSrc,
        start: 4,
        end: 8,
        rawText: '5678',
        parsedValue: 5678.0,
        normalizedValue: 5678.0,
        kind: CandidateTokenKind.integer,
      );
      final touchRes = AmountContextScorer.score(
        sourceText: deepSrc,
        candidates: [touchLeft, touchRight],
      );
      expect(touchRes.hasConflict, isTrue);
      expect(touchRes.isAmbiguous, isTrue);
      expect(
          touchRes.conflictKind, ScoringConflictKind.multiNominalAlternative);
      expect(
        touchRes.rankedCandidates.any(
          (s) => s.contextRelevance
              .contains(ContextFeatureFlag.overlappingCandidateSpan),
        ),
        isFalse,
      );

      // 6. Disjoint non-overlapping spaced candidates [0,3) and [5,8).
      const String disjointSrc = '123  456';
      final disjointRes = AmountContextScorer.extractAndScore(disjointSrc);
      expect(disjointRes.hasConflict, isTrue);
      expect(disjointRes.isAmbiguous, isTrue);
      expect(disjointRes.conflictKind,
          ScoringConflictKind.multiNominalAlternative);
      expect(disjointRes.rankedCandidates.length, 2);
      expect(
        disjointRes.rankedCandidates.any(
          (s) => s.contextRelevance
              .contains(ContextFeatureFlag.overlappingCandidateSpan),
        ),
        isFalse,
      );
    });
  });

  group('Group D — Isolation & Foundation Contract Separation (Phase 2.3-A1)',
      () {
    test(
        'A1-ISO-01: Original candidates remain unmutated and extractor baseline unchanged',
        () {
      const String src = 'Kopi 18000 dan 25000';
      final List<ExtractedAmountCandidate> beforeScore =
          AmountCandidateExtractor.extract(src);
      final ExtractedAmountCandidate firstRef = beforeScore[0];
      final ExtractedAmountCandidate secondRef = beforeScore[1];

      final ContextScoringResult result = AmountContextScorer.score(
        sourceText: src,
        candidates: beforeScore,
      );

      expect(identical(result.rankedCandidates[0].candidate, firstRef), isTrue);
      expect(
          identical(result.rankedCandidates[1].candidate, secondRef), isTrue);
      expect(result.rankedCandidates[0].candidate.start, 5);
      expect(result.rankedCandidates[0].candidate.end, 10);
      expect(result.rankedCandidates[0].candidate.rawText, '18000');
      expect(result.rankedCandidates[0].candidate.normalizedValue, 18000.0);

      // Extractor output before and after scoring is identical.
      final List<ExtractedAmountCandidate> afterScore =
          AmountCandidateExtractor.extract(src);
      expect(afterScore, equals(beforeScore));

      // Output collections are strictly unmodifiable.
      expect(
        () => result.rankedCandidates.add(result.rankedCandidates.first),
        throwsUnsupportedError,
      );
      expect(
        () => result.selectableMonetaryCandidates
            .add(result.rankedCandidates.first),
        throwsUnsupportedError,
      );
      expect(
        () => result.reasonCodes.add(ScoringReasonCode.emptySourceInput),
        throwsUnsupportedError,
      );

      // Per-candidate lists on ScoredAmountCandidate are strictly unmodifiable.
      for (final ScoredAmountCandidate scored in result.rankedCandidates) {
        expect(
          () => scored.contextRelevance
              .add(ContextFeatureFlag.overlappingCandidateSpan),
          throwsUnsupportedError,
        );
        expect(
          () => scored.contextRelevance.clear(),
          throwsUnsupportedError,
        );
        expect(
          () => scored.contextRelevance[0] =
              ContextFeatureFlag.invalidCandidateToken,
          throwsUnsupportedError,
        );
        expect(
          () => scored.reasonCodes.add(ScoringReasonCode.emptySourceInput),
          throwsUnsupportedError,
        );
        expect(
          () => scored.reasonCodes.clear(),
          throwsUnsupportedError,
        );
        expect(
          () => scored.reasonCodes[0] = ScoringReasonCode.emptySourceInput,
          throwsUnsupportedError,
        );
      }
    });

    test(
        'A1-ISO-02: Validity separation, unitPrice non-finality, and deterministic execution',
        () {
      // Invalid-only input is never eligible and triggers clarification.
      final ContextScoringResult invalidOnly =
          AmountContextScorer.extractAndScore('-50000');
      expect(invalidOnly.rankedCandidates.single.role,
          CandidateRole.invalidDiagnostic);
      expect(invalidOnly.rankedCandidates.single.isValid, isFalse);
      expect(invalidOnly.rankedCandidates.single.eligibleForSelection, isFalse);
      expect(invalidOnly.rankedCandidates.single.priorityTier, 5);
      expect(invalidOnly.selectableMonetaryCandidates, isEmpty);
      expect(invalidOnly.selectedCandidate, isNull);
      expect(invalidOnly.isAmbiguous, isTrue);
      expect(invalidOnly.conflictKind, ScoringConflictKind.noValidCandidate);

      // Percentage candidate is non-selectable in Phase 2.3.
      final ContextScoringResult pct =
          AmountContextScorer.extractAndScore('Diskon 20%');
      expect(
          pct.rankedCandidates.single.role, CandidateRole.percentageDiscount);
      expect(pct.rankedCandidates.single.isValid, isTrue);
      expect(pct.rankedCandidates.single.eligibleForSelection, isFalse);
      expect(pct.selectableMonetaryCandidates, isEmpty);
      expect(pct.selectedCandidate, isNull);

      // Unit-price pattern selects unitPrice target without multiplying 3 * 5000.
      final ContextScoringResult unit =
          AmountContextScorer.extractAndScore('3 botol @5000');
      expect(unit.selectedCandidate?.role, CandidateRole.unitPrice);
      expect(unit.selectedCandidate?.candidate.normalizedValue, 5000.0);
      expect(unit.isAmbiguous, isFalse);
      expect(unit.confidence, 0.60);
      expect(unit.conflictKind, ScoringConflictKind.unitMultiplierRequired);
      expect(unit.rankedCandidates.map((c) => c.candidate.normalizedValue),
          [5000.0, 3.0]);
      expect(unit.recommendedNextAction,
          ScoringNextAction.resolveUnitMultiplicationInPhase24);

      // Determinism across repeated calls.
      const String sample = '☕ \u200Fأنفقت   ٢٠   ريالًا  +  １，０００円';
      final ContextScoringResult run1 =
          AmountContextScorer.extractAndScore(sample);
      final ContextScoringResult run2 =
          AmountContextScorer.extractAndScore(sample);
      expect(run1, equals(run2));
    });
  });

  group(
      'Group E — A2 Bounded Windows & Multilingual Feature Extraction (Phase 2.3-A2)',
      () {
    test(
        'A2-WIN-01: Bounded windows isolate adjacent candidates while preserving A1 80-unit slices',
        () {
      const String adj = '1000円2000円';
      final ContextScoringResult adjRes =
          AmountContextScorer.extractAndScore(adj);
      expect(adjRes.selectedCandidate, isNull);
      expect(adjRes.rankedCandidates.length, 2);
      final cand0Win = adjRes.rankedCandidates[0].contextWindow!;
      final cand1Win = adjRes.rankedCandidates[1].contextWindow!;
      // A1 80-unit context slices remain preserved.
      expect(cand0Win.rightNormalizedContext, '2000円');
      expect(cand1Win.leftNormalizedContext, '1000円');
      // A2 bounded slices stop cleanly at neighbor boundary.
      expect(cand0Win.boundedLeftNormalizedContext, '');
      expect(cand0Win.boundedRightNormalizedContext, '');
      expect(cand1Win.boundedLeftNormalizedContext, '');
      expect(cand1Win.boundedRightNormalizedContext, '');

      const String spaced = 'Beli 2 roti total 50000 + diskon 10000?';
      final ContextScoringResult spacedRes =
          AmountContextScorer.extractAndScore(spaced);
      expect(spacedRes.selectedCandidate, isNull);
      expect(spacedRes.rankedCandidates.length, 3);
      final s1 = spacedRes.rankedCandidates[0]; // 50000 (Tier 1 explicitTotal)
      final s0 = spacedRes.rankedCandidates[1]; // 2 (Tier 4 quantity)
      final s2 = spacedRes.rankedCandidates[2]; // 10000 (Tier 4 discountAmount)
      expect(s0.contextWindow!.boundedLeftNormalizedContext, 'Beli ');
      expect(s0.contextWindow!.boundedRightNormalizedContext, ' roti total ');
      expect(s1.contextWindow!.boundedLeftNormalizedContext, ' roti total ');
      expect(s1.contextWindow!.boundedRightNormalizedContext, ' + diskon ');
      expect(s2.contextWindow!.boundedLeftNormalizedContext, ' + diskon ');
      expect(s2.contextWindow!.boundedRightNormalizedContext, '?');
      // Cue ownership does not bleed across neighbors.
      expect(
          s0.contextRelevance, contains(ContextFeatureFlag.transactionVerbCue));
      expect(s0.contextRelevance,
          isNot(contains(ContextFeatureFlag.explicitTotalCue)));
      expect(
          s1.contextRelevance, contains(ContextFeatureFlag.explicitTotalCue));
      expect(s1.contextRelevance,
          isNot(contains(ContextFeatureFlag.explicitDiscountCue)));
      expect(s2.contextRelevance,
          contains(ContextFeatureFlag.explicitDiscountCue));
      expect(s2.contextRelevance,
          contains(ContextFeatureFlag.alternativeConnectorCue));
    });

    test(
        'A2-WIN-02: Bounded windows on overlapping spans, first/last candidates, empty context, and outside-80-unit limit',
        () {
      // Overlapping nested candidates.
      const String nestedSrc = 'Total 1234567890 diskon';
      final List<ExtractedAmountCandidate> overlapping = [
        ExtractedAmountCandidate.create(
          sourceText: nestedSrc,
          start: 6,
          end: 16,
          rawText: '1234567890',
          parsedValue: 1234567890.0,
          normalizedValue: 1234567890.0,
          kind: CandidateTokenKind.integer,
        ),
        ExtractedAmountCandidate.create(
          sourceText: nestedSrc,
          start: 8,
          end: 10,
          rawText: '34',
          parsedValue: 34.0,
          normalizedValue: 34.0,
          kind: CandidateTokenKind.integer,
        ),
        ExtractedAmountCandidate.create(
          sourceText: nestedSrc,
          start: 12,
          end: 14,
          rawText: '78',
          parsedValue: 78.0,
          normalizedValue: 78.0,
          kind: CandidateTokenKind.integer,
        ),
      ];
      final ContextScoringResult overlapRes = AmountContextScorer.score(
        sourceText: nestedSrc,
        candidates: overlapping,
      );
      expect(overlapRes.isAmbiguous, isTrue);
      expect(overlapRes.selectedCandidate, isNull);
      expect(
          overlapRes
              .rankedCandidates[0].contextWindow!.boundedLeftNormalizedContext,
          'Total ');
      expect(
          overlapRes
              .rankedCandidates[0].contextWindow!.boundedRightNormalizedContext,
          ' diskon');
      expect(
          overlapRes
              .rankedCandidates[1].contextWindow!.boundedLeftNormalizedContext,
          'Total 12');
      expect(
          overlapRes
              .rankedCandidates[1].contextWindow!.boundedRightNormalizedContext,
          '56');
      expect(
          overlapRes
              .rankedCandidates[2].contextWindow!.boundedLeftNormalizedContext,
          '56');
      expect(
          overlapRes
              .rankedCandidates[2].contextWindow!.boundedRightNormalizedContext,
          '90 diskon');

      // Empty context.
      final ContextScoringResult emptyCtx =
          AmountContextScorer.extractAndScore('15000');
      expect(
          emptyCtx.rankedCandidates.single.contextWindow!
              .boundedLeftNormalizedContext,
          '');
      expect(
          emptyCtx.rankedCandidates.single.contextWindow!
              .boundedRightNormalizedContext,
          '');
      expect(emptyCtx.rankedCandidates.single.contextRelevance, [
        ContextFeatureFlag.validFoundationInput,
        ContextFeatureFlag.normalizedContextMapped,
      ]);

      // Context outside 80-code-unit bounded window must not leak in.
      final String farSrc = 'diskon ${'a ' * 45}50000';
      final ContextScoringResult farRes =
          AmountContextScorer.extractAndScore(farSrc);
      expect(
        farRes.rankedCandidates.single.contextWindow!
            .boundedLeftNormalizedContext.length,
        lessThanOrEqualTo(CandidateContextWindow.defaultMaxWindowCodeUnits),
      );
      expect(
        farRes.rankedCandidates.single.contextRelevance,
        isNot(contains(ContextFeatureFlag.explicitDiscountCue)),
      );
    });

    test(
        'A2-UTF16-01: UTF-16 surrogates, Arabic-Indic/Eastern Arabic-Indic digits, harakat, combining marks, and fullwidth CJK',
        () {
      // Surrogate boundaries with neighboring candidate clamping & emoji framing.
      const String emojiSrc = '😀5000😀10000😀';
      final ContextScoringResult emojiRes =
          AmountContextScorer.extractAndScore(emojiSrc);
      expect(emojiRes.rankedCandidates.length, 2);
      expect(emojiRes.rankedCandidates[0].candidate.start, 2);
      expect(emojiRes.rankedCandidates[0].candidate.end, 6);
      expect(
          emojiRes
              .rankedCandidates[0].contextWindow!.boundedLeftNormalizedContext,
          '😀');
      expect(
          emojiRes
              .rankedCandidates[0].contextWindow!.boundedRightNormalizedContext,
          '😀');
      expect(
          emojiRes
              .rankedCandidates[1].contextWindow!.boundedLeftNormalizedContext,
          '😀');
      expect(
          emojiRes
              .rankedCandidates[1].contextWindow!.boundedRightNormalizedContext,
          '😀');

      // Arabic-Indic with harakat & Alef normalization + combining marks.
      const String arSrc = 'أَنْفَقْتُ ٢٠ ريالًا خَصْم ١٠ رَقْم ٧';
      final ContextScoringResult arRes = AmountContextScorer.extractAndScore(
        arSrc,
        languageHint: QuickCaptureLanguage.ar,
      );
      expect(arRes.selectedCandidate, isNull);
      expect(arRes.rankedCandidates.length, 3);
      expect(arRes.rankedCandidates[0].contextRelevance,
          contains(ContextFeatureFlag.transactionVerbCue));
      expect(arRes.rankedCandidates[0].contextRelevance,
          contains(ContextFeatureFlag.explicitCurrencyOrScale));
      expect(arRes.rankedCandidates[1].contextRelevance,
          contains(ContextFeatureFlag.explicitDiscountCue));
      expect(arRes.rankedCandidates[2].contextRelevance,
          contains(ContextFeatureFlag.descriptorPrefixCue));

      // Eastern Arabic-Indic total cue.
      const String eaSrc = 'المجموع ۲۵۰۰۰ ريال';
      final ContextScoringResult eaRes =
          AmountContextScorer.extractAndScore(eaSrc);
      expect(eaRes.rankedCandidates.single.contextRelevance,
          contains(ContextFeatureFlag.explicitTotalCue));
      expect(eaRes.rankedCandidates.single.contextRelevance,
          contains(ContextFeatureFlag.explicitCurrencyOrScale));

      // Combining mark + Japanese/Chinese fullwidth & mixed CJK cues.
      const String combiningSrc = 'Café\u0301 total 25000';
      final ContextScoringResult combRes =
          AmountContextScorer.extractAndScore(combiningSrc);
      expect(combRes.rankedCandidates.single.candidate.start, 12);
      expect(combRes.rankedCandidates.single.candidate.end, 17);
      expect(combRes.rankedCandidates.single.contextRelevance,
          contains(ContextFeatureFlag.explicitTotalCue));

      const String cjkSrc = '合計 １，０００円 割引 ２００円 ４０２号室';
      final ContextScoringResult cjkRes =
          AmountContextScorer.extractAndScore(cjkSrc);
      expect(cjkRes.rankedCandidates.length, 3);
      expect(cjkRes.rankedCandidates[0].contextRelevance,
          contains(ContextFeatureFlag.explicitTotalCue));
      expect(cjkRes.rankedCandidates[1].contextRelevance,
          contains(ContextFeatureFlag.explicitDiscountCue));
      expect(cjkRes.rankedCandidates[2].contextRelevance,
          contains(ContextFeatureFlag.descriptorPrefixCue));
    });

    test(
        'A2-LANG-01: Six languages (ID, MS, EN, JA, ZH, AR), token boundaries, and languageHint neutrality',
        () {
      const Map<String, ContextFeatureFlag> verbInputs = {
        'Bayar kopi 20rb': ContextFeatureFlag.transactionVerbCue, // ID
        'Bayaran bil 30 MYR': ContextFeatureFlag.transactionVerbCue, // MS
        'Spent 25 USD on lunch': ContextFeatureFlag.transactionVerbCue, // EN
        'ランチを払った 1200円': ContextFeatureFlag.transactionVerbCue, // JA
        '今天午饭花了 35元': ContextFeatureFlag.transactionVerbCue, // ZH
        'دفعت ٢٠ ريالًا': ContextFeatureFlag.transactionVerbCue, // AR
      };
      for (final entry in verbInputs.entries) {
        final ContextScoringResult nullHint =
            AmountContextScorer.extractAndScore(entry.key);
        final ContextScoringResult unknownHint =
            AmountContextScorer.extractAndScore(
          entry.key,
          languageHint: QuickCaptureLanguage.unknown,
        );
        expect(nullHint.rankedCandidates.single.contextRelevance,
            contains(entry.value),
            reason: entry.key);
        expect(
          unknownHint.rankedCandidates.single.contextRelevance,
          equals(nullHint.rankedCandidates.single.contextRelevance),
          reason: entry.key,
        );
      }

      // Word boundary protection: 'nominal' must NOT trigger descriptor 'no'.
      final ContextScoringResult nominalRes =
          AmountContextScorer.extractAndScore('nominal 50000');
      expect(
        nominalRes.rankedCandidates.single.contextRelevance,
        isNot(contains(ContextFeatureFlag.descriptorPrefixCue)),
      );

      // Malay / Chinese / English / Arabic total & discount token variations.
      expect(
        AmountContextScorer.extractAndScore('Sejumlah 80 MYR')
            .rankedCandidates
            .single
            .contextRelevance,
        contains(ContextFeatureFlag.explicitTotalCue),
      );
      expect(
        AmountContextScorer.extractAndScore('总计 500')
            .rankedCandidates
            .single
            .contextRelevance,
        contains(ContextFeatureFlag.explicitTotalCue),
      );
      expect(
        AmountContextScorer.extractAndScore('Diskaun 15rb')
            .rankedCandidates
            .single
            .contextRelevance,
        contains(ContextFeatureFlag.explicitDiscountCue),
      );
      expect(
        AmountContextScorer.extractAndScore('折扣 20')
            .rankedCandidates
            .single
            .contextRelevance,
        contains(ContextFeatureFlag.explicitDiscountCue),
      );
    });

    test(
        'A2-FEAT-01: Explicit total vs descriptor and unit price vs explicit total',
        () {
      // Total prefix before a descriptor ('Total kamar 4') stays descriptor, not total.
      final ContextScoringResult descAfterTotal =
          AmountContextScorer.extractAndScore('Total kamar 4');
      expect(descAfterTotal.rankedCandidates.single.contextRelevance,
          contains(ContextFeatureFlag.descriptorPrefixCue));
      expect(
        descAfterTotal.rankedCandidates.single.contextRelevance,
        isNot(contains(ContextFeatureFlag.explicitTotalCue)),
      );

      // Multi-candidate descriptor + explicit total (Tier 1 total ranked first).
      final ContextScoringResult mixDesc = AmountContextScorer.extractAndScore(
        'Beli kamar 4 size 38 total 250rb',
      );
      expect(mixDesc.rankedCandidates.length, 3);
      expect(mixDesc.rankedCandidates[0].contextRelevance,
          contains(ContextFeatureFlag.explicitTotalCue));
      expect(mixDesc.rankedCandidates[0].contextRelevance,
          contains(ContextFeatureFlag.explicitCurrencyOrScale));
      expect(mixDesc.rankedCandidates[1].contextRelevance,
          contains(ContextFeatureFlag.descriptorPrefixCue));
      expect(mixDesc.rankedCandidates[2].contextRelevance,
          contains(ContextFeatureFlag.descriptorPrefixCue));

      // Unit price vs explicit total (Tier 1 total -> Tier 2 unitPrice -> Tier 4 quantity; OQ-A4-1 selects explicitTotal).
      final ContextScoringResult unitVsTotal =
          AmountContextScorer.extractAndScore(
        '2 barang masing-masing 10rb total 20rb',
      );
      expect(unitVsTotal.selectedCandidate?.role, CandidateRole.explicitTotal);
      expect(unitVsTotal.selectedCandidate?.candidate.normalizedValue, 20000.0);
      expect(unitVsTotal.isAmbiguous, isFalse);
      expect(unitVsTotal.confidence, 1.0);
      expect(unitVsTotal.recommendedNextAction,
          ScoringNextAction.selectSingleCandidate);
      expect(unitVsTotal.rankedCandidates.length, 3);
      expect(unitVsTotal.rankedCandidates[0].contextRelevance,
          contains(ContextFeatureFlag.explicitTotalCue));
      expect(unitVsTotal.rankedCandidates[1].contextRelevance,
          contains(ContextFeatureFlag.unitPriceOperatorCue));
      expect(unitVsTotal.rankedCandidates[2].contextRelevance,
          contains(ContextFeatureFlag.quantityNounOrOperatorCue));
    });

    test(
        'A2-FEAT-02: Discount keyword vs binary minus, alternative connector, and explicit stated result',
        () {
      // Explicit discount.
      final ContextScoringResult discRes = AmountContextScorer.extractAndScore(
        'Harga 200rb diskon 50rb',
      );
      expect(discRes.rankedCandidates[0].contextRelevance,
          contains(ContextFeatureFlag.explicitDiscountCue));
      expect(discRes.rankedCandidates[1].contextRelevance,
          contains(ContextFeatureFlag.explicitDiscountCue));
      expect(
        discRes.rankedCandidates[0].contextRelevance,
        isNot(contains(ContextFeatureFlag.binaryMinusCue)),
      );

      // Bare binary minus & range & 'kurang'.
      for (final String expr in const [
        '200rb - 50rb',
        '300-350rb',
        '200rb kurang 50rb',
      ]) {
        final ContextScoringResult res =
            AmountContextScorer.extractAndScore(expr);
        expect(res.rankedCandidates.length, 2, reason: expr);
        for (final s in res.rankedCandidates) {
          expect(
              s.contextRelevance, contains(ContextFeatureFlag.binaryMinusCue),
              reason: expr);
          expect(s.contextRelevance,
              isNot(contains(ContextFeatureFlag.explicitDiscountCue)),
              reason: expr);
        }
      }

      // Binary minus with explicit stated result ('200rb - 50rb jadi 150rb').
      final ContextScoringResult statedRes =
          AmountContextScorer.extractAndScore(
        '200rb - 50rb jadi 150rb',
      );
      expect(statedRes.selectedCandidate, isNull);
      expect(statedRes.rankedCandidates[0].contextRelevance,
          contains(ContextFeatureFlag.binaryMinusCue));
      expect(statedRes.rankedCandidates[1].contextRelevance,
          contains(ContextFeatureFlag.binaryMinusCue));
      expect(statedRes.rankedCandidates[2].contextRelevance,
          contains(ContextFeatureFlag.explicitTotalCue));
      expect(
        statedRes.rankedCandidates[2].contextRelevance,
        isNot(contains(ContextFeatureFlag.binaryMinusCue)),
      );

      // Alternative connectors across languages.
      for (final String alt in const [
        'Harga sekitar 200rb atau 250rb',
        'kurang lebih 200rb',
        '20 USD or 30 USD',
        '200円 または 300円',
        '200元 或者 300元',
        '٢٠ ريال أو ٣٠ ريال',
      ]) {
        final ContextScoringResult altRes =
            AmountContextScorer.extractAndScore(alt);
        expect(
          altRes.rankedCandidates.any(
            (s) => s.contextRelevance
                .contains(ContextFeatureFlag.alternativeConnectorCue),
          ),
          isTrue,
          reason: alt,
        );
      }
    });

    test(
        'A2-FEAT-03: Quantity 1..1000 vs >1000, multi-quantity shared price, and ASCII x vs X100 / x / @',
        () {
      // Valid quantity 1..1000 vs > 1000 (Tier 2 unitPrice ranked ahead of Tier 4 quantity).
      final ContextScoringResult qtyOk =
          AmountContextScorer.extractAndScore('Beli 2 botol @5000');
      expect(qtyOk.selectedCandidate?.role, CandidateRole.unitPrice);
      expect(qtyOk.selectedCandidate?.candidate.normalizedValue, 5000.0);
      expect(qtyOk.confidence, 0.60);
      expect(qtyOk.recommendedNextAction,
          ScoringNextAction.resolveUnitMultiplicationInPhase24);
      expect(qtyOk.rankedCandidates[0].contextRelevance,
          contains(ContextFeatureFlag.unitPriceOperatorCue));
      expect(qtyOk.rankedCandidates[1].contextRelevance,
          contains(ContextFeatureFlag.quantityNounOrOperatorCue));
      expect(
        qtyOk.rankedCandidates[1].contextRelevance,
        isNot(contains(ContextFeatureFlag.quantityMultiplierAboveLimit)),
      );

      final ContextScoringResult qtyOver =
          AmountContextScorer.extractAndScore('Beli 1001 stiker @ 500');
      expect(qtyOver.selectedCandidate, isNull);
      expect(qtyOver.isAmbiguous, isTrue);
      expect(
          qtyOver.conflictKind, ScoringConflictKind.unitMultiplierQtyExceeded);
      expect(qtyOver.confidence, 0.0);
      expect(qtyOver.rankedCandidates[0].contextRelevance,
          contains(ContextFeatureFlag.unitPriceOperatorCue));
      expect(qtyOver.rankedCandidates[1].contextRelevance,
          contains(ContextFeatureFlag.quantityMultiplierAboveLimit));
      expect(
        qtyOver.rankedCandidates[1].contextRelevance,
        isNot(contains(ContextFeatureFlag.quantityNounOrOperatorCue)),
      );

      // Multi-quantity shared price (Tier 2 primaryAmount -> Tier 4 quantities; OQ-1 stays ambiguous).
      final ContextScoringResult multiQty = AmountContextScorer.extractAndScore(
        'Beli 2 roti dan 3 susu 10000',
      );
      expect(multiQty.selectedCandidate, isNull);
      expect(multiQty.isAmbiguous, isTrue);
      expect(
          multiQty.conflictKind, ScoringConflictKind.multiQuantitySharedPrice);
      expect(multiQty.confidence, 0.0);
      expect(multiQty.segmentFeatureFlags,
          contains(ContextFeatureFlag.multiQuantityPattern));
      expect(multiQty.rankedCandidates[0].contextRelevance,
          contains(ContextFeatureFlag.multiQuantityPattern));
      expect(multiQty.rankedCandidates[1].contextRelevance,
          contains(ContextFeatureFlag.quantityNounOrOperatorCue));
      expect(multiQty.rankedCandidates[2].contextRelevance,
          contains(ContextFeatureFlag.quantityNounOrOperatorCue));

      // ASCII 'x' framed numerically ('3 x 5000', '3x5000'), Unicode '×', and '@'.
      for (final String unitExpr in const [
        '3 x 5000',
        '3x5000',
        '3 × 5000',
        '3 botol @5000',
      ]) {
        final ContextScoringResult uRes =
            AmountContextScorer.extractAndScore(unitExpr);
        expect(uRes.selectedCandidate?.role, CandidateRole.unitPrice,
            reason: unitExpr);
        expect(uRes.selectedCandidate?.candidate.normalizedValue, 5000.0,
            reason: unitExpr);
        expect(uRes.confidence, 0.60, reason: unitExpr);
        expect(uRes.recommendedNextAction,
            ScoringNextAction.resolveUnitMultiplicationInPhase24,
            reason: unitExpr);
        expect(uRes.rankedCandidates.length, 2, reason: unitExpr);
        expect(uRes.rankedCandidates[0].contextRelevance,
            contains(ContextFeatureFlag.unitPriceOperatorCue),
            reason: unitExpr);
        expect(uRes.rankedCandidates[1].contextRelevance,
            contains(ContextFeatureFlag.quantityNounOrOperatorCue),
            reason: unitExpr);
        // Numeric candidate values never multiplied.
        expect(uRes.rankedCandidates[0].candidate.normalizedValue, 5000.0,
            reason: unitExpr);
      }

      // Alphanumeric product code 'X100' must NOT be treated as operator 'x'.
      for (final String codeExpr in const [
        'X100',
        'model X100 total 50000',
      ]) {
        final ContextScoringResult codeRes =
            AmountContextScorer.extractAndScore(codeExpr);
        expect(
          codeRes.rankedCandidates[0].contextRelevance,
          isNot(contains(ContextFeatureFlag.unitPriceOperatorCue)),
          reason: codeExpr,
        );
      }
    });

    test(
        'A2-FEAT-04: Explicit currency/scale, cross-currency, invalid monetary slot, and strict A1 invariants',
        () {
      // Explicit currency/scale vs CJK neutral '3亿元'.
      final ContextScoringResult currRes =
          AmountContextScorer.extractAndScore('Bayar S\$15');
      expect(currRes.rankedCandidates.single.contextRelevance,
          contains(ContextFeatureFlag.explicitCurrencyOrScale));

      final ContextScoringResult neutralCjk =
          AmountContextScorer.extractAndScore('3亿元');
      expect(neutralCjk.rankedCandidates.single.candidate.currencyCode, isNull);
      expect(neutralCjk.rankedCandidates.single.contextRelevance,
          contains(ContextFeatureFlag.explicitCurrencyOrScale));

      // Cross-currency conflicts.
      for (final String cc in const [
        'US\$20 atau S\$15',
        'USD 20 atau 300rb'
      ]) {
        final ContextScoringResult ccRes =
            AmountContextScorer.extractAndScore(cc);
        expect(ccRes.segmentFeatureFlags,
            contains(ContextFeatureFlag.crossCurrencyConflictCue),
            reason: cc);
        expect(
          ccRes.rankedCandidates.every(
            (s) => s.contextRelevance
                .contains(ContextFeatureFlag.crossCurrencyConflictCue),
          ),
          isTrue,
          reason: cc,
        );
      }

      // Single foreign currency with quantity must NOT trigger false cross-currency.
      final ContextScoringResult qtyForeign =
          AmountContextScorer.extractAndScore('Beli 2 botol \$5');
      expect(
        qtyForeign.segmentFeatureFlags,
        isNot(contains(ContextFeatureFlag.crossCurrencyConflictCue)),
      );

      // Invalid candidate in monetary slot vs isolated non-monetary invalid.
      final ContextScoringResult invSlot =
          AmountContextScorer.extractAndScore('Harga 20rb atau 12..50');
      expect(invSlot.selectedCandidate, isNull);
      expect(invSlot.rankedCandidates[1].isValid, isFalse);
      expect(invSlot.rankedCandidates[1].eligibleForSelection, isFalse);
      expect(invSlot.rankedCandidates[1].contextRelevance,
          contains(ContextFeatureFlag.invalidInMonetarySlot));
      expect(invSlot.segmentFeatureFlags,
          contains(ContextFeatureFlag.invalidInMonetarySlot));

      final ContextScoringResult invIsolated =
          AmountContextScorer.extractAndScore('catatan error 12..50');
      expect(invIsolated.rankedCandidates.single.isValid, isFalse);
      expect(invIsolated.rankedCandidates.single.eligibleForSelection, isFalse);
      expect(
        invIsolated.rankedCandidates.single.contextRelevance,
        isNot(contains(ContextFeatureFlag.invalidInMonetarySlot)),
      );

      // A4 selects Tier 1 explicitTotal ('20rb') when clear and conflict-free.
      final ContextScoringResult complex = AmountContextScorer.extractAndScore(
        'Beli 2 barang total 20rb',
      );
      expect(complex.selectedCandidate?.role, CandidateRole.explicitTotal);
      expect(complex.selectedCandidate?.candidate.rawText, '20rb');
      expect(complex.isAmbiguous, isFalse);
      expect(complex.confidence, 1.0);
      expect(complex.rankedCandidates[0].role, CandidateRole.explicitTotal);
      expect(complex.rankedCandidates[1].role, CandidateRole.quantity);
      expect(complex.rankedCandidates[0].priorityTier, 1);
      expect(complex.rankedCandidates[1].priorityTier, 4);
      expect(complex.rankedCandidates[0].eligibleForSelection, isTrue);
      expect(complex.rankedCandidates[1].eligibleForSelection, isFalse);
      expect(complex.recommendedNextAction,
          ScoringNextAction.selectSingleCandidate);
      expect(
        () => complex.segmentFeatureFlags
            .add(ContextFeatureFlag.explicitTotalCue),
        throwsUnsupportedError,
      );
    });

    test(
        'F-98-01: No false-positive quantity on alternatives, binary minus operands, or free-form multi-amount text',
        () {
      // Arabic alternative must not leak quantity cue onto left operand.
      final ContextScoringResult arAlt =
          AmountContextScorer.extractAndScore('دفعت ٢٠ أو ٣٠ ريال');
      expect(arAlt.selectedCandidate, isNull);
      expect(arAlt.confidence, 0.0);
      expect(arAlt.rankedCandidates.length, 2);
      expect(arAlt.rankedCandidates[0].contextRelevance,
          contains(ContextFeatureFlag.transactionVerbCue));
      expect(arAlt.rankedCandidates[0].contextRelevance,
          contains(ContextFeatureFlag.alternativeConnectorCue));
      for (final s in arAlt.rankedCandidates) {
        expect(s.role, CandidateRole.alternativeCandidate);
        expect(s.contextRelevance,
            isNot(contains(ContextFeatureFlag.quantityNounOrOperatorCue)));
        expect(s.contextRelevance,
            isNot(contains(ContextFeatureFlag.quantityMultiplierAboveLimit)));
      }

      // Binary minus with stated result must not tag subtrahend as quantity.
      final ContextScoringResult idMinus =
          AmountContextScorer.extractAndScore('200 - 50 jadi 150');
      expect(idMinus.selectedCandidate, isNull);
      expect(idMinus.rankedCandidates.length, 3);
      expect(idMinus.rankedCandidates[0].contextRelevance,
          contains(ContextFeatureFlag.binaryMinusCue));
      expect(idMinus.rankedCandidates[1].contextRelevance,
          contains(ContextFeatureFlag.binaryMinusCue));
      expect(idMinus.rankedCandidates[1].contextRelevance,
          isNot(contains(ContextFeatureFlag.quantityNounOrOperatorCue)));
      expect(idMinus.rankedCandidates[2].contextRelevance,
          contains(ContextFeatureFlag.explicitTotalCue));

      final ContextScoringResult arMinus =
          AmountContextScorer.extractAndScore('٢٠٠ - ٥٠ المجموع ١٥٠ ريال');
      expect(arMinus.selectedCandidate, isNull);
      expect(arMinus.rankedCandidates.length, 3);
      expect(arMinus.rankedCandidates[0].contextRelevance,
          contains(ContextFeatureFlag.binaryMinusCue));
      expect(arMinus.rankedCandidates[1].contextRelevance,
          contains(ContextFeatureFlag.binaryMinusCue));
      expect(arMinus.rankedCandidates[1].contextRelevance,
          isNot(contains(ContextFeatureFlag.quantityNounOrOperatorCue)));
      expect(arMinus.rankedCandidates[2].contextRelevance,
          contains(ContextFeatureFlag.explicitTotalCue));

      // Chinese alternative must not tag first candidate as quantity via '元'.
      final ContextScoringResult zhAlt =
          AmountContextScorer.extractAndScore('200元 或者 300元');
      expect(zhAlt.selectedCandidate, isNull);
      expect(zhAlt.rankedCandidates.length, 2);
      for (final s in zhAlt.rankedCandidates) {
        expect(s.contextRelevance,
            contains(ContextFeatureFlag.alternativeConnectorCue));
        expect(s.contextRelevance,
            isNot(contains(ContextFeatureFlag.quantityNounOrOperatorCue)));
      }

      // Multi-expense unprefixed text must not infer quantity or multiplier limit.
      final ContextScoringResult multiExp =
          AmountContextScorer.extractAndScore('Uang makan 15000 parkir 2000');
      expect(multiExp.selectedCandidate, isNull);
      expect(multiExp.rankedCandidates.length, 2);
      for (final s in multiExp.rankedCandidates) {
        expect(s.role, CandidateRole.primaryAmount);
        expect(s.contextRelevance,
            isNot(contains(ContextFeatureFlag.quantityNounOrOperatorCue)));
        expect(s.contextRelevance,
            isNot(contains(ContextFeatureFlag.quantityMultiplierAboveLimit)));
      }

      // Genuine supported quantity constructions remain preserved.
      for (final String legitimate in const [
        '3 botol',
        '3 x 5000',
        '3x5000',
        'Beli 2 barang masing-masing 10rb',
      ]) {
        final ContextScoringResult okRes =
            AmountContextScorer.extractAndScore(legitimate);
        expect(
          okRes.selectedCandidate?.candidate.normalizedValue != 15000.0 &&
              okRes.selectedCandidate?.candidate.normalizedValue != 20000.0,
          isTrue,
          reason: legitimate,
        );
        final ScoredAmountCandidate qtyCand = okRes.rankedCandidates
            .firstWhere((s) => s.role == CandidateRole.quantity);
        expect(
          qtyCand.contextRelevance,
          contains(ContextFeatureFlag.quantityNounOrOperatorCue),
          reason: legitimate,
        );
      }
    });

    test(
        'F-98-02: Arabic Unicode token boundaries with emojis, punctuation, harakat, and Eastern Arabic-Indic digits',
        () {
      const String emojiAr = '😀أَنْفَقْتُ ٢٠ ريالًا😀';
      final ContextScoringResult emojiRes =
          AmountContextScorer.extractAndScore(emojiAr);
      expect(emojiRes.selectedCandidate?.candidate.normalizedValue, 20.0);
      expect(emojiRes.isAmbiguous, isFalse);
      expect(emojiRes.confidence, 0.85);
      expect(
          emojiRes.rankedCandidates.single.role, CandidateRole.primaryAmount);
      expect(
        emojiRes.rankedCandidates.single.contextRelevance,
        contains(ContextFeatureFlag.transactionVerbCue),
      );
      expect(
        emojiRes.rankedCandidates.single.contextWindow!
            .boundedLeftNormalizedContext,
        '😀أنفقت ',
      );
      expect(
        emojiRes.rankedCandidates.single.contextWindow!
            .boundedRightNormalizedContext,
        ' ريالا😀',
      );

      // Punctuation & Eastern Arabic-Indic digits + harakat.
      final ContextScoringResult eaColon =
          AmountContextScorer.extractAndScore('المجموع:۲۵۰۰۰ ريال');
      expect(
        eaColon.rankedCandidates.single.contextRelevance,
        contains(ContextFeatureFlag.explicitTotalCue),
      );

      final ContextScoringResult arSlash =
          AmountContextScorer.extractAndScore('!أَنْفَقْتُ/٥٠ ريال');
      expect(
        arSlash.rankedCandidates.single.contextRelevance,
        contains(ContextFeatureFlag.transactionVerbCue),
      );

      final ContextScoringResult arHarDesc =
          AmountContextScorer.extractAndScore('خَصْم:٢٠٠');
      expect(
        arHarDesc.rankedCandidates.single.contextRelevance,
        contains(ContextFeatureFlag.explicitDiscountCue),
      );
    });

    test(
        'F-98-03: Discount false-positive precision and JA/ZH/AR multilingual extensions',
        () {
      // Negative controls for 'potong' and bare left 'off'.
      final ContextScoringResult potongHair =
          AmountContextScorer.extractAndScore('Potong rambut 30rb');
      expect(potongHair.selectedCandidate?.candidate.normalizedValue, 30000.0);
      expect(potongHair.isAmbiguous, isFalse);
      expect(potongHair.confidence, 0.85);
      expect(
          potongHair.rankedCandidates.single.role, CandidateRole.primaryAmount);
      expect(
        potongHair.rankedCandidates.single.contextRelevance,
        isNot(contains(ContextFeatureFlag.explicitDiscountCue)),
      );

      final ContextScoringResult dayOff =
          AmountContextScorer.extractAndScore('Day off 50 USD');
      expect(dayOff.selectedCandidate?.candidate.normalizedValue, 50.0);
      expect(dayOff.isAmbiguous, isFalse);
      expect(dayOff.confidence, 0.85);
      expect(dayOff.rankedCandidates.single.role, CandidateRole.primaryAmount);
      expect(
        dayOff.rankedCandidates.single.contextRelevance,
        isNot(contains(ContextFeatureFlag.explicitDiscountCue)),
      );

      // Genuine discount forms remain active.
      for (final String realDisc in const [
        'Potongan harga 10rb',
        'Potong harga 5rb',
        '50 USD off',
        '20% off',
      ]) {
        final ContextScoringResult dRes =
            AmountContextScorer.extractAndScore(realDisc);
        expect(
          dRes.rankedCandidates.single.contextRelevance,
          contains(ContextFeatureFlag.explicitDiscountCue),
          reason: realDisc,
        );
      }

      // Japanese total with topic particle 'は'.
      final ContextScoringResult jaParticle =
          AmountContextScorer.extractAndScore('合計は1000円');
      expect(
        jaParticle.rankedCandidates.single.contextRelevance,
        contains(ContextFeatureFlag.explicitTotalCue),
      );

      // Chinese '一共' total and '10元/个' unit price.
      final ContextScoringResult zhYiGong =
          AmountContextScorer.extractAndScore('一共 500元');
      expect(
        zhYiGong.rankedCandidates.single.contextRelevance,
        contains(ContextFeatureFlag.explicitTotalCue),
      );

      final ContextScoringResult zhUnit =
          AmountContextScorer.extractAndScore('10元/个');
      expect(
        zhUnit.rankedCandidates.single.contextRelevance,
        contains(ContextFeatureFlag.unitPriceOperatorCue),
      );

      // Arabic 'لكل واحدة ٥٠ ريال' (Tier 1 total -> Tier 2 unitPrice -> Tier 4 quantity; OQ-A4-1 selects explicitTotal).
      final ContextScoringResult arEach = AmountContextScorer.extractAndScore(
          'شراء ٣ تذاكر لكل واحدة ٥٠ ريال المجموع ١٥٠ ريال');
      expect(arEach.selectedCandidate?.role, CandidateRole.explicitTotal);
      expect(arEach.selectedCandidate?.candidate.normalizedValue, 150.0);
      expect(arEach.confidence, 1.0);
      expect(arEach.rankedCandidates.length, 3);
      expect(arEach.rankedCandidates[0].contextRelevance,
          contains(ContextFeatureFlag.explicitTotalCue));
      expect(arEach.rankedCandidates[1].contextRelevance,
          contains(ContextFeatureFlag.unitPriceOperatorCue));
      expect(arEach.rankedCandidates[2].contextRelevance,
          contains(ContextFeatureFlag.transactionVerbCue));
      expect(arEach.rankedCandidates[2].contextRelevance,
          contains(ContextFeatureFlag.quantityNounOrOperatorCue));
    });

    test(
        'F-98-04: ASCII x negative boundaries, reversed span order, and cross-currency negative parity',
        () {
      // Mandatory ASCII x negative cases.
      for (final String negX in const [
        'productX100',
        '3xProduct',
        '3xProduct 5000',
        '50% x 5000',
        '12..5 x 5000',
      ]) {
        final ContextScoringResult r =
            AmountContextScorer.extractAndScore(negX);
        expect(
          r.selectedCandidate?.role,
          isNot(CandidateRole.unitPrice),
          reason: negX,
        );
        expect(
          r.rankedCandidates.every((s) => !s.contextRelevance
              .contains(ContextFeatureFlag.unitPriceOperatorCue)),
          isTrue,
          reason: negX,
        );
      }

      // Reversed candidate span order fed to score() stays identical.
      const String revInput = 'Beli 2 roti total 50000 diskon 10000';
      final List<ExtractedAmountCandidate> forwardCandidates =
          AmountCandidateExtractor.extract(revInput);
      final ContextScoringResult forwardRes = AmountContextScorer.score(
        sourceText: revInput,
        candidates: forwardCandidates,
      );
      final ContextScoringResult reversedRes = AmountContextScorer.score(
        sourceText: revInput,
        candidates: forwardCandidates.reversed.toList(),
      );
      expect(reversedRes, equals(forwardRes));
      expect(reversedRes.rankedCandidates.map((s) => s.candidate.rawText),
          ['50000', '2', '10000']);

      // Same-currency IDR vs foreign mismatch.
      final ContextScoringResult sameIdr =
          AmountContextScorer.extractAndScore('Rp 20000 atau 50rb');
      expect(
        sameIdr.segmentFeatureFlags,
        isNot(contains(ContextFeatureFlag.crossCurrencyConflictCue)),
      );
    });
  });

  group(
      'Group F — Candidate Role Classification & Relation Metadata (Phase 2.3-A3-A)',
      () {
    test(
        'A3A-ROLE-01: Primary, quantity, unitPrice, explicitTotal, and descriptor roles',
        () {
      // Single primary monetary amount across scripts.
      final ContextScoringResult idPrimary =
          AmountContextScorer.extractAndScore('Bayar kopi 25rb');
      expect(
          idPrimary.rankedCandidates.single.role, CandidateRole.primaryAmount);
      expect(
        idPrimary.rankedCandidates.single.reasonCodes,
        containsAll(const [
          ScoringReasonCode.a1FoundationInputValidated,
          ScoringReasonCode.normalizedContextMapped,
          ScoringReasonCode.classifiedAsPrimaryAmount,
        ]),
      );
      expect(idPrimary.candidateRelations, isEmpty);
      expect(idPrimary.selectedCandidate?.role, CandidateRole.primaryAmount);
      expect(idPrimary.selectedCandidate?.candidate.rawText, '25rb');
      expect(idPrimary.confidence, 0.85);
      expect(idPrimary.recommendedNextAction,
          ScoringNextAction.selectSingleCandidate);

      final ContextScoringResult arPrimary =
          AmountContextScorer.extractAndScore('دفعت ٢٠ ريال');
      expect(
          arPrimary.rankedCandidates.single.role, CandidateRole.primaryAmount);
      expect(arPrimary.selectedCandidate?.candidate.normalizedValue, 20.0);
      expect(arPrimary.confidence, 0.85);

      // Quantity, unitPrice, and explicitTotal coexistence (ranked Tier 1 -> Tier 2 -> Tier 4, without arithmetic).
      final ContextScoringResult combo =
          AmountContextScorer.extractAndScore('2 botol @5000 total 10000');
      expect(combo.rankedCandidates.length, 3);
      expect(combo.rankedCandidates[0].role, CandidateRole.explicitTotal);
      expect(combo.rankedCandidates[1].role, CandidateRole.unitPrice);
      expect(combo.rankedCandidates[2].role, CandidateRole.quantity);
      expect(
        combo.rankedCandidates.map((s) => s.candidate.normalizedValue).toList(),
        [10000.0, 5000.0, 2.0],
      );
      expect(
        combo.rankedCandidates[0].reasonCodes,
        contains(ScoringReasonCode.classifiedAsExplicitTotal),
      );
      expect(
        combo.rankedCandidates[1].reasonCodes,
        contains(ScoringReasonCode.classifiedAsUnitPrice),
      );
      expect(
        combo.rankedCandidates[2].reasonCodes,
        contains(ScoringReasonCode.classifiedAsQuantity),
      );
      expect(combo.candidateRelations.length, 1);
      expect(
        combo.candidateRelations.single,
        CandidateRelationLink(
          kind: CandidateRelationKind.unitPriceQuantity,
          primaryCandidateId: combo.rankedCandidates[1].candidateId,
          secondaryCandidateId: combo.rankedCandidates[2].candidateId,
          reasonCode: ScoringReasonCode.relationUnitPriceQuantity,
        ),
      );
      expect(
        combo.reasonCodes,
        contains(ScoringReasonCode.relationUnitPriceQuantity),
      );
      expect(combo.selectedCandidate?.role, CandidateRole.explicitTotal);
      expect(combo.selectedCandidate?.candidate.normalizedValue, 10000.0);
      expect(combo.confidence, 1.0);
      expect(
          combo.recommendedNextAction, ScoringNextAction.selectSingleCandidate);

      // Descriptor (Tier 4) stays separate from primary amount (Tier 2).
      final ContextScoringResult roomPaid =
          AmountContextScorer.extractAndScore('kamar 12 bayar 120rb');
      expect(roomPaid.rankedCandidates[0].role, CandidateRole.primaryAmount);
      expect(roomPaid.rankedCandidates[1].role, CandidateRole.descriptor);
      expect(
        roomPaid.rankedCandidates[1].reasonCodes,
        contains(ScoringReasonCode.classifiedAsDescriptor),
      );
      expect(roomPaid.selectedCandidate?.candidate.rawText, '120rb');
      expect(roomPaid.confidence, 0.85);
    });

    test(
        'A3A-REL-01: unitPriceQuantity relation across operators without multiplication',
        () {
      for (final String expr in const [
        '3 botol @5000',
        '3 x 5000',
        '3x5000',
        'Beli 3 barang masing-masing 5000',
      ]) {
        final ContextScoringResult res =
            AmountContextScorer.extractAndScore(expr);
        expect(res.rankedCandidates.length, 2, reason: expr);
        expect(res.rankedCandidates[0].role, CandidateRole.unitPrice,
            reason: expr);
        expect(res.rankedCandidates[1].role, CandidateRole.quantity,
            reason: expr);
        expect(res.candidateRelations.length, 1, reason: expr);
        expect(res.candidateRelations.single.kind,
            CandidateRelationKind.unitPriceQuantity,
            reason: expr);
        expect(res.candidateRelations.single.primaryCandidateId,
            res.rankedCandidates[0].candidateId,
            reason: expr);
        expect(res.candidateRelations.single.secondaryCandidateId,
            res.rankedCandidates[1].candidateId,
            reason: expr);
        // No 3 * 5000 = 15000 arithmetic performed.
        expect(
          res.rankedCandidates
              .every((s) => s.candidate.normalizedValue != 15000.0),
          isTrue,
          reason: expr,
        );
        expect(res.selectedCandidate?.role, CandidateRole.unitPrice,
            reason: expr);
        expect(res.selectedCandidate?.candidate.normalizedValue, 5000.0,
            reason: expr);
        expect(res.confidence, 0.60, reason: expr);
        expect(res.recommendedNextAction,
            ScoringNextAction.resolveUnitMultiplicationInPhase24,
            reason: expr);
      }

      // Over-limit quantity (> 1000) still classifies as quantity + unitPrice without calculating.
      final ContextScoringResult overLimit =
          AmountContextScorer.extractAndScore('1500 x 5000');
      expect(overLimit.rankedCandidates[0].role, CandidateRole.unitPrice);
      expect(overLimit.rankedCandidates[1].role, CandidateRole.quantity);
      expect(overLimit.candidateRelations.single.kind,
          CandidateRelationKind.unitPriceQuantity);
      expect(overLimit.selectedCandidate, isNull);
    });

    test(
        'A3A-DISC-01: D1, D2, and D4 discount roles, relations, and no discount calculation',
        () {
      // D1: Harga 200rb diskon 50rb -> discountBase + discountAmount + discountBaseAmount.
      final ContextScoringResult d1 =
          AmountContextScorer.extractAndScore('Harga 200rb diskon 50rb');
      expect(d1.rankedCandidates.length, 2);
      expect(d1.rankedCandidates[0].role, CandidateRole.discountBase);
      expect(d1.rankedCandidates[0].eligibleForSelection, isTrue);
      expect(d1.rankedCandidates[1].role, CandidateRole.discountAmount);
      expect(
        d1.rankedCandidates.map((s) => s.candidate.normalizedValue).toList(),
        [200000.0, 50000.0],
      );
      expect(d1.candidateRelations.length, 1);
      expect(
        d1.candidateRelations.single,
        CandidateRelationLink(
          kind: CandidateRelationKind.discountBaseAmount,
          primaryCandidateId: d1.rankedCandidates[0].candidateId,
          secondaryCandidateId: d1.rankedCandidates[1].candidateId,
          reasonCode: ScoringReasonCode.relationDiscountBaseAmount,
        ),
      );
      expect(
        d1.reasonCodes,
        containsAll(const [
          ScoringReasonCode.classifiedAsDiscountBase,
          ScoringReasonCode.classifiedAsDiscountAmount,
          ScoringReasonCode.relationDiscountBaseAmount,
        ]),
      );
      expect(d1.selectedCandidate, isNull);
      expect(d1.isAmbiguous, isTrue);
      expect(d1.conflictKind, ScoringConflictKind.discountConfirmationRequired);
      expect(
          d1.recommendedNextAction, ScoringNextAction.resolveDiscountInPhase24);

      // D2: Diskon 50rb dari 200rb -> discountBase (Tier 2) ranked ahead of discountAmount (Tier 4).
      final ContextScoringResult d2 =
          AmountContextScorer.extractAndScore('Diskon 50rb dari 200rb');
      expect(d2.rankedCandidates.length, 2);
      expect(d2.rankedCandidates[0].role, CandidateRole.discountBase);
      expect(d2.rankedCandidates[0].eligibleForSelection, isTrue);
      expect(d2.rankedCandidates[1].role, CandidateRole.discountAmount);
      expect(d2.rankedCandidates[1].eligibleForSelection, isFalse);
      expect(d2.candidateRelations.length, 1);
      expect(
        d2.candidateRelations.single,
        CandidateRelationLink(
          kind: CandidateRelationKind.discountBaseAmount,
          primaryCandidateId: d2.rankedCandidates[0].candidateId,
          secondaryCandidateId: d2.rankedCandidates[1].candidateId,
          reasonCode: ScoringReasonCode.relationDiscountBaseAmount,
        ),
      );
      expect(d2.selectedCandidate, isNull);

      // D4: Beli baju 200rb diskon 20% -> discountBase + percentageDiscount + discountBasePercentage.
      final ContextScoringResult d4 =
          AmountContextScorer.extractAndScore('Beli baju 200rb diskon 20%');
      expect(d4.rankedCandidates.length, 2);
      expect(d4.rankedCandidates[0].role, CandidateRole.discountBase);
      expect(d4.rankedCandidates[0].eligibleForSelection, isTrue);
      expect(d4.rankedCandidates[1].role, CandidateRole.percentageDiscount);
      expect(d4.rankedCandidates[1].eligibleForSelection, isFalse);
      expect(d4.rankedCandidates[1].role, isNot(CandidateRole.discountAmount));
      expect(d4.candidateRelations.length, 1);
      expect(
        d4.candidateRelations.single,
        CandidateRelationLink(
          kind: CandidateRelationKind.discountBasePercentage,
          primaryCandidateId: d4.rankedCandidates[0].candidateId,
          secondaryCandidateId: d4.rankedCandidates[1].candidateId,
          reasonCode: ScoringReasonCode.relationDiscountBasePercentage,
        ),
      );
      expect(
        d4.reasonCodes,
        containsAll(const [
          ScoringReasonCode.classifiedAsDiscountBase,
          ScoringReasonCode.classifiedAsPercentageDiscount,
          ScoringReasonCode.relationDiscountBasePercentage,
        ]),
      );
      // Zero discount calculation (no 40000 or 160000 synthesized).
      expect(
        d4.rankedCandidates.map((s) => s.candidate.normalizedValue).toList(),
        [200000.0, 20.0],
      );
      expect(d4.selectedCandidate, isNull);
      expect(d4.isAmbiguous, isTrue);
      expect(d4.conflictKind, ScoringConflictKind.discountConfirmationRequired);
      expect(d4.recommendedNextAction,
          ScoringNextAction.requestUserManualClarification);

      // Percentage D2 ordering: Diskon 20% dari 200rb (Tier 2 discountBase before Tier 4 percentageDiscount).
      final ContextScoringResult d4Rev =
          AmountContextScorer.extractAndScore('Diskon 20% dari 200rb');
      expect(d4Rev.rankedCandidates[0].role, CandidateRole.discountBase);
      expect(d4Rev.rankedCandidates[1].role, CandidateRole.percentageDiscount);
      expect(
        d4Rev.candidateRelations.single,
        CandidateRelationLink(
          kind: CandidateRelationKind.discountBasePercentage,
          primaryCandidateId: d4Rev.rankedCandidates[0].candidateId,
          secondaryCandidateId: d4Rev.rankedCandidates[1].candidateId,
          reasonCode: ScoringReasonCode.relationDiscountBasePercentage,
        ),
      );
    });

    test(
        'A3A-MINUS-01: Binary minus explicit stated result classifies as primaryAmount with explicitStatedResult without arithmetic',
        () {
      const String src = '200rb - 50rb jadi 150rb';
      final ContextScoringResult res = AmountContextScorer.extractAndScore(src);
      expect(res.rankedCandidates.length, 3);
      expect(res.rankedCandidates[0].role, CandidateRole.primaryAmount);
      expect(res.rankedCandidates[1].role, CandidateRole.primaryAmount);
      expect(res.rankedCandidates[2].role, CandidateRole.primaryAmount);
      expect(
        res.rankedCandidates[0].reasonCodes,
        isNot(contains(ScoringReasonCode.explicitStatedResult)),
      );
      expect(
        res.rankedCandidates[1].reasonCodes,
        isNot(contains(ScoringReasonCode.explicitStatedResult)),
      );
      expect(
        res.rankedCandidates[2].reasonCodes,
        containsAll(const [
          ScoringReasonCode.classifiedAsPrimaryAmount,
          ScoringReasonCode.explicitStatedResult,
        ]),
      );
      expect(
        res.reasonCodes,
        contains(ScoringReasonCode.explicitStatedResult),
      );
      // Tier 2 primaryAmount assigned in A3-B; A4 holds binary minus ambiguous until Phase 2.4.
      expect(res.rankedCandidates[2].priorityTier, 2);
      expect(res.selectedCandidate, isNull);
      expect(res.isAmbiguous, isTrue);
      expect(res.conflictKind, ScoringConflictKind.binaryMinusAmbiguous);
      expect(res.recommendedNextAction,
          ScoringNextAction.requestUserManualClarification);

      // Arabic stated result case preserves the same classification without arithmetic.
      final ContextScoringResult arSub =
          AmountContextScorer.extractAndScore('٢٠٠ - ٥٠ الباقي ١٥٠');
      expect(arSub.rankedCandidates.length, 3);
      expect(arSub.rankedCandidates[2].role, CandidateRole.primaryAmount);
      expect(
        arSub.rankedCandidates[2].reasonCodes,
        contains(ScoringReasonCode.explicitStatedResult),
      );
      expect(arSub.selectedCandidate, isNull);
    });

    test(
        'A3A-CONTRACT-01: ContextScoringResult backward compatibility, immutability, and pre-A3-B boundary preservation',
        () {
      // Constructing ContextScoringResult without candidateRelations keeps compiling and defaults empty.
      final ContextScoringResult legacyCall = ContextScoringResult(
        sourceText: 'Bayar 10000',
        normalizedSourceText: 'Bayar 10000',
        languageHint: QuickCaptureLanguage.id,
        clauseContext: const ClauseContextMetadata(),
        rankedCandidates: const <ScoredAmountCandidate>[],
        selectableMonetaryCandidates: const <ScoredAmountCandidate>[],
        selectedCandidate: null,
        isAmbiguous: false,
        confidence: 0.0,
        hasConflict: false,
        conflictKind: ScoringConflictKind.none,
        reasonCodes: const <ScoringReasonCode>[
          ScoringReasonCode.a1FoundationInputValidated,
        ],
        recommendedNextAction: ScoringNextAction.awaitContextRuleEvaluation,
      );
      expect(legacyCall.candidateRelations, isEmpty);
      expect(
        () => legacyCall.candidateRelations.add(
          const CandidateRelationLink(
            kind: CandidateRelationKind.unitPriceQuantity,
            primaryCandidateId: 'a',
            secondaryCandidateId: 'b',
            reasonCode: ScoringReasonCode.relationUnitPriceQuantity,
          ),
        ),
        throwsUnsupportedError,
      );

      // Extractor result candidateRelations list is also unmodifiable.
      final ContextScoringResult pairRes =
          AmountContextScorer.extractAndScore('2 botol @5000');
      expect(
        () => pairRes.candidateRelations.clear(),
        throwsUnsupportedError,
      );

      // A3-B ranks explicitTotal (Tier 1) before quantity (Tier 4); A4 selects explicitTotal.
      final ContextScoringResult rankedRes =
          AmountContextScorer.extractAndScore('3 botol total 15000');
      expect(rankedRes.rankedCandidates[0].role, CandidateRole.explicitTotal);
      expect(rankedRes.rankedCandidates[1].role, CandidateRole.quantity);
      expect(rankedRes.rankedCandidates[0].priorityTier, 1);
      expect(rankedRes.rankedCandidates[1].priorityTier, 4);
      expect(rankedRes.rankedCandidates[0].eligibleForSelection, isTrue);
      expect(rankedRes.rankedCandidates[1].eligibleForSelection, isFalse);
      expect(rankedRes.rankedCandidates.map((s) => s.rank).toList(), [1, 2]);
      expect(rankedRes.selectedCandidate?.role, CandidateRole.explicitTotal);
      expect(rankedRes.selectedCandidate?.candidate.normalizedValue, 15000.0);
      expect(rankedRes.confidence, 1.0);
      expect(rankedRes.recommendedNextAction,
          ScoringNextAction.selectSingleCandidate);
    });
  });

  group(
      'Group G — Candidate Eligibility & Pure Rule-Priority Ranking (Phase 2.3-A3-B)',
      () {
    test(
        'A3B-ELIG-01: Eligibility mapping across all CandidateRoles and selectableMonetaryCandidates filtering',
        () {
      // Eligible roles (true): explicitTotal, unitPrice, discountBase, primaryAmount.
      final ContextScoringResult totalUnitQty =
          AmountContextScorer.extractAndScore('2 botol @5000 total 10000');
      expect(
        totalUnitQty.selectableMonetaryCandidates.map((s) => s.role).toList(),
        [CandidateRole.explicitTotal, CandidateRole.unitPrice],
      );
      expect(
        totalUnitQty.selectableMonetaryCandidates
            .every((s) => s.eligibleForSelection),
        isTrue,
      );
      expect(totalUnitQty.rankedCandidates[2].role, CandidateRole.quantity);
      expect(totalUnitQty.rankedCandidates[2].eligibleForSelection, isFalse);

      // discountBase is eligible (true) while discountAmount & percentageDiscount are false.
      final ContextScoringResult d1 =
          AmountContextScorer.extractAndScore('Harga 200rb diskon 50rb');
      expect(
        d1.selectableMonetaryCandidates.map((s) => s.role).toList(),
        [CandidateRole.discountBase],
      );
      expect(d1.rankedCandidates[1].role, CandidateRole.discountAmount);
      expect(d1.rankedCandidates[1].eligibleForSelection, isFalse);

      final ContextScoringResult d4 =
          AmountContextScorer.extractAndScore('Beli baju 200rb diskon 20%');
      expect(
        d4.selectableMonetaryCandidates.map((s) => s.role).toList(),
        [CandidateRole.discountBase],
      );
      expect(d4.rankedCandidates[1].role, CandidateRole.percentageDiscount);
      expect(d4.rankedCandidates[1].eligibleForSelection, isFalse);

      // Non-eligible roles (false): alternativeCandidate, descriptor, invalidDiagnostic.
      final ContextScoringResult altOnly =
          AmountContextScorer.extractAndScore('20rb atau 30rb');
      expect(altOnly.rankedCandidates.length, 2);
      expect(
        altOnly.rankedCandidates.every(
          (s) =>
              s.role == CandidateRole.alternativeCandidate &&
              !s.eligibleForSelection,
        ),
        isTrue,
      );
      expect(altOnly.selectableMonetaryCandidates, isEmpty);

      // Invalid candidate must never enter selectableMonetaryCandidates even alongside valid amounts.
      final ContextScoringResult mixedInvalid =
          AmountContextScorer.extractAndScore('Total 50000 dan -10000');
      expect(mixedInvalid.rankedCandidates.length, 2);
      expect(
          mixedInvalid.rankedCandidates[0].role, CandidateRole.explicitTotal);
      expect(mixedInvalid.rankedCandidates[0].eligibleForSelection, isTrue);
      expect(mixedInvalid.rankedCandidates[1].role,
          CandidateRole.invalidDiagnostic);
      expect(mixedInvalid.rankedCandidates[1].isValid, isFalse);
      expect(mixedInvalid.rankedCandidates[1].eligibleForSelection, isFalse);
      expect(
        mixedInvalid.selectableMonetaryCandidates
            .map((s) => s.candidate.rawText)
            .toList(),
        ['50000'],
      );

      // Descriptor role must explicitly report eligibleForSelection == false (F-118-03).
      final ContextScoringResult descCheck =
          AmountContextScorer.extractAndScore('kamar 4 total 250rb');
      expect(descCheck.rankedCandidates.length, 2);
      expect(descCheck.rankedCandidates[0].role, CandidateRole.explicitTotal);
      expect(descCheck.rankedCandidates[0].eligibleForSelection, isTrue);
      expect(descCheck.rankedCandidates[1].role, CandidateRole.descriptor);
      expect(descCheck.rankedCandidates[1].eligibleForSelection, isFalse);
      expect(
        descCheck.selectableMonetaryCandidates
            .map((s) => s.candidate.rawText)
            .toList(),
        ['250rb'],
      );
    });

    test(
        'A3B-TIER-01: Pure rule-priority Tiers 1-5 ascending ordering and rank 1..n consistency',
        () {
      // Multi-tier segment spanning Tier 1 (explicitTotal), Tier 2 (primaryAmount),
      // Tier 4 (quantity & descriptor), and Tier 5 (invalidDiagnostic).
      const String src = 'kamar 4 beli 2 barang 50000 total 75000 error -999';
      final ContextScoringResult res = AmountContextScorer.extractAndScore(src);
      expect(res.rankedCandidates.length, 5);
      expect(
        res.rankedCandidates.map((s) => s.candidate.rawText).toList(),
        ['75000', '50000', '4', '2', '-999'],
      );
      expect(
        res.rankedCandidates.map((s) => s.role).toList(),
        [
          CandidateRole.explicitTotal,
          CandidateRole.primaryAmount,
          CandidateRole.descriptor,
          CandidateRole.quantity,
          CandidateRole.invalidDiagnostic,
        ],
      );
      expect(
        res.rankedCandidates.map((s) => s.priorityTier).toList(),
        [1, 2, 4, 4, 5],
      );
      expect(res.rankedCandidates.map((s) => s.rank).toList(), [1, 2, 3, 4, 5]);
      expect(
        res.selectableMonetaryCandidates
            .map((s) => s.candidate.rawText)
            .toList(),
        ['75000', '50000'],
      );

      // Tier 3 alternativeCandidate ranks strictly between Tier 2 and Tier 4/5.
      final ContextScoringResult withAlt = AmountContextScorer.extractAndScore(
          '20rb atau 30rb kamar 5 error -10');
      expect(
        withAlt.rankedCandidates.map((s) => s.role).toList(),
        [
          CandidateRole.alternativeCandidate,
          CandidateRole.alternativeCandidate,
          CandidateRole.descriptor,
          CandidateRole.invalidDiagnostic,
        ],
      );
      expect(
        withAlt.rankedCandidates.map((s) => s.priorityTier).toList(),
        [3, 3, 4, 5],
      );
      expect(
          withAlt.rankedCandidates.map((s) => s.rank).toList(), [1, 2, 3, 4]);
    });

    test(
        'A3B-TIE-01: Deterministic tie-breaking by UTF-16 span.start, span.end, identical spans, and shuffled input',
        () {
      // Same-tier (Tier 2) tie-break uses UTF-16 span.start ascending (not value size or right bias).
      final ContextScoringResult tieLargeSmall =
          AmountContextScorer.extractAndScore('☕ 25000 100000 5000');
      expect(
        tieLargeSmall.rankedCandidates.every((s) => s.priorityTier == 2),
        isTrue,
      );
      expect(
        tieLargeSmall.rankedCandidates.map((s) => s.candidate.rawText).toList(),
        ['25000', '100000', '5000'],
      );
      expect(tieLargeSmall.rankedCandidates.map((s) => s.rank).toList(),
          [1, 2, 3]);

      // Shuffling input candidate order produces byte-for-byte equal result & rank.
      const String mixSrc = 'kamar 4 beli 2 barang total 25000 100000';
      final List<ExtractedAmountCandidate> extracted =
          AmountCandidateExtractor.extract(mixSrc);
      final ContextScoringResult forward = AmountContextScorer.score(
        sourceText: mixSrc,
        candidates: extracted,
      );
      final ContextScoringResult shuffled = AmountContextScorer.score(
        sourceText: mixSrc,
        candidates: [extracted[3], extracted[1], extracted[2], extracted[0]],
      );
      expect(shuffled, equals(forward));
      expect(
        forward.rankedCandidates.map((s) => s.candidate.rawText).toList(),
        ['25000', '100000', '4', '2'],
      );
      expect(forward.rankedCandidates.map((s) => s.priorityTier).toList(),
          [1, 2, 4, 4]);

      // Same priorityTier + same span.start -> deterministic tie-break by span.end ascending.
      const String sameStartSrc = '12345';
      final cLong = ExtractedAmountCandidate.create(
        sourceText: sameStartSrc,
        start: 0,
        end: 5,
        rawText: '12345',
        parsedValue: 12345.0,
        normalizedValue: 12345.0,
        kind: CandidateTokenKind.integer,
      );
      final cShort = ExtractedAmountCandidate.create(
        sourceText: sameStartSrc,
        start: 0,
        end: 2,
        rawText: '12',
        parsedValue: 12.0,
        normalizedValue: 12.0,
        kind: CandidateTokenKind.integer,
      );
      final ContextScoringResult endOrderFwd = AmountContextScorer.score(
        sourceText: sameStartSrc,
        candidates: [cShort, cLong],
      );
      final ContextScoringResult endOrderRev = AmountContextScorer.score(
        sourceText: sameStartSrc,
        candidates: [cLong, cShort],
      );
      expect(endOrderRev, equals(endOrderFwd));
      expect(
        endOrderRev.rankedCandidates.map((s) => s.candidate.rawText).toList(),
        ['12', '12345'],
      );
      expect(endOrderRev.rankedCandidates.map((s) => s.rank).toList(), [1, 2]);

      // Identical spans [1,4), [1,4) remain deterministic regardless of input ordering.
      const String dupSrc = '123456';
      final dupInt = ExtractedAmountCandidate.create(
        sourceText: dupSrc,
        start: 1,
        end: 4,
        rawText: '234',
        parsedValue: 234.0,
        normalizedValue: 234.0,
        kind: CandidateTokenKind.integer,
      );
      final dupScaled = ExtractedAmountCandidate.create(
        sourceText: dupSrc,
        start: 1,
        end: 4,
        rawText: '234',
        parsedValue: 234.0,
        normalizedValue: 234.0,
        kind: CandidateTokenKind.scaledNumber,
      );
      final ContextScoringResult idFwd = AmountContextScorer.score(
        sourceText: dupSrc,
        candidates: [dupInt, dupScaled],
      );
      final ContextScoringResult idRev = AmountContextScorer.score(
        sourceText: dupSrc,
        candidates: [dupScaled, dupInt],
      );
      expect(idRev, equals(idFwd));
      expect(
        idFwd.rankedCandidates.map((s) => s.candidate.kind).toList(),
        [CandidateTokenKind.integer, CandidateTokenKind.scaledNumber],
      );
      expect(idFwd.rankedCandidates.map((s) => s.rank).toList(), [1, 2]);
    });

    test(
        'A3B-TIE-02: Canonical determinism across remaining intrinsic fields, null vs 0.0, distinct IDs, and neighbor permutation invariance (F-118-01)',
        () {
      // Note: AmountCandidateExtractor.extract() deduplicates/resolves overlaps, so
      // same-span multi-candidate cases test direct AmountContextScorer.score() inputs.

      // 1. Identical in the original 6 fields, differing only in currencySource.
      const String currSrc = '10000';
      final currExplicit = ExtractedAmountCandidate.create(
        sourceText: currSrc,
        start: 0,
        end: 5,
        rawText: '10000',
        parsedValue: 10000.0,
        normalizedValue: 10000.0,
        kind: CandidateTokenKind.integer,
        currencyCode: 'IDR',
        currencySource: ExtractedCurrencySource.explicit,
      );
      final currContextual = ExtractedAmountCandidate.create(
        sourceText: currSrc,
        start: 0,
        end: 5,
        rawText: '10000',
        parsedValue: 10000.0,
        normalizedValue: 10000.0,
        kind: CandidateTokenKind.integer,
        currencyCode: 'IDR',
        currencySource: ExtractedCurrencySource.contextualId,
      );
      final ContextScoringResult currFwd = AmountContextScorer.score(
        sourceText: currSrc,
        candidates: [currExplicit, currContextual],
      );
      final ContextScoringResult currRev = AmountContextScorer.score(
        sourceText: currSrc,
        candidates: [currContextual, currExplicit],
      );
      expect(currRev, equals(currFwd));
      expect(
        currFwd.rankedCandidates
            .map((s) => s.candidate.currencySource)
            .toList(),
        [
          ExtractedCurrencySource.explicit,
          ExtractedCurrencySource.contextualId,
        ],
      );
      expect(
        currFwd.rankedCandidates.map((s) => s.candidateId).toList(),
        ['cand_0_5_integer#1', 'cand_0_5_integer#2'],
      );
      expect(currFwd.rankedCandidates.map((s) => s.rank).toList(), [1, 2]);

      // 2. Identical in the original 6 fields, differing in scale and parsedValue.
      const String scaleSrc = '10000';
      final scaleNone = ExtractedAmountCandidate.create(
        sourceText: scaleSrc,
        start: 0,
        end: 5,
        rawText: '10000',
        parsedValue: 10000.0,
        normalizedValue: 10000.0,
        kind: CandidateTokenKind.scaledNumber,
        scale: CandidateScale.none,
      );
      final scaleRibu = ExtractedAmountCandidate.create(
        sourceText: scaleSrc,
        start: 0,
        end: 5,
        rawText: '10000',
        parsedValue: 10.0,
        normalizedValue: 10000.0,
        kind: CandidateTokenKind.scaledNumber,
        scale: const CandidateScale(
          kind: CandidateScaleKind.ribu,
          multiplier: 1000.0,
          rawScaleText: 'rb',
        ),
      );
      final ContextScoringResult scaleFwd = AmountContextScorer.score(
        sourceText: scaleSrc,
        candidates: [scaleNone, scaleRibu],
      );
      final ContextScoringResult scaleRev = AmountContextScorer.score(
        sourceText: scaleSrc,
        candidates: [scaleRibu, scaleNone],
      );
      expect(scaleRev, equals(scaleFwd));
      expect(
        scaleFwd.rankedCandidates.map((s) => s.candidate.scale.kind).toList(),
        [CandidateScaleKind.ribu, CandidateScaleKind.none],
      );
      expect(
        scaleFwd.rankedCandidates.map((s) => s.candidateId).toList(),
        ['cand_0_5_scaledNumber#1', 'cand_0_5_scaledNumber#2'],
      );
      expect(scaleFwd.rankedCandidates.map((s) => s.rank).toList(), [1, 2]);

      // 3. Same-span invalid diagnostic candidates differing in diagnostic/validity fields.
      const String invSrc = '1..2';
      final invA = ExtractedAmountCandidate.create(
        sourceText: invSrc,
        start: 0,
        end: 4,
        rawText: '1..2',
        kind: CandidateTokenKind.unsupportedNumericToken,
        isValid: false,
        isNegative: false,
        groupingStyle: NumericGroupingStyle.malformed,
        invalidReason: 'Alpha malformed separator',
      );
      final invB = ExtractedAmountCandidate.create(
        sourceText: invSrc,
        start: 0,
        end: 4,
        rawText: '1..2',
        kind: CandidateTokenKind.unsupportedNumericToken,
        isValid: false,
        isNegative: true,
        groupingStyle: NumericGroupingStyle.none,
        invalidReason: 'Beta negative malformed',
      );
      final ContextScoringResult invFwd = AmountContextScorer.score(
        sourceText: invSrc,
        candidates: [invA, invB],
      );
      final ContextScoringResult invRev = AmountContextScorer.score(
        sourceText: invSrc,
        candidates: [invB, invA],
      );
      expect(invRev, equals(invFwd));
      expect(
        invFwd.rankedCandidates.map((s) => s.candidate.invalidReason).toList(),
        ['Alpha malformed separator', 'Beta negative malformed'],
      );
      expect(
          invFwd.rankedCandidates.map((s) => s.priorityTier).toList(), [5, 5]);
      expect(invFwd.rankedCandidates.map((s) => s.rank).toList(), [1, 2]);

      // 4. normalizedValue == null vs 0.0 and neighbor classification invariance across permutations.
      const String neighborNullSrc = '000 @5000';
      final ExtractedAmountCandidate rightUnit =
          AmountCandidateExtractor.extract(neighborNullSrc).last;
      final zeroValid = ExtractedAmountCandidate.create(
        sourceText: neighborNullSrc,
        start: 0,
        end: 3,
        rawText: '000',
        parsedValue: 0.0,
        normalizedValue: 0.0,
        kind: CandidateTokenKind.integer,
        isValid: true,
      );
      final nullInvalid = ExtractedAmountCandidate.create(
        sourceText: neighborNullSrc,
        start: 0,
        end: 3,
        rawText: '000',
        parsedValue: null,
        normalizedValue: null,
        kind: CandidateTokenKind.integer,
        isValid: false,
        invalidReason: 'Zero rejected',
      );
      final List<List<ExtractedAmountCandidate>> permutations = [
        [zeroValid, nullInvalid, rightUnit],
        [nullInvalid, zeroValid, rightUnit],
        [rightUnit, zeroValid, nullInvalid],
        [rightUnit, nullInvalid, zeroValid],
      ];
      final ContextScoringResult neighborCanonical = AmountContextScorer.score(
        sourceText: neighborNullSrc,
        candidates: permutations.first,
      );
      for (final List<ExtractedAmountCandidate> perm in permutations.skip(1)) {
        final ContextScoringResult permRes = AmountContextScorer.score(
          sourceText: neighborNullSrc,
          candidates: perm,
        );
        expect(permRes, equals(neighborCanonical));
      }
      expect(
        neighborCanonical.rankedCandidates
            .map((s) => s.candidate.normalizedValue)
            .toList(),
        [0.0, 5000.0, null],
      );
      expect(
        neighborCanonical.rankedCandidates.map((s) => s.role).toList(),
        [
          CandidateRole.primaryAmount,
          CandidateRole.unitPrice,
          CandidateRole.invalidDiagnostic,
        ],
      );
      expect(
        neighborCanonical.rankedCandidates.map((s) => s.candidateId).toList(),
        ['cand_0_3_integer#2', 'cand_5_9_integer', 'cand_0_3_integer#1'],
      );
      expect(
        neighborCanonical.rankedCandidates.map((s) => s.rank).toList(),
        [1, 2, 3],
      );
    });

    test(
        'A3B-A4LOCK-01: Constructor ambiguity/selection invariant, arithmetic zero, and source spans remain preserved',
        () {
      for (final String src in const [
        'Bayar kopi 25rb',
        'Beli 2 barang total 20rb',
        '3 botol @5000',
        'Bayar 50rb 100rb',
        'Total 20rb total 30rb',
        'Harga 200rb diskon 50rb',
        '200rb - 50rb jadi 150rb',
      ]) {
        final ContextScoringResult res =
            AmountContextScorer.extractAndScore(src);
        expect(res.sourceText, src, reason: src);
        expect(!res.isAmbiguous || res.selectedCandidate == null, isTrue,
            reason: src);
        expect(
          const [0.0, 0.60, 0.85, 1.0].contains(res.confidence),
          isTrue,
          reason: src,
        );
        for (final ScoredAmountCandidate s in res.rankedCandidates) {
          expect(
            src.substring(s.candidate.start, s.candidate.end),
            s.candidate.rawText,
            reason: '$src :: ${s.candidateId}',
          );
        }
      }
    });

    test(
        'A3B-HARDEN-F111-02: Cross-semicolon discount isolation and bare quantity-amount isolation without fabricated relations',
        () {
      // Cross-semicolon: 'Makan 200rb; diskon 50rb' -> no discountBaseAmount relation fabricated.
      const String semiSrc = 'Makan 200rb; diskon 50rb';
      final ContextScoringResult semiRes =
          AmountContextScorer.extractAndScore(semiSrc);
      expect(semiRes.rankedCandidates.length, 2);
      expect(semiRes.rankedCandidates[0].role, CandidateRole.primaryAmount);
      expect(semiRes.rankedCandidates[0].priorityTier, 2);
      expect(semiRes.rankedCandidates[0].eligibleForSelection, isTrue);
      expect(semiRes.rankedCandidates[0].rank, 1);
      expect(semiRes.rankedCandidates[1].role, CandidateRole.discountAmount);
      expect(semiRes.rankedCandidates[1].priorityTier, 4);
      expect(semiRes.rankedCandidates[1].eligibleForSelection, isFalse);
      expect(semiRes.rankedCandidates[1].rank, 2);
      expect(semiRes.selectableMonetaryCandidates.length, 1);
      expect(semiRes.candidateRelations, isEmpty);
      expect(semiRes.selectedCandidate, isNull);
      expect(semiRes.isAmbiguous, isTrue);
      expect(semiRes.conflictKind,
          ScoringConflictKind.discountConfirmationRequired);
      expect(semiRes.recommendedNextAction,
          ScoringNextAction.requestUserManualClarification);

      // Bare quantity + monetary amount without unitPrice cue: 'Beli 2 roti 10000' -> no relation.
      const String bareQtySrc = 'Beli 2 roti 10000';
      final ContextScoringResult bareRes =
          AmountContextScorer.extractAndScore(bareQtySrc);
      expect(bareRes.rankedCandidates.length, 2);
      expect(bareRes.rankedCandidates[0].role, CandidateRole.primaryAmount);
      expect(bareRes.rankedCandidates[0].priorityTier, 2);
      expect(bareRes.rankedCandidates[0].eligibleForSelection, isTrue);
      expect(bareRes.rankedCandidates[0].rank, 1);
      expect(bareRes.rankedCandidates[1].role, CandidateRole.quantity);
      expect(bareRes.rankedCandidates[1].priorityTier, 4);
      expect(bareRes.rankedCandidates[1].eligibleForSelection, isFalse);
      expect(bareRes.rankedCandidates[1].rank, 2);
      expect(
        bareRes.selectableMonetaryCandidates
            .map((s) => s.candidate.rawText)
            .toList(),
        ['10000'],
      );
      expect(bareRes.candidateRelations, isEmpty);
      expect(bareRes.selectedCandidate?.candidate.rawText, '10000');
      expect(bareRes.confidence, 0.85);
      expect(bareRes.recommendedNextAction,
          ScoringNextAction.selectSingleCandidate);
    });
  });

  group(
      'Group H — Conflict Detection, Ambiguity Gate, Selection & Discrete Confidence (Phase 2.3-A4-A)',
      () {
    test(
        'A4A-SEL-01: Clear Tier 1 explicitTotal (1.0), Tier 2 primaryAmount (0.85), and OQ-A4-1 coexistence',
        () {
      // Clear single primaryAmount -> confidence 0.85.
      final ContextScoringResult singlePrimary =
          AmountContextScorer.extractAndScore('Bayar kopi 25rb');
      expect(
          singlePrimary.selectedCandidate?.role, CandidateRole.primaryAmount);
      expect(singlePrimary.selectedCandidate?.candidate.normalizedValue, 25000);
      expect(singlePrimary.isAmbiguous, isFalse);
      expect(singlePrimary.hasConflict, isFalse);
      expect(singlePrimary.conflictKind, ScoringConflictKind.none);
      expect(singlePrimary.confidence, 0.85);
      expect(singlePrimary.recommendedNextAction,
          ScoringNextAction.selectSingleCandidate);
      expect(
        singlePrimary.reasonCodes,
        containsAll(const [
          ScoringReasonCode.resolvedSingleMonetaryCandidate,
          ScoringReasonCode.nextActionSelectSingleCandidate,
        ]),
      );

      // Clear single explicitTotal -> confidence 1.0.
      final ContextScoringResult explicitTotal =
          AmountContextScorer.extractAndScore('Beli 2 barang total 20rb');
      expect(
          explicitTotal.selectedCandidate?.role, CandidateRole.explicitTotal);
      expect(
          explicitTotal.selectedCandidate?.candidate.normalizedValue, 20000.0);
      expect(explicitTotal.isAmbiguous, isFalse);
      expect(explicitTotal.hasConflict, isFalse);
      expect(explicitTotal.confidence, 1.0);
      expect(explicitTotal.recommendedNextAction,
          ScoringNextAction.selectSingleCandidate);

      // OQ-A4-1: 2 botol @5000 total 10000 selects 10000 via explicit cue while retaining unitPriceQuantity.
      final ContextScoringResult oqA41 =
          AmountContextScorer.extractAndScore('2 botol @5000 total 10000');
      expect(oqA41.selectedCandidate?.role, CandidateRole.explicitTotal);
      expect(oqA41.selectedCandidate?.candidate.normalizedValue, 10000.0);
      expect(oqA41.isAmbiguous, isFalse);
      expect(oqA41.hasConflict, isFalse);
      expect(oqA41.confidence, 1.0);
      expect(
          oqA41.recommendedNextAction, ScoringNextAction.selectSingleCandidate);
      expect(oqA41.candidateRelations.single.kind,
          CandidateRelationKind.unitPriceQuantity);
      expect(
        oqA41.reasonCodes,
        containsAll(const [
          ScoringReasonCode.resolvedExplicitTotalOverUnitPrice,
          ScoringReasonCode.nextActionSelectSingleCandidate,
        ]),
      );
    });

    test(
        'A4A-UNIT-01: Unit price target (0.60), qty > 1000 guard, and multi-item unit price ambiguity',
        () {
      // Single clean unitPrice + quantity <= 1000 -> unitPrice selected without multiplying.
      final ContextScoringResult unitClean =
          AmountContextScorer.extractAndScore('2 botol @5000');
      expect(unitClean.selectedCandidate?.role, CandidateRole.unitPrice);
      expect(unitClean.selectedCandidate?.candidate.normalizedValue, 5000.0);
      expect(unitClean.isAmbiguous, isFalse);
      expect(unitClean.hasConflict, isTrue);
      expect(
          unitClean.conflictKind, ScoringConflictKind.unitMultiplierRequired);
      expect(unitClean.confidence, 0.60);
      expect(unitClean.recommendedNextAction,
          ScoringNextAction.resolveUnitMultiplicationInPhase24);
      expect(
        unitClean.reasonCodes,
        containsAll(const [
          ScoringReasonCode.resolvedUnitPriceTargetForMultiplication,
          ScoringReasonCode.nextActionResolveUnitMultiplicationInPhase24,
        ]),
      );

      // Quantity == 1000 boundary stays valid unitPrice (<= 1000).
      final ContextScoringResult qtyBoundaryOk =
          AmountContextScorer.extractAndScore('Beli 1000 stiker @ 500');
      expect(qtyBoundaryOk.selectedCandidate?.role, CandidateRole.unitPrice);
      expect(qtyBoundaryOk.selectedCandidate?.candidate.normalizedValue, 500.0);
      expect(qtyBoundaryOk.isAmbiguous, isFalse);
      expect(qtyBoundaryOk.conflictKind,
          ScoringConflictKind.unitMultiplierRequired);
      expect(qtyBoundaryOk.confidence, 0.60);
      expect(qtyBoundaryOk.recommendedNextAction,
          ScoringNextAction.resolveUnitMultiplicationInPhase24);

      // Quantity > 1000 -> ambiguous, selectedCandidate = null, confidence = 0.0.
      final ContextScoringResult qtyOver =
          AmountContextScorer.extractAndScore('Beli 1001 stiker @ 500');
      expect(qtyOver.selectedCandidate, isNull);
      expect(qtyOver.isAmbiguous, isTrue);
      expect(qtyOver.hasConflict, isTrue);
      expect(
          qtyOver.conflictKind, ScoringConflictKind.unitMultiplierQtyExceeded);
      expect(qtyOver.confidence, 0.0);
      expect(qtyOver.recommendedNextAction,
          ScoringNextAction.requestUserManualClarification);
      expect(qtyOver.reasonCodes,
          contains(ScoringReasonCode.conflictUnitMultiplierQtyExceeded));

      // Unpaired unitPrice without a quantity candidate requires manual clarification.
      final ContextScoringResult unpairedUnit =
          AmountContextScorer.extractAndScore('10元/个');
      expect(
          unpairedUnit.rankedCandidates.single.role, CandidateRole.unitPrice);
      expect(unpairedUnit.candidateRelations, isEmpty);
      expect(unpairedUnit.selectedCandidate, isNull);
      expect(unpairedUnit.isAmbiguous, isTrue);
      expect(unpairedUnit.hasConflict, isTrue);
      expect(unpairedUnit.conflictKind,
          ScoringConflictKind.unitMultiplierRequired);
      expect(unpairedUnit.confidence, 0.0);
      expect(unpairedUnit.recommendedNextAction,
          ScoringNextAction.requestUserManualClarification);

      // Two separate unitPrices -> ambiguous multi-item unit prices.
      final ContextScoringResult multiUnit =
          AmountContextScorer.extractAndScore('2 botol @5000 dan 3 roti @2000');
      expect(multiUnit.selectedCandidate, isNull);
      expect(multiUnit.isAmbiguous, isTrue);
      expect(multiUnit.hasConflict, isTrue);
      expect(
          multiUnit.conflictKind, ScoringConflictKind.multiNominalAlternative);
      expect(multiUnit.confidence, 0.0);
      expect(multiUnit.recommendedNextAction,
          ScoringNextAction.requestUserManualClarification);
      expect(multiUnit.reasonCodes,
          contains(ScoringReasonCode.ambiguousMultiItemUnitPrices));
    });

    test(
        'A4A-DISC-01: D1, D2, D4 (OQ-A4-2), and standalone percentage remain null & ambiguous without arithmetic',
        () {
      // D1 & D2 -> discountConfirmationRequired + resolveDiscountInPhase24.
      for (final String dExpr in const [
        'Harga 200rb diskon 50rb',
        'Diskon 50rb dari 200rb',
      ]) {
        final ContextScoringResult res =
            AmountContextScorer.extractAndScore(dExpr);
        expect(res.selectedCandidate, isNull, reason: dExpr);
        expect(res.isAmbiguous, isTrue, reason: dExpr);
        expect(res.hasConflict, isTrue, reason: dExpr);
        expect(
            res.conflictKind, ScoringConflictKind.discountConfirmationRequired,
            reason: dExpr);
        expect(res.confidence, 0.0, reason: dExpr);
        expect(res.recommendedNextAction,
            ScoringNextAction.resolveDiscountInPhase24,
            reason: dExpr);
        expect(
          res.reasonCodes,
          containsAll(const [
            ScoringReasonCode.conflictDiscountConfirmationRequired,
            ScoringReasonCode.nextActionResolveDiscountInPhase24,
          ]),
          reason: dExpr,
        );
      }

      // D4 (OQ-A4-2) -> discountConfirmationRequired + requestUserManualClarification.
      final ContextScoringResult d4 =
          AmountContextScorer.extractAndScore('Beli baju 200rb diskon 20%');
      expect(d4.selectedCandidate, isNull);
      expect(d4.isAmbiguous, isTrue);
      expect(d4.hasConflict, isTrue);
      expect(d4.conflictKind, ScoringConflictKind.discountConfirmationRequired);
      expect(d4.confidence, 0.0);
      expect(d4.recommendedNextAction,
          ScoringNextAction.requestUserManualClarification);
      expect(
        d4.reasonCodes,
        containsAll(const [
          ScoringReasonCode.conflictDiscountConfirmationRequired,
          ScoringReasonCode.nextActionRequestUserManualClarification,
        ]),
      );

      // Standalone discountAmount without base -> discountConfirmationRequired + manual clarification.
      final ContextScoringResult discOnly =
          AmountContextScorer.extractAndScore('Diskon 50rb');
      expect(
          discOnly.rankedCandidates.single.role, CandidateRole.discountAmount);
      expect(discOnly.selectedCandidate, isNull);
      expect(discOnly.isAmbiguous, isTrue);
      expect(discOnly.hasConflict, isTrue);
      expect(discOnly.conflictKind,
          ScoringConflictKind.discountConfirmationRequired);
      expect(discOnly.confidence, 0.0);
      expect(discOnly.recommendedNextAction,
          ScoringNextAction.requestUserManualClarification);

      // Standalone percentage without monetary base -> percentageDiscountUnsupported.
      final ContextScoringResult pctOnly =
          AmountContextScorer.extractAndScore('Diskon 20%');
      expect(pctOnly.selectedCandidate, isNull);
      expect(pctOnly.isAmbiguous, isTrue);
      expect(pctOnly.hasConflict, isTrue);
      expect(pctOnly.conflictKind,
          ScoringConflictKind.percentageDiscountUnsupported);
      expect(pctOnly.confidence, 0.0);
      expect(pctOnly.recommendedNextAction,
          ScoringNextAction.requestUserManualClarification);
      expect(pctOnly.reasonCodes,
          contains(ScoringReasonCode.conflictPercentageDiscountWithoutBase));
    });

    test(
        'A4A-CONF-01: Binary minus, same-tier ties, alternatives, OQ-1 vs B3, cross-currency, and invalid gates (incl. F-118-02)',
        () {
      // Binary minus & stated result (OQ-A3-2) -> binaryMinusAmbiguous without math.
      for (final String minusSrc in const [
        '200rb - 50rb jadi 150rb',
        '200rb - 50rb',
        '300-350rb',
        '200rb kurang 50rb',
        '٢٠٠ - ٥٠ الباقي ١٥٠',
      ]) {
        final ContextScoringResult r =
            AmountContextScorer.extractAndScore(minusSrc);
        expect(r.selectedCandidate, isNull, reason: minusSrc);
        expect(r.isAmbiguous, isTrue, reason: minusSrc);
        expect(r.hasConflict, isTrue, reason: minusSrc);
        expect(r.conflictKind, ScoringConflictKind.binaryMinusAmbiguous,
            reason: minusSrc);
        expect(r.confidence, 0.0, reason: minusSrc);
        expect(r.recommendedNextAction,
            ScoringNextAction.requestUserManualClarification,
            reason: minusSrc);
        expect(r.reasonCodes, contains(ScoringReasonCode.conflictBinaryMinus),
            reason: minusSrc);
      }

      // Same-tier ties (Tier 2 and Tier 1) -> never auto-pick largest or rightmost.
      for (final String tieSrc in const [
        'Bayar 50000 100000',
        'Kopi 25000 dan bayar 50000',
        'Total 20rb total 30rb',
      ]) {
        final ContextScoringResult r =
            AmountContextScorer.extractAndScore(tieSrc);
        expect(r.selectedCandidate, isNull, reason: tieSrc);
        expect(r.isAmbiguous, isTrue, reason: tieSrc);
        expect(r.hasConflict, isTrue, reason: tieSrc);
        expect(r.conflictKind, ScoringConflictKind.multiNominalAlternative,
            reason: tieSrc);
        expect(r.confidence, 0.0, reason: tieSrc);
        expect(r.recommendedNextAction,
            ScoringNextAction.requestUserCandidateChoice,
            reason: tieSrc);
        expect(r.reasonCodes, contains(ScoringReasonCode.ambiguousTopTierTie),
            reason: tieSrc);
      }

      // Alternative connector -> multiNominalAlternative + ambiguousAlternativeCandidates.
      final ContextScoringResult alt =
          AmountContextScorer.extractAndScore('Bayar 50rb atau 100rb');
      expect(alt.selectedCandidate, isNull);
      expect(alt.isAmbiguous, isTrue);
      expect(alt.conflictKind, ScoringConflictKind.multiNominalAlternative);
      expect(alt.confidence, 0.0);
      expect(alt.recommendedNextAction,
          ScoringNextAction.requestUserCandidateChoice);
      expect(alt.reasonCodes,
          contains(ScoringReasonCode.ambiguousAlternativeCandidates));

      // OQ-1 multi-quantity shared price vs B3 multi-quantity with explicit total.
      final ContextScoringResult oq1 =
          AmountContextScorer.extractAndScore('Beli 2 roti dan 3 susu 10000');
      expect(oq1.selectedCandidate, isNull);
      expect(oq1.isAmbiguous, isTrue);
      expect(oq1.conflictKind, ScoringConflictKind.multiQuantitySharedPrice);
      expect(oq1.confidence, 0.0);
      expect(oq1.recommendedNextAction,
          ScoringNextAction.requestUserManualClarification);
      expect(oq1.reasonCodes,
          contains(ScoringReasonCode.conflictMultiQuantitySharedPrice));

      final ContextScoringResult b3 = AmountContextScorer.extractAndScore(
          'Beli 2 roti dan 3 susu total 30rb');
      expect(b3.selectedCandidate?.role, CandidateRole.explicitTotal);
      expect(b3.selectedCandidate?.candidate.normalizedValue, 30000.0);
      expect(b3.isAmbiguous, isFalse);
      expect(b3.confidence, 1.0);
      expect(b3.recommendedNextAction, ScoringNextAction.selectSingleCandidate);

      // Cross-currency conflicts -> zero FX conversion.
      for (final String cc in const [
        'US\$20 atau S\$15',
        'USD 20 atau 300rb',
        '☕ Buy 2 @ \$5 + 30万円',
      ]) {
        final ContextScoringResult r = AmountContextScorer.extractAndScore(cc);
        expect(r.selectedCandidate, isNull, reason: cc);
        expect(r.isAmbiguous, isTrue, reason: cc);
        expect(r.hasConflict, isTrue, reason: cc);
        expect(r.conflictKind, ScoringConflictKind.crossCurrencyConflict,
            reason: cc);
        expect(r.confidence, 0.0, reason: cc);
        expect(r.recommendedNextAction,
            ScoringNextAction.requestUserCandidateChoice,
            reason: cc);
        expect(r.reasonCodes, contains(ScoringReasonCode.conflictCrossCurrency),
            reason: cc);
      }

      // Invalid in monetary slot -> ambiguous clarification.
      final ContextScoringResult invSlot =
          AmountContextScorer.extractAndScore('Harga 20rb atau 12..50');
      expect(invSlot.selectedCandidate, isNull);
      expect(invSlot.isAmbiguous, isTrue);
      expect(invSlot.hasConflict, isTrue);
      expect(invSlot.conflictKind, ScoringConflictKind.invalidCandidatePresent);
      expect(invSlot.confidence, 0.0);
      expect(invSlot.recommendedNextAction,
          ScoringNextAction.requestUserManualClarification);

      // F-118-02: Non-eligible descriptor + invalid token -> invalidCandidatePresent + ambiguous.
      final ContextScoringResult f11802 =
          AmountContextScorer.extractAndScore('kamar 4 error -10');
      expect(f11802.selectableMonetaryCandidates, isEmpty);
      expect(f11802.selectedCandidate, isNull);
      expect(f11802.isAmbiguous, isTrue);
      expect(f11802.hasConflict, isTrue);
      expect(f11802.conflictKind, ScoringConflictKind.invalidCandidatePresent);
      expect(f11802.confidence, 0.0);
      expect(f11802.recommendedNextAction,
          ScoringNextAction.requestUserManualClarification);

      // F6: Isolated non-monetary invalid alongside clean explicitTotal -> selects total with diagnostic conflict flag.
      final ContextScoringResult f6 = AmountContextScorer.extractAndScore(
          'kamar 4 beli 2 barang 50000 total 75000 error -999');
      expect(f6.selectedCandidate?.role, CandidateRole.explicitTotal);
      expect(f6.selectedCandidate?.candidate.normalizedValue, 75000.0);
      expect(f6.isAmbiguous, isFalse);
      expect(f6.hasConflict, isTrue);
      expect(f6.conflictKind, ScoringConflictKind.invalidCandidatePresent);
      expect(f6.confidence, 1.0);
      expect(f6.recommendedNextAction, ScoringNextAction.selectSingleCandidate);
      expect(
          f6.reasonCodes, contains(ScoringReasonCode.invalidCandidateExcluded));

      // All-valid non-eligible candidates (descriptor/quantity only, no invalid) -> deferred non-selectable.
      for (final String nonSelSrc in const ['Total kamar 4', '3 botol']) {
        final ContextScoringResult r =
            AmountContextScorer.extractAndScore(nonSelSrc);
        expect(r.selectableMonetaryCandidates, isEmpty, reason: nonSelSrc);
        expect(r.selectedCandidate, isNull, reason: nonSelSrc);
        expect(r.isAmbiguous, isTrue, reason: nonSelSrc);
        expect(r.hasConflict, isFalse, reason: nonSelSrc);
        expect(r.conflictKind, ScoringConflictKind.none, reason: nonSelSrc);
        expect(r.confidence, 0.0, reason: nonSelSrc);
        expect(
          r.recommendedNextAction,
          ScoringNextAction.requestUserManualClarification,
          reason: nonSelSrc,
        );
        expect(
          r.reasonCodes,
          contains(ScoringReasonCode.resolutionDeferredNoSelectableCandidate),
          reason: nonSelSrc,
        );
      }

      // Alternative connector overrides total coexistence ('2 botol @5000 total 10000 atau 12000').
      final ContextScoringResult unitTotalAlt =
          AmountContextScorer.extractAndScore(
              '2 botol @5000 total 10000 atau 12000');
      expect(unitTotalAlt.selectedCandidate, isNull);
      expect(unitTotalAlt.isAmbiguous, isTrue);
      expect(unitTotalAlt.conflictKind,
          ScoringConflictKind.multiNominalAlternative);
      expect(unitTotalAlt.confidence, 0.0);
      expect(unitTotalAlt.recommendedNextAction,
          ScoringNextAction.requestUserCandidateChoice);

      // Empty/non-monetary, invalid-only, and overlapping spans preserve A1/A4 safety invariants.
      final ContextScoringResult noteOnly = AmountContextScorer.score(
        sourceText: 'Catatan tanpa angka',
        candidates: const <ExtractedAmountCandidate>[],
      );
      expect(noteOnly.selectedCandidate, isNull);
      expect(noteOnly.isAmbiguous, isFalse);
      expect(noteOnly.confidence, 0.0);
      expect(noteOnly.recommendedNextAction,
          ScoringNextAction.treatAsNonMonetaryNote);
      expect(noteOnly.reasonCodes, [ScoringReasonCode.noCandidatesProvided]);

      final ContextScoringResult invalidOnly =
          AmountContextScorer.extractAndScore('-50000');
      expect(invalidOnly.selectedCandidate, isNull);
      expect(invalidOnly.isAmbiguous, isTrue);
      expect(invalidOnly.conflictKind, ScoringConflictKind.noValidCandidate);
      expect(invalidOnly.confidence, 0.0);
      expect(invalidOnly.recommendedNextAction,
          ScoringNextAction.requestUserManualClarification);

      const String ovSrc = '12345';
      final ContextScoringResult overlapRes = AmountContextScorer.score(
        sourceText: ovSrc,
        candidates: [
          ExtractedAmountCandidate.create(
            sourceText: ovSrc,
            start: 0,
            end: 5,
            rawText: '12345',
            parsedValue: 12345.0,
            normalizedValue: 12345.0,
            kind: CandidateTokenKind.integer,
          ),
          ExtractedAmountCandidate.create(
            sourceText: ovSrc,
            start: 1,
            end: 3,
            rawText: '23',
            parsedValue: 23.0,
            normalizedValue: 23.0,
            kind: CandidateTokenKind.integer,
          ),
        ],
      );
      expect(overlapRes.selectedCandidate, isNull);
      expect(overlapRes.isAmbiguous, isTrue);
      expect(overlapRes.conflictKind,
          ScoringConflictKind.overlappingCandidateSpans);
      expect(overlapRes.confidence, 0.0);
      expect(overlapRes.recommendedNextAction,
          ScoringNextAction.requestUserManualClarification);
    });
  });

  group(
      'Group I — A4-B Multilingual Matrix & Adversarial Hardening (Phase 2.3-A4-B)',
      () {
    test(
        'A4B-ML-01: Six-language selection, unit-price, discount, minus, and alternative parity (ID, MS, EN, JA, ZH, AR)',
        () {
      // Indonesian (ID): matrix A3, B2, B5
      final ContextScoringResult idSalary =
          AmountContextScorer.extractAndScore('Transfer gaji masuk 5000000');
      expect(idSalary.selectedCandidate?.role, CandidateRole.primaryAmount);
      expect(idSalary.selectedCandidate?.candidate.normalizedValue, 5000000.0);
      expect(idSalary.isAmbiguous, isFalse);
      expect(idSalary.confidence, 0.85);
      expect(idSalary.recommendedNextAction,
          ScoringNextAction.selectSingleCandidate);

      final ContextScoringResult idQtyBread =
          AmountContextScorer.extractAndScore('Beli 2 roti harga 20rb');
      expect(idQtyBread.rankedCandidates.map((s) => s.role).toList(),
          [CandidateRole.primaryAmount, CandidateRole.quantity]);
      expect(idQtyBread.selectedCandidate?.candidate.normalizedValue, 20000.0);
      expect(idQtyBread.selectedCandidate?.candidate.currencyCode, 'IDR');
      expect(idQtyBread.confidence, 0.85);

      final ContextScoringResult idDesc = AmountContextScorer.extractAndScore(
          'Beli kamar 4 size 38 bayar 250rb');
      expect(idDesc.selectedCandidate?.candidate.normalizedValue, 250000.0);
      expect(idDesc.isAmbiguous, isFalse);
      expect(idDesc.confidence, 0.85);

      // Malay (MS)
      final ContextScoringResult msBill = AmountContextScorer.extractAndScore(
        'Bayaran bil 30 MYR',
        languageHint: QuickCaptureLanguage.ms,
      );
      expect(msBill.selectedCandidate?.role, CandidateRole.primaryAmount);
      expect(msBill.selectedCandidate?.candidate.currencyCode, 'MYR');
      expect(msBill.selectedCandidate?.candidate.normalizedValue, 30.0);
      expect(msBill.confidence, 0.85);

      final ContextScoringResult msTotal =
          AmountContextScorer.extractAndScore('Sejumlah 80 MYR');
      expect(msTotal.selectedCandidate?.role, CandidateRole.explicitTotal);
      expect(msTotal.selectedCandidate?.candidate.currencyCode, 'MYR');
      expect(msTotal.confidence, 1.0);

      final ContextScoringResult msDisc =
          AmountContextScorer.extractAndScore('Harga 200 MYR diskaun 50 MYR');
      expect(msDisc.selectedCandidate, isNull);
      expect(msDisc.isAmbiguous, isTrue);
      expect(msDisc.conflictKind,
          ScoringConflictKind.discountConfirmationRequired);
      expect(msDisc.recommendedNextAction,
          ScoringNextAction.resolveDiscountInPhase24);
      expect(msDisc.confidence, 0.0);

      final ContextScoringResult msAlt =
          AmountContextScorer.extractAndScore('20 MYR atau 30 MYR');
      expect(msAlt.selectedCandidate, isNull);
      expect(msAlt.isAmbiguous, isTrue);
      expect(msAlt.conflictKind, ScoringConflictKind.multiNominalAlternative);
      expect(msAlt.recommendedNextAction,
          ScoringNextAction.requestUserCandidateChoice);

      // English (EN)
      final ContextScoringResult enSpent = AmountContextScorer.extractAndScore(
        'Spent 25 USD on lunch',
        languageHint: QuickCaptureLanguage.en,
      );
      expect(enSpent.selectedCandidate?.candidate.currencyCode, 'USD');
      expect(enSpent.selectedCandidate?.candidate.normalizedValue, 25.0);
      expect(enSpent.confidence, 0.85);

      final ContextScoringResult enUnit =
          AmountContextScorer.extractAndScore('2 bottles @ 5 USD');
      expect(enUnit.selectedCandidate?.role, CandidateRole.unitPrice);
      expect(enUnit.selectedCandidate?.candidate.currencyCode, 'USD');
      expect(enUnit.selectedCandidate?.candidate.normalizedValue, 5.0);
      expect(enUnit.confidence, 0.60);
      expect(enUnit.recommendedNextAction,
          ScoringNextAction.resolveUnitMultiplicationInPhase24);

      final ContextScoringResult enOqA41 =
          AmountContextScorer.extractAndScore('3 items @ 10 USD total 30 USD');
      expect(enOqA41.selectedCandidate?.role, CandidateRole.explicitTotal);
      expect(enOqA41.selectedCandidate?.candidate.normalizedValue, 30.0);
      expect(enOqA41.confidence, 1.0);
      expect(enOqA41.candidateRelations.single.kind,
          CandidateRelationKind.unitPriceQuantity);

      final ContextScoringResult enDiscD1 =
          AmountContextScorer.extractAndScore('Price 200 USD discount 50 USD');
      expect(enDiscD1.selectedCandidate, isNull);
      expect(enDiscD1.conflictKind,
          ScoringConflictKind.discountConfirmationRequired);
      expect(enDiscD1.recommendedNextAction,
          ScoringNextAction.resolveDiscountInPhase24);

      final ContextScoringResult enDiscD4 =
          AmountContextScorer.extractAndScore('Price 200 USD discount 20%');
      expect(enDiscD4.selectedCandidate, isNull);
      expect(enDiscD4.conflictKind,
          ScoringConflictKind.discountConfirmationRequired);
      expect(enDiscD4.candidateRelations.single.kind,
          CandidateRelationKind.discountBasePercentage);
      expect(enDiscD4.recommendedNextAction,
          ScoringNextAction.requestUserManualClarification);

      // Japanese (JA): fullwidth numerals, emoji surrogates, JPY
      final ContextScoringResult jaLunch = AmountContextScorer.extractAndScore(
        'ランチを払った 1200円',
        languageHint: QuickCaptureLanguage.ja,
      );
      expect(jaLunch.selectedCandidate?.candidate.currencyCode, 'JPY');
      expect(jaLunch.selectedCandidate?.candidate.normalizedValue, 1200.0);
      expect(jaLunch.confidence, 0.85);

      final ContextScoringResult jaTotal =
          AmountContextScorer.extractAndScore('合計は1000円');
      expect(jaTotal.selectedCandidate?.role, CandidateRole.explicitTotal);
      expect(jaTotal.confidence, 1.0);

      final ContextScoringResult jaSalary =
          AmountContextScorer.extractAndScore('給料30万円');
      expect(jaSalary.selectedCandidate?.candidate.currencyCode, 'JPY');
      expect(jaSalary.selectedCandidate?.candidate.normalizedValue, 300000.0);
      expect(jaSalary.confidence, 0.85);

      final ContextScoringResult jaUnitFull =
          AmountContextScorer.extractAndScore('３個 単価 ５００円');
      expect(jaUnitFull.selectedCandidate?.role, CandidateRole.unitPrice);
      expect(jaUnitFull.selectedCandidate?.candidate.currencyCode, 'JPY');
      expect(jaUnitFull.selectedCandidate?.candidate.normalizedValue, 500.0);
      expect(jaUnitFull.confidence, 0.60);
      expect(jaUnitFull.recommendedNextAction,
          ScoringNextAction.resolveUnitMultiplicationInPhase24);

      final ContextScoringResult jaDisc =
          AmountContextScorer.extractAndScore('😀１，０００円 割引 ２００円😀');
      expect(jaDisc.selectedCandidate, isNull);
      expect(jaDisc.isAmbiguous, isTrue);
      expect(jaDisc.conflictKind,
          ScoringConflictKind.discountConfirmationRequired);
      expect(jaDisc.recommendedNextAction,
          ScoringNextAction.resolveDiscountInPhase24);
      expect(jaDisc.rankedCandidates[0].candidate.rawText, '１，０００円');
      expect(jaDisc.rankedCandidates[1].candidate.rawText, '２００円');

      final ContextScoringResult jaAlt =
          AmountContextScorer.extractAndScore('200円 または 300円');
      expect(jaAlt.selectedCandidate, isNull);
      expect(jaAlt.conflictKind, ScoringConflictKind.multiNominalAlternative);
      expect(jaAlt.recommendedNextAction,
          ScoringNextAction.requestUserCandidateChoice);

      // Simplified Chinese (ZH): B3 contextual `元` resolves reliable Chinese wording to CNY,
      // while `3亿元` keeps large-number non-currency interpretation (null).
      final ContextScoringResult zhSpent = AmountContextScorer.extractAndScore(
        '今天午饭花了 35元',
        languageHint: QuickCaptureLanguage.zh,
      );
      expect(zhSpent.selectedCandidate?.candidate.currencyCode, 'CNY');
      expect(zhSpent.selectedCandidate?.candidate.normalizedValue, 35.0);
      expect(zhSpent.confidence, 0.85);

      final ContextScoringResult zhTotal =
          AmountContextScorer.extractAndScore('一共 500元');
      expect(zhTotal.selectedCandidate?.role, CandidateRole.explicitTotal);
      expect(zhTotal.selectedCandidate?.candidate.currencyCode, 'CNY');
      expect(zhTotal.confidence, 1.0);

      final ContextScoringResult zhYi =
          AmountContextScorer.extractAndScore('3亿元');
      expect(zhYi.selectedCandidate?.candidate.currencyCode, isNull);
      expect(zhYi.selectedCandidate?.candidate.normalizedValue, 300000000.0);
      expect(zhYi.confidence, 0.85);

      final ContextScoringResult zhUnit =
          AmountContextScorer.extractAndScore('2个 每个 10元');
      expect(zhUnit.selectedCandidate?.role, CandidateRole.unitPrice);
      expect(zhUnit.selectedCandidate?.candidate.normalizedValue, 10.0);
      expect(zhUnit.confidence, 0.60);
      expect(zhUnit.recommendedNextAction,
          ScoringNextAction.resolveUnitMultiplicationInPhase24);

      final ContextScoringResult zhDisc =
          AmountContextScorer.extractAndScore('200元 折扣 50元');
      expect(zhDisc.selectedCandidate, isNull);
      expect(zhDisc.conflictKind,
          ScoringConflictKind.discountConfirmationRequired);
      expect(zhDisc.recommendedNextAction,
          ScoringNextAction.resolveDiscountInPhase24);

      final ContextScoringResult zhAlt =
          AmountContextScorer.extractAndScore('200元 或者 300元');
      expect(zhAlt.selectedCandidate, isNull);
      expect(zhAlt.conflictKind, ScoringConflictKind.multiNominalAlternative);
      expect(zhAlt.recommendedNextAction,
          ScoringNextAction.requestUserCandidateChoice);

      // Arabic (AR): RTL, harakat, Arabic-Indic & Eastern Arabic-Indic digits
      final ContextScoringResult arSpent = AmountContextScorer.extractAndScore(
        'دفعت ٢٠ ريالًا',
        languageHint: QuickCaptureLanguage.ar,
      );
      expect(arSpent.selectedCandidate?.candidate.currencyCode, 'SAR');
      expect(arSpent.selectedCandidate?.candidate.normalizedValue, 20.0);
      expect(arSpent.confidence, 0.85);

      final ContextScoringResult arTotal =
          AmountContextScorer.extractAndScore('المجموع ۲۵۰۰۰ ريال');
      expect(arTotal.selectedCandidate?.role, CandidateRole.explicitTotal);
      expect(arTotal.selectedCandidate?.candidate.currencyCode, 'SAR');
      expect(arTotal.selectedCandidate?.candidate.normalizedValue, 25000.0);
      expect(arTotal.confidence, 1.0);

      final ContextScoringResult arUnit =
          AmountContextScorer.extractAndScore('شراء ٣ تذاكر لكل واحدة ٥٠ ريال');
      expect(arUnit.selectedCandidate?.role, CandidateRole.unitPrice);
      expect(arUnit.selectedCandidate?.candidate.normalizedValue, 50.0);
      expect(arUnit.confidence, 0.60);
      expect(arUnit.recommendedNextAction,
          ScoringNextAction.resolveUnitMultiplicationInPhase24);

      final ContextScoringResult arDisc =
          AmountContextScorer.extractAndScore('السعر ٢٠٠ ريال خصم ٥٠ ريال');
      expect(arDisc.selectedCandidate, isNull);
      expect(arDisc.conflictKind,
          ScoringConflictKind.discountConfirmationRequired);
      expect(arDisc.recommendedNextAction,
          ScoringNextAction.resolveDiscountInPhase24);

      final ContextScoringResult arAlt =
          AmountContextScorer.extractAndScore('٢٠ ريال أو ٣٠ ريال');
      expect(arAlt.selectedCandidate, isNull);
      expect(arAlt.conflictKind, ScoringConflictKind.multiNominalAlternative);
      expect(arAlt.recommendedNextAction,
          ScoringNextAction.requestUserCandidateChoice);

      const String arMixedRtl = '☕ \u200Fأنفقت ٢٠ ريالًا + １，０００円';
      final ContextScoringResult arMixedRes =
          AmountContextScorer.extractAndScore(arMixedRtl);
      expect(arMixedRes.selectedCandidate, isNull);
      expect(arMixedRes.isAmbiguous, isTrue);
      expect(
          arMixedRes.conflictKind, ScoringConflictKind.crossCurrencyConflict);
      expect(arMixedRes.confidence, 0.0);
      expect(
        arMixedRes.rankedCandidates
            .map((s) => s.candidate.currencyCode)
            .toList(),
        ['SAR', 'JPY'],
      );
      for (final ScoredAmountCandidate s in arMixedRes.rankedCandidates) {
        expect(
          arMixedRtl.substring(s.candidate.start, s.candidate.end),
          s.candidate.rawText,
        );
      }
    });

    test(
        'A4B-ADV-01: Adversarial scenarios (1-12) covering currencies, nested discount/minus, boundaries, ties, and invalids',
        () {
      // 1 & 2. Conflicting currencies + mixed symbols vs currency codes (zero FX).
      for (final String cc in const [
        'USD 20 atau 300rb',
        '2 USD dan 3 JPY',
        'Bayar 100 EUR dan diskon 20rb',
        'S\$20 + USD 20',
        '\$10 dan JPY 1000',
      ]) {
        final ContextScoringResult r = AmountContextScorer.extractAndScore(cc);
        expect(r.selectedCandidate, isNull, reason: cc);
        expect(r.isAmbiguous, isTrue, reason: cc);
        expect(r.hasConflict, isTrue, reason: cc);
        expect(r.conflictKind, ScoringConflictKind.crossCurrencyConflict,
            reason: cc);
        expect(r.confidence, 0.0, reason: cc);
        expect(r.recommendedNextAction,
            ScoringNextAction.requestUserCandidateChoice,
            reason: cc);
      }

      // Same-currency mixed symbol + code ('RM 50 atau MYR 80') must NOT trigger false crossCurrencyConflict.
      final ContextScoringResult sameMyr =
          AmountContextScorer.extractAndScore('RM 50 atau MYR 80');
      expect(sameMyr.selectedCandidate, isNull);
      expect(sameMyr.isAmbiguous, isTrue);
      expect(sameMyr.conflictKind, ScoringConflictKind.multiNominalAlternative);
      expect(
        sameMyr.segmentFeatureFlags,
        isNot(contains(ContextFeatureFlag.crossCurrencyConflictCue)),
      );

      // 3. Nested discount and binary-minus interactions remain ambiguous with zero subtraction.
      for (final String nested in const [
        'Harga 200rb diskon 50rb - 10rb',
        '200rb - 50rb diskon 20rb',
      ]) {
        final ContextScoringResult r =
            AmountContextScorer.extractAndScore(nested);
        expect(r.selectedCandidate, isNull, reason: nested);
        expect(r.isAmbiguous, isTrue, reason: nested);
        expect(r.hasConflict, isTrue, reason: nested);
        expect(r.confidence, 0.0, reason: nested);
        expect(
          r.rankedCandidates.every(
            (s) =>
                s.candidate.normalizedValue != 140000.0 &&
                s.candidate.normalizedValue != 150000.0 &&
                s.candidate.normalizedValue != 130000.0,
          ),
          isTrue,
          reason: nested,
        );
      }

      // 4. D1/D2/D4 boundaries + unpaired cross-semicolon & standalone discount.
      final ContextScoringResult d2Pct =
          AmountContextScorer.extractAndScore('Diskon 20% dari 200rb');
      expect(d2Pct.selectedCandidate, isNull);
      expect(d2Pct.isAmbiguous, isTrue);
      expect(
          d2Pct.conflictKind, ScoringConflictKind.discountConfirmationRequired);
      expect(d2Pct.recommendedNextAction,
          ScoringNextAction.requestUserManualClarification);

      // 5. OQ-A4-1 explicit total vs unitPrice variants (cue-based without multiplication check).
      final ContextScoringResult oqTotalVariant =
          AmountContextScorer.extractAndScore('2 botol @5000 total 15000');
      expect(
          oqTotalVariant.selectedCandidate?.role, CandidateRole.explicitTotal);
      expect(
          oqTotalVariant.selectedCandidate?.candidate.normalizedValue, 15000.0);
      expect(oqTotalVariant.confidence, 1.0);
      expect(oqTotalVariant.candidateRelations.single.kind,
          CandidateRelationKind.unitPriceQuantity);
      expect(oqTotalVariant.reasonCodes,
          contains(ScoringReasonCode.resolvedExplicitTotalOverUnitPrice));

      // 6 & 7. Quantity 1000 vs 1001 boundary (including 1001 coexisting with total).
      final ContextScoringResult qty1000 =
          AmountContextScorer.extractAndScore('Beli 1000 stiker @ 500');
      expect(qty1000.selectedCandidate?.role, CandidateRole.unitPrice);
      expect(qty1000.confidence, 0.60);
      expect(qty1000.conflictKind, ScoringConflictKind.unitMultiplierRequired);

      final ContextScoringResult qty1001WithTotal =
          AmountContextScorer.extractAndScore(
              'Beli 1001 stiker @ 500 total 500500');
      expect(qty1001WithTotal.selectedCandidate, isNull);
      expect(qty1001WithTotal.isAmbiguous, isTrue);
      expect(qty1001WithTotal.conflictKind,
          ScoringConflictKind.unitMultiplierQtyExceeded);
      expect(qty1001WithTotal.confidence, 0.0);

      // 8. Multiple same-tier unitPrices without quantities.
      final ContextScoringResult multiBareUnit =
          AmountContextScorer.extractAndScore('@5000 dan @2000');
      expect(multiBareUnit.selectedCandidate, isNull);
      expect(multiBareUnit.isAmbiguous, isTrue);
      expect(multiBareUnit.conflictKind,
          ScoringConflictKind.multiNominalAlternative);
      expect(multiBareUnit.reasonCodes,
          contains(ScoringReasonCode.ambiguousMultiItemUnitPrices));

      // 9. Alternative connectors override otherwise selectable totals.
      for (final String altSrc in const [
        'Total 20rb atau 30rb',
        'Harga sekitar 200rb',
      ]) {
        final ContextScoringResult r =
            AmountContextScorer.extractAndScore(altSrc);
        expect(r.selectedCandidate, isNull, reason: altSrc);
        expect(r.isAmbiguous, isTrue, reason: altSrc);
        expect(r.conflictKind, ScoringConflictKind.multiNominalAlternative,
            reason: altSrc);
        expect(r.confidence, 0.0, reason: altSrc);
      }

      // 10. Invalid candidate mixed with valid non-selectable vs monetary-slot invalid.
      final ContextScoringResult nonSelInvalid =
          AmountContextScorer.extractAndScore('3 botol -500');
      expect(nonSelInvalid.selectableMonetaryCandidates, isEmpty);
      expect(nonSelInvalid.selectedCandidate, isNull);
      expect(nonSelInvalid.isAmbiguous, isTrue);
      expect(nonSelInvalid.hasConflict, isTrue);
      expect(nonSelInvalid.conflictKind,
          ScoringConflictKind.invalidCandidatePresent);
      expect(nonSelInvalid.recommendedNextAction,
          ScoringNextAction.requestUserManualClarification);

      final ContextScoringResult monetarySlotInvalid =
          AmountContextScorer.extractAndScore('Bayar -5000');
      expect(monetarySlotInvalid.selectedCandidate, isNull);
      expect(monetarySlotInvalid.isAmbiguous, isTrue);
      expect(monetarySlotInvalid.recommendedNextAction,
          ScoringNextAction.requestUserManualClarification);

      // 11. Standalone percentage alongside unit-like expression never auto-selects.
      final ContextScoringResult pctUnit =
          AmountContextScorer.extractAndScore('50% x 5000');
      expect(pctUnit.selectedCandidate, isNull);
      expect(pctUnit.isAmbiguous, isTrue);
      expect(pctUnit.conflictKind,
          ScoringConflictKind.percentageDiscountUnsupported);
      expect(pctUnit.confidence, 0.0);
    });

    test(
        'A4B-ZERO-01: Strict zero-arithmetic, zero-range-propagation, zero-FX, and 100x J1 determinism',
        () {
      // Zero scale propagation on asymmetric range '300-350rb'.
      final ContextScoringResult range =
          AmountContextScorer.extractAndScore('300-350rb');
      expect(range.selectedCandidate, isNull);
      expect(range.isAmbiguous, isTrue);
      expect(range.conflictKind, ScoringConflictKind.binaryMinusAmbiguous);
      expect(range.rankedCandidates.map((s) => s.candidate.normalizedValue),
          [300.0, 350000.0]);

      // No arithmetic derivation across multiplication, gross-net, or percentage discounts.
      final ContextScoringResult unit =
          AmountContextScorer.extractAndScore('3 x 5000');
      expect(
          unit.rankedCandidates
              .every((s) => s.candidate.normalizedValue != 15000.0),
          isTrue);
      expect(unit.selectedCandidate?.candidate.normalizedValue, 5000.0);

      final ContextScoringResult d1 =
          AmountContextScorer.extractAndScore('Harga 200rb diskon 50rb');
      expect(
          d1.rankedCandidates
              .every((s) => s.candidate.normalizedValue != 150000.0),
          isTrue);
      expect(d1.selectedCandidate, isNull);

      final ContextScoringResult d4 =
          AmountContextScorer.extractAndScore('Beli baju 200rb diskon 20%');
      expect(
        d4.rankedCandidates.every(
          (s) =>
              s.candidate.normalizedValue != 40000.0 &&
              s.candidate.normalizedValue != 160000.0,
        ),
        isTrue,
      );
      expect(d4.selectedCandidate, isNull);

      // J1: 100x determinism across complex multilingual & adversarial inputs.
      for (final String src in const [
        '2 botol @5000 total 10000',
        'Harga 200rb diskon 50rb',
        '200rb - 50rb jadi 150rb',
        '☕ \u200Fأنفقت ٢٠ ريالًا + １，０００円',
        'kamar 4 beli 2 barang 50000 total 75000 error -999',
      ]) {
        final ContextScoringResult baseline =
            AmountContextScorer.extractAndScore(src);
        for (int i = 0; i < 100; i++) {
          expect(AmountContextScorer.extractAndScore(src), equals(baseline),
              reason: '$src iteration=$i');
        }
      }
    });

    test(
        'Stage A: Right-side temporal counts stay descriptors and countable items classify quantities safely',
        () {
      for (final String src in const [
        '2 hari lalu beli kopi 15000',
        '3 minggu lalu bayar listrik 250000',
        '1 bulan lalu beli makan 35000',
        '3 days ago bought coffee 50000',
        '2 jam sewa lapangan 50000',
      ]) {
        final ContextScoringResult res = AmountContextScorer.extractAndScore(src);
        expect(res.hasConflict, isFalse, reason: src);
        expect(res.isAmbiguous, isFalse, reason: src);
        expect(res.selectedCandidate?.role, CandidateRole.primaryAmount,
            reason: src);
        final ScoredAmountCandidate temporalDesc = res.rankedCandidates
            .firstWhere((c) => c.role == CandidateRole.descriptor);
        expect(temporalDesc.eligibleForSelection, isFalse, reason: src);
        expect(temporalDesc.contextRelevance,
            contains(ContextFeatureFlag.descriptorPrefixCue),
            reason: src);
      }

      // Amount followed by 'hari ini' or 'bulan ini' must remain a primary amount.
      final ContextScoringResult todayAmount =
          AmountContextScorer.extractAndScore('bayar kopi 15000 hari ini');
      expect(todayAmount.selectedCandidate?.candidate.normalizedValue, 15000.0);
      expect(todayAmount.selectedCandidate?.role, CandidateRole.primaryAmount);

      final ContextScoringResult thisMonthAmount =
          AmountContextScorer.extractAndScore('bayar 50 bulan ini');
      expect(thisMonthAmount.selectedCandidate?.candidate.normalizedValue, 50.0);
      expect(
          thisMonthAmount.selectedCandidate?.role, CandidateRole.primaryAmount);

      // BUG-A: Countable food/drink noun ('kopi') marks quantity without conflict.
      final ContextScoringResult kopiQty =
          AmountContextScorer.extractAndScore('beli 2 kopi 15000');
      expect(kopiQty.hasConflict, isFalse);
      expect(kopiQty.selectedCandidate?.candidate.normalizedValue, 15000.0);
      expect(kopiQty.selectedCandidate?.role, CandidateRole.primaryAmount);
      expect(
        kopiQty.rankedCandidates
            .firstWhere((c) => c.candidate.normalizedValue == 2.0)
            .role,
        CandidateRole.quantity,
      );

      // F-STGA-01: Duration 'jam' does not turn the following amount into a clock descriptor,
      // while genuine clock time ('jam 10') remains protected as descriptor.
      for (final entry in const <String, double>{
        'sewa kos 2 jam 10000': 10000.0,
        'parkir 2 jam 5000': 5000.0,
        '2 jam sewa lapangan 50000': 50000.0,
        'sewa kos dua jam 10000': 10000.0,
      }.entries) {
        final ContextScoringResult durRes =
            AmountContextScorer.extractAndScore(entry.key);
        expect(durRes.hasConflict, isFalse, reason: entry.key);
        expect(durRes.isAmbiguous, isFalse, reason: entry.key);
        expect(durRes.selectedCandidate?.candidate.normalizedValue, entry.value,
            reason: entry.key);
        expect(durRes.selectedCandidate?.role, CandidateRole.primaryAmount,
            reason: entry.key);
      }

      for (final String clockSrc in const [
        'jam 10 beli kopi 15000',
        'beli kopi 15000 jam 10',
      ]) {
        final ContextScoringResult clockRes =
            AmountContextScorer.extractAndScore(clockSrc);
        expect(clockRes.hasConflict, isFalse, reason: clockSrc);
        expect(clockRes.selectedCandidate?.candidate.normalizedValue, 15000.0,
            reason: clockSrc);
        expect(
          clockRes.rankedCandidates
              .firstWhere((c) => c.candidate.normalizedValue == 10.0)
              .role,
          CandidateRole.descriptor,
          reason: clockSrc,
        );
      }
    });
  });
}
