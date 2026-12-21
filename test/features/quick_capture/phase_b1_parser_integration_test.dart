import 'package:flutter_test/flutter_test.dart';
import 'package:rinari_app/core/models/category_item.dart';
import 'package:rinari_app/core/parser/amount_candidate_extractor.dart';
import 'package:rinari_app/core/parser/quick_capture_parser.dart';

void main() {
  group('B1 Phase 2.4 Batch 1 — Mapping & Legacy Aliases', () {
    test(
        'mapExtractedCandidate preserves amount, currencyCode, currencySource, and roleLabel',
        () {
      const src = 'USD 20 atau 300rb';
      final extracted = AmountCandidateExtractor.extract(src);
      expect(extracted.length, 2);

      final mappedUsd = QuickCaptureParser.mapExtractedCandidate(
        extracted[0],
        roleLabel: 'Opsi 1',
      );
      expect(
        mappedUsd,
        const AmountCandidate(
          amount: 20.0,
          currencyCode: 'USD',
          currencySource: CurrencySource.explicit,
          roleLabel: 'Opsi 1',
        ),
      );

      final mappedIdr = QuickCaptureParser.mapExtractedCandidate(extracted[1]);
      expect(
        mappedIdr,
        const AmountCandidate(
          amount: 300000.0,
          currencyCode: 'IDR',
          currencySource: CurrencySource.contextualId,
          roleLabel: null,
        ),
      );
    });

    test(
        'Ratified aliases (18k, 25k, 2k, seceng, ceban, gocap) work while 1.5k and negative/deferred stay protected',
        () {
      expect(QuickCaptureParser.parse('Kopi 18k').single.amount, 18000.0);
      expect(QuickCaptureParser.parse('Bayar kopi 25k').single.amount, 25000.0);
      expect(QuickCaptureParser.parse('Bayar parkir 2k').single.amount, 2000.0);

      // Unratified decimal `k` (`1.5k`) is rejected as a scaled candidate and blocked safely.
      for (final decKInput in const ['Kopi 1.5k', '1.5k']) {
        final decK = QuickCaptureParser.parse(decKInput).single;
        expect(decK.amount, isNot(1500.0), reason: decKInput);
        expect(decK.amount, 1.5, reason: decKInput);
        expect(decK.detectedCurrency, isNull, reason: decKInput);
        expect(decK.hasUnsupportedFraction, isTrue, reason: decKInput);
        expect(decK.requiresAmountConfirmation, isTrue, reason: decKInput);
        expect(decK.isNote, isFalse, reason: decKInput);
      }

      expect(QuickCaptureParser.parse('Parkir seceng').single.amount, 1000.0);
      expect(
          QuickCaptureParser.parse('Beli pulsa ceban').single.amount, 10000.0);
      expect(QuickCaptureParser.parse('Bensin gocap').single.amount, 50000.0);

      // Negative & deferred boundaries
      final vitK = QuickCaptureParser.parse('Catatan beli vitamin k').single;
      expect(vitK.isNote, isTrue);
      expect(vitK.amount, 0.0);

      final twoKg = QuickCaptureParser.parse('Beli 2 kg beras 20000').single;
      expect(twoKg.amount, 20000.0);
      expect(twoKg.description.toLowerCase(), contains('2 kg'));
      expect(twoKg.isAmountAmbiguous, isFalse);

      final attachedKg =
          QuickCaptureParser.parse('Beli 2kg beras 20000').single;
      expect(attachedKg.amount, 20000.0);
      expect(attachedKg.description.toLowerCase(), contains('2kg'));
      expect(attachedKg.isAmountAmbiguous, isFalse);

      final spacedK = QuickCaptureParser.parse('2 k').single;
      expect(spacedK.amount, 2.0);

      final deferredYi = QuickCaptureParser.parse('Beli 2萬').single;
      expect(deferredYi.amount, 2.0);

      for (final deferredText in const ['Beli pego', 'Parkir noceng']) {
        final item = QuickCaptureParser.parse(deferredText).single;
        expect(item.isNote, isTrue, reason: deferredText);
        expect(item.amount, 0.0, reason: deferredText);
      }
    });
  });

  group('B1 Phase 2.4 Batch 1 — T-01..T-26 Parser & Arithmetic Resolver Matrix',
      () {
    test('T-01 & T-02: Quantity + Bare Total Price (PD-1)', () {
      final t01 = QuickCaptureParser.parse('Beli 2 botol 10000').single;
      expect(t01.amount, 10000.0);
      expect(t01.description.toLowerCase(), contains('2 botol'));
      expect(t01.isAmountAmbiguous, isFalse);
      expect(t01.hasUnsupportedFraction, isFalse);

      final t02 = QuickCaptureParser.parse('Beli 2 roti 5000').single;
      expect(t02.amount, 5000.0);
      expect(t02.description.toLowerCase(), contains('2 roti'));
      expect(t02.isAmountAmbiguous, isFalse);
    });

    test(
        'T-03, T-04, T-05: Unit price multiplication with quantity and metadata',
        () {
      final t03 =
          QuickCaptureParser.parse('Bayar 3 tiket masing-masing 15000').single;
      expect(t03.amount, 45000.0);
      expect(t03.quantity, 3.0);
      expect(t03.unitPrice, 15000.0);
      expect(t03.description.toLowerCase(), contains('3 tiket'));
      expect(t03.isAmountAmbiguous, isFalse);

      final t04 =
          QuickCaptureParser.parse('Bayar 3 tiket masing-masing 15rb').single;
      expect(t04.amount, 45000.0);
      expect(t04.quantity, 3.0);
      expect(t04.unitPrice, 15000.0);
      expect(t04.detectedCurrency, 'IDR');
      expect(t04.currencySource, CurrencySource.contextualId);
      expect(t04.isAmountAmbiguous, isFalse);

      final t05 = QuickCaptureParser.parse('Beli 2 kopi @ 12000').single;
      expect(t05.amount, 24000.0);
      expect(t05.quantity, 2.0);
      expect(t05.unitPrice, 12000.0);
      expect(t05.description.toLowerCase(), contains('2 kopi'));
      expect(t05.isAmountAmbiguous, isFalse);
    });

    test(
        'T-06 & Coexistence OQ-A4-1: Explicit total wins on match, flags conflict on mismatch',
        () {
      final t06 =
          QuickCaptureParser.parse('Belanja 3 barang total 45000').single;
      expect(t06.amount, 45000.0);
      expect(t06.description.toLowerCase(), contains('3 barang'));
      expect(t06.isAmountAmbiguous, isFalse);

      final agree =
          QuickCaptureParser.parse('2 botol @5000 total 10000').single;
      expect(agree.amount, 10000.0);
      expect(agree.quantity, 2.0);
      expect(agree.unitPrice, 5000.0);
      expect(agree.isAmountAmbiguous, isFalse);
      expect(agree.requiresAmountConfirmation, isFalse);

      final disagree =
          QuickCaptureParser.parse('2 botol @5000 total 12000').single;
      expect(disagree.quantity, 2.0);
      expect(disagree.unitPrice, 5000.0);
      expect(disagree.isAmountAmbiguous, isTrue);
      expect(disagree.requiresAmountConfirmation, isTrue);
      expect(disagree.candidateAmounts.map((c) => c.amount).toList(),
          [10000.0, 12000.0]);
      expect(disagree.candidateAmounts[0].roleLabel, 'Perhitungan (2 x 5000)');

      // G-25-03: fractional unit price label preserves full decimal instead of .toInt() truncation.
      final decUnit =
          QuickCaptureParser.parse('2 kopi @ 12.50 total 30').single;
      expect(decUnit.amount, 30.0);
      expect(decUnit.quantity, 2.0);
      expect(decUnit.unitPrice, 12.5);
      expect(decUnit.isAmountAmbiguous, isTrue);
      expect(decUnit.requiresAmountConfirmation, isTrue);
      expect(
          decUnit.candidateAmounts.map((c) => c.amount).toList(), [25.0, 30.0]);
      expect(decUnit.candidateAmounts[0].roleLabel, 'Perhitungan (2 x 12.50)');
      expect(decUnit.candidateAmounts[0].roleLabel, isNot(contains('2 x 12)')));
      expect(decUnit.candidateAmounts[1].roleLabel, 'Total Tertulis');
    });

    test(
        'T-07 & T-22: Clause splitting valid multi-item vs OQ-1 shared-price guard',
        () {
      final t07 = QuickCaptureParser.parse('Beli 2 roti 5000 dan susu 10000');
      expect(t07.length, 2);
      expect(t07[0].amount, 5000.0);
      expect(t07[0].description.toLowerCase(), contains('2 roti'));
      expect(t07[0].isAmountAmbiguous, isFalse);
      expect(t07[1].amount, 10000.0);
      expect(t07[1].description.toLowerCase(), contains('susu'));
      expect(t07[1].isAmountAmbiguous, isFalse);

      final t22 = QuickCaptureParser.parse('Beli 2 roti dan 3 susu 10000');
      expect(t22.length, 1);
      expect(t22.single.isNote, isFalse);
      expect(t22.single.isAmountAmbiguous, isTrue);
      expect(t22.single.requiresAmountConfirmation, isTrue);
      expect(t22.single.amount, 10000.0);
      expect(
          t22.single.candidateAmounts.map((c) => c.amount).toList(), [10000.0]);
      expect(
          t22.single.description.toLowerCase(), contains('2 roti dan 3 susu'));
    });

    test('T-08 & T-09: Multi-nominal alternatives with direction preservation',
        () {
      final t08 =
          QuickCaptureParser.parse('Beli sepatu 300rb atau 350rb').single;
      expect(t08.type, TransactionType.expense);
      expect(t08.amount, 300000.0);
      expect(t08.isAmountAmbiguous, isTrue);
      expect(t08.requiresAmountConfirmation, isTrue);
      expect(
        t08.candidateAmounts,
        const [
          AmountCandidate(
            amount: 300000.0,
            currencyCode: 'IDR',
            currencySource: CurrencySource.contextualId,
          ),
          AmountCandidate(
            amount: 350000.0,
            currencyCode: 'IDR',
            currencySource: CurrencySource.contextualId,
          ),
        ],
      );
      expect(t08.description, 'Sepatu');

      final t09 =
          QuickCaptureParser.parse('Dikasih mama 50rb atau 60rb lupa').single;
      expect(t09.type, TransactionType.income);
      expect(t09.amount, 50000.0);
      expect(t09.isAmountAmbiguous, isTrue);
      expect(t09.candidateAmounts.map((c) => c.amount).toList(),
          [50000.0, 60000.0]);
    });

    test(
        'T-10, T-23, T-25, T-26: Discounts, percentage discount, and non-positive net without clamping or Note fallback',
        () {
      final t10 =
          QuickCaptureParser.parse('Beli baju 200rb diskon 50rb').single;
      expect(t10.amount, 150000.0);
      expect(t10.grossAmount, 200000.0);
      expect(t10.discountAmount, 50000.0);
      expect(t10.isAmountAmbiguous, isTrue);
      expect(t10.requiresAmountConfirmation, isTrue);
      expect(t10.candidateAmounts, const [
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
      ]);
      expect(t10.description, 'Baju');

      final t23 = QuickCaptureParser.parse('Beli baju 200rb diskon 20%').single;
      expect(t23.isNote, isFalse);
      expect(t23.amount, 200000.0);
      expect(t23.grossAmount, 200000.0);
      expect(t23.hasPercentageDiscount, isTrue);
      expect(t23.isAmountAmbiguous, isTrue);
      expect(t23.requiresAmountConfirmation, isTrue);
      expect(t23.candidateAmounts, isEmpty);

      final t25 = QuickCaptureParser.parse('Beli baju 50rb diskon 50rb').single;
      expect(t25.isNote, isFalse);
      expect(t25.amount, 0.0);
      expect(t25.grossAmount, 50000.0);
      expect(t25.discountAmount, 50000.0);
      expect(t25.isAmountAmbiguous, isTrue);
      expect(t25.requiresAmountConfirmation, isTrue);
      expect(t25.candidateAmounts, isEmpty);
      expect(t25.validationError, isNotNull);

      final t26 = QuickCaptureParser.parse('Beli baju 50rb diskon 60rb').single;
      expect(t26.isNote, isFalse);
      expect(t26.amount, -10000.0); // Not silently clamped to 0
      expect(t26.grossAmount, 50000.0);
      expect(t26.discountAmount, 60000.0);
      expect(t26.isAmountAmbiguous, isTrue);
      expect(t26.requiresAmountConfirmation, isTrue);
      expect(t26.candidateAmounts, isEmpty);
      expect(t26.validationError, isNotNull);
    });

    test(
        'Binary minus without discount keyword vs explicit stated discount result',
        () {
      final minusNoDiscount = QuickCaptureParser.parse('200rb - 50rb').single;
      expect(minusNoDiscount.isNote, isFalse);
      expect(minusNoDiscount.isAmountAmbiguous, isTrue);
      expect(minusNoDiscount.requiresAmountConfirmation, isTrue);
      expect(minusNoDiscount.grossAmount, isNull);
      expect(minusNoDiscount.discountAmount, isNull);
      expect(minusNoDiscount.candidateAmounts.map((c) => c.amount).toList(),
          [200000.0, 50000.0]);
      expect(minusNoDiscount.candidateAmounts.any((c) => c.amount == 150000.0),
          isFalse);

      final explicitResult =
          QuickCaptureParser.parse('200rb - 50rb jadi 150rb').single;
      expect(explicitResult.isNote, isFalse);
      expect(explicitResult.amount, 150000.0);
      expect(explicitResult.isAmountAmbiguous, isTrue);
      expect(explicitResult.requiresAmountConfirmation, isTrue);
      expect(explicitResult.candidateAmounts.first.amount, 150000.0);
    });

    test('T-11, T-12, T-13, T-14: Descriptors preserved cleanly in description',
        () {
      final t11 = QuickCaptureParser.parse('Bayar kos kamar 4 1500000').single;
      expect(t11.amount, 1500000.0);
      expect(t11.description.toLowerCase(), contains('kamar 4'));
      expect(t11.isAmountAmbiguous, isFalse);

      final t12 = QuickCaptureParser.parse('Beli sepatu size 38 350000').single;
      expect(t12.amount, 350000.0);
      expect(t12.description.toLowerCase(), contains('size 38'));
      expect(t12.isAmountAmbiguous, isFalse);

      // T-13: A4 gate keeps bare '2026 kalender 50000' without 'tahun' ambiguous and never multiplies 2026*50000.
      final t13 = QuickCaptureParser.parse('Beli 2026 kalender 50000').single;
      expect(t13.isAmountAmbiguous, isTrue);
      expect(t13.requiresAmountConfirmation, isTrue);
      expect(t13.candidateAmounts.map((c) => c.amount).toList(),
          [2026.0, 50000.0]);
      expect(t13.amount, isNot(2026.0 * 50000.0));

      final t14 =
          QuickCaptureParser.parse('Beli kalender tahun 2026 50000').single;
      expect(t14.amount, 50000.0);
      expect(t14.description.toLowerCase(), contains('tahun 2026'));
      expect(t14.isAmountAmbiguous, isFalse);
    });

    test(
        'T-15 & T-16 & boundary qty=1: Unit multiplier upper bound (1..1000 vs 1001)',
        () {
      final q1 = QuickCaptureParser.parse('Beli 1 kopi @ 12000').single;
      expect(q1.amount, 12000.0);
      expect(q1.quantity, 1.0);
      expect(q1.unitPrice, 12000.0);
      expect(q1.isAmountAmbiguous, isFalse);

      final t15 = QuickCaptureParser.parse('Beli 1000 stiker @ 500').single;
      expect(t15.amount, 500000.0);
      expect(t15.quantity, 1000.0);
      expect(t15.unitPrice, 500.0);
      expect(t15.isAmountAmbiguous, isFalse);

      final t16 = QuickCaptureParser.parse('Beli 1001 stiker @ 500').single;
      expect(t16.amount, 500.0);
      expect(t16.quantity, isNull);
      expect(t16.unitPrice, 500.0);
      expect(t16.isAmountAmbiguous, isTrue);
      expect(t16.requiresAmountConfirmation, isTrue);
      expect(t16.description.toLowerCase(), contains('1001 stiker'));
    });

    test(
        'T-17, T-18, T-19, T-20: Post-calculation fractional guard without silent rounding',
        () {
      final t17 = QuickCaptureParser.parse('Beli 2 permen @ 12.50').single;
      expect(t17.amount, 25.0);
      expect(t17.quantity, 2.0);
      expect(t17.unitPrice, 12.5);
      expect(t17.hasUnsupportedFraction, isFalse);
      expect(t17.isAmountAmbiguous, isFalse);

      final t18 = QuickCaptureParser.parse('Beli 3 permen @ 12.50').single;
      expect(t18.amount, 37.5);
      expect(t18.quantity, 3.0);
      expect(t18.unitPrice, 12.5);
      expect(t18.hasUnsupportedFraction, isTrue);
      expect(t18.fractionalPart, '.50');
      expect(t18.requiresAmountConfirmation, isTrue);

      final t19 = QuickCaptureParser.parse('Beli 1.2345 rb').single;
      expect(t19.amount, 1234.5);
      expect(t19.hasUnsupportedFraction, isTrue);
      expect(t19.fractionalPart, '.50');
      expect(t19.requiresAmountConfirmation, isTrue);

      final t20 = QuickCaptureParser.parse('Beli 1.5 rb').single;
      expect(t20.amount, 1500.0);
      expect(t20.hasUnsupportedFraction, isFalse);
      expect(t20.isAmountAmbiguous, isFalse);
    });

    test(
        'T-21 & T-24: Regressions & multi-currency conflict without FX conversion',
        () {
      final makanRamen =
          QuickCaptureParser.parse('Makan ramen JPY 1000').single;
      expect(makanRamen.amount, 1000.0);
      expect(makanRamen.detectedCurrency, 'JPY');
      expect(makanRamen.currencySource, CurrencySource.explicit);
      expect(makanRamen.isAmountAmbiguous, isFalse);

      final botolJpy = QuickCaptureParser.parse('Beli 2 botol JPY 500').single;
      expect(botolJpy.amount, 500.0);
      expect(botolJpy.detectedCurrency, 'JPY');
      expect(botolJpy.currencySource, CurrencySource.explicit);
      expect(botolJpy.description.toLowerCase(), contains('2 botol'));
      expect(botolJpy.isAmountAmbiguous, isFalse);

      // 'ramen' is not in A4 quantity noun list, so A4 keeps 2 vs JPY 500 ambiguous while previewing JPY 500.
      final ramen = QuickCaptureParser.parse('Beli 2 ramen JPY 500').single;
      expect(ramen.amount, 500.0);
      expect(ramen.detectedCurrency, 'JPY');
      expect(ramen.currencySource, CurrencySource.explicit);
      expect(ramen.isAmountAmbiguous, isTrue);

      expect(QuickCaptureParser.parse('Kopi 18k').single.amount, 18000.0);
      expect(QuickCaptureParser.parse('Gaji 5jt').single.amount, 5000000.0);
      expect(QuickCaptureParser.parse('Bakso ceban').single.amount, 10000.0);

      final t24a = QuickCaptureParser.parse('USD 20 atau 300rb').single;
      expect(t24a.amount, 20.0);
      expect(t24a.detectedCurrency, 'USD');
      expect(t24a.currencySource, CurrencySource.explicit);
      expect(t24a.isAmountAmbiguous, isTrue);
      expect(t24a.requiresAmountConfirmation, isTrue);
      expect(t24a.candidateAmounts, const [
        AmountCandidate(
          amount: 20.0,
          currencyCode: 'USD',
          currencySource: CurrencySource.explicit,
        ),
        AmountCandidate(
          amount: 300000.0,
          currencyCode: 'IDR',
          currencySource: CurrencySource.contextualId,
        ),
      ]);

      final t24b =
          QuickCaptureParser.parse('Beli tas USD 20 atau 300rb').single;
      expect(t24b.description, 'Tas');
      expect(t24b.isAmountAmbiguous, isTrue);
      expect(t24b.candidateAmounts.length, 2);
      expect(t24b.candidateAmounts[0].currencyCode, 'USD');
      expect(t24b.candidateAmounts[1].currencyCode, 'IDR');
    });

    test('Note fallback safety & original UTF-16 source-span preservation', () {
      // Invalid monetary slot must not fall through to Note
      for (final invalidSrc in const ['Bayar -50000', 'Bayar 12..34']) {
        final item = QuickCaptureParser.parse(invalidSrc).single;
        expect(item.isNote, isFalse, reason: invalidSrc);
        expect(item.type, isNot(TransactionType.note), reason: invalidSrc);
        expect(item.isAmountAmbiguous, isTrue, reason: invalidSrc);
        expect(item.requiresAmountConfirmation, isTrue, reason: invalidSrc);
      }

      // Legitimate non-numeric note remains TransactionType.note
      final noteOnly = QuickCaptureParser.parse(
              'Perlu menyisihkan anggaran liburan bulan depan.')
          .single;
      expect(noteOnly.isNote, isTrue);
      expect(noteOnly.type, TransactionType.note);
      expect(noteOnly.amount, 0.0);

      // Original UTF-16 source spans on Arabic diacritics, bidi marks & extra spaces
      const arabicBidi = '☕ \u200Fأنفقت   ٢٠   ريالًا';
      final arParsed = QuickCaptureParser.parse(arabicBidi).single;
      expect(arParsed.amount, 20.0);
      expect(arParsed.detectedCurrency, 'SAR');
      expect(arParsed.currencySource, CurrencySource.explicit);
      expect(arParsed.rawSegment, arabicBidi.trim());
    });
  });
}
