import 'package:flutter_test/flutter_test.dart';
import 'package:rinari_app/core/models/category_item.dart';
import 'package:rinari_app/core/models/wallet.dart';
import 'package:rinari_app/core/parser/multilingual_normalizer.dart';
import 'package:rinari_app/core/parser/quick_capture_ai_provider.dart';
import 'package:rinari_app/core/parser/quick_capture_parser.dart';

void main() {
  group('B1 Phase 1 — ParsedItem Metadata Contract & Hardening', () {
    test('1. Default metadata backward-compatible untuk pemanggil lama', () {
      final legacyItem = ParsedItem(
        description: 'Kopi susu',
        amount: 18000.0,
        type: TransactionType.expense,
        categoryId: 'food',
        rawSegment: 'Kopi susu 18k',
      );

      expect(legacyItem.isAmountAmbiguous, isFalse);
      expect(legacyItem.amountAmbiguityReason, isNull);
      expect(legacyItem.candidateAmounts, isEmpty);
      expect(legacyItem.quantity, isNull);
      expect(legacyItem.unitPrice, isNull);
      expect(legacyItem.grossAmount, isNull);
      expect(legacyItem.discountAmount, isNull);
      expect(legacyItem.hasPercentageDiscount, isFalse);
      expect(legacyItem.requiresAmountConfirmation, isFalse);
      expect(legacyItem.requiresDirectionConfirmation, isFalse);
    });

    test('2. Metadata ambiguitas nominal dan pecahan dapat dibuat serta dibaca', () {
      final ambiguousItem = ParsedItem(
        description: 'Permen',
        amount: 37.5,
        type: TransactionType.expense,
        categoryId: 'food',
        rawSegment: 'Beli 3 permen @ 12.50',
        hasUnsupportedFraction: true,
        fractionalPart: '.50',
        validationError: 'Nominal pecahan (.50) wajib dikoreksi ke bilangan bulat.',
        isAmountAmbiguous: true,
        amountAmbiguityReason: 'Konfirmasi atau koreksi nominal diperlukan.',
      );

      expect(ambiguousItem.isAmountAmbiguous, isTrue);
      expect(
        ambiguousItem.amountAmbiguityReason,
        'Konfirmasi atau koreksi nominal diperlukan.',
      );
      expect(ambiguousItem.hasUnsupportedFraction, isTrue);
      expect(ambiguousItem.fractionalPart, '.50');
      expect(ambiguousItem.validationError, contains('pecahan'));
      expect(ambiguousItem.requiresAmountConfirmation, isTrue);
      expect(ambiguousItem.requiresDirectionConfirmation, isFalse);
    });

    test('3. Kandidat nominal mempertahankan nilai, mata uang, copyWith, dan equality positif/negatif', () {
      const idrCandidate = AmountCandidate(
        amount: 150000.0,
        currencyCode: 'IDR',
        currencySource: CurrencySource.contextualId,
        roleLabel: 'Netto',
      );
      final updatedCandidate = idrCandidate.copyWith(
        amount: 200000.0,
        roleLabel: 'Bruto',
      );

      expect(idrCandidate.copyWith(), idrCandidate);
      expect(idrCandidate.copyWith().hashCode, idrCandidate.hashCode);
      expect(idrCandidate.amount, 150000.0);
      expect(idrCandidate.currencyCode, 'IDR');
      expect(idrCandidate.currencySource, CurrencySource.contextualId);
      expect(idrCandidate.roleLabel, 'Netto');

      expect(updatedCandidate.amount, 200000.0);
      expect(updatedCandidate.currencyCode, 'IDR');
      expect(updatedCandidate.currencySource, CurrencySource.contextualId);
      expect(updatedCandidate.roleLabel, 'Bruto');
      expect(
        updatedCandidate.copyWith(clearCurrencyCode: true, clearRoleLabel: true),
        const AmountCandidate(
          amount: 200000.0,
          currencyCode: null,
          currencySource: CurrencySource.contextualId,
          roleLabel: null,
        ),
      );

      // Equality negatif untuk tiap perbedaan field
      expect(idrCandidate == idrCandidate.copyWith(amount: 150001.0), isFalse);
      expect(idrCandidate == idrCandidate.copyWith(currencyCode: 'USD'), isFalse);
      expect(
        idrCandidate == idrCandidate.copyWith(currencySource: CurrencySource.explicit),
        isFalse,
      );
      expect(idrCandidate == idrCandidate.copyWith(roleLabel: 'Bruto'), isFalse);
      expect(idrCandidate == idrCandidate.copyWith(clearCurrencyCode: true), isFalse);
      expect(idrCandidate == idrCandidate.copyWith(clearRoleLabel: true), isFalse);
    });

    test('4. Quantity, unitPrice, grossAmount, dan discountAmount dipertahankan serta dapat di-clear', () {
      final calcItem = ParsedItem(
        description: '3 tiket',
        amount: 45000.0,
        type: TransactionType.expense,
        categoryId: 'transport',
        rawSegment: 'Bayar 3 tiket masing-masing 15000',
        quantity: 3.0,
        unitPrice: 15000.0,
        grossAmount: 200000.0,
        discountAmount: 50000.0,
      );

      expect(calcItem.quantity, 3.0);
      expect(calcItem.unitPrice, 15000.0);
      expect(calcItem.grossAmount, 200000.0);
      expect(calcItem.discountAmount, 50000.0);

      final copied = calcItem.copyWith(description: 'Tiket konser');
      expect(copied.quantity, 3.0);
      expect(copied.unitPrice, 15000.0);
      expect(copied.grossAmount, 200000.0);
      expect(copied.discountAmount, 50000.0);

      final cleared = calcItem.copyWith(
        clearQuantity: true,
        clearUnitPrice: true,
        clearGrossAmount: true,
        clearDiscountAmount: true,
      );
      expect(cleared.quantity, isNull);
      expect(cleared.unitPrice, isNull);
      expect(cleared.grossAmount, isNull);
      expect(cleared.discountAmount, isNull);
    });

    test('5. Percentage discount dapat ditandai secara eksplisit', () {
      final percentItem = ParsedItem(
        description: 'Baju',
        amount: 200000.0,
        type: TransactionType.expense,
        categoryId: 'shopping',
        rawSegment: 'Beli baju 200rb diskon 20%',
        grossAmount: 200000.0,
        hasPercentageDiscount: true,
        isAmountAmbiguous: true,
        amountAmbiguityReason:
            'Diskon persentase (%) belum didukung otomatis. Klarifikasi nominal secara manual.',
      );

      expect(percentItem.hasPercentageDiscount, isTrue);
      expect(percentItem.requiresAmountConfirmation, isTrue);
      expect(percentItem.copyWith(type: TransactionType.expense).hasPercentageDiscount, isTrue);
    });

    test('6. requiresAmountConfirmation mengevaluasi Note vs finansial, non-finite, dan flag nominal secara konsisten', () {
      final validPositive = ParsedItem(
        description: 'Makan siang',
        amount: 25000.0,
        type: TransactionType.expense,
        categoryId: 'food',
        rawSegment: 'Makan siang 25rb',
      );
      expect(validPositive.requiresAmountConfirmation, isFalse);

      final noteZeroAmount = ParsedItem(
        description: 'Catatan belanja besok',
        amount: 0.0,
        type: TransactionType.note,
        categoryId: 'other_expense',
        isNote: true,
        rawSegment: 'Catatan belanja besok',
      );
      expect(noteZeroAmount.requiresAmountConfirmation, isFalse);

      // Kombinasi isNote: true maupun type == TransactionType.note dengan flag nominal tetap tidak meminta konfirmasi nominal Note
      final noteWithResidualFlags = ParsedItem(
        description: 'Catatan ide',
        amount: 0.0,
        type: TransactionType.note,
        categoryId: 'other_expense',
        isNote: true,
        rawSegment: 'Catatan ide',
        isAmountAmbiguous: true,
        hasUnsupportedFraction: true,
        hasPercentageDiscount: true,
      );
      expect(noteWithResidualFlags.requiresAmountConfirmation, isFalse);
      expect(noteWithResidualFlags.requiresDirectionConfirmation, isFalse);

      final typeNoteWithoutIsNoteFlag = ParsedItem(
        description: 'Catatan tipe note',
        amount: 0.0,
        type: TransactionType.note,
        categoryId: 'other_expense',
        isNote: false,
        rawSegment: 'Catatan tipe note',
        isAmbiguous: true,
        isAmountAmbiguous: true,
      );
      expect(typeNoteWithoutIsNoteFlag.requiresAmountConfirmation, isFalse);
      expect(typeNoteWithoutIsNoteFlag.requiresDirectionConfirmation, isFalse);

      final zeroFinancial = ParsedItem(
        description: 'Baju',
        amount: 0.0,
        type: TransactionType.expense,
        categoryId: 'shopping',
        isNote: false,
        rawSegment: 'Beli baju 50rb diskon 50rb',
      );
      expect(zeroFinancial.requiresAmountConfirmation, isTrue);

      expect(zeroFinancial.copyWith(amount: -10000.0).requiresAmountConfirmation, isTrue);
      expect(validPositive.copyWith(amount: double.nan).requiresAmountConfirmation, isTrue);
      expect(validPositive.copyWith(amount: double.infinity).requiresAmountConfirmation, isTrue);
      expect(validPositive.copyWith(hasUnsupportedFraction: true).requiresAmountConfirmation, isTrue);
      expect(validPositive.copyWith(hasPercentageDiscount: true).requiresAmountConfirmation, isTrue);
      expect(validPositive.copyWith(isAmountAmbiguous: true).requiresAmountConfirmation, isTrue);
    });

    test('7. Immutability candidateAmounts pada constructor & copyWith, urutan kandidat, dan explicit clear flags', () {
      const c1 = AmountCandidate(
        amount: 200000.0,
        currencyCode: 'IDR',
        currencySource: CurrencySource.contextualId,
        roleLabel: 'Bruto',
      );
      const c2 = AmountCandidate(
        amount: 150000.0,
        currencyCode: 'IDR',
        currencySource: CurrencySource.contextualId,
        roleLabel: 'Netto',
      );

      final callerMutableList = <AmountCandidate>[c1, c2];
      final original = ParsedItem(
        description: 'Baju',
        amount: 150000.0,
        type: TransactionType.expense,
        categoryId: 'shopping',
        rawSegment: 'Beli baju 200rb diskon 50rb',
        detectedCurrency: 'IDR',
        currencySource: CurrencySource.contextualId,
        detectedLanguage: QuickCaptureLanguage.id,
        confidence: 0.88,
        hasUnsupportedFraction: true,
        fractionalPart: '.50',
        validationError: 'Error sementara',
        isAmountAmbiguous: true,
        amountAmbiguityReason: 'Pilih nominal bruto atau netto.',
        candidateAmounts: callerMutableList,
        grossAmount: 200000.0,
        discountAmount: 50000.0,
      );

      // Mutasi list eksternal oleh pemanggil tidak memengaruhi instance ParsedItem
      callerMutableList.add(
        const AmountCandidate(amount: 999999.0, currencyCode: 'USD'),
      );
      callerMutableList[0] = const AmountCandidate(amount: 1.0);
      expect(original.candidateAmounts, [c1, c2]);

      // Getter tidak mengizinkan modifikasi koleksi dari luar
      expect(
        () => original.candidateAmounts.add(const AmountCandidate(amount: 5000.0)),
        throwsUnsupportedError,
      );
      expect(() => original.candidateAmounts.clear(), throwsUnsupportedError);

      // copyWith mempertahankan immutability & urutan kandidat, serta clearDetectedCurrency tidak merusak metadata lain
      final updatedMutableList = <AmountCandidate>[c2, c1];
      final reordered = original.copyWith(
        description: 'Baju kerja',
        paymentMethod: WalletType.ewallet,
        candidateAmounts: updatedMutableList,
        clearDetectedCurrency: true,
        currencySource: CurrencySource.none,
      );
      updatedMutableList.clear();

      expect(reordered.description, 'Baju kerja');
      expect(reordered.paymentMethod, WalletType.ewallet);
      expect(reordered.detectedCurrency, isNull);
      expect(reordered.currencySource, CurrencySource.none);
      expect(reordered.candidateAmounts, [c2, c1]);
      expect(
        () => reordered.candidateAmounts.add(c1),
        throwsUnsupportedError,
      );
      expect(reordered.isAmountAmbiguous, isTrue);
      expect(reordered.amountAmbiguityReason, 'Pilih nominal bruto atau netto.');
      expect(reordered.grossAmount, 200000.0);
      expect(reordered.discountAmount, 50000.0);

      // Clear flags eksplisit menghasilkan null / empty yang presisi
      final cleared = reordered.copyWith(
        isAmountAmbiguous: false,
        hasUnsupportedFraction: false,
        clearAmountAmbiguityReason: true,
        clearCandidateAmounts: true,
        clearValidationError: true,
        clearFractionalPart: true,
      );
      expect(cleared.isAmountAmbiguous, isFalse);
      expect(cleared.amountAmbiguityReason, isNull);
      expect(cleared.candidateAmounts, isEmpty);
      expect(cleared.validationError, isNull);
      expect(cleared.fractionalPart, isNull);
      expect(cleared.requiresAmountConfirmation, isFalse);
    });

    test('8. Pemisahan Direction Gate dan Amount Gate (termasuk high confidence & larangan downgrade ke Note)', () {
      final dualAmbiguous = ParsedItem(
        description: 'Transfer sepatu',
        amount: 300000.0,
        type: TransactionType.expense,
        categoryId: 'other_expense',
        isAmbiguous: true,
        hasDirectionConflict: true,
        ambiguityReason: 'Arah transaksi tidak jelas.',
        rawSegment: 'Transfer atau beli sepatu 300rb atau 350rb',
        confidence: 0.40,
        isAmountAmbiguous: true,
        amountAmbiguityReason: 'Ditemukan dua kandidat nominal (300rb vs 350rb).',
        candidateAmounts: [
          const AmountCandidate(
            amount: 300000.0,
            currencyCode: 'IDR',
            currencySource: CurrencySource.contextualId,
          ),
          const AmountCandidate(
            amount: 350000.0,
            currencyCode: 'IDR',
            currencySource: CurrencySource.contextualId,
          ),
        ],
        quantity: 1.0,
        unitPrice: 300000.0,
        hasUnsupportedFraction: true,
        fractionalPart: '.50',
        hasPercentageDiscount: true,
      );

      // Simulasi pola pembaruan di QuickCaptureSheet._updateParsedItemType
      final viaCopyWith = dualAmbiguous.copyWith(
        type: TransactionType.income,
        categoryId: 'other_income',
        isAmbiguous: false,
        hasDirectionConflict: false,
        clearAmbiguityReason: true,
        confidence: 0.90,
      );

      expect(viaCopyWith.requiresDirectionConfirmation, isFalse);
      expect(viaCopyWith.isAmountAmbiguous, isTrue);
      expect(viaCopyWith.amountAmbiguityReason, dualAmbiguous.amountAmbiguityReason);
      expect(viaCopyWith.candidateAmounts, dualAmbiguous.candidateAmounts);
      expect(viaCopyWith.hasPercentageDiscount, isTrue);
      expect(viaCopyWith.hasUnsupportedFraction, isTrue);
      expect(viaCopyWith.fractionalPart, '.50');
      expect(viaCopyWith.quantity, 1.0);
      expect(viaCopyWith.unitPrice, 300000.0);
      expect(viaCopyWith.requiresAmountConfirmation, isTrue);

      // withDirectionResolved pada item dengan confidence >= 0.75 mempertahankan nilai tinggi & metadata nominal
      final highConfDirectionItem = dualAmbiguous.copyWith(
        isAmbiguous: false,
        hasDirectionConflict: false,
        clearAmbiguityReason: true,
        confidence: 0.92,
      );
      final viaHighConfHelper = highConfDirectionItem.withDirectionResolved(
        type: TransactionType.expense,
        categoryId: 'shopping',
      );
      expect(viaHighConfHelper.confidence, 0.92);
      expect(viaHighConfHelper.requiresDirectionConfirmation, isFalse);
      expect(viaHighConfHelper.isAmountAmbiguous, isTrue);
      expect(viaHighConfHelper.candidateAmounts, dualAmbiguous.candidateAmounts);
      expect(viaHighConfHelper.amountAmbiguityReason, dualAmbiguous.amountAmbiguityReason);
      expect(viaHighConfHelper.hasPercentageDiscount, isTrue);
      expect(viaHighConfHelper.hasUnsupportedFraction, isTrue);
      expect(viaHighConfHelper.requiresAmountConfirmation, isTrue);

      // Tidak bisa memakai withDirectionResolved untuk mengganti tipe menjadi Note demi melewati Amount Gate
      expect(
        () => dualAmbiguous.withDirectionResolved(
          type: TransactionType.note,
          categoryId: 'other_expense',
        ),
        throwsArgumentError,
      );

      // Sebaliknya: menyelesaikan Amount Gate tidak menghapus Direction Gate
      final resolvedAmountOnly = dualAmbiguous.copyWith(
        amount: 350000.0,
        isAmountAmbiguous: false,
        hasUnsupportedFraction: false,
        hasPercentageDiscount: false,
        clearAmountAmbiguityReason: true,
        clearFractionalPart: true,
      );
      expect(resolvedAmountOnly.requiresAmountConfirmation, isFalse);
      expect(resolvedAmountOnly.fractionalPart, isNull);
      expect(resolvedAmountOnly.isAmbiguous, isTrue);
      expect(resolvedAmountOnly.hasDirectionConflict, isTrue);
      expect(resolvedAmountOnly.ambiguityReason, 'Arah transaksi tidak jelas.');
      expect(resolvedAmountOnly.requiresDirectionConfirmation, isTrue);
    });

    test('9. Kandidat nominal lintas mata uang tetap terpisah dan clearDetectedCurrency tidak menghapus kandidat', () {
      final crossCurrencyItem = ParsedItem(
        description: 'Tas',
        amount: 20.0,
        type: TransactionType.expense,
        categoryId: 'shopping',
        rawSegment: 'USD 20 atau 300rb',
        detectedCurrency: 'USD',
        currencySource: CurrencySource.explicit,
        isAmountAmbiguous: true,
        amountAmbiguityReason: 'Konflik dua mata uang berbeda.',
        candidateAmounts: const [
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
        ],
      );

      final afterDirectionAndCurrencyClear = crossCurrencyItem
          .withDirectionResolved(
            type: TransactionType.expense,
            categoryId: 'shopping',
          )
          .copyWith(
            clearDetectedCurrency: true,
            currencySource: CurrencySource.none,
          );

      expect(afterDirectionAndCurrencyClear.detectedCurrency, isNull);
      expect(afterDirectionAndCurrencyClear.candidateAmounts.length, 2);
      expect(afterDirectionAndCurrencyClear.candidateAmounts[0].amount, 20.0);
      expect(afterDirectionAndCurrencyClear.candidateAmounts[0].currencyCode, 'USD');
      expect(
        afterDirectionAndCurrencyClear.candidateAmounts[0].currencySource,
        CurrencySource.explicit,
      );
      expect(afterDirectionAndCurrencyClear.candidateAmounts[1].amount, 300000.0);
      expect(afterDirectionAndCurrencyClear.candidateAmounts[1].currencyCode, 'IDR');
      expect(
        afterDirectionAndCurrencyClear.candidateAmounts[1].currencySource,
        CurrencySource.contextualId,
      );
      expect(afterDirectionAndCurrencyClear.requiresAmountConfirmation, isTrue);
    });

    test('10. Kompatibilitas backward parser legacy dan QuickCaptureLocalValidator.validateCandidate', () {
      final simple = QuickCaptureParser.parse('Beli batagor 8 ribu');
      expect(simple.length, 1);
      expect(simple.first.amount, 8000.0);
      expect(simple.first.isAmountAmbiguous, isFalse);
      expect(simple.first.candidateAmounts, isEmpty);
      expect(simple.first.requiresAmountConfirmation, isFalse);

      final bareDirectionAmbiguous = QuickCaptureParser.parse('50000');
      expect(bareDirectionAmbiguous.length, 1);
      expect(bareDirectionAmbiguous.first.isAmbiguous, isTrue);
      expect(bareDirectionAmbiguous.first.requiresDirectionConfirmation, isTrue);
      expect(bareDirectionAmbiguous.first.requiresAmountConfirmation, isFalse);

      final note = QuickCaptureParser.parse('Catatan pengeluaran minggu depan');
      expect(note.length, 1);
      expect(note.first.isNote, isTrue);
      expect(note.first.requiresAmountConfirmation, isFalse);
      expect(note.first.requiresDirectionConfirmation, isFalse);

      // Validasi konstruksi melalui QuickCaptureLocalValidator (pemanggil AI validator eksisting)
      final aiValidLowConf = QuickCaptureLocalValidator.validateCandidate(
        const QuickCaptureAiCandidate(
          description: 'Transaksi AI Ragu',
          amount: 75000.0,
          type: TransactionType.expense,
          categoryId: 'other_expense',
          detectedCurrency: 'IDR',
          confidence: 0.60,
          rawSegment: 'Transaksi 75rb',
        ),
        originalInputText: 'Transaksi 75rb',
      );
      expect(aiValidLowConf, isNotNull);
      expect(aiValidLowConf!.requiresDirectionConfirmation, isTrue);
      expect(aiValidLowConf.requiresAmountConfirmation, isFalse);
      expect(aiValidLowConf.isAmountAmbiguous, isFalse);
      expect(aiValidLowConf.candidateAmounts, isEmpty);

      final aiFraction = QuickCaptureLocalValidator.validateCandidate(
        const QuickCaptureAiCandidate(
          description: 'Permen',
          amount: 37.5,
          type: TransactionType.expense,
          categoryId: 'food',
          detectedCurrency: 'USD',
          confidence: 0.90,
          rawSegment: 'Buy 37.5 USD candy',
        ),
        originalInputText: 'Buy 37.5 USD candy',
      );
      expect(aiFraction, isNotNull);
      expect(aiFraction!.hasUnsupportedFraction, isTrue);
      expect(aiFraction.requiresAmountConfirmation, isTrue);

      final aiNote = QuickCaptureLocalValidator.validateCandidate(
        const QuickCaptureAiCandidate(
          description: 'Catatan AI',
          amount: null,
          type: TransactionType.note,
          categoryId: 'other_expense',
          confidence: 0.90,
          rawSegment: 'Catatan AI',
          isNote: true,
        ),
        originalInputText: 'Catatan AI',
      );
      expect(aiNote, isNotNull);
      expect(aiNote!.isNote, isTrue);
      expect(aiNote.requiresAmountConfirmation, isFalse);
    });
  });
}
