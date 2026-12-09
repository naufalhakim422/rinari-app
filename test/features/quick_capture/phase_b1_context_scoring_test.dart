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
      expect(resultNullHint.selectableMonetaryCandidates.length, 2);
      expect(resultNullHint.selectedCandidate, isNull);
      expect(resultNullHint.recommendedNextAction,
          ScoringNextAction.awaitContextRuleEvaluation);

      expect(resultWithHint.languageHint, QuickCaptureLanguage.id);
      expect(resultWithHint.clauseContext.segmentIndex, 1);
      expect(resultWithHint.clauseContext.totalSegments, 2);
      expect(resultWithHint.clauseContext.isFromMultiClauseSplit, isTrue);

      // Candidate offsets remain anchored to original sourceText, never normalized.
      expect(resultNullHint.rankedCandidates[0].candidate.start, 9);
      expect(resultNullHint.rankedCandidates[0].candidate.end, 10);
      expect(resultNullHint.rankedCandidates[0].candidate.rawText, '2');
      expect(
        resultNullHint.rankedCandidates[0].contextWindow?.spanMapping.normStart,
        5,
      );
      expect(
        resultNullHint.rankedCandidates[0].contextWindow?.spanMapping.normEnd,
        6,
      );

      expect(resultNullHint.rankedCandidates[1].candidate.start, 20);
      expect(resultNullHint.rankedCandidates[1].candidate.end, 25);
      expect(resultNullHint.rankedCandidates[1].candidate.rawText, '10000');
      expect(
        resultNullHint.rankedCandidates[1].contextWindow?.spanMapping.normStart,
        13,
      );
      expect(
        resultNullHint.rankedCandidates[1].contextWindow?.spanMapping.normEnd,
        18,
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
          ['2', '5000', '10000']);
      expect(result.rankedCandidates.map((s) => s.candidateId).toList(), [
        'cand_5_6_integer',
        'cand_12_16_integer',
        'cand_26_31_integer',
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
      expect(adjRes.hasConflict, isFalse);
      expect(adjRes.isAmbiguous, isFalse);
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
      expect(touchRes.hasConflict, isFalse);
      expect(touchRes.isAmbiguous, isFalse);
      expect(touchRes.conflictKind, ScoringConflictKind.none);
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
      expect(disjointRes.hasConflict, isFalse);
      expect(disjointRes.isAmbiguous, isFalse);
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
      expect(invalidOnly.rankedCandidates.single.priorityTier, 4);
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

      // Unit-price pattern in A1 must not multiply 3 * 5000 or pre-select final amount.
      final ContextScoringResult unit =
          AmountContextScorer.extractAndScore('3 botol @5000');
      expect(unit.selectedCandidate, isNull);
      expect(unit.rankedCandidates.map((c) => c.candidate.normalizedValue),
          [3.0, 5000.0]);
      expect(unit.recommendedNextAction,
          ScoringNextAction.awaitContextRuleEvaluation);

      // Determinism across repeated calls.
      const String sample = '☕ \u200Fأنفقت   ٢٠   ريالًا  +  １，０００円';
      final ContextScoringResult run1 =
          AmountContextScorer.extractAndScore(sample);
      final ContextScoringResult run2 =
          AmountContextScorer.extractAndScore(sample);
      expect(run1, equals(run2));
    });
  });
}
