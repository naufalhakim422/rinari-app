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
      final s0 = spacedRes.rankedCandidates[0]; // 2
      final s1 = spacedRes.rankedCandidates[1]; // 50000
      final s2 = spacedRes.rankedCandidates[2]; // 10000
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

      // Multi-candidate descriptor + explicit total.
      final ContextScoringResult mixDesc = AmountContextScorer.extractAndScore(
        'Beli kamar 4 size 38 total 250rb',
      );
      expect(mixDesc.rankedCandidates.length, 3);
      expect(mixDesc.rankedCandidates[0].contextRelevance,
          contains(ContextFeatureFlag.descriptorPrefixCue));
      expect(mixDesc.rankedCandidates[1].contextRelevance,
          contains(ContextFeatureFlag.descriptorPrefixCue));
      expect(mixDesc.rankedCandidates[2].contextRelevance,
          contains(ContextFeatureFlag.explicitTotalCue));
      expect(mixDesc.rankedCandidates[2].contextRelevance,
          contains(ContextFeatureFlag.explicitCurrencyOrScale));

      // Unit price vs explicit total.
      final ContextScoringResult unitVsTotal =
          AmountContextScorer.extractAndScore(
        '2 barang masing-masing 10rb total 20rb',
      );
      expect(unitVsTotal.selectedCandidate, isNull);
      expect(unitVsTotal.rankedCandidates.length, 3);
      expect(unitVsTotal.rankedCandidates[0].contextRelevance,
          contains(ContextFeatureFlag.quantityNounOrOperatorCue));
      expect(unitVsTotal.rankedCandidates[1].contextRelevance,
          contains(ContextFeatureFlag.unitPriceOperatorCue));
      expect(unitVsTotal.rankedCandidates[2].contextRelevance,
          contains(ContextFeatureFlag.explicitTotalCue));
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
      // Valid quantity 1..1000 vs > 1000.
      final ContextScoringResult qtyOk =
          AmountContextScorer.extractAndScore('Beli 2 botol @5000');
      expect(qtyOk.selectedCandidate, isNull);
      expect(qtyOk.rankedCandidates[0].contextRelevance,
          contains(ContextFeatureFlag.quantityNounOrOperatorCue));
      expect(
        qtyOk.rankedCandidates[0].contextRelevance,
        isNot(contains(ContextFeatureFlag.quantityMultiplierAboveLimit)),
      );
      expect(qtyOk.rankedCandidates[1].contextRelevance,
          contains(ContextFeatureFlag.unitPriceOperatorCue));

      final ContextScoringResult qtyOver =
          AmountContextScorer.extractAndScore('Beli 1001 stiker @ 500');
      expect(qtyOver.selectedCandidate, isNull);
      expect(qtyOver.rankedCandidates[0].contextRelevance,
          contains(ContextFeatureFlag.quantityMultiplierAboveLimit));
      expect(
        qtyOver.rankedCandidates[0].contextRelevance,
        isNot(contains(ContextFeatureFlag.quantityNounOrOperatorCue)),
      );
      expect(qtyOver.rankedCandidates[1].contextRelevance,
          contains(ContextFeatureFlag.unitPriceOperatorCue));

      // Multi-quantity shared price.
      final ContextScoringResult multiQty = AmountContextScorer.extractAndScore(
        'Beli 2 roti dan 3 susu 10000',
      );
      expect(multiQty.selectedCandidate, isNull);
      expect(multiQty.segmentFeatureFlags,
          contains(ContextFeatureFlag.multiQuantityPattern));
      expect(multiQty.rankedCandidates[0].contextRelevance,
          contains(ContextFeatureFlag.quantityNounOrOperatorCue));
      expect(multiQty.rankedCandidates[1].contextRelevance,
          contains(ContextFeatureFlag.quantityNounOrOperatorCue));
      expect(multiQty.rankedCandidates[2].contextRelevance,
          contains(ContextFeatureFlag.multiQuantityPattern));

      // ASCII 'x' framed numerically ('3 x 5000', '3x5000'), Unicode '×', and '@'.
      for (final String unitExpr in const [
        '3 x 5000',
        '3x5000',
        '3 × 5000',
        '3 botol @5000',
      ]) {
        final ContextScoringResult uRes =
            AmountContextScorer.extractAndScore(unitExpr);
        expect(uRes.selectedCandidate, isNull, reason: unitExpr);
        expect(uRes.rankedCandidates.length, 2, reason: unitExpr);
        expect(uRes.rankedCandidates[0].contextRelevance,
            contains(ContextFeatureFlag.quantityNounOrOperatorCue),
            reason: unitExpr);
        expect(uRes.rankedCandidates[1].contextRelevance,
            contains(ContextFeatureFlag.unitPriceOperatorCue),
            reason: unitExpr);
        // Numeric candidate values never multiplied.
        expect(uRes.rankedCandidates[1].candidate.normalizedValue, 5000.0,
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

      // A1 foundation invariants (tier/rank/selection) stay intact while A3-A assigns roles.
      final ContextScoringResult complex = AmountContextScorer.extractAndScore(
        'Beli 2 barang total 20rb',
      );
      expect(complex.selectedCandidate, isNull);
      expect(complex.confidence, 0.0);
      expect(complex.rankedCandidates[0].role, CandidateRole.quantity);
      expect(complex.rankedCandidates[1].role, CandidateRole.explicitTotal);
      expect(complex.rankedCandidates[0].priorityTier, 0);
      expect(complex.rankedCandidates[1].priorityTier, 0);
      expect(complex.recommendedNextAction,
          ScoringNextAction.awaitContextRuleEvaluation);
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
        expect(okRes.selectedCandidate, isNull, reason: legitimate);
        expect(
          okRes.rankedCandidates[0].contextRelevance,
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
      expect(emojiRes.selectedCandidate, isNull);
      expect(emojiRes.confidence, 0.0);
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
      expect(potongHair.selectedCandidate, isNull);
      expect(
          potongHair.rankedCandidates.single.role, CandidateRole.primaryAmount);
      expect(
        potongHair.rankedCandidates.single.contextRelevance,
        isNot(contains(ContextFeatureFlag.explicitDiscountCue)),
      );

      final ContextScoringResult dayOff =
          AmountContextScorer.extractAndScore('Day off 50 USD');
      expect(dayOff.selectedCandidate, isNull);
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

      // Arabic 'لكل واحدة ٥٠ ريال'.
      final ContextScoringResult arEach = AmountContextScorer.extractAndScore(
          'شراء ٣ تذاكر لكل واحدة ٥٠ ريال المجموع ١٥٠ ريال');
      expect(arEach.selectedCandidate, isNull);
      expect(arEach.rankedCandidates.length, 3);
      expect(arEach.rankedCandidates[0].contextRelevance,
          contains(ContextFeatureFlag.transactionVerbCue));
      expect(arEach.rankedCandidates[0].contextRelevance,
          contains(ContextFeatureFlag.quantityNounOrOperatorCue));
      expect(arEach.rankedCandidates[1].contextRelevance,
          contains(ContextFeatureFlag.unitPriceOperatorCue));
      expect(arEach.rankedCandidates[2].contextRelevance,
          contains(ContextFeatureFlag.explicitTotalCue));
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
        expect(r.selectedCandidate, isNull, reason: negX);
        expect(r.confidence, 0.0, reason: negX);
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
          ['2', '50000', '10000']);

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
      expect(idPrimary.selectedCandidate, isNull);
      expect(idPrimary.recommendedNextAction,
          ScoringNextAction.awaitContextRuleEvaluation);

      final ContextScoringResult arPrimary =
          AmountContextScorer.extractAndScore('دفعت ٢٠ ريال');
      expect(
          arPrimary.rankedCandidates.single.role, CandidateRole.primaryAmount);
      expect(arPrimary.selectedCandidate, isNull);

      // Quantity, unitPrice, and explicitTotal coexistence (without arithmetic).
      final ContextScoringResult combo =
          AmountContextScorer.extractAndScore('2 botol @5000 total 10000');
      expect(combo.rankedCandidates.length, 3);
      expect(combo.rankedCandidates[0].role, CandidateRole.quantity);
      expect(combo.rankedCandidates[1].role, CandidateRole.unitPrice);
      expect(combo.rankedCandidates[2].role, CandidateRole.explicitTotal);
      expect(
        combo.rankedCandidates.map((s) => s.candidate.normalizedValue).toList(),
        [2.0, 5000.0, 10000.0],
      );
      expect(
        combo.rankedCandidates[0].reasonCodes,
        contains(ScoringReasonCode.classifiedAsQuantity),
      );
      expect(
        combo.rankedCandidates[1].reasonCodes,
        contains(ScoringReasonCode.classifiedAsUnitPrice),
      );
      expect(
        combo.rankedCandidates[2].reasonCodes,
        contains(ScoringReasonCode.classifiedAsExplicitTotal),
      );
      expect(combo.candidateRelations.length, 1);
      expect(
        combo.candidateRelations.single,
        CandidateRelationLink(
          kind: CandidateRelationKind.unitPriceQuantity,
          primaryCandidateId: combo.rankedCandidates[1].candidateId,
          secondaryCandidateId: combo.rankedCandidates[0].candidateId,
          reasonCode: ScoringReasonCode.relationUnitPriceQuantity,
        ),
      );
      expect(
        combo.reasonCodes,
        contains(ScoringReasonCode.relationUnitPriceQuantity),
      );
      expect(combo.selectedCandidate, isNull);
      expect(combo.recommendedNextAction,
          ScoringNextAction.awaitContextRuleEvaluation);

      // Descriptor stays separate from primary amount.
      final ContextScoringResult roomPaid =
          AmountContextScorer.extractAndScore('kamar 12 bayar 120rb');
      expect(roomPaid.rankedCandidates[0].role, CandidateRole.descriptor);
      expect(roomPaid.rankedCandidates[1].role, CandidateRole.primaryAmount);
      expect(
        roomPaid.rankedCandidates[0].reasonCodes,
        contains(ScoringReasonCode.classifiedAsDescriptor),
      );
      expect(roomPaid.selectedCandidate, isNull);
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
        expect(res.rankedCandidates[0].role, CandidateRole.quantity,
            reason: expr);
        expect(res.rankedCandidates[1].role, CandidateRole.unitPrice,
            reason: expr);
        expect(res.candidateRelations.length, 1, reason: expr);
        expect(res.candidateRelations.single.kind,
            CandidateRelationKind.unitPriceQuantity,
            reason: expr);
        expect(res.candidateRelations.single.primaryCandidateId,
            res.rankedCandidates[1].candidateId,
            reason: expr);
        expect(res.candidateRelations.single.secondaryCandidateId,
            res.rankedCandidates[0].candidateId,
            reason: expr);
        // No 3 * 5000 = 15000 arithmetic performed in A3-A.
        expect(
          res.rankedCandidates
              .every((s) => s.candidate.normalizedValue != 15000.0),
          isTrue,
          reason: expr,
        );
        expect(res.selectedCandidate, isNull, reason: expr);
        expect(res.recommendedNextAction,
            ScoringNextAction.awaitContextRuleEvaluation,
            reason: expr);
      }

      // Over-limit quantity (> 1000) still classifies as quantity + unitPrice without calculating.
      final ContextScoringResult overLimit =
          AmountContextScorer.extractAndScore('1500 x 5000');
      expect(overLimit.rankedCandidates[0].role, CandidateRole.quantity);
      expect(overLimit.rankedCandidates[1].role, CandidateRole.unitPrice);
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
      expect(d1.recommendedNextAction,
          ScoringNextAction.awaitContextRuleEvaluation);

      // D2: Diskon 50rb dari 200rb -> discountAmount + discountBase + discountBaseAmount.
      final ContextScoringResult d2 =
          AmountContextScorer.extractAndScore('Diskon 50rb dari 200rb');
      expect(d2.rankedCandidates.length, 2);
      expect(d2.rankedCandidates[0].role, CandidateRole.discountAmount);
      expect(d2.rankedCandidates[1].role, CandidateRole.discountBase);
      expect(d2.rankedCandidates[1].eligibleForSelection, isTrue);
      expect(d2.candidateRelations.length, 1);
      expect(
        d2.candidateRelations.single,
        CandidateRelationLink(
          kind: CandidateRelationKind.discountBaseAmount,
          primaryCandidateId: d2.rankedCandidates[1].candidateId,
          secondaryCandidateId: d2.rankedCandidates[0].candidateId,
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
      expect(d4.recommendedNextAction,
          ScoringNextAction.awaitContextRuleEvaluation);

      // Percentage D2 ordering: Diskon 20% dari 200rb.
      final ContextScoringResult d4Rev =
          AmountContextScorer.extractAndScore('Diskon 20% dari 200rb');
      expect(d4Rev.rankedCandidates[0].role, CandidateRole.percentageDiscount);
      expect(d4Rev.rankedCandidates[1].role, CandidateRole.discountBase);
      expect(
        d4Rev.candidateRelations.single,
        CandidateRelationLink(
          kind: CandidateRelationKind.discountBasePercentage,
          primaryCandidateId: d4Rev.rankedCandidates[1].candidateId,
          secondaryCandidateId: d4Rev.rankedCandidates[0].candidateId,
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
      // Ranking/selection stay unactivated in A3-A.
      expect(res.rankedCandidates[2].priorityTier, 0);
      expect(res.selectedCandidate, isNull);
      expect(res.recommendedNextAction,
          ScoringNextAction.awaitContextRuleEvaluation);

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

      // A3-A preserves span-order rank and placeholder priorityTier until A3-B.
      final ContextScoringResult deferRank =
          AmountContextScorer.extractAndScore('3 botol total 15000');
      expect(deferRank.rankedCandidates[0].role, CandidateRole.quantity);
      expect(deferRank.rankedCandidates[1].role, CandidateRole.explicitTotal);
      expect(deferRank.rankedCandidates[0].priorityTier, 0);
      expect(deferRank.rankedCandidates[1].priorityTier, 0);
      expect(deferRank.rankedCandidates.map((s) => s.rank).toList(), [1, 2]);
      expect(deferRank.selectedCandidate, isNull);
      expect(deferRank.recommendedNextAction,
          ScoringNextAction.awaitContextRuleEvaluation);
    });
  });
}
