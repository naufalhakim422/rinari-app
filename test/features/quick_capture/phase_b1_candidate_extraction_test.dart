import 'package:flutter_test/flutter_test.dart';
import 'package:rinari_app/core/parser/amount_candidate_extractor.dart';
import 'package:rinari_app/core/parser/quick_capture_parser.dart';

void _expectSpanAndOrderIntegrity(
  String sourceText,
  List<ExtractedAmountCandidate> candidates,
) {
  for (int i = 0; i < candidates.length; i++) {
    final c = candidates[i];
    expect(c.start, greaterThanOrEqualTo(0), reason: 'Input: $sourceText');
    expect(c.end, greaterThan(c.start), reason: 'Input: $sourceText');
    expect(
      c.end,
      lessThanOrEqualTo(sourceText.length),
      reason: 'Input: $sourceText',
    );
    expect(
      c.rawText,
      sourceText.substring(c.start, c.end),
      reason: 'Span mismatch on "$sourceText" at [$i]',
    );
    if (i > 0) {
      expect(
        candidates[i - 1].end,
        lessThanOrEqualTo(c.start),
        reason: 'Ascending non-overlapping invariant violated on "$sourceText"',
      );
    }
  }
}

void main() {
  group('Group A — Basic Numeric Extraction (P22-INT / P22-DEC / P22-GRP)', () {
    test('P22-INT-01: Single integer extraction with exact span and neutrality',
        () {
      const src = 'Beli nasi 15000';
      final result = AmountCandidateExtractor.extract(src);

      _expectSpanAndOrderIntegrity(src, result);
      expect(result.length, 1);
      final c = result.single;
      expect(c.start, 10);
      expect(c.end, 15);
      expect(c.rawText, '15000');
      expect(c.parsedValue, 15000.0);
      expect(c.normalizedValue, 15000.0);
      expect(c.kind, CandidateTokenKind.integer);
      expect(c.scale, CandidateScale.none);
      expect(c.currencyCode, isNull);
      expect(c.currencySource, ExtractedCurrencySource.none);
      expect(c.groupingStyle, NumericGroupingStyle.none);
      expect(c.hasUnsupportedFraction, isFalse);
      expect(c.fractionalPart, isNull);
      expect(c.isPercentage, isFalse);
      expect(c.isNegative, isFalse);
      expect(c.isValid, isTrue);
      expect(c.invalidReason, isNull);
    });

    test('P22-INT-02: Leading-zero integers parse in base-10 deterministically',
        () {
      const src = 'Kode 007 bayar 001500 dan 00500';
      final result = AmountCandidateExtractor.extract(src);

      _expectSpanAndOrderIntegrity(src, result);
      expect(result.length, 3);

      expect(result[0].rawText, '007');
      expect(result[0].start, 5);
      expect(result[0].end, 8);
      expect(result[0].parsedValue, 7.0);
      expect(result[0].normalizedValue, 7.0);
      expect(result[0].kind, CandidateTokenKind.integer);
      expect(result[0].isValid, isTrue);

      expect(result[1].rawText, '001500');
      expect(result[1].start, 15);
      expect(result[1].end, 21);
      expect(result[1].parsedValue, 1500.0);
      expect(result[1].normalizedValue, 1500.0);
      expect(result[1].isValid, isTrue);

      expect(result[2].rawText, '00500');
      expect(result[2].start, 26);
      expect(result[2].end, 31);
      expect(result[2].normalizedValue, 500.0);
      expect(result[2].isValid, isTrue);
    });

    test(
        'P22-DEC-01: Decimals preserve fractionalPart without rounding alongside @ operator',
        () {
      const src = 'Beli 2 botol @10000 dan 12.50 serta 0,75';
      final result = AmountCandidateExtractor.extract(src);

      _expectSpanAndOrderIntegrity(src, result);
      expect(result.length, 4);

      expect(result[0].rawText, '2');
      expect(result[0].start, 5);
      expect(result[0].end, 6);
      expect(result[0].kind, CandidateTokenKind.integer);
      expect(result[0].normalizedValue, 2.0);

      expect(result[1].rawText, '10000');
      expect(result[1].start, 14);
      expect(result[1].end, 19);
      expect(result[1].kind, CandidateTokenKind.integer);
      expect(result[1].normalizedValue, 10000.0);

      expect(result[2].rawText, '12.50');
      expect(result[2].start, 24);
      expect(result[2].end, 29);
      expect(result[2].kind, CandidateTokenKind.decimal);
      expect(result[2].parsedValue, 12.5);
      expect(result[2].normalizedValue, 12.5);
      expect(result[2].groupingStyle, NumericGroupingStyle.dotDecimal);
      expect(result[2].hasUnsupportedFraction, isTrue);
      expect(result[2].fractionalPart, '.50');

      expect(result[3].rawText, '0,75');
      expect(result[3].start, 36);
      expect(result[3].end, 40);
      expect(result[3].kind, CandidateTokenKind.decimal);
      expect(result[3].parsedValue, 0.75);
      expect(result[3].normalizedValue, 0.75);
      expect(result[3].groupingStyle, NumericGroupingStyle.commaDecimal);
      expect(result[3].hasUnsupportedFraction, isTrue);
      expect(result[3].fractionalPart, '.75');
    });

    test('P22-DEC-02: Zero fraction decimal sets hasUnsupportedFraction false',
        () {
      const src = 'Tagihan 250,00 dan 10.00';
      final result = AmountCandidateExtractor.extract(src);

      _expectSpanAndOrderIntegrity(src, result);
      expect(result.length, 2);

      expect(result[0].rawText, '250,00');
      expect(result[0].kind, CandidateTokenKind.decimal);
      expect(result[0].normalizedValue, 250.0);
      expect(result[0].hasUnsupportedFraction, isFalse);
      expect(result[0].fractionalPart, isNull);

      expect(result[1].rawText, '10.00');
      expect(result[1].kind, CandidateTokenKind.decimal);
      expect(result[1].normalizedValue, 10.0);
      expect(result[1].hasUnsupportedFraction, isFalse);
      expect(result[1].fractionalPart, isNull);
    });

    test(
        'P22-GRP-01: Dot, comma, and mixed thousands grouping vs locale-neutral decimals',
        () {
      const src = '1.500 dan 1,500 dan 1,250.50 dan 1.500,25';
      final result = AmountCandidateExtractor.extract(src);

      _expectSpanAndOrderIntegrity(src, result);
      expect(result.length, 4);

      expect(result[0].rawText, '1.500');
      expect(result[0].kind, CandidateTokenKind.integer);
      expect(result[0].normalizedValue, 1500.0);
      expect(result[0].groupingStyle, NumericGroupingStyle.dotThousands);
      expect(result[0].hasUnsupportedFraction, isFalse);

      expect(result[1].rawText, '1,500');
      expect(result[1].kind, CandidateTokenKind.integer);
      expect(result[1].normalizedValue, 1500.0);
      expect(result[1].groupingStyle, NumericGroupingStyle.commaThousands);
      expect(result[1].hasUnsupportedFraction, isFalse);

      expect(result[2].rawText, '1,250.50');
      expect(result[2].kind, CandidateTokenKind.decimal);
      expect(result[2].normalizedValue, 1250.5);
      expect(
        result[2].groupingStyle,
        NumericGroupingStyle.mixedThousandsDotDecimal,
      );
      expect(result[2].hasUnsupportedFraction, isTrue);
      expect(result[2].fractionalPart, '.50');

      expect(result[3].rawText, '1.500,25');
      expect(result[3].kind, CandidateTokenKind.decimal);
      expect(result[3].normalizedValue, 1500.25);
      expect(
        result[3].groupingStyle,
        NumericGroupingStyle.mixedThousandsCommaDecimal,
      );
      expect(result[3].hasUnsupportedFraction, isTrue);
      expect(result[3].fractionalPart, '.25');
    });

    test(
        'P22-INT-03: Repeated equal nominal values at different positions remain distinct and deterministic',
        () {
      const src = 'Bayar 15000 lalu 15000';
      final firstRun = AmountCandidateExtractor.extract(src);
      final secondRun = AmountCandidateExtractor.extract(src);

      expect(firstRun, equals(secondRun));
      _expectSpanAndOrderIntegrity(src, firstRun);
      expect(firstRun.length, 2);
      expect(firstRun[0].start, 6);
      expect(firstRun[0].end, 11);
      expect(firstRun[0].rawText, '15000');
      expect(firstRun[1].start, 17);
      expect(firstRun[1].end, 22);
      expect(firstRun[1].rawText, '15000');
    });
  });

  group(
      'Group B — Scale Extraction & Deferred Alias Boundaries (P22-SC / P22-GRP / P22-CJK)',
      () {
    test('P22-SC-01: Approved Indonesian scales (rb, ribu, jt, juta)', () {
      final cases = <(
        String input,
        double parsed,
        double normalized,
        CandidateScaleKind scaleKind,
        String rawScale,
        NumericGroupingStyle grouping,
      )>[
        (
          '25rb',
          25.0,
          25000.0,
          CandidateScaleKind.ribu,
          'rb',
          NumericGroupingStyle.none,
        ),
        (
          '25 ribu',
          25.0,
          25000.0,
          CandidateScaleKind.ribu,
          'ribu',
          NumericGroupingStyle.none,
        ),
        (
          '2jt',
          2.0,
          2000000.0,
          CandidateScaleKind.juta,
          'jt',
          NumericGroupingStyle.none,
        ),
        (
          '2 juta',
          2.0,
          2000000.0,
          CandidateScaleKind.juta,
          'juta',
          NumericGroupingStyle.none,
        ),
        (
          '1,5 juta',
          1.5,
          1500000.0,
          CandidateScaleKind.juta,
          'juta',
          NumericGroupingStyle.commaDecimal,
        ),
        (
          '1.500 rb',
          1500.0,
          1500000.0,
          CandidateScaleKind.ribu,
          'rb',
          NumericGroupingStyle.dotThousands,
        ),
        (
          '0.500 rb',
          0.5,
          500.0,
          CandidateScaleKind.ribu,
          'rb',
          NumericGroupingStyle.dotDecimal,
        ),
      ];

      for (final tc in cases) {
        final result = AmountCandidateExtractor.extract(tc.$1);
        _expectSpanAndOrderIntegrity(tc.$1, result);
        expect(result.length, 1, reason: 'Input: ${tc.$1}');
        final c = result.single;
        expect(c.rawText, tc.$1, reason: 'Input: ${tc.$1}');
        expect(c.start, 0);
        expect(c.end, tc.$1.length);
        expect(c.kind, CandidateTokenKind.scaledNumber);
        expect(c.parsedValue, tc.$2);
        expect(c.normalizedValue, tc.$3);
        expect(c.scale.kind, tc.$4);
        expect(c.scale.multiplier, tc.$4.multiplier);
        expect(c.scale.rawScaleText, tc.$5);
        expect(c.groupingStyle, tc.$6);
        expect(c.currencyCode, 'IDR');
        expect(c.currencySource, ExtractedCurrencySource.contextualId);
        expect(c.hasUnsupportedFraction, isFalse);
        expect(c.isValid, isTrue);
      }
    });

    test(
        'P22-GRP-02: Scaled decimal preserving post-scale fraction (1.2345 rb)',
        () {
      const src = 'Kopi 1.2345 rb';
      final result = AmountCandidateExtractor.extract(src);

      _expectSpanAndOrderIntegrity(src, result);
      expect(result.length, 1);
      final c = result.single;
      expect(c.start, 5);
      expect(c.end, 14);
      expect(c.rawText, '1.2345 rb');
      expect(c.kind, CandidateTokenKind.scaledNumber);
      expect(c.parsedValue, 1.2345);
      expect(c.normalizedValue, 1234.5);
      expect(c.scale.kind, CandidateScaleKind.ribu);
      expect(c.scale.multiplier, 1000.0);
      expect(c.groupingStyle, NumericGroupingStyle.dotDecimal);
      expect(c.currencyCode, 'IDR');
      expect(c.currencySource, ExtractedCurrencySource.contextualId);
      expect(c.hasUnsupportedFraction, isTrue);
      expect(c.fractionalPart, '.50');
      expect(c.isValid, isTrue);
    });

    test('P22-CJK-01: Approved CJK scales (千, 万, 億, 亿) and neutral 元 scope',
        () {
      const src = '30万円 3億円 3亿元 5千 20元';
      final result = AmountCandidateExtractor.extract(src);

      _expectSpanAndOrderIntegrity(src, result);
      expect(result.length, 5);

      // 30万円 -> 300000 JPY explicit
      expect(result[0].rawText, '30万円');
      expect(result[0].start, 0);
      expect(result[0].end, 4);
      expect(result[0].kind, CandidateTokenKind.currencyQualifiedNumber);
      expect(result[0].parsedValue, 30.0);
      expect(result[0].normalizedValue, 300000.0);
      expect(result[0].scale.kind, CandidateScaleKind.cjkWan);
      expect(result[0].scale.multiplier, 10000.0);
      expect(result[0].scale.rawScaleText, '万');
      expect(result[0].currencyCode, 'JPY');
      expect(result[0].currencySource, ExtractedCurrencySource.explicit);

      // 3億円 -> 300000000 JPY explicit
      expect(result[1].rawText, '3億円');
      expect(result[1].start, 5);
      expect(result[1].end, 8);
      expect(result[1].kind, CandidateTokenKind.currencyQualifiedNumber);
      expect(result[1].parsedValue, 3.0);
      expect(result[1].normalizedValue, 300000000.0);
      expect(result[1].scale.kind, CandidateScaleKind.cjkYi);
      expect(result[1].scale.multiplier, 100000000.0);
      expect(result[1].scale.rawScaleText, '億');
      expect(result[1].currencyCode, 'JPY');
      expect(result[1].currencySource, ExtractedCurrencySource.explicit);

      // 3亿元 -> 300000000 scaledNumber, currency null (元 stays neutral outside span)
      expect(result[2].rawText, '3亿');
      expect(result[2].start, 9);
      expect(result[2].end, 11);
      expect(result[2].kind, CandidateTokenKind.scaledNumber);
      expect(result[2].parsedValue, 3.0);
      expect(result[2].normalizedValue, 300000000.0);
      expect(result[2].scale.kind, CandidateScaleKind.cjkYi);
      expect(result[2].scale.multiplier, 100000000.0);
      expect(result[2].scale.rawScaleText, '亿');
      expect(result[2].currencyCode, isNull);
      expect(result[2].currencySource, ExtractedCurrencySource.none);

      // 5千 -> 5000 null currency
      expect(result[3].rawText, '5千');
      expect(result[3].start, 13);
      expect(result[3].end, 15);
      expect(result[3].kind, CandidateTokenKind.scaledNumber);
      expect(result[3].parsedValue, 5.0);
      expect(result[3].normalizedValue, 5000.0);
      expect(result[3].scale.kind, CandidateScaleKind.cjkQian);
      expect(result[3].scale.multiplier, 1000.0);
      expect(result[3].currencyCode, isNull);
      expect(result[3].currencySource, ExtractedCurrencySource.none);

      // 20元 -> 20 integer, neutral currency
      expect(result[4].rawText, '20');
      expect(result[4].start, 16);
      expect(result[4].end, 18);
      expect(result[4].kind, CandidateTokenKind.integer);
      expect(result[4].normalizedValue, 20.0);
      expect(result[4].currencyCode, isNull);
      expect(result[4].currencySource, ExtractedCurrencySource.none);
    });

    test(
        'P22-SC-02: Ratified legacy aliases (digit-attached k, ceban, gocap, seceng) activate while noceng, pego, 萬, rts stay deferred',
        () {
      // Deferred slang tokens alone remain inactive in 2.2-D.
      expect(
        AmountCandidateExtractor.extract('noceng pego'),
        isEmpty,
      );
      expect(
        AmountCandidateExtractor.extract('vitamin k'),
        isEmpty,
      );

      // Approved Indonesian slang aliases (`ceban`, `gocap`, `seceng`) extract cleanly.
      final slangRes = AmountCandidateExtractor.extract('ceban gocap seceng');
      _expectSpanAndOrderIntegrity('ceban gocap seceng', slangRes);
      expect(slangRes.length, 3);
      expect(slangRes[0].rawText, 'ceban');
      expect(slangRes[0].normalizedValue, 10000.0);
      expect(slangRes[0].scale.kind, CandidateScaleKind.slangId);
      expect(slangRes[0].currencyCode, 'IDR');
      expect(slangRes[0].currencySource, ExtractedCurrencySource.contextualId);
      expect(slangRes[1].rawText, 'gocap');
      expect(slangRes[1].normalizedValue, 50000.0);
      expect(slangRes[1].scale.kind, CandidateScaleKind.slangId);
      expect(slangRes[1].currencyCode, 'IDR');
      expect(slangRes[2].rawText, 'seceng');
      expect(slangRes[2].normalizedValue, 1000.0);
      expect(slangRes[2].scale.kind, CandidateScaleKind.slangId);
      expect(slangRes[2].currencyCode, 'IDR');

      // Digit-attached integer `k` activates cleanly (`18k`, `25k`, `2k`).
      for (final tc in const <(String input, double val)>[
        ('2k', 2000.0),
        ('18k', 18000.0),
        ('25k', 25000.0),
      ]) {
        final kRes = AmountCandidateExtractor.extract(tc.$1);
        _expectSpanAndOrderIntegrity(tc.$1, kRes);
        expect(kRes.length, 1, reason: 'Input: ${tc.$1}');
        expect(kRes.single.kind, CandidateTokenKind.scaledNumber,
            reason: 'Input: ${tc.$1}');
        expect(kRes.single.normalizedValue, tc.$2, reason: 'Input: ${tc.$1}');
        expect(kRes.single.scale.kind, CandidateScaleKind.ribu,
            reason: 'Input: ${tc.$1}');
        expect(kRes.single.currencyCode, 'IDR', reason: 'Input: ${tc.$1}');
        expect(kRes.single.currencySource, ExtractedCurrencySource.contextualId,
            reason: 'Input: ${tc.$1}');
      }

      // Unratified decimal `k` shorthand (`1.5k`) must NOT be scaled to 1500.0.
      for (final decKInput in const ['1.5k', '1,5k']) {
        final decKRes = AmountCandidateExtractor.extract(decKInput);
        _expectSpanAndOrderIntegrity(decKInput, decKRes);
        expect(decKRes.length, 1, reason: 'Input: $decKInput');
        final c = decKRes.single;
        expect(c.kind, CandidateTokenKind.decimal, reason: 'Input: $decKInput');
        expect(c.normalizedValue, 1.5, reason: 'Input: $decKInput');
        expect(c.scale, CandidateScale.none, reason: 'Input: $decKInput');
        expect(c.currencyCode, isNull, reason: 'Input: $decKInput');
        expect(c.currencySource, ExtractedCurrencySource.none);
        expect(c.hasUnsupportedFraction, isTrue, reason: 'Input: $decKInput');
      }

      // Negative boundaries and deferred tokens remain unscaled integers.
      final deferredInputs = <(String input, String expectedRaw, double val)>[
        ('2 k', '2', 2.0),
        ('2 kg', '2', 2.0),
        ('2kg', '2', 2.0),
        ('2 kopi', '2', 2.0),
        ('2萬', '2', 2.0),
        ('10 rts', '10', 10.0),
        ('2 ribuan', '2', 2.0),
        ('2 jta', '2', 2.0),
      ];

      for (final tc in deferredInputs) {
        final result = AmountCandidateExtractor.extract(tc.$1);
        _expectSpanAndOrderIntegrity(tc.$1, result);
        expect(result.length, 1, reason: 'Input: ${tc.$1}');
        final c = result.single;
        expect(c.rawText, tc.$2, reason: 'Input: ${tc.$1}');
        expect(c.kind, CandidateTokenKind.integer, reason: 'Input: ${tc.$1}');
        expect(c.normalizedValue, tc.$3, reason: 'Input: ${tc.$1}');
        expect(c.scale, CandidateScale.none, reason: 'Input: ${tc.$1}');
        expect(c.currencyCode, isNull, reason: 'Input: ${tc.$1}');
        expect(c.currencySource, ExtractedCurrencySource.none);
      }
    });
  });

  group('Group C — Multilingual Numeric Normalization (P22-ML)', () {
    test(
        'P22-ML-01: Arabic-Indic, Eastern Arabic-Indic, fullwidth digits/separators, and CJK',
        () {
      const src = '١٥٠٠٠ dan ۱۵۰۰۰ dan １，０００円 dan ۱۲٫۵۰ dan 30万円';
      final result = AmountCandidateExtractor.extract(src);

      _expectSpanAndOrderIntegrity(src, result);
      expect(result.length, 5);

      // ١٥٠٠٠
      expect(result[0].rawText, '١٥٠٠٠');
      expect(result[0].start, 0);
      expect(result[0].end, 5);
      expect(result[0].kind, CandidateTokenKind.integer);
      expect(result[0].normalizedValue, 15000.0);
      expect(result[0].currencyCode, isNull);

      // ۱۵۰۰۰
      expect(result[1].rawText, '۱۵۰۰۰');
      expect(result[1].start, 10);
      expect(result[1].end, 15);
      expect(result[1].kind, CandidateTokenKind.integer);
      expect(result[1].normalizedValue, 15000.0);
      expect(result[1].currencyCode, isNull);

      // １，０００円
      expect(result[2].rawText, '１，０００円');
      expect(result[2].start, 20);
      expect(result[2].end, 26);
      expect(result[2].kind, CandidateTokenKind.currencyQualifiedNumber);
      expect(result[2].normalizedValue, 1000.0);
      expect(result[2].groupingStyle, NumericGroupingStyle.commaThousands);
      expect(result[2].currencyCode, 'JPY');
      expect(result[2].currencySource, ExtractedCurrencySource.explicit);

      // ۱۲٫۵۰
      expect(result[3].rawText, '۱۲٫۵۰');
      expect(result[3].start, 31);
      expect(result[3].end, 36);
      expect(result[3].kind, CandidateTokenKind.decimal);
      expect(result[3].normalizedValue, 12.5);
      expect(result[3].groupingStyle, NumericGroupingStyle.dotDecimal);
      expect(result[3].hasUnsupportedFraction, isTrue);
      expect(result[3].fractionalPart, '.50');

      // 30万円
      expect(result[4].rawText, '30万円');
      expect(result[4].start, 41);
      expect(result[4].end, 45);
      expect(result[4].kind, CandidateTokenKind.currencyQualifiedNumber);
      expect(result[4].normalizedValue, 300000.0);
      expect(result[4].scale.kind, CandidateScaleKind.cjkWan);
      expect(result[4].currencyCode, 'JPY');
      expect(result[4].currencySource, ExtractedCurrencySource.explicit);
    });
  });

  group('Group D — Percentage Detection & Isolation (P22-PCT)', () {
    test(
        'P22-PCT-01: Recognizes %, ％, ٪, persen, percent isolated from currency',
        () {
      final cases =
          <(String input, int start, int end, String raw, double val)>[
        ('20% diskon', 0, 3, '20%', 20.0),
        ('20 %', 0, 4, '20 %', 20.0),
        ('20％', 0, 3, '20％', 20.0),
        ('20٪', 0, 3, '20٪', 20.0),
        ('20 persen', 0, 9, '20 persen', 20.0),
        ('20 percent', 0, 10, '20 percent', 20.0),
        ('USD 20%', 4, 7, '20%', 20.0),
      ];

      for (final tc in cases) {
        final result = AmountCandidateExtractor.extract(tc.$1);
        _expectSpanAndOrderIntegrity(tc.$1, result);
        expect(result.length, 1, reason: 'Input: ${tc.$1}');
        final c = result.single;
        expect(c.start, tc.$2, reason: 'Input: ${tc.$1}');
        expect(c.end, tc.$3, reason: 'Input: ${tc.$1}');
        expect(c.rawText, tc.$4, reason: 'Input: ${tc.$1}');
        expect(c.kind, CandidateTokenKind.percentage);
        expect(c.isPercentage, isTrue);
        expect(c.parsedValue, tc.$5);
        expect(c.normalizedValue, tc.$5);
        expect(c.currencyCode, isNull);
        expect(c.currencySource, ExtractedCurrencySource.none);
        expect(c.isValid, isTrue);
      }

      // Unary negative percentage is marked invalid/negative per Spec Section 10.4.
      const negPctSrc = '-20%';
      final negPctRes = AmountCandidateExtractor.extract(negPctSrc);
      _expectSpanAndOrderIntegrity(negPctSrc, negPctRes);
      expect(negPctRes.length, 1);
      final negPct = negPctRes.single;
      expect(negPct.start, 0);
      expect(negPct.end, 4);
      expect(negPct.rawText, '-20%');
      expect(negPct.kind, CandidateTokenKind.unsupportedNumericToken);
      expect(negPct.isPercentage, isTrue);
      expect(negPct.isNegative, isTrue);
      expect(negPct.isValid, isFalse);
      expect(negPct.parsedValue, -20.0);
      expect(negPct.normalizedValue, -20.0);
      expect(negPct.currencyCode, isNull);
      expect(negPct.currencySource, ExtractedCurrencySource.none);
      expect(negPct.invalidReason, isNotEmpty);
    });

    test(
        'P22-PCT-02: Mixed nominal and percentage keeps both independent without discount arithmetic',
        () {
      const src = 'Beli baju 200rb diskon 12,5 persen';
      final result = AmountCandidateExtractor.extract(src);

      _expectSpanAndOrderIntegrity(src, result);
      expect(result.length, 2);

      expect(result[0].rawText, '200rb');
      expect(result[0].kind, CandidateTokenKind.scaledNumber);
      expect(result[0].normalizedValue, 200000.0);
      expect(result[0].currencyCode, 'IDR');
      expect(result[0].currencySource, ExtractedCurrencySource.contextualId);
      expect(result[0].isPercentage, isFalse);

      expect(result[1].rawText, '12,5 persen');
      expect(result[1].kind, CandidateTokenKind.percentage);
      expect(result[1].normalizedValue, 12.5);
      expect(result[1].hasUnsupportedFraction, isTrue);
      expect(result[1].fractionalPart, '.5');
      expect(result[1].currencyCode, isNull);
      expect(result[1].currencySource, ExtractedCurrencySource.none);
      expect(result[1].isPercentage, isTrue);
    });
  });

  group(
      'Group E — Currency Prefix & Suffix Association & Anti-Collision (P22-CUR)',
      () {
    test(
        'P22-CUR-01: Approved prefix & suffix currencies and US\$ vs S\$ anti-collision',
        () {
      final cases = <(
        String input,
        int start,
        int end,
        String raw,
        double normVal,
        String code,
        CandidateScaleKind scaleKind,
        NumericGroupingStyle grouping,
      )>[
        (
          'US\$20',
          0,
          5,
          'US\$20',
          20.0,
          'USD',
          CandidateScaleKind.none,
          NumericGroupingStyle.none,
        ),
        (
          'S\$15',
          0,
          4,
          'S\$15',
          15.0,
          'SGD',
          CandidateScaleKind.none,
          NumericGroupingStyle.none,
        ),
        (
          '\$12',
          0,
          3,
          '\$12',
          12.0,
          'USD',
          CandidateScaleKind.none,
          NumericGroupingStyle.none,
        ),
        (
          'SGD 50',
          0,
          6,
          'SGD 50',
          50.0,
          'SGD',
          CandidateScaleKind.none,
          NumericGroupingStyle.none,
        ),
        (
          'USD 20',
          0,
          6,
          'USD 20',
          20.0,
          'USD',
          CandidateScaleKind.none,
          NumericGroupingStyle.none,
        ),
        (
          'RM 50',
          0,
          5,
          'RM 50',
          50.0,
          'MYR',
          CandidateScaleKind.none,
          NumericGroupingStyle.none,
        ),
        (
          'Rp25.000',
          0,
          8,
          'Rp25.000',
          25000.0,
          'IDR',
          CandidateScaleKind.none,
          NumericGroupingStyle.dotThousands,
        ),
        (
          'JPY 500',
          0,
          7,
          'JPY 500',
          500.0,
          'JPY',
          CandidateScaleKind.none,
          NumericGroupingStyle.none,
        ),
        (
          'SAR 100',
          0,
          7,
          'SAR 100',
          100.0,
          'SAR',
          CandidateScaleKind.none,
          NumericGroupingStyle.none,
        ),
        (
          '€10',
          0,
          3,
          '€10',
          10.0,
          'EUR',
          CandidateScaleKind.none,
          NumericGroupingStyle.none,
        ),
        (
          '30万円',
          0,
          4,
          '30万円',
          300000.0,
          'JPY',
          CandidateScaleKind.cjkWan,
          NumericGroupingStyle.none,
        ),
        (
          '3億円',
          0,
          3,
          '3億円',
          300000000.0,
          'JPY',
          CandidateScaleKind.cjkYi,
          NumericGroupingStyle.none,
        ),
        (
          '300rb IDR',
          0,
          9,
          '300rb IDR',
          300000.0,
          'IDR',
          CandidateScaleKind.ribu,
          NumericGroupingStyle.none,
        ),
        (
          'USD 200rb',
          0,
          9,
          'USD 200rb',
          200000.0,
          'USD',
          CandidateScaleKind.ribu,
          NumericGroupingStyle.none,
        ),
        // B3 decision (Step B1.3): bare `¥3000` and `￥3000` must NOT blindly
        // default to JPY without Japanese disambiguating context; covered below
        // via contextual `¥`/`￥` & ambiguity assertions.
        (
          'CN¥3000',
          0,
          7,
          'CN¥3000',
          3000.0,
          'CNY',
          CandidateScaleKind.none,
          NumericGroupingStyle.none,
        ),
        (
          'JPY 3000',
          0,
          8,
          'JPY 3000',
          3000.0,
          'JPY',
          CandidateScaleKind.none,
          NumericGroupingStyle.none,
        ),
      ];

      for (final tc in cases) {
        final result = AmountCandidateExtractor.extract(tc.$1);
        _expectSpanAndOrderIntegrity(tc.$1, result);
        expect(result.length, 1, reason: 'Input: ${tc.$1}');
        final c = result.single;
        expect(c.start, tc.$2, reason: 'Input: ${tc.$1}');
        expect(c.end, tc.$3, reason: 'Input: ${tc.$1}');
        expect(c.rawText, tc.$4, reason: 'Input: ${tc.$1}');
        expect(c.kind, CandidateTokenKind.currencyQualifiedNumber);
        expect(c.normalizedValue, tc.$5);
        expect(c.currencyCode, tc.$6);
        expect(c.currencySource, ExtractedCurrencySource.explicit);
        expect(c.scale.kind, tc.$7);
        expect(c.groupingStyle, tc.$8);
        expect(c.isValid, isTrue);
      }

      // B3 contextual bare ¥/￥ disambiguation vs explicit ambiguity:
      for (final bare in const ['¥3000', '￥3000']) {
        final bareRes = AmountCandidateExtractor.extract(bare);
        _expectSpanAndOrderIntegrity(bare, bareRes);
        expect(bareRes.single.currencyCode, isNull, reason: 'Input: $bare');
        expect(bareRes.single.currencySource, ExtractedCurrencySource.none);
        expect(AmountCandidateExtractor.hasAmbiguousCurrencySymbol(bare),
            isTrue);
      }

      final jaCtx = AmountCandidateExtractor.extract('ランチ ¥900');
      expect(jaCtx.single.currencyCode, 'JPY');
      expect(jaCtx.single.normalizedValue, 900.0);

      final zhCtx = AmountCandidateExtractor.extract('支付 ¥50');
      expect(zhCtx.single.currencyCode, 'CNY');
      expect(zhCtx.single.normalizedValue, 50.0);
    });

    test(
        'P22-CUR-02: Punctuation prefix boundary succeeds while mid-word/distant/orphan tokens do not bind',
        () {
      // Valid after punctuation
      const srcParen = '(\$12)';
      final resParen = AmountCandidateExtractor.extract(srcParen);
      _expectSpanAndOrderIntegrity(srcParen, resParen);
      expect(resParen.single.start, 1);
      expect(resParen.single.end, 4);
      expect(resParen.single.rawText, '\$12');
      expect(resParen.single.currencyCode, 'USD');

      const srcColon = 'Harga:S\$15';
      final resColon = AmountCandidateExtractor.extract(srcColon);
      _expectSpanAndOrderIntegrity(srcColon, resColon);
      expect(resColon.single.start, 6);
      expect(resColon.single.end, 10);
      expect(resColon.single.rawText, 'S\$15');
      expect(resColon.single.currencyCode, 'SGD');

      // Mid-word prefixes must not bind
      for (final midWord in const ['testS\$15', 'plus\$12', 'hargaUSD 20']) {
        final r = AmountCandidateExtractor.extract(midWord);
        _expectSpanAndOrderIntegrity(midWord, r);
        expect(r.length, 1, reason: 'Input: $midWord');
        expect(r.single.kind, CandidateTokenKind.integer);
        expect(r.single.currencyCode, isNull);
        expect(r.single.currencySource, ExtractedCurrencySource.none);
      }

      // Orphan currency without number produces empty list
      expect(
          AmountCandidateExtractor.extract('Bayar USD tanpa angka'), isEmpty);

      // Distant currency token must not leak (OQ-P2-5)
      const distant = 'Dompet USD untuk bayar nasi 15000';
      final resDistant = AmountCandidateExtractor.extract(distant);
      _expectSpanAndOrderIntegrity(distant, resDistant);
      expect(resDistant.length, 1);
      expect(resDistant.single.rawText, '15000');
      expect(resDistant.single.currencyCode, isNull);
      expect(resDistant.single.currencySource, ExtractedCurrencySource.none);
    });
  });

  group('Group F — Currency Prefix Precedence & Isolation (P22-CCY)', () {
    test(
        'P22-CCY-01: Shared currency token between two numbers binds right-hand prefix and revokes left suffix',
        () {
      final cases = <(
        String input,
        ({
          int s,
          int e,
          String raw,
          double val,
          CandidateTokenKind kind,
          CandidateScaleKind scaleKind,
          String? curr,
          ExtractedCurrencySource src,
        }) left,
        ({
          int s,
          int e,
          String raw,
          double val,
          CandidateTokenKind kind,
          CandidateScaleKind scaleKind,
          String? curr,
          ExtractedCurrencySource src,
        }) right,
      )>[
        (
          '2 JPY 500',
          (
            s: 0,
            e: 1,
            raw: '2',
            val: 2.0,
            kind: CandidateTokenKind.integer,
            scaleKind: CandidateScaleKind.none,
            curr: null,
            src: ExtractedCurrencySource.none,
          ),
          (
            s: 2,
            e: 9,
            raw: 'JPY 500',
            val: 500.0,
            kind: CandidateTokenKind.currencyQualifiedNumber,
            scaleKind: CandidateScaleKind.none,
            curr: 'JPY',
            src: ExtractedCurrencySource.explicit,
          ),
        ),
        (
          '2rb JPY 500',
          (
            s: 0,
            e: 3,
            raw: '2rb',
            val: 2000.0,
            kind: CandidateTokenKind.scaledNumber,
            scaleKind: CandidateScaleKind.ribu,
            curr: 'IDR',
            src: ExtractedCurrencySource.contextualId,
          ),
          (
            s: 4,
            e: 11,
            raw: 'JPY 500',
            val: 500.0,
            kind: CandidateTokenKind.currencyQualifiedNumber,
            scaleKind: CandidateScaleKind.none,
            curr: 'JPY',
            src: ExtractedCurrencySource.explicit,
          ),
        ),
        (
          '20 USD 500',
          (
            s: 0,
            e: 2,
            raw: '20',
            val: 20.0,
            kind: CandidateTokenKind.integer,
            scaleKind: CandidateScaleKind.none,
            curr: null,
            src: ExtractedCurrencySource.none,
          ),
          (
            s: 3,
            e: 10,
            raw: 'USD 500',
            val: 500.0,
            kind: CandidateTokenKind.currencyQualifiedNumber,
            scaleKind: CandidateScaleKind.none,
            curr: 'USD',
            src: ExtractedCurrencySource.explicit,
          ),
        ),
        (
          '100 SGD 200',
          (
            s: 0,
            e: 3,
            raw: '100',
            val: 100.0,
            kind: CandidateTokenKind.integer,
            scaleKind: CandidateScaleKind.none,
            curr: null,
            src: ExtractedCurrencySource.none,
          ),
          (
            s: 4,
            e: 11,
            raw: 'SGD 200',
            val: 200.0,
            kind: CandidateTokenKind.currencyQualifiedNumber,
            scaleKind: CandidateScaleKind.none,
            curr: 'SGD',
            src: ExtractedCurrencySource.explicit,
          ),
        ),
        (
          '2 US\$ 20',
          (
            s: 0,
            e: 1,
            raw: '2',
            val: 2.0,
            kind: CandidateTokenKind.integer,
            scaleKind: CandidateScaleKind.none,
            curr: null,
            src: ExtractedCurrencySource.none,
          ),
          (
            s: 2,
            e: 8,
            raw: 'US\$ 20',
            val: 20.0,
            kind: CandidateTokenKind.currencyQualifiedNumber,
            scaleKind: CandidateScaleKind.none,
            curr: 'USD',
            src: ExtractedCurrencySource.explicit,
          ),
        ),
        (
          '2 RM. 500',
          (
            s: 0,
            e: 1,
            raw: '2',
            val: 2.0,
            kind: CandidateTokenKind.integer,
            scaleKind: CandidateScaleKind.none,
            curr: null,
            src: ExtractedCurrencySource.none,
          ),
          (
            s: 2,
            e: 9,
            raw: 'RM. 500',
            val: 500.0,
            kind: CandidateTokenKind.currencyQualifiedNumber,
            scaleKind: CandidateScaleKind.none,
            curr: 'MYR',
            src: ExtractedCurrencySource.explicit,
          ),
        ),
      ];

      for (final tc in cases) {
        final result = AmountCandidateExtractor.extract(tc.$1);
        _expectSpanAndOrderIntegrity(tc.$1, result);
        expect(result.length, 2, reason: 'Input: ${tc.$1}');

        final l = result[0];
        expect(l.start, tc.$2.s, reason: 'Left start on ${tc.$1}');
        expect(l.end, tc.$2.e, reason: 'Left end on ${tc.$1}');
        expect(l.rawText, tc.$2.raw, reason: 'Left raw on ${tc.$1}');
        expect(l.normalizedValue, tc.$2.val);
        expect(l.kind, tc.$2.kind);
        expect(l.scale.kind, tc.$2.scaleKind);
        expect(l.currencyCode, tc.$2.curr);
        expect(l.currencySource, tc.$2.src);

        final r = result[1];
        expect(r.start, tc.$3.s, reason: 'Right start on ${tc.$1}');
        expect(r.end, tc.$3.e, reason: 'Right end on ${tc.$1}');
        expect(r.rawText, tc.$3.raw, reason: 'Right raw on ${tc.$1}');
        expect(r.normalizedValue, tc.$3.val);
        expect(r.kind, tc.$3.kind);
        expect(r.scale.kind, tc.$3.scaleKind);
        expect(r.currencyCode, tc.$3.curr);
        expect(r.currencySource, tc.$3.src);
      }
    });

    test(
        'P22-CCY-02: Separate multi-currency candidates stay isolated with no inheritance or FX',
        () {
      // USD 20 atau 300rb
      const srcMixed = 'USD 20 atau 300rb';
      final resMixed = AmountCandidateExtractor.extract(srcMixed);
      _expectSpanAndOrderIntegrity(srcMixed, resMixed);
      expect(resMixed.length, 2);
      expect(resMixed[0].rawText, 'USD 20');
      expect(resMixed[0].start, 0);
      expect(resMixed[0].end, 6);
      expect(resMixed[0].normalizedValue, 20.0);
      expect(resMixed[0].currencyCode, 'USD');
      expect(resMixed[0].currencySource, ExtractedCurrencySource.explicit);
      expect(resMixed[1].rawText, '300rb');
      expect(resMixed[1].start, 12);
      expect(resMixed[1].end, 17);
      expect(resMixed[1].normalizedValue, 300000.0);
      expect(resMixed[1].currencyCode, 'IDR');
      expect(resMixed[1].currencySource, ExtractedCurrencySource.contextualId);

      // JPY 500 dan USD 20
      const srcTwoPrefixes = 'JPY 500 dan USD 20';
      final resTwoPrefixes = AmountCandidateExtractor.extract(srcTwoPrefixes);
      _expectSpanAndOrderIntegrity(srcTwoPrefixes, resTwoPrefixes);
      expect(resTwoPrefixes.length, 2);
      expect(resTwoPrefixes[0].rawText, 'JPY 500');
      expect(resTwoPrefixes[0].start, 0);
      expect(resTwoPrefixes[0].end, 7);
      expect(resTwoPrefixes[0].normalizedValue, 500.0);
      expect(resTwoPrefixes[0].currencyCode, 'JPY');
      expect(
          resTwoPrefixes[0].currencySource, ExtractedCurrencySource.explicit);
      expect(resTwoPrefixes[1].rawText, 'USD 20');
      expect(resTwoPrefixes[1].start, 12);
      expect(resTwoPrefixes[1].end, 18);
      expect(resTwoPrefixes[1].normalizedValue, 20.0);
      expect(resTwoPrefixes[1].currencyCode, 'USD');
      expect(
          resTwoPrefixes[1].currencySource, ExtractedCurrencySource.explicit);

      // 2 USD atau 3 JPY
      const srcTwoSuffixes = '2 USD atau 3 JPY';
      final resTwoSuffixes = AmountCandidateExtractor.extract(srcTwoSuffixes);
      _expectSpanAndOrderIntegrity(srcTwoSuffixes, resTwoSuffixes);
      expect(resTwoSuffixes.length, 2);
      expect(resTwoSuffixes[0].rawText, '2 USD');
      expect(resTwoSuffixes[0].start, 0);
      expect(resTwoSuffixes[0].end, 5);
      expect(resTwoSuffixes[0].normalizedValue, 2.0);
      expect(resTwoSuffixes[0].currencyCode, 'USD');
      expect(
          resTwoSuffixes[0].currencySource, ExtractedCurrencySource.explicit);
      expect(resTwoSuffixes[1].rawText, '3 JPY');
      expect(resTwoSuffixes[1].start, 11);
      expect(resTwoSuffixes[1].end, 16);
      expect(resTwoSuffixes[1].normalizedValue, 3.0);
      expect(resTwoSuffixes[1].currencyCode, 'JPY');
      expect(
          resTwoSuffixes[1].currencySource, ExtractedCurrencySource.explicit);
    });
  });

  group('Group G — Negative Numbers and Ranges (P22-MIN)', () {
    test(
        'P22-MIN-01: Subtraction and range extract unsigned candidates without arithmetic',
        () {
      const subSrc = '200rb - 50rb';
      final subRes = AmountCandidateExtractor.extract(subSrc);
      _expectSpanAndOrderIntegrity(subSrc, subRes);
      expect(subRes.length, 2);
      expect(subRes[0].rawText, '200rb');
      expect(subRes[0].normalizedValue, 200000.0);
      expect(subRes[0].isNegative, isFalse);
      expect(subRes[0].isValid, isTrue);
      expect(subRes[1].rawText, '50rb');
      expect(subRes[1].normalizedValue, 50000.0);
      expect(subRes[1].isNegative, isFalse);
      expect(subRes[1].isValid, isTrue);

      const rangeSrc = '300-350rb';
      final rangeRes = AmountCandidateExtractor.extract(rangeSrc);
      _expectSpanAndOrderIntegrity(rangeSrc, rangeRes);
      expect(rangeRes.length, 2);
      expect(rangeRes[0].rawText, '300');
      expect(rangeRes[0].kind, CandidateTokenKind.integer);
      expect(rangeRes[0].normalizedValue, 300.0);
      expect(rangeRes[0].isNegative, isFalse);
      expect(rangeRes[0].isValid, isTrue);
      expect(rangeRes[1].rawText, '350rb');
      expect(rangeRes[1].kind, CandidateTokenKind.scaledNumber);
      expect(rangeRes[1].normalizedValue, 350000.0);
      expect(rangeRes[1].isNegative, isFalse);
      expect(rangeRes[1].isValid, isTrue);

      // Tight binary subtraction ("200rb -50rb") after left candidate token
      // must extract both unsigned valid candidates without unary negation.
      const tightSubSrc = '200rb -50rb';
      final tightSubRes = AmountCandidateExtractor.extract(tightSubSrc);
      _expectSpanAndOrderIntegrity(tightSubSrc, tightSubRes);
      expect(tightSubRes.length, 2);
      expect(tightSubRes[0].start, 0);
      expect(tightSubRes[0].end, 5);
      expect(tightSubRes[0].rawText, '200rb');
      expect(tightSubRes[0].normalizedValue, 200000.0);
      expect(tightSubRes[0].currencyCode, 'IDR');
      expect(
          tightSubRes[0].currencySource, ExtractedCurrencySource.contextualId);
      expect(tightSubRes[0].isNegative, isFalse);
      expect(tightSubRes[0].isValid, isTrue);
      expect(tightSubRes[1].start, 7);
      expect(tightSubRes[1].end, 11);
      expect(tightSubRes[1].rawText, '50rb');
      expect(tightSubRes[1].normalizedValue, 50000.0);
      expect(tightSubRes[1].currencyCode, 'IDR');
      expect(
          tightSubRes[1].currencySource, ExtractedCurrencySource.contextualId);
      expect(tightSubRes[1].isNegative, isFalse);
      expect(tightSubRes[1].isValid, isTrue);
    });

    test(
        'P22-MIN-02: Unary negative is invalid/negative while spaced hyphen acts as separator',
        () {
      const unarySrc = '-50000';
      final unaryRes = AmountCandidateExtractor.extract(unarySrc);
      _expectSpanAndOrderIntegrity(unarySrc, unaryRes);
      expect(unaryRes.length, 1);
      final u = unaryRes.single;
      expect(u.rawText, '-50000');
      expect(u.start, 0);
      expect(u.end, 6);
      expect(u.kind, CandidateTokenKind.unsupportedNumericToken);
      expect(u.isNegative, isTrue);
      expect(u.isValid, isFalse);
      expect(u.invalidReason, isNotEmpty);
      expect(u.parsedValue, -50000.0);
      expect(u.normalizedValue, -50000.0);

      // Mid-sentence unary negative after preceding word and space
      const midUnarySrc = 'Koreksi -50000';
      final midUnaryRes = AmountCandidateExtractor.extract(midUnarySrc);
      _expectSpanAndOrderIntegrity(midUnarySrc, midUnaryRes);
      expect(midUnaryRes.length, 1);
      final mu = midUnaryRes.single;
      expect(mu.start, 8);
      expect(mu.end, 14);
      expect(mu.rawText, '-50000');
      expect(mu.kind, CandidateTokenKind.unsupportedNumericToken);
      expect(mu.isNegative, isTrue);
      expect(mu.isValid, isFalse);
      expect(mu.invalidReason, isNotEmpty);
      expect(mu.parsedValue, -50000.0);
      expect(mu.normalizedValue, -50000.0);
      expect(mu.currencyCode, isNull);
      expect(mu.currencySource, ExtractedCurrencySource.none);

      const spacedDashSrc = '- 50000';
      final spacedDashRes = AmountCandidateExtractor.extract(spacedDashSrc);
      _expectSpanAndOrderIntegrity(spacedDashSrc, spacedDashRes);
      expect(spacedDashRes.length, 1);
      final s = spacedDashRes.single;
      expect(s.rawText, '50000');
      expect(s.start, 2);
      expect(s.end, 7);
      expect(s.kind, CandidateTokenKind.integer);
      expect(s.normalizedValue, 50000.0);
      expect(s.isNegative, isFalse);
      expect(s.isValid, isTrue);
    });
  });

  group('Group H — Malformed Numeric & Overflow Handling (P22-INV)', () {
    test(
        'P22-INV-01: Malformed separators, invalid grouping, and stacked scales fail safely alongside valid tokens',
        () {
      const src =
          'Bayar 12..50 lalu 1.23.45 dan 1,23,45 serta 100 jt rb lalu 15000';
      final result = AmountCandidateExtractor.extract(src);

      _expectSpanAndOrderIntegrity(src, result);
      expect(result.length, 5);

      for (int i = 0; i < 4; i++) {
        expect(
          result[i].kind,
          CandidateTokenKind.unsupportedNumericToken,
          reason: 'Token ${result[i].rawText} should be unsupported',
        );
        expect(result[i].groupingStyle, NumericGroupingStyle.malformed);
        expect(result[i].isValid, isFalse);
        expect(result[i].invalidReason, isNotNull);
        expect(result[i].invalidReason, isNotEmpty);
        expect(result[i].parsedValue, isNull);
        expect(result[i].normalizedValue, isNull);
      }

      expect(result[0].rawText, '12..50');
      expect(result[1].rawText, '1.23.45');
      expect(result[2].rawText, '1,23,45');
      expect(result[3].rawText, '100 jt rb');

      expect(result[4].rawText, '15000');
      expect(result[4].kind, CandidateTokenKind.integer);
      expect(result[4].normalizedValue, 15000.0);
      expect(result[4].isValid, isTrue);

      // Stacked CJK scale suffixes must fail safely alongside valid CJK scaled tokens.
      const cjkStackedSrc = 'Bayar 3万千 dan 5千';
      final cjkStackedRes = AmountCandidateExtractor.extract(cjkStackedSrc);
      _expectSpanAndOrderIntegrity(cjkStackedSrc, cjkStackedRes);
      expect(cjkStackedRes.length, 2);
      expect(cjkStackedRes[0].start, 6);
      expect(cjkStackedRes[0].end, 9);
      expect(cjkStackedRes[0].rawText, '3万千');
      expect(cjkStackedRes[0].kind, CandidateTokenKind.unsupportedNumericToken);
      expect(cjkStackedRes[0].groupingStyle, NumericGroupingStyle.malformed);
      expect(cjkStackedRes[0].isValid, isFalse);
      expect(cjkStackedRes[0].invalidReason, isNotNull);
      expect(cjkStackedRes[0].invalidReason, isNotEmpty);
      expect(cjkStackedRes[0].parsedValue, isNull);
      expect(cjkStackedRes[0].normalizedValue, isNull);
      expect(cjkStackedRes[1].start, 14);
      expect(cjkStackedRes[1].end, 16);
      expect(cjkStackedRes[1].rawText, '5千');
      expect(cjkStackedRes[1].kind, CandidateTokenKind.scaledNumber);
      expect(cjkStackedRes[1].scale.kind, CandidateScaleKind.cjkQian);
      expect(cjkStackedRes[1].normalizedValue, 5000.0);
      expect(cjkStackedRes[1].isValid, isTrue);

      // Standalone scale words without numeric cores produce zero candidates.
      expect(AmountCandidateExtractor.extract('rb juta 千'), isEmpty);
    });

    test(
        'P22-INV-02: Extremely long or overflowed numeric tokens are safely marked invalid non-finite',
        () {
      final rawOverflow = '9' * 400;
      final resRaw = AmountCandidateExtractor.extract(rawOverflow);
      _expectSpanAndOrderIntegrity(rawOverflow, resRaw);
      expect(resRaw.length, 1);
      expect(resRaw.single.kind, CandidateTokenKind.unsupportedNumericToken);
      expect(resRaw.single.isValid, isFalse);
      expect(resRaw.single.invalidReason, contains('overflow'));
      expect(resRaw.single.parsedValue, isNull);
      expect(resRaw.single.normalizedValue, isNull);

      final scaledOverflow = '${'9' * 305} jt';
      final resScaled = AmountCandidateExtractor.extract(scaledOverflow);
      _expectSpanAndOrderIntegrity(scaledOverflow, resScaled);
      expect(resScaled.length, 1);
      expect(resScaled.single.kind, CandidateTokenKind.unsupportedNumericToken);
      expect(resScaled.single.scale.kind, CandidateScaleKind.juta);
      expect(resScaled.single.isValid, isFalse);
      expect(resScaled.single.invalidReason, contains('overflow'));
      expect(resScaled.single.normalizedValue, isNull);
    });
  });

  group('Group I — Source Span & UTF-16 Integrity (P22-SP)', () {
    test(
        'P22-SP-01: Non-BMP surrogate pairs before, between, and around multiple candidates',
        () {
      const emojiPrefix = '😀 beli 15000';
      final r1 = AmountCandidateExtractor.extract(emojiPrefix);
      _expectSpanAndOrderIntegrity(emojiPrefix, r1);
      expect(r1.single.start, 8);
      expect(r1.single.end, 13);
      expect(r1.single.rawText, '15000');
      expect(r1.single.normalizedValue, 15000.0);

      const doubleEmoji = '☕💰 beli 25000';
      final r2 = AmountCandidateExtractor.extract(doubleEmoji);
      _expectSpanAndOrderIntegrity(doubleEmoji, r2);
      expect(r2.single.start, 9);
      expect(r2.single.end, 14);
      expect(r2.single.rawText, '25000');
      expect(r2.single.normalizedValue, 25000.0);

      const betweenEmoji = '15000 😀 25rb 💰 30万円';
      final r3 = AmountCandidateExtractor.extract(betweenEmoji);
      _expectSpanAndOrderIntegrity(betweenEmoji, r3);
      expect(r3.length, 3);
      expect(r3[0].start, 0);
      expect(r3[0].end, 5);
      expect(r3[0].rawText, '15000');
      expect(r3[1].start, 9);
      expect(r3[1].end, 13);
      expect(r3[1].rawText, '25rb');
      expect(r3[1].normalizedValue, 25000.0);
      expect(r3[2].start, 17);
      expect(r3[2].end, 21);
      expect(r3[2].rawText, '30万円');
      expect(r3[2].normalizedValue, 300000.0);
    });

    test(
        'P22-SP-02: Arabic mid-token & trailing harakat, fullwidth punctuation, and collapsed whitespace',
        () {
      const midHarakat = 'أنفقت ٢٠ ريالًا';
      final rMid = AmountCandidateExtractor.extract(midHarakat);
      _expectSpanAndOrderIntegrity(midHarakat, rMid);
      expect(rMid.length, 1);
      expect(rMid.single.start, 6);
      expect(rMid.single.end, 15);
      expect(rMid.single.rawText, '٢٠ ريالًا');
      expect(rMid.single.normalizedValue, 20.0);
      expect(rMid.single.currencyCode, 'SAR');
      expect(rMid.single.currencySource, ExtractedCurrencySource.explicit);

      const trailingHarakat = 'دفعت ٢٠ ريالً اليوم';
      final rTrail = AmountCandidateExtractor.extract(trailingHarakat);
      _expectSpanAndOrderIntegrity(trailingHarakat, rTrail);
      expect(rTrail.length, 1);
      expect(rTrail.single.start, 5);
      expect(rTrail.single.end, 13);
      expect(rTrail.single.rawText, '٢٠ ريالً');
      expect(
        trailingHarakat.substring(rTrail.single.start, rTrail.single.end),
        '٢٠ ريالً',
      );
      expect(rTrail.single.rawText.endsWith(' '), isFalse);
      expect(rTrail.single.normalizedValue, 20.0);
      expect(rTrail.single.currencyCode, 'SAR');
      expect(rTrail.single.currencySource, ExtractedCurrencySource.explicit);

      const fullwidth = 'Beli １，０００円';
      final rFw = AmountCandidateExtractor.extract(fullwidth);
      _expectSpanAndOrderIntegrity(fullwidth, rFw);
      expect(rFw.length, 1);
      expect(rFw.single.start, 5);
      expect(rFw.single.end, 11);
      expect(rFw.single.rawText, '１，０００円');
      expect(rFw.single.normalizedValue, 1000.0);
      expect(rFw.single.currencyCode, 'JPY');

      const spaces = '  Beli   2   botol   10000  ';
      final rSp = AmountCandidateExtractor.extract(spaces);
      _expectSpanAndOrderIntegrity(spaces, rSp);
      expect(rSp.length, 2);
      expect(rSp[0].start, 9);
      expect(rSp[0].end, 10);
      expect(rSp[0].rawText, '2');
      expect(rSp[1].start, 21);
      expect(rSp[1].end, 26);
      expect(rSp[1].rawText, '10000');

      const mixedUnicode = '☕ \u200Fأنفقت   ٢٠   ريالًا  +  １，０００円 + 1.500 rb';
      expect(mixedUnicode.length, 44);
      final rMix = AmountCandidateExtractor.extract(mixedUnicode);
      _expectSpanAndOrderIntegrity(mixedUnicode, rMix);
      expect(rMix.length, 3);
      expect(rMix[0].start, 11);
      expect(rMix[0].end, 22);
      expect(rMix[0].rawText, '٢٠   ريالًا');
      expect(
        mixedUnicode.substring(rMix[0].start, rMix[0].end),
        '٢٠   ريالًا',
      );
      expect(rMix[0].normalizedValue, 20.0);
      expect(rMix[0].currencyCode, 'SAR');
      expect(rMix[0].currencySource, ExtractedCurrencySource.explicit);
      expect(rMix[1].start, 27);
      expect(rMix[1].end, 33);
      expect(rMix[1].rawText, '１，０００円');
      expect(
        mixedUnicode.substring(rMix[1].start, rMix[1].end),
        '１，０００円',
      );
      expect(rMix[1].normalizedValue, 1000.0);
      expect(rMix[1].currencyCode, 'JPY');
      expect(rMix[1].currencySource, ExtractedCurrencySource.explicit);
      expect(rMix[2].start, 36);
      expect(rMix[2].end, 44);
      expect(rMix[2].rawText, '1.500 rb');
      expect(
        mixedUnicode.substring(rMix[2].start, rMix[2].end),
        '1.500 rb',
      );
      expect(rMix[2].normalizedValue, 1500000.0);
      expect(rMix[2].currencyCode, 'IDR');
      expect(rMix[2].currencySource, ExtractedCurrencySource.contextualId);
    });
  });

  group('Group J — Candidate Ordering and Overlap Resolution (P22-OV)', () {
    test(
        'P22-OV-01: Priority resolution prevents nested, partial, and duplicate sub-tokens',
        () {
      // Nested / partial claim: currency+scale > scale > integer
      const nestedInput = '30万円 dan Rp 50rb dan 20%';
      final nestedRes = AmountCandidateExtractor.extract(nestedInput);
      _expectSpanAndOrderIntegrity(nestedInput, nestedRes);
      expect(nestedRes.length, 3);
      expect(nestedRes[0].start, 0);
      expect(nestedRes[0].end, 4);
      expect(nestedRes[0].rawText, '30万円');
      expect(nestedRes[0].kind, CandidateTokenKind.currencyQualifiedNumber);
      expect(nestedRes[0].normalizedValue, 300000.0);
      expect(nestedRes[0].currencyCode, 'JPY');
      expect(nestedRes[0].currencySource, ExtractedCurrencySource.explicit);
      expect(nestedRes[1].start, 9);
      expect(nestedRes[1].end, 16);
      expect(nestedRes[1].rawText, 'Rp 50rb');
      expect(nestedRes[1].kind, CandidateTokenKind.currencyQualifiedNumber);
      expect(nestedRes[1].normalizedValue, 50000.0);
      expect(nestedRes[1].currencyCode, 'IDR');
      expect(nestedRes[1].currencySource, ExtractedCurrencySource.explicit);
      expect(nestedRes[2].start, 21);
      expect(nestedRes[2].end, 24);
      expect(nestedRes[2].rawText, '20%');
      expect(nestedRes[2].kind, CandidateTokenKind.percentage);
      expect(nestedRes[2].currencyCode, isNull);
      expect(nestedRes[2].currencySource, ExtractedCurrencySource.none);

      // Adjacent non-overlapping & repeated equal values in ascending source order
      const adjRepeat = '25rb,30rb dan 50rb atau 50rb';
      final adjRes = AmountCandidateExtractor.extract(adjRepeat);
      _expectSpanAndOrderIntegrity(adjRepeat, adjRes);
      expect(adjRes.length, 4);
      expect(adjRes.map((c) => c.rawText).toList(), [
        '25rb',
        '30rb',
        '50rb',
        '50rb',
      ]);
      expect(adjRes[2].start, 14);
      expect(adjRes[2].end, 18);
      expect(adjRes[3].start, 24);
      expect(adjRes[3].end, 28);
    });

    test(
        'P22-OV-02: Separate overlap components and consecutive precedence chains stay ordered',
        () {
      // Two independent precedence components in the same sentence
      const separateComponents = '2 JPY 500 dan 3rb USD 20';
      final sepRes = AmountCandidateExtractor.extract(separateComponents);
      _expectSpanAndOrderIntegrity(separateComponents, sepRes);
      expect(sepRes.length, 4);
      expect(sepRes[0].start, 0);
      expect(sepRes[0].end, 1);
      expect(sepRes[0].rawText, '2');
      expect(sepRes[0].currencyCode, isNull);
      expect(sepRes[0].currencySource, ExtractedCurrencySource.none);
      expect(sepRes[1].start, 2);
      expect(sepRes[1].end, 9);
      expect(sepRes[1].rawText, 'JPY 500');
      expect(sepRes[1].currencyCode, 'JPY');
      expect(sepRes[1].currencySource, ExtractedCurrencySource.explicit);
      expect(sepRes[2].start, 14);
      expect(sepRes[2].end, 17);
      expect(sepRes[2].rawText, '3rb');
      expect(sepRes[2].currencyCode, 'IDR');
      expect(sepRes[2].currencySource, ExtractedCurrencySource.contextualId);
      expect(sepRes[3].start, 18);
      expect(sepRes[3].end, 24);
      expect(sepRes[3].rawText, 'USD 20');
      expect(sepRes[3].currencyCode, 'USD');
      expect(sepRes[3].currencySource, ExtractedCurrencySource.explicit);

      // Malformed candidate claiming entire broken token prevents splitting into valid numbers
      const malformedOverlap = '12..50 dan 100 jt rb dan 50rb';
      final malRes = AmountCandidateExtractor.extract(malformedOverlap);
      _expectSpanAndOrderIntegrity(malformedOverlap, malRes);
      expect(malRes.length, 3);
      expect(malRes[0].rawText, '12..50');
      expect(malRes[0].kind, CandidateTokenKind.unsupportedNumericToken);
      expect(malRes[0].isValid, isFalse);
      expect(malRes[1].rawText, '100 jt rb');
      expect(malRes[1].kind, CandidateTokenKind.unsupportedNumericToken);
      expect(malRes[1].isValid, isFalse);
      expect(malRes[2].rawText, '50rb');
      expect(malRes[2].isValid, isTrue);
      expect(malRes[2].normalizedValue, 50000.0);
    });
  });

  group(
      'Group K — Empty, Compatibility, and Multi-Transaction Extraction (P22-EMP / P22-QTY / P22-REG)',
      () {
    test(
        'P22-EMP-01: Empty and whitespace-only inputs return unmodifiable empty list',
        () {
      for (final empty in const ['', '   ', '\t\n  ', '\u200E \u064B  ']) {
        final result = AmountCandidateExtractor.extract(empty);
        expect(result, isEmpty, reason: 'Input len: ${empty.length}');
        expect(
          () => result.add(
            ExtractedAmountCandidate.create(
              sourceText: '1',
              start: 0,
              end: 1,
              rawText: '1',
              parsedValue: 1.0,
              normalizedValue: 1.0,
              kind: CandidateTokenKind.integer,
            ),
          ),
          throwsUnsupportedError,
        );
      }
    });

    test(
        'P22-QTY-01: Quantity, unit price, and multi-transaction inputs preserve all raw candidates without arithmetic',
        () {
      const qtyNominal = 'Beli 2 botol 10000';
      final rQty = AmountCandidateExtractor.extract(qtyNominal);
      _expectSpanAndOrderIntegrity(qtyNominal, rQty);
      expect(rQty.length, 2);
      expect(rQty[0].rawText, '2');
      expect(rQty[0].normalizedValue, 2.0);
      expect(rQty[1].rawText, '10000');
      expect(rQty[1].normalizedValue, 10000.0);

      const multiTx = 'Beli 2 roti 5000 dan susu 10000';
      final rMulti = AmountCandidateExtractor.extract(multiTx);
      _expectSpanAndOrderIntegrity(multiTx, rMulti);
      expect(rMulti.length, 3);
      expect(rMulti[0].rawText, '2');
      expect(rMulti[0].start, 5);
      expect(rMulti[0].end, 6);
      expect(rMulti[0].normalizedValue, 2.0);
      expect(rMulti[1].rawText, '5000');
      expect(rMulti[1].start, 12);
      expect(rMulti[1].end, 16);
      expect(rMulti[1].normalizedValue, 5000.0);
      expect(rMulti[2].rawText, '10000');
      expect(rMulti[2].start, 26);
      expect(rMulti[2].end, 31);
      expect(rMulti[2].normalizedValue, 10000.0);

      // Descriptive numbers are preserved untouched by Phase 2.2 extraction
      // (role classification/filtering belongs to Phase 2.3 Context Scoring).
      const descriptorSrc = 'Beli kamar 4 size 38';
      final rDesc = AmountCandidateExtractor.extract(descriptorSrc);
      _expectSpanAndOrderIntegrity(descriptorSrc, rDesc);
      expect(rDesc.length, 2);
      expect(rDesc[0].start, 11);
      expect(rDesc[0].end, 12);
      expect(rDesc[0].rawText, '4');
      expect(rDesc[0].kind, CandidateTokenKind.integer);
      expect(rDesc[0].normalizedValue, 4.0);
      expect(rDesc[0].currencyCode, isNull);
      expect(rDesc[0].currencySource, ExtractedCurrencySource.none);
      expect(rDesc[0].isValid, isTrue);
      expect(rDesc[1].start, 18);
      expect(rDesc[1].end, 20);
      expect(rDesc[1].rawText, '38');
      expect(rDesc[1].kind, CandidateTokenKind.integer);
      expect(rDesc[1].normalizedValue, 38.0);
      expect(rDesc[1].currencyCode, isNull);
      expect(rDesc[1].currencySource, ExtractedCurrencySource.none);
      expect(rDesc[1].isValid, isTrue);
    });

    test(
        'P22-REG-01: Legacy QuickCaptureParser remains isolated and unaffected alongside candidate extraction',
        () {
      final regressionSamples = <(
        String input,
        int start,
        int end,
        String rawText,
        double amount,
        String currency,
        ExtractedCurrencySource expectedExtractSource,
        CandidateTokenKind expectedKind,
      )>[
        (
          'Beli makan 25 ribu',
          11,
          18,
          '25 ribu',
          25000.0,
          'IDR',
          ExtractedCurrencySource.contextualId,
          CandidateTokenKind.scaledNumber,
        ),
        (
          'Makan ramen JPY 1000',
          12,
          20,
          'JPY 1000',
          1000.0,
          'JPY',
          ExtractedCurrencySource.explicit,
          CandidateTokenKind.currencyQualifiedNumber,
        ),
        (
          'Snack S\$ 15',
          6,
          11,
          'S\$ 15',
          15.0,
          'SGD',
          ExtractedCurrencySource.explicit,
          CandidateTokenKind.currencyQualifiedNumber,
        ),
        (
          'Belanja RM 35',
          8,
          13,
          'RM 35',
          35.0,
          'MYR',
          ExtractedCurrencySource.explicit,
          CandidateTokenKind.currencyQualifiedNumber,
        ),
        (
          'Buku \$ 12',
          5,
          9,
          '\$ 12',
          12.0,
          'USD',
          ExtractedCurrencySource.explicit,
          CandidateTokenKind.currencyQualifiedNumber,
        ),
        (
          'Beli buku Rp25.000',
          10,
          18,
          'Rp25.000',
          25000.0,
          'IDR',
          ExtractedCurrencySource.explicit,
          CandidateTokenKind.currencyQualifiedNumber,
        ),
      ];

      for (final sample in regressionSamples) {
        final extracted = AmountCandidateExtractor.extract(sample.$1);
        _expectSpanAndOrderIntegrity(sample.$1, extracted);
        expect(extracted.length, 1, reason: 'Extract len on ${sample.$1}');
        final c = extracted.single;
        expect(c.start, sample.$2, reason: 'Start on ${sample.$1}');
        expect(c.end, sample.$3, reason: 'End on ${sample.$1}');
        expect(c.rawText, sample.$4, reason: 'Raw on ${sample.$1}');
        expect(c.kind, sample.$8, reason: 'Kind on ${sample.$1}');
        expect(c.normalizedValue, sample.$5, reason: 'Val on ${sample.$1}');
        expect(c.currencyCode, sample.$6, reason: 'Curr on ${sample.$1}');
        expect(
          c.currencySource,
          sample.$7,
          reason: 'CurrSource on ${sample.$1}',
        );

        final parsedLegacy = QuickCaptureParser.parse(sample.$1);
        expect(parsedLegacy.length, 1, reason: 'Legacy len on ${sample.$1}');
        expect(parsedLegacy.first.amount, sample.$5);
        expect(parsedLegacy.first.detectedCurrency, sample.$6);
        expect(parsedLegacy.first.candidateAmounts, isEmpty);
      }
    });
  });
}
