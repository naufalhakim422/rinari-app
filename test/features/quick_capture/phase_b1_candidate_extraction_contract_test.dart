import 'package:flutter_test/flutter_test.dart';
import 'package:rinari_app/core/models/category_item.dart';
import 'package:rinari_app/core/parser/amount_candidate_extractor.dart';
import 'package:rinari_app/core/parser/multilingual_normalizer.dart';
import 'package:rinari_app/core/parser/quick_capture_ai_provider.dart';
import 'package:rinari_app/core/parser/quick_capture_parser.dart';

void main() {
  group('B1 Phase 2.1 — Internal Candidate Token Contract (P21-DC)', () {
    test('P21-DC-01: Valid standard integer construction', () {
      const src = 'Beli 2 botol';
      final candidate = ExtractedAmountCandidate.create(
        sourceText: src,
        start: 5,
        end: 6,
        rawText: '2',
        parsedValue: 2.0,
        normalizedValue: 2.0,
        kind: CandidateTokenKind.integer,
      );

      expect(candidate.start, 5);
      expect(candidate.end, 6);
      expect(candidate.rawText, '2');
      expect(candidate.parsedValue, 2.0);
      expect(candidate.normalizedValue, 2.0);
      expect(candidate.kind, CandidateTokenKind.integer);
      expect(candidate.isPercentage, isFalse);
      expect(candidate.currencyCode, isNull);
      expect(candidate.currencySource, ExtractedCurrencySource.none);
      expect(candidate.scale, CandidateScale.none);
      expect(candidate.hasUnsupportedFraction, isFalse);
      expect(candidate.fractionalPart, isNull);
      expect(candidate.isNegative, isFalse);
      expect(candidate.groupingStyle, NumericGroupingStyle.none);
      expect(candidate.isValid, isTrue);
      expect(candidate.invalidReason, isNull);
    });

    test('P21-DC-02: Negative start or start > end throws RangeError', () {
      const src = 'Beli 2 botol';

      expect(
        () => ExtractedAmountCandidate.create(
          sourceText: src,
          start: -1,
          end: 2,
          rawText: 'Be',
          parsedValue: 2.0,
          normalizedValue: 2.0,
          kind: CandidateTokenKind.integer,
        ),
        throwsRangeError,
      );

      expect(
        () => ExtractedAmountCandidate.create(
          sourceText: src,
          start: 5,
          end: 4,
          rawText: '',
          parsedValue: 2.0,
          normalizedValue: 2.0,
          kind: CandidateTokenKind.integer,
        ),
        throwsRangeError,
      );
    });

    test('P21-DC-03: Empty span start == end throws ArgumentError', () {
      const src = 'Beli 2 botol';

      expect(
        () => ExtractedAmountCandidate.create(
          sourceText: src,
          start: 5,
          end: 5,
          rawText: '',
          parsedValue: 2.0,
          normalizedValue: 2.0,
          kind: CandidateTokenKind.integer,
        ),
        throwsArgumentError,
      );
    });

    test(
        'P21-DC-04: Upper boundary check end > length throws RangeError and end == length succeeds',
        () {
      const src = 'Beli 20000';

      expect(
        () => ExtractedAmountCandidate.create(
          sourceText: src,
          start: 5,
          end: src.length + 1,
          rawText: '20000',
          parsedValue: 20000.0,
          normalizedValue: 20000.0,
          kind: CandidateTokenKind.integer,
        ),
        throwsRangeError,
      );

      final atBoundary = ExtractedAmountCandidate.create(
        sourceText: src,
        start: 5,
        end: src.length,
        rawText: '20000',
        parsedValue: 20000.0,
        normalizedValue: 20000.0,
        kind: CandidateTokenKind.integer,
      );
      expect(atBoundary.end, src.length);
      expect(atBoundary.rawText, '20000');
    });

    test(
        'P21-DC-05: rawText mismatch against sourceText.substring throws ArgumentError',
        () {
      const src = 'Beli 2 botol';

      expect(
        () => ExtractedAmountCandidate.create(
          sourceText: src,
          start: 5,
          end: 6,
          rawText: '3',
          parsedValue: 3.0,
          normalizedValue: 3.0,
          kind: CandidateTokenKind.integer,
        ),
        throwsArgumentError,
      );
    });

    test(
        'P21-DC-06: Integer without separator and thousands separator metadata',
        () {
      const srcPlain = 'Bayar 10000';
      final plain = ExtractedAmountCandidate.create(
        sourceText: srcPlain,
        start: 6,
        end: 11,
        rawText: '10000',
        parsedValue: 10000.0,
        normalizedValue: 10000.0,
        kind: CandidateTokenKind.integer,
        groupingStyle: NumericGroupingStyle.none,
      );
      expect(plain.hasUnsupportedFraction, isFalse);
      expect(plain.groupingStyle, NumericGroupingStyle.none);

      const srcGrouped = 'Bayar 25.000';
      final grouped = ExtractedAmountCandidate.create(
        sourceText: srcGrouped,
        start: 6,
        end: 12,
        rawText: '25.000',
        parsedValue: 25000.0,
        normalizedValue: 25000.0,
        kind: CandidateTokenKind.integer,
        groupingStyle: NumericGroupingStyle.dotThousands,
      );
      expect(grouped.parsedValue, 25000.0);
      expect(grouped.normalizedValue, 25000.0);
      expect(grouped.hasUnsupportedFraction, isFalse);
      expect(grouped.groupingStyle, NumericGroupingStyle.dotThousands);
    });

    test('P21-DC-07: Decimal preserves unrounded fraction and fractionalPart',
        () {
      const src = 'Harga 12.50';
      final decimal = ExtractedAmountCandidate.create(
        sourceText: src,
        start: 6,
        end: 11,
        rawText: '12.50',
        parsedValue: 12.5,
        normalizedValue: 12.5,
        kind: CandidateTokenKind.decimal,
        hasUnsupportedFraction: true,
        fractionalPart: '.50',
        groupingStyle: NumericGroupingStyle.dotDecimal,
      );

      expect(decimal.parsedValue, 12.5);
      expect(decimal.normalizedValue, 12.5);
      expect(decimal.hasUnsupportedFraction, isTrue);
      expect(decimal.fractionalPart, '.50');

      expect(
        () => ExtractedAmountCandidate.create(
          sourceText: src,
          start: 6,
          end: 11,
          rawText: '12.50',
          parsedValue: 12.0,
          normalizedValue: 12.0,
          kind: CandidateTokenKind.integer,
          hasUnsupportedFraction: false,
          fractionalPart: '.50',
        ),
        throwsArgumentError,
      );
    });

    test('P21-DC-08: Scaled numbers preserve OQ-P2-2 and OQ-P2-3 semantics',
        () {
      const srcThousands = 'Bayar 1.500 rb';
      final dotThousandsScaled = ExtractedAmountCandidate.create(
        sourceText: srcThousands,
        start: 6,
        end: 14,
        rawText: '1.500 rb',
        parsedValue: 1500.0,
        normalizedValue: 1500000.0,
        kind: CandidateTokenKind.scaledNumber,
        scale: const CandidateScale(
          kind: CandidateScaleKind.ribu,
          multiplier: 1000.0,
          rawScaleText: 'rb',
        ),
        groupingStyle: NumericGroupingStyle.dotThousands,
      );
      expect(dotThousandsScaled.parsedValue, 1500.0);
      expect(dotThousandsScaled.normalizedValue, 1500000.0);
      expect(
          dotThousandsScaled.groupingStyle, NumericGroupingStyle.dotThousands);

      const srcCjk = 'Bayar 30万 dan 2億 dan 2亿';
      final wan = ExtractedAmountCandidate.create(
        sourceText: srcCjk,
        start: 6,
        end: 9,
        rawText: '30万',
        parsedValue: 30.0,
        normalizedValue: 300000.0,
        kind: CandidateTokenKind.scaledNumber,
        scale: const CandidateScale(
          kind: CandidateScaleKind.cjkWan,
          multiplier: 10000.0,
          rawScaleText: '万',
        ),
      );
      final yiTrad = ExtractedAmountCandidate.create(
        sourceText: srcCjk,
        start: 14,
        end: 16,
        rawText: '2億',
        parsedValue: 2.0,
        normalizedValue: 200000000.0,
        kind: CandidateTokenKind.scaledNumber,
        scale: const CandidateScale(
          kind: CandidateScaleKind.cjkYi,
          multiplier: 100000000.0,
          rawScaleText: '億',
        ),
      );
      final yiSimp = ExtractedAmountCandidate.create(
        sourceText: srcCjk,
        start: 21,
        end: 23,
        rawText: '2亿',
        parsedValue: 2.0,
        normalizedValue: 200000000.0,
        kind: CandidateTokenKind.scaledNumber,
        scale: const CandidateScale(
          kind: CandidateScaleKind.cjkYi,
          multiplier: 100000000.0,
          rawScaleText: '亿',
        ),
      );
      expect(wan.currencyCode, isNull);
      expect(yiTrad.normalizedValue, 200000000.0);
      expect(yiSimp.normalizedValue, 200000000.0);

      const srcSlang = 'Parkir ceban';
      final slang = ExtractedAmountCandidate.create(
        sourceText: srcSlang,
        start: 7,
        end: 12,
        rawText: 'ceban',
        parsedValue: 10000.0,
        normalizedValue: 10000.0,
        kind: CandidateTokenKind.scaledNumber,
        scale: const CandidateScale(
          kind: CandidateScaleKind.slangId,
          multiplier: 1.0,
          rawScaleText: 'ceban',
        ),
      );
      expect(slang.scale.kind, CandidateScaleKind.slangId);
      expect(slang.normalizedValue, 10000.0);
    });

    test(
        'P21-DC-09: Percentage token enforces isolation from currency metadata',
        () {
      const src = 'Diskon 20%';
      final pct = ExtractedAmountCandidate.create(
        sourceText: src,
        start: 7,
        end: 10,
        rawText: '20%',
        parsedValue: 20.0,
        normalizedValue: 20.0,
        kind: CandidateTokenKind.percentage,
        isPercentage: true,
      );
      expect(pct.isPercentage, isTrue);
      expect(pct.currencyCode, isNull);
      expect(pct.currencySource, ExtractedCurrencySource.none);

      expect(
        () => ExtractedAmountCandidate.create(
          sourceText: src,
          start: 7,
          end: 10,
          rawText: '20%',
          parsedValue: 20.0,
          normalizedValue: 20.0,
          kind: CandidateTokenKind.percentage,
          isPercentage: true,
          currencyCode: 'IDR',
          currencySource: ExtractedCurrencySource.contextualId,
        ),
        throwsArgumentError,
      );

      expect(
        () => ExtractedAmountCandidate.create(
          sourceText: src,
          start: 7,
          end: 10,
          rawText: '20%',
          parsedValue: 20.0,
          normalizedValue: 20.0,
          kind: CandidateTokenKind.percentage,
          isPercentage: false,
        ),
        throwsArgumentError,
      );
    });

    test(
        'P21-DC-10: Independent currency metadata preserves explicit vs contextualId',
        () {
      const src = 'USD 20 atau 300rb';
      final usd = ExtractedAmountCandidate.create(
        sourceText: src,
        start: 0,
        end: 6,
        rawText: 'USD 20',
        parsedValue: 20.0,
        normalizedValue: 20.0,
        kind: CandidateTokenKind.currencyQualifiedNumber,
        currencyCode: 'USD',
        currencySource: ExtractedCurrencySource.explicit,
      );
      final idr = ExtractedAmountCandidate.create(
        sourceText: src,
        start: 12,
        end: 17,
        rawText: '300rb',
        parsedValue: 300.0,
        normalizedValue: 300000.0,
        kind: CandidateTokenKind.scaledNumber,
        currencyCode: 'IDR',
        currencySource: ExtractedCurrencySource.contextualId,
        scale: const CandidateScale(
          kind: CandidateScaleKind.ribu,
          multiplier: 1000.0,
          rawScaleText: 'rb',
        ),
      );

      expect(usd.currencyCode, 'USD');
      expect(usd.currencySource, ExtractedCurrencySource.explicit);
      expect(idr.currencyCode, 'IDR');
      expect(idr.currencySource, ExtractedCurrencySource.contextualId);
    });

    test(
        'P21-DC-11: Unary negative enforces isValid == false with invalidReason',
        () {
      const src = 'Koreksi -50000';
      final neg = ExtractedAmountCandidate.create(
        sourceText: src,
        start: 8,
        end: 14,
        rawText: '-50000',
        parsedValue: -50000.0,
        normalizedValue: -50000.0,
        kind: CandidateTokenKind.unsupportedNumericToken,
        isNegative: true,
        isValid: false,
        invalidReason: 'Unary negative amounts are not supported.',
      );
      expect(neg.isNegative, isTrue);
      expect(neg.isValid, isFalse);
      expect(neg.invalidReason, isNotNull);

      expect(
        () => ExtractedAmountCandidate.create(
          sourceText: src,
          start: 8,
          end: 14,
          rawText: '-50000',
          parsedValue: -50000.0,
          normalizedValue: -50000.0,
          kind: CandidateTokenKind.unsupportedNumericToken,
          isNegative: true,
          isValid: true,
        ),
        throwsArgumentError,
      );

      expect(
        () => ExtractedAmountCandidate.create(
          sourceText: src,
          start: 8,
          end: 14,
          rawText: '-50000',
          parsedValue: -50000.0,
          normalizedValue: -50000.0,
          kind: CandidateTokenKind.integer,
          isNegative: true,
          isValid: true,
        ),
        throwsArgumentError,
      );
    });

    test(
        'P21-DC-12: Fractional scaled and malformed tokens represent errors safely',
        () {
      const srcFracScaled = 'Bayar 1.2345 rb';
      final fracScaled = ExtractedAmountCandidate.create(
        sourceText: srcFracScaled,
        start: 6,
        end: 15,
        rawText: '1.2345 rb',
        parsedValue: 1.2345,
        normalizedValue: 1234.5,
        kind: CandidateTokenKind.scaledNumber,
        scale: const CandidateScale(
          kind: CandidateScaleKind.ribu,
          multiplier: 1000.0,
          rawScaleText: 'rb',
        ),
        hasUnsupportedFraction: true,
        fractionalPart: '.50',
        groupingStyle: NumericGroupingStyle.dotDecimal,
      );
      expect(fracScaled.parsedValue, 1.2345);
      expect(fracScaled.normalizedValue, 1234.5);
      expect(fracScaled.hasUnsupportedFraction, isTrue);
      expect(fracScaled.fractionalPart, '.50');

      const srcMalformed = 'Nominal 12..50';
      final malformed = ExtractedAmountCandidate.create(
        sourceText: srcMalformed,
        start: 8,
        end: 14,
        rawText: '12..50',
        kind: CandidateTokenKind.unsupportedNumericToken,
        groupingStyle: NumericGroupingStyle.malformed,
        isValid: false,
        invalidReason: 'Malformed decimal separator.',
      );
      expect(malformed.isValid, isFalse);
      expect(malformed.parsedValue, isNull);
      expect(malformed.normalizedValue, isNull);
      expect(malformed.groupingStyle, NumericGroupingStyle.malformed);

      // Valid flag with non-finite numeric values must be rejected.
      expect(
        () => ExtractedAmountCandidate.create(
          sourceText: srcMalformed,
          start: 8,
          end: 14,
          rawText: '12..50',
          parsedValue: double.infinity,
          normalizedValue: double.infinity,
          kind: CandidateTokenKind.decimal,
          isValid: true,
        ),
        throwsArgumentError,
      );
    });

    test(
        'P21-DC-13: currencyCode and currencySource mismatch throws ArgumentError',
        () {
      const src = 'USD 20';

      final valid = ExtractedAmountCandidate.create(
        sourceText: src,
        start: 0,
        end: 6,
        rawText: 'USD 20',
        parsedValue: 20.0,
        normalizedValue: 20.0,
        kind: CandidateTokenKind.currencyQualifiedNumber,
        currencyCode: 'USD',
        currencySource: ExtractedCurrencySource.explicit,
      );
      expect(valid.currencyCode, 'USD');

      expect(
        () => ExtractedAmountCandidate.create(
          sourceText: src,
          start: 0,
          end: 6,
          rawText: 'USD 20',
          parsedValue: 20.0,
          normalizedValue: 20.0,
          kind: CandidateTokenKind.currencyQualifiedNumber,
          currencyCode: 'USD',
          currencySource: ExtractedCurrencySource.none,
        ),
        throwsArgumentError,
      );

      expect(
        () => ExtractedAmountCandidate.create(
          sourceText: src,
          start: 4,
          end: 6,
          rawText: '20',
          parsedValue: 20.0,
          normalizedValue: 20.0,
          kind: CandidateTokenKind.integer,
          currencyCode: null,
          currencySource: ExtractedCurrencySource.explicit,
        ),
        throwsArgumentError,
      );

      expect(
        () => ExtractedAmountCandidate.create(
          sourceText: src,
          start: 4,
          end: 6,
          rawText: '20',
          parsedValue: 20.0,
          normalizedValue: 20.0,
          kind: CandidateTokenKind.integer,
          currencyCode: null,
          currencySource: ExtractedCurrencySource.contextualId,
        ),
        throwsArgumentError,
      );
    });

    test('P21-DC-14: Blank currencyCode throws ArgumentError', () {
      const src = 'Bayar 20';

      final validNullCurrency = ExtractedAmountCandidate.create(
        sourceText: src,
        start: 6,
        end: 8,
        rawText: '20',
        parsedValue: 20.0,
        normalizedValue: 20.0,
        kind: CandidateTokenKind.integer,
      );
      expect(validNullCurrency.currencyCode, isNull);

      for (final blank in const ['', '   ', '\t']) {
        expect(
          () => ExtractedAmountCandidate.create(
            sourceText: src,
            start: 6,
            end: 8,
            rawText: '20',
            parsedValue: 20.0,
            normalizedValue: 20.0,
            kind: CandidateTokenKind.currencyQualifiedNumber,
            currencyCode: blank,
            currencySource: ExtractedCurrencySource.explicit,
          ),
          throwsArgumentError,
        );
      }
    });

    test(
        'P21-DC-15: isValid == false without non-empty invalidReason throws ArgumentError',
        () {
      const src = 'Nominal 12..50';

      final validInvalidToken = ExtractedAmountCandidate.create(
        sourceText: src,
        start: 8,
        end: 14,
        rawText: '12..50',
        kind: CandidateTokenKind.unsupportedNumericToken,
        groupingStyle: NumericGroupingStyle.malformed,
        isValid: false,
        invalidReason: 'Malformed decimal separator.',
      );
      expect(validInvalidToken.isValid, isFalse);

      for (final missingReason in const <String?>[null, '', '   ']) {
        expect(
          () => ExtractedAmountCandidate.create(
            sourceText: src,
            start: 8,
            end: 14,
            rawText: '12..50',
            kind: CandidateTokenKind.unsupportedNumericToken,
            groupingStyle: NumericGroupingStyle.malformed,
            isValid: false,
            invalidReason: missingReason,
          ),
          throwsArgumentError,
        );

        expect(
          () => ExtractedAmountCandidate.create(
            sourceText: src,
            start: 8,
            end: 14,
            rawText: '12..50',
            kind: CandidateTokenKind.decimal,
            isNegative: true,
            isValid: false,
            invalidReason: missingReason,
          ),
          throwsArgumentError,
        );
      }
    });

    test(
        'P21-DC-16: Scale cjkQian (千) preserves 1000.0 multiplier without CNY currency assumption',
        () {
      const src = 'Biaya 3千';
      final valid = ExtractedAmountCandidate.create(
        sourceText: src,
        start: 6,
        end: 8,
        rawText: '3千',
        parsedValue: 3.0,
        normalizedValue: 3000.0,
        kind: CandidateTokenKind.scaledNumber,
        scale: const CandidateScale(
          kind: CandidateScaleKind.cjkQian,
          multiplier: 1000.0,
          rawScaleText: '千',
        ),
      );

      expect(CandidateScaleKind.cjkQian.multiplier, 1000.0);
      expect(valid.scale.kind, CandidateScaleKind.cjkQian);
      expect(valid.scale.multiplier, 1000.0);
      expect(valid.normalizedValue, 3000.0);
      expect(valid.currencyCode, isNull);
      expect(valid.currencySource, ExtractedCurrencySource.none);

      expect(
        () => ExtractedAmountCandidate.create(
          sourceText: src,
          start: 6,
          end: 8,
          rawText: '3千',
          parsedValue: 3.0,
          normalizedValue: 3000.0,
          kind: CandidateTokenKind.scaledNumber,
          scale: const CandidateScale(
            kind: CandidateScaleKind.cjkQian,
            multiplier: 0.0,
            rawScaleText: '千',
          ),
        ),
        throwsArgumentError,
      );
    });

    test(
        'P21-DC-17: Scale juta (jt/juta) preserves 1000000.0 multiplier and fractional scaling semantics',
        () {
      const src = 'Investasi 2.5 jt';
      final scaledJt = ExtractedAmountCandidate.create(
        sourceText: src,
        start: 10,
        end: 16,
        rawText: '2.5 jt',
        parsedValue: 2.5,
        normalizedValue: 2500000.0,
        kind: CandidateTokenKind.scaledNumber,
        scale: const CandidateScale(
          kind: CandidateScaleKind.juta,
          multiplier: 1000000.0,
          rawScaleText: 'jt',
        ),
        groupingStyle: NumericGroupingStyle.dotDecimal,
      );

      expect(CandidateScaleKind.juta.multiplier, 1000000.0);
      expect(scaledJt.scale.kind, CandidateScaleKind.juta);
      expect(scaledJt.parsedValue, 2.5);
      expect(scaledJt.normalizedValue, 2500000.0);
      expect(scaledJt.hasUnsupportedFraction, isFalse);

      expect(
        () => ExtractedAmountCandidate.create(
          sourceText: src,
          start: 10,
          end: 16,
          rawText: '2.5 jt',
          parsedValue: 2.5,
          normalizedValue: 2500000.0,
          kind: CandidateTokenKind.scaledNumber,
          scale: const CandidateScale(
            kind: CandidateScaleKind.juta,
            multiplier: double.infinity,
            rawScaleText: 'jt',
          ),
        ),
        throwsArgumentError,
      );
    });
  });

  group('B1 Phase 2.1 — Immutability, Equality & HashCode (P21-IM)', () {
    test(
        'P21-IM-01: Const canonicalization, non-aliasing sibling creation, and static final contract (F-21-M1)',
        () {
      // Field-level immutability (all fields final, no setters, no copyWith,
      // private ExtractedAmountCandidate._ constructor) is enforced statically by
      // Dart's type system rather than runtime reflection or mutation attempts.
      const scaleA = CandidateScale(
        kind: CandidateScaleKind.ribu,
        multiplier: 1000.0,
        rawScaleText: 'rb',
      );
      const scaleB = CandidateScale(
        kind: CandidateScaleKind.ribu,
        multiplier: 1000.0,
        rawScaleText: 'rb',
      );
      expect(identical(scaleA, scaleB), isTrue);
      expect(
        identical(
          CandidateScale.none,
          const CandidateScale(kind: CandidateScaleKind.none, multiplier: 1.0),
        ),
        isTrue,
      );
      expect(
        identical(
          const SourceSpan(start: 6, end: 10),
          const SourceSpan(start: 6, end: 10),
        ),
        isTrue,
      );

      const src = 'Bayar 20rb dan 50rb';
      final first = ExtractedAmountCandidate.create(
        sourceText: src,
        start: 6,
        end: 10,
        rawText: '20rb',
        parsedValue: 20.0,
        normalizedValue: 20000.0,
        kind: CandidateTokenKind.scaledNumber,
        scale: scaleA,
        currencyCode: 'IDR',
        currencySource: ExtractedCurrencySource.contextualId,
      );
      final second = ExtractedAmountCandidate.create(
        sourceText: src,
        start: 15,
        end: 19,
        rawText: '50rb',
        parsedValue: 50.0,
        normalizedValue: 50000.0,
        kind: CandidateTokenKind.scaledNumber,
        scale: scaleA,
        currencyCode: 'IDR',
        currencySource: ExtractedCurrencySource.contextualId,
      );

      // Creating sibling instances shares no mutable state with prior objects.
      expect(identical(first, second), isFalse);
      expect(first.rawText, '20rb');
      expect(first.normalizedValue, 20000.0);
      expect(second.rawText, '50rb');
      expect(second.normalizedValue, 50000.0);
    });

    test('P21-IM-02: Equality positive and negative across differing fields',
        () {
      const srcA = 'USD 20 dan USD 20';
      final base = ExtractedAmountCandidate.create(
        sourceText: srcA,
        start: 0,
        end: 6,
        rawText: 'USD 20',
        parsedValue: 20.0,
        normalizedValue: 20.0,
        kind: CandidateTokenKind.currencyQualifiedNumber,
        currencyCode: 'USD',
        currencySource: ExtractedCurrencySource.explicit,
      );
      final identicalCopy = ExtractedAmountCandidate.create(
        sourceText: srcA,
        start: 0,
        end: 6,
        rawText: 'USD 20',
        parsedValue: 20.0,
        normalizedValue: 20.0,
        kind: CandidateTokenKind.currencyQualifiedNumber,
        currencyCode: 'USD',
        currencySource: ExtractedCurrencySource.explicit,
      );

      expect(base, equals(identicalCopy));

      final diffSpan = ExtractedAmountCandidate.create(
        sourceText: srcA,
        start: 11,
        end: 17,
        rawText: 'USD 20',
        parsedValue: 20.0,
        normalizedValue: 20.0,
        kind: CandidateTokenKind.currencyQualifiedNumber,
        currencyCode: 'USD',
        currencySource: ExtractedCurrencySource.explicit,
      );
      expect(base == diffSpan, isFalse);

      final diffNormalized = ExtractedAmountCandidate.create(
        sourceText: srcA,
        start: 0,
        end: 6,
        rawText: 'USD 20',
        parsedValue: 20.0,
        normalizedValue: 20000.0,
        kind: CandidateTokenKind.currencyQualifiedNumber,
        currencyCode: 'USD',
        currencySource: ExtractedCurrencySource.explicit,
      );
      expect(base == diffNormalized, isFalse);

      final diffCurrency = ExtractedAmountCandidate.create(
        sourceText: srcA,
        start: 0,
        end: 6,
        rawText: 'USD 20',
        parsedValue: 20.0,
        normalizedValue: 20.0,
        kind: CandidateTokenKind.currencyQualifiedNumber,
        currencyCode: 'SGD',
        currencySource: ExtractedCurrencySource.explicit,
      );
      expect(base == diffCurrency, isFalse);

      final diffScale = ExtractedAmountCandidate.create(
        sourceText: srcA,
        start: 0,
        end: 6,
        rawText: 'USD 20',
        parsedValue: 20.0,
        normalizedValue: 20.0,
        kind: CandidateTokenKind.currencyQualifiedNumber,
        currencyCode: 'USD',
        currencySource: ExtractedCurrencySource.explicit,
        scale: const CandidateScale(
          kind: CandidateScaleKind.ribu,
          multiplier: 1000.0,
          rawScaleText: 'k',
        ),
      );
      expect(base == diffScale, isFalse);

      final diffGrouping = ExtractedAmountCandidate.create(
        sourceText: srcA,
        start: 0,
        end: 6,
        rawText: 'USD 20',
        parsedValue: 20.0,
        normalizedValue: 20.0,
        kind: CandidateTokenKind.currencyQualifiedNumber,
        currencyCode: 'USD',
        currencySource: ExtractedCurrencySource.explicit,
        groupingStyle: NumericGroupingStyle.dotThousands,
      );
      expect(base == diffGrouping, isFalse);

      final negDiff = ExtractedAmountCandidate.create(
        sourceText: '20',
        start: 0,
        end: 2,
        rawText: '20',
        parsedValue: 20.0,
        normalizedValue: 20.0,
        kind: CandidateTokenKind.unsupportedNumericToken,
        isNegative: true,
        isValid: false,
        invalidReason: 'Unary minus test',
      );
      expect(base == negDiff, isFalse);

      final pctDiff = ExtractedAmountCandidate.create(
        sourceText: '20',
        start: 0,
        end: 2,
        rawText: '20',
        parsedValue: 20.0,
        normalizedValue: 20.0,
        kind: CandidateTokenKind.percentage,
        isPercentage: true,
      );
      expect(base == pctDiff, isFalse);
    });

    test(
        'P21-IM-03: hashCode matches for identical instances inside Set and Map',
        () {
      const src = 'Bayar 15000';
      final a = ExtractedAmountCandidate.create(
        sourceText: src,
        start: 6,
        end: 11,
        rawText: '15000',
        parsedValue: 15000.0,
        normalizedValue: 15000.0,
        kind: CandidateTokenKind.integer,
      );
      final b = ExtractedAmountCandidate.create(
        sourceText: src,
        start: 6,
        end: 11,
        rawText: '15000',
        parsedValue: 15000.0,
        normalizedValue: 15000.0,
        kind: CandidateTokenKind.integer,
      );

      expect(a.hashCode, b.hashCode);
      final set = {a, b};
      expect(set.length, 1);
      final map = <ExtractedAmountCandidate, String>{a: 'coffee'};
      expect(map[b], 'coffee');
    });

    test('P21-IM-04: NormalizedSourceText exposes unmodifiable mapping lists',
        () {
      final normalized = NormalizedSourceText.fromSource('Beli 2 botol');

      expect(
          () => normalized.normToSourceStart.add(99), throwsUnsupportedError);
      expect(() => normalized.normToSourceEnd[0] = 99, throwsUnsupportedError);
    });

    test(
        'P21-IM-05: Pairwise value inequality across remaining candidate, scale, span, and normalizer fields (F-21-M2)',
        () {
      const src = 'Bayar 12.50';
      final validBase = ExtractedAmountCandidate.create(
        sourceText: src,
        start: 6,
        end: 11,
        rawText: '12.50',
        parsedValue: 12.5,
        normalizedValue: 12.5,
        kind: CandidateTokenKind.decimal,
        currencyCode: 'USD',
        currencySource: ExtractedCurrencySource.explicit,
        hasUnsupportedFraction: true,
        fractionalPart: '.50',
      );

      // Difference in parsedValue only
      final diffParsedValue = ExtractedAmountCandidate.create(
        sourceText: src,
        start: 6,
        end: 11,
        rawText: '12.50',
        parsedValue: 12.5001,
        normalizedValue: 12.5,
        kind: CandidateTokenKind.decimal,
        currencyCode: 'USD',
        currencySource: ExtractedCurrencySource.explicit,
        hasUnsupportedFraction: true,
        fractionalPart: '.50',
      );
      expect(validBase == diffParsedValue, isFalse);

      // Difference in currencySource only
      final diffCurrencySource = ExtractedAmountCandidate.create(
        sourceText: src,
        start: 6,
        end: 11,
        rawText: '12.50',
        parsedValue: 12.5,
        normalizedValue: 12.5,
        kind: CandidateTokenKind.decimal,
        currencyCode: 'USD',
        currencySource: ExtractedCurrencySource.contextualId,
        hasUnsupportedFraction: true,
        fractionalPart: '.50',
      );
      expect(validBase == diffCurrencySource, isFalse);

      // Difference in hasUnsupportedFraction + fractionalPart vs no fraction
      final diffHasFraction = ExtractedAmountCandidate.create(
        sourceText: src,
        start: 6,
        end: 11,
        rawText: '12.50',
        parsedValue: 12.5,
        normalizedValue: 12.5,
        kind: CandidateTokenKind.decimal,
        currencyCode: 'USD',
        currencySource: ExtractedCurrencySource.explicit,
        hasUnsupportedFraction: false,
      );
      expect(validBase == diffHasFraction, isFalse);

      // Difference in fractionalPart only
      final diffFractionalPart = ExtractedAmountCandidate.create(
        sourceText: src,
        start: 6,
        end: 11,
        rawText: '12.50',
        parsedValue: 12.5,
        normalizedValue: 12.5,
        kind: CandidateTokenKind.decimal,
        currencyCode: 'USD',
        currencySource: ExtractedCurrencySource.explicit,
        hasUnsupportedFraction: true,
        fractionalPart: '.5',
      );
      expect(validBase == diffFractionalPart, isFalse);

      // Difference in kind only
      final diffKind = ExtractedAmountCandidate.create(
        sourceText: src,
        start: 6,
        end: 11,
        rawText: '12.50',
        parsedValue: 12.5,
        normalizedValue: 12.5,
        kind: CandidateTokenKind.currencyQualifiedNumber,
        currencyCode: 'USD',
        currencySource: ExtractedCurrencySource.explicit,
        hasUnsupportedFraction: true,
        fractionalPart: '.50',
      );
      expect(validBase == diffKind, isFalse);

      // Difference in invalidReason only (both isValid == false)
      final invalidReasonA = ExtractedAmountCandidate.create(
        sourceText: src,
        start: 6,
        end: 11,
        rawText: '12.50',
        kind: CandidateTokenKind.unsupportedNumericToken,
        isValid: false,
        invalidReason: 'Reason A',
      );
      final invalidReasonB = ExtractedAmountCandidate.create(
        sourceText: src,
        start: 6,
        end: 11,
        rawText: '12.50',
        kind: CandidateTokenKind.unsupportedNumericToken,
        isValid: false,
        invalidReason: 'Reason B',
      );
      expect(invalidReasonA == invalidReasonB, isFalse);

      // Difference in CandidateScale.rawScaleText
      const scaleRb = CandidateScale(
        kind: CandidateScaleKind.ribu,
        multiplier: 1000.0,
        rawScaleText: 'rb',
      );
      const scaleRibu = CandidateScale(
        kind: CandidateScaleKind.ribu,
        multiplier: 1000.0,
        rawScaleText: 'ribu',
      );
      expect(scaleRb == scaleRibu, isFalse);

      // SourceSpan & NormalizedSourceText value equality
      expect(
        const SourceSpan(start: 6, end: 11) ==
            const SourceSpan(start: 6, end: 10),
        isFalse,
      );
      expect(
        NormalizedSourceText.fromSource('Bayar 12.50'),
        NormalizedSourceText.fromSource('Bayar 12.50'),
      );
      expect(
        NormalizedSourceText.fromSource('Bayar 12.50') ==
            NormalizedSourceText.fromSource('Bayar 12.51'),
        isFalse,
      );
    });
  });

  group('B1 Phase 2.1 — Unicode & Source Span Mapping (P21-UN)', () {
    test('P21-UN-01: Latin ASCII identity mapping', () {
      const src = 'Paid 15 SGD via transfer';
      final norm = NormalizedSourceText.fromSource(src);

      expect(norm.normalizedText, src);
      final span = norm.mapToSourceSpan(5, 7);
      expect(span, const SourceSpan(start: 5, end: 7));
      expect(span.slice(src), '15');
    });

    test(
        'P21-UN-02: Indonesian leading/trailing/collapsed whitespace does not shift offsets',
        () {
      const src = '  Beli   2   botol   10000  ';
      final norm = NormalizedSourceText.fromSource(src);

      expect(norm.normalizedText, 'Beli 2 botol 10000');

      final idxTwo = norm.normalizedText.indexOf('2');
      final spanTwo = norm.mapToSourceSpan(idxTwo, idxTwo + 1);
      expect(spanTwo, const SourceSpan(start: 9, end: 10));
      expect(spanTwo.slice(src), '2');

      final idxTenK = norm.normalizedText.indexOf('10000');
      final spanTenK = norm.mapToSourceSpan(idxTenK, idxTenK + 5);
      expect(spanTenK, const SourceSpan(start: 21, end: 26));
      expect(spanTenK.slice(src), '10000');
    });

    test(
        'P21-UN-03: Japanese fullwidth digits and comma preserve original span',
        () {
      const src = '昼ご飯に１，０００円使った';
      final norm = NormalizedSourceText.fromSource(src);

      expect(norm.normalizedText, '昼ご飯に1,000円使った');
      final idx = norm.normalizedText.indexOf('1,000円');
      final span = norm.mapToSourceSpan(idx, idx + '1,000円'.length);
      expect(span, const SourceSpan(start: 4, end: 10));
      expect(span.slice(src), '１，０００円');
    });

    test('P21-UN-04: Mandarin Simplified preserves 20新币 and 2亿 spans', () {
      const src = '花了20新币和2亿';
      final norm = NormalizedSourceText.fromSource(src);

      expect(norm.normalizedText, src);
      final idxSgd = norm.normalizedText.indexOf('20新币');
      final spanSgd = norm.mapToSourceSpan(idxSgd, idxSgd + '20新币'.length);
      expect(spanSgd.slice(src), '20新币');

      final idxYi = norm.normalizedText.indexOf('2亿');
      final spanYi = norm.mapToSourceSpan(idxYi, idxYi + '2亿'.length);
      expect(spanYi.slice(src), '2亿');
    });

    test(
        'P21-UN-05: Mandarin Traditional and Japanese kanji scales 萬/億/万円 map exactly',
        () {
      const srcCjk = '花了2萬和2億 serta 30万円';
      final norm = NormalizedSourceText.fromSource(srcCjk);

      final idxWan = norm.normalizedText.indexOf('2萬');
      expect(norm.mapToSourceSpan(idxWan, idxWan + 2).slice(srcCjk), '2萬');

      final idxYi = norm.normalizedText.indexOf('2億');
      expect(norm.mapToSourceSpan(idxYi, idxYi + 2).slice(srcCjk), '2億');

      final idxJpy = norm.normalizedText.indexOf('30万円');
      expect(norm.mapToSourceSpan(idxJpy, idxJpy + 4).slice(srcCjk), '30万円');
    });

    test('P21-UN-06: Arabic-Indic digits ٠-٩ map back cleanly', () {
      const src = 'اشتريت قهوة ١٥ ريال';
      final norm = NormalizedSourceText.fromSource(src);

      expect(norm.normalizedText, 'اشتريت قهوة 15 ريال');
      final idx = norm.normalizedText.indexOf('15 ريال');
      final span = norm.mapToSourceSpan(idx, idx + '15 ريال'.length);
      expect(span.slice(src), '١٥ ريال');
    });

    test(
        'P21-UN-07: Arabic harakat removal preserves [6, 15) and trailing diacritic spans',
        () {
      const src = 'أنفقت ٢٠ ريالًا على الغداء';
      final norm = NormalizedSourceText.fromSource(src);

      expect(norm.normalizedText, 'أنفقت 20 ريالا على الغداء');
      final idxAmount = norm.normalizedText.indexOf('20 ريالا');
      final spanAmount = norm.mapToSourceSpan(
        idxAmount,
        idxAmount + '20 ريالا'.length,
      );
      expect(spanAmount, const SourceSpan(start: 6, end: 15));
      expect(spanAmount.slice(src), '٢٠ ريالًا');

      // Tokens after the stripped harakat must still map to their exact right-hand offsets.
      final idxRight = norm.normalizedText.indexOf('على الغداء');
      final spanRight = norm.mapToSourceSpan(
        idxRight,
        idxRight + 'على الغداء'.length,
      );
      expect(spanRight.slice(src), 'على الغداء');

      // Trailing harakat right before whitespace must stay attached to the token span.
      const srcTrailing = 'دفعت ٢٠ ريالً اليوم';
      final normTrailing = NormalizedSourceText.fromSource(srcTrailing);
      final idxTrailing = normTrailing.normalizedText.indexOf('20 ريال');
      final spanTrailing = normTrailing.mapToSourceSpan(
        idxTrailing,
        idxTrailing + '20 ريال'.length,
      );
      expect(spanTrailing.slice(srcTrailing), '٢٠ ريالً');
    });

    test('P21-UN-08: Non-BMP emoji surrogate pairs preserve UTF-16 offsets',
        () {
      const src = '☕💰 Beli 2 botol';
      final norm = NormalizedSourceText.fromSource(src);

      expect(norm.normalizedText, src);
      expect(norm.normalizedLength, norm.normToSourceStart.length);
      expect(norm.normalizedLength, norm.normToSourceEnd.length);

      final idx = norm.normalizedText.indexOf('2');
      final span = norm.mapToSourceSpan(idx, idx + 1);
      expect(span, const SourceSpan(start: 9, end: 10));
      expect(span.slice(src), '2');

      // Surrogate emoji itself maps cleanly as a full 2-unit span.
      final idxMoneyBag = norm.normalizedText.indexOf('💰');
      final spanMoneyBag = norm.mapToSourceSpan(idxMoneyBag, idxMoneyBag + 2);
      expect(spanMoneyBag.slice(src), '💰');
    });

    test(
        'P21-UN-09: Whitespace-only and empty input produce empty normalized text and mapping safely (OQ-2.1-B)',
        () {
      for (final input in const ['', '   ', '\t\n  ', '\u200E \u064B  ']) {
        final norm = NormalizedSourceText.fromSource(input);
        expect(norm.normalizedText, '');
        expect(norm.isEmpty, isTrue);
        expect(norm.isNotEmpty, isFalse);
        expect(norm.normToSourceStart, isEmpty);
        expect(norm.normToSourceEnd, isEmpty);
      }
    });

    test(
        'P21-UN-10: Eastern Arabic-Indic digits, bidi marks, MultilingualNormalizer parity, and mapToSourceSpan guards',
        () {
      const src = '  \u200Fدفع ۱۲\u066B۵۰ ريال\u200E  ';
      final norm = NormalizedSourceText.fromSource(src);

      expect(
        norm.normalizedText,
        MultilingualNormalizer.normalizeForParsing(src),
      );
      expect(norm.normalizedText, 'دفع 12.50 ريال');

      final idx = norm.normalizedText.indexOf('12.50');
      expect(norm.mapToSourceSpan(idx, idx + 5).slice(src), '۱۲\u066B۵۰');

      expect(() => norm.mapToSourceSpan(-1, 1), throwsRangeError);
      expect(
        () => norm.mapToSourceSpan(0, norm.normalizedLength + 1),
        throwsRangeError,
      );
      expect(() => norm.mapToSourceSpan(2, 2), throwsArgumentError);
    });
  });

  group('B1 Phase 2.1 — Phase 1 & Phase A Compatibility (P21-CP)', () {
    test('P21-CP-01: AmountCandidate Phase 1 contract remains unchanged', () {
      const candidate = AmountCandidate(
        amount: 200000.0,
        currencyCode: 'IDR',
        currencySource: CurrencySource.contextualId,
        roleLabel: 'Bruto',
      );
      expect(candidate.copyWith(), candidate);
      expect(
        candidate.copyWith(clearCurrencyCode: true, clearRoleLabel: true),
        const AmountCandidate(
          amount: 200000.0,
          currencyCode: null,
          currencySource: CurrencySource.contextualId,
          roleLabel: null,
        ),
      );
    });

    test(
        'P21-CP-02: ParsedItem, copyWith, requiresAmountConfirmation, and withDirectionResolved remain unchanged',
        () {
      final item = ParsedItem(
        description: 'Belanja',
        amount: 150000.0,
        type: TransactionType.expense,
        categoryId: 'shopping',
        rawSegment: 'Belanja 150rb',
        isAmbiguous: true,
        isAmountAmbiguous: true,
        amountAmbiguityReason: 'Pilih nominal',
        candidateAmounts: const [
          AmountCandidate(
            amount: 200000.0,
            currencyCode: 'IDR',
            currencySource: CurrencySource.contextualId,
            roleLabel: 'Bruto',
          ),
          AmountCandidate(
            amount: 150000.0,
            currencyCode: 'IDR',
            currencySource: CurrencySource.contextualId,
            roleLabel: 'Netto',
          ),
        ],
      );

      expect(item.requiresAmountConfirmation, isTrue);
      expect(item.requiresDirectionConfirmation, isTrue);

      final resolved = item.withDirectionResolved(
        type: TransactionType.expense,
        categoryId: 'shopping',
      );
      expect(resolved.requiresDirectionConfirmation, isFalse);
      expect(resolved.requiresAmountConfirmation, isTrue);
      expect(resolved.candidateAmounts.length, 2);
    });

    test(
        'P21-CP-03: QuickCaptureLocalValidator.validateCandidate behavior remains unchanged',
        () {
      final result = QuickCaptureLocalValidator.validateCandidate(
        const QuickCaptureAiCandidate(
          description: 'Kopi',
          amount: 25000.0,
          type: TransactionType.expense,
          categoryId: 'food',
          detectedCurrency: 'IDR',
          confidence: 0.90,
          rawSegment: 'Kopi 25rb',
        ),
        originalInputText: 'Kopi 25rb',
      );

      expect(result, isNotNull);
      expect(result!.amount, 25000.0);
      expect(result.requiresAmountConfirmation, isFalse);
      expect(result.requiresDirectionConfirmation, isFalse);
    });

    test(
        'P21-CP-04: Legacy QuickCaptureParser behavior remains unaffected by Phase 2.1 contracts',
        () {
      final parsed = QuickCaptureParser.parse('Beli makan siang 25rb');
      expect(parsed.length, 1);
      expect(parsed.first.amount, 25000.0);
      expect(parsed.first.type, TransactionType.expense);
      expect(parsed.first.candidateAmounts, isEmpty);
    });
  });
}
