import '../models/category_item.dart';
import '../models/wallet.dart';
import '../utils/transaction_calendar.dart';
import 'amount_candidate_extractor.dart';
import 'amount_context_scorer.dart';
import 'multilingual_normalizer.dart';
import 'quick_capture_nlu.dart';
export 'quick_capture_nlu.dart' show NegationKind;
import 'relative_date_resolver.dart';
export 'relative_date_resolver.dart' show DateSource, DatePrecision;

enum CurrencySource {
  none,
  explicit,
  contextualId,
}

/// Representasi immutable satu kandidat nominal beserta asal mata uangnya.
class AmountCandidate {
  final double amount;
  final String? currencyCode;
  final CurrencySource currencySource;
  final String? roleLabel;

  const AmountCandidate({
    required this.amount,
    this.currencyCode,
    this.currencySource = CurrencySource.none,
    this.roleLabel,
  });

  AmountCandidate copyWith({
    double? amount,
    String? currencyCode,
    bool clearCurrencyCode = false,
    CurrencySource? currencySource,
    String? roleLabel,
    bool clearRoleLabel = false,
  }) {
    return AmountCandidate(
      amount: amount ?? this.amount,
      currencyCode:
          clearCurrencyCode ? null : (currencyCode ?? this.currencyCode),
      currencySource: currencySource ?? this.currencySource,
      roleLabel: clearRoleLabel ? null : (roleLabel ?? this.roleLabel),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AmountCandidate &&
          runtimeType == other.runtimeType &&
          amount == other.amount &&
          currencyCode == other.currencyCode &&
          currencySource == other.currencySource &&
          roleLabel == other.roleLabel;

  @override
  int get hashCode =>
      Object.hash(amount, currencyCode, currencySource, roleLabel);

  @override
  String toString() =>
      'AmountCandidate(amount: $amount, currencyCode: $currencyCode, currencySource: $currencySource, roleLabel: $roleLabel)';
}

class ParsedItem {
  static const double confidenceConfirmationThreshold = 0.75;

  final String description;
  final double amount;
  final TransactionType type;
  final String categoryId;
  final bool isAmbiguous;
  final bool hasDirectionConflict;
  final String? ambiguityReason;
  final bool isNote;
  final String rawSegment;
  final bool hasUnsupportedFraction;
  final String? fractionalPart;
  final String? validationError;
  final String? detectedCurrency;
  final CurrencySource currencySource;
  final WalletType? paymentMethod;
  final String? paymentProviderCue;
  final bool hasPaymentMethodConflict;
  final String? paymentConflictReason;
  final bool isSelfTransferAmbiguous;
  final bool isDebtRepayment;
  final QuickCaptureLanguage detectedLanguage;
  final double confidence;
  final String parserSource;
  final bool hasCurrencyAmbiguity;
  final String? currencyAmbiguityReason;
  final bool isAmountAmbiguous;
  final String? amountAmbiguityReason;
  final List<AmountCandidate> _candidateAmounts;
  final double? quantity;
  final double? unitPrice;
  final double? grossAmount;
  final double? discountAmount;
  final bool hasPercentageDiscount;
  final DateTime? resolvedDate;
  final DateSource dateSource;
  final DatePrecision datePrecision;
  final bool hasDateAmbiguity;
  final bool isFutureDate;
  final String? dateAmbiguityReason;
  final String? detectedDateExpression;
  final String? detectedTimeExpression;
  final int? referenceTimezoneOffsetMinutes;
  final String? referenceTimezoneName;
  final DateTime? suggestedDate;
  final bool hasNegationSignal;
  final NegationKind negationKind;
  final String? negationReason;
  final bool hasThirdPartyActor;
  final String? thirdPartyReason;

  ParsedItem({
    required this.description,
    required this.amount,
    required this.type,
    required this.categoryId,
    this.isAmbiguous = false,
    this.hasDirectionConflict = false,
    this.ambiguityReason,
    this.isNote = false,
    required this.rawSegment,
    this.hasUnsupportedFraction = false,
    this.fractionalPart,
    this.validationError,
    this.detectedCurrency,
    this.currencySource = CurrencySource.none,
    this.paymentMethod,
    this.paymentProviderCue,
    this.hasPaymentMethodConflict = false,
    this.paymentConflictReason,
    this.isSelfTransferAmbiguous = false,
    this.isDebtRepayment = false,
    this.detectedLanguage = QuickCaptureLanguage.unknown,
    this.confidence = 1.0,
    this.parserSource = 'local',
    this.hasCurrencyAmbiguity = false,
    this.currencyAmbiguityReason,
    this.isAmountAmbiguous = false,
    this.amountAmbiguityReason,
    List<AmountCandidate> candidateAmounts = const [],
    this.quantity,
    this.unitPrice,
    this.grossAmount,
    this.discountAmount,
    this.hasPercentageDiscount = false,
    this.resolvedDate,
    this.dateSource = DateSource.defaultToday,
    this.datePrecision = DatePrecision.timestamp,
    this.hasDateAmbiguity = false,
    this.isFutureDate = false,
    this.dateAmbiguityReason,
    this.detectedDateExpression,
    this.detectedTimeExpression,
    this.referenceTimezoneOffsetMinutes,
    this.referenceTimezoneName,
    this.suggestedDate,
    this.hasNegationSignal = false,
    this.negationKind = NegationKind.none,
    this.negationReason,
    this.hasThirdPartyActor = false,
    this.thirdPartyReason,
  }) : _candidateAmounts = candidateAmounts.isEmpty
            ? const <AmountCandidate>[]
            : List<AmountCandidate>.unmodifiable(candidateAmounts);

  /// Daftar kandidat nominal yang tidak dapat dimutasi dari luar maupun via referensi pemanggil.
  List<AmountCandidate> get candidateAmounts => _candidateAmounts;

  bool get _isNoteItem => isNote || type == TransactionType.note;

  /// True apabila arah transaksi belum cukup meyakinkan dan wajib dikonfirmasi pengguna.
  bool get requiresDirectionConfirmation =>
      !_isNoteItem &&
      (isAmbiguous ||
          hasDirectionConflict ||
          confidence < confidenceConfirmationThreshold);

  /// True apabila nominal transaksi masih ambigu, diskon persentase, bernilai pecahan,
  /// atau tidak bernilai positif terhingga sehingga wajib dikonfirmasi/diperbaiki pengguna.
  bool get requiresAmountConfirmation =>
      !_isNoteItem &&
      (isAmountAmbiguous ||
          hasUnsupportedFraction ||
          hasPercentageDiscount ||
          !amount.isFinite ||
          amount <= 0);

  /// True apabila tanggal transaksi belum pasti (ambigu), tanggal masa depan yang belum
  /// dikonfirmasi pengguna, atau belum memiliki [resolvedDate].
  bool get requiresDateConfirmation =>
      !_isNoteItem &&
      (hasDateAmbiguity || isFutureDate || resolvedDate == null);

  /// True apabila segmen terdeteksi mengandung negasi (batal, belum terjadi, atau bukan pelaku).
  bool get requiresNegationConfirmation =>
      !_isNoteItem &&
      (hasNegationSignal || negationKind != NegationKind.none);

  /// True apabila item masih tertahan oleh salah satu gerbang keselamatan Quick Capture.
  bool get hasPendingConfirmationGate =>
      !_isNoteItem &&
      (requiresDirectionConfirmation ||
          requiresAmountConfirmation ||
          requiresDateConfirmation ||
          requiresNegationConfirmation);

  /// Memperbarui arah transaksi (Expense/Income) tanpa menghapus metadata
  /// maupun status konfirmasi nominal (Amount Gate).
  ParsedItem withDirectionResolved({
    required TransactionType type,
    required String categoryId,
    bool? isDebtRepayment,
    double? confidence,
  }) {
    if (type == TransactionType.note) {
      throw ArgumentError.value(
        type,
        'type',
        'withDirectionResolved hanya mendukung Expense atau Income.',
      );
    }
    final nextConfidence = confidence ??
        (this.confidence < confidenceConfirmationThreshold
            ? 0.90
            : this.confidence);
    return copyWith(
      type: type,
      categoryId: categoryId,
      isAmbiguous: false,
      hasDirectionConflict: false,
      clearAmbiguityReason: true,
      isDebtRepayment: isDebtRepayment ?? this.isDebtRepayment,
      confidence: nextConfidence,
    );
  }

  ParsedItem copyWith({
    String? description,
    double? amount,
    TransactionType? type,
    String? categoryId,
    bool? isAmbiguous,
    bool? hasDirectionConflict,
    String? ambiguityReason,
    bool clearAmbiguityReason = false,
    bool? isNote,
    String? rawSegment,
    bool? hasUnsupportedFraction,
    String? fractionalPart,
    bool clearFractionalPart = false,
    String? validationError,
    bool clearValidationError = false,
    String? detectedCurrency,
    bool clearDetectedCurrency = false,
    CurrencySource? currencySource,
    WalletType? paymentMethod,
    bool clearPaymentMethod = false,
    String? paymentProviderCue,
    bool clearPaymentProviderCue = false,
    bool? hasPaymentMethodConflict,
    String? paymentConflictReason,
    bool clearPaymentConflictReason = false,
    bool? isSelfTransferAmbiguous,
    bool? isDebtRepayment,
    QuickCaptureLanguage? detectedLanguage,
    double? confidence,
    String? parserSource,
    bool? hasCurrencyAmbiguity,
    String? currencyAmbiguityReason,
    bool clearCurrencyAmbiguityReason = false,
    bool? isAmountAmbiguous,
    String? amountAmbiguityReason,
    bool clearAmountAmbiguityReason = false,
    List<AmountCandidate>? candidateAmounts,
    bool clearCandidateAmounts = false,
    double? quantity,
    bool clearQuantity = false,
    double? unitPrice,
    bool clearUnitPrice = false,
    double? grossAmount,
    bool clearGrossAmount = false,
    double? discountAmount,
    bool clearDiscountAmount = false,
    bool? hasPercentageDiscount,
    DateTime? resolvedDate,
    bool clearResolvedDate = false,
    DateSource? dateSource,
    DatePrecision? datePrecision,
    bool? hasDateAmbiguity,
    bool? isFutureDate,
    String? dateAmbiguityReason,
    bool clearDateAmbiguityReason = false,
    String? detectedDateExpression,
    bool clearDetectedDateExpression = false,
    String? detectedTimeExpression,
    bool clearDetectedTimeExpression = false,
    int? referenceTimezoneOffsetMinutes,
    String? referenceTimezoneName,
    DateTime? suggestedDate,
    bool clearSuggestedDate = false,
    bool? hasNegationSignal,
    NegationKind? negationKind,
    String? negationReason,
    bool clearNegationReason = false,
    bool? hasThirdPartyActor,
    String? thirdPartyReason,
    bool clearThirdPartyReason = false,
  }) {
    final nextCandidates = clearCandidateAmounts
        ? const <AmountCandidate>[]
        : (candidateAmounts ?? _candidateAmounts);
    return ParsedItem(
      description: description ?? this.description,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      isAmbiguous: isAmbiguous ?? this.isAmbiguous,
      hasDirectionConflict: hasDirectionConflict ?? this.hasDirectionConflict,
      ambiguityReason: clearAmbiguityReason
          ? null
          : (ambiguityReason ?? this.ambiguityReason),
      isNote: isNote ?? this.isNote,
      rawSegment: rawSegment ?? this.rawSegment,
      hasUnsupportedFraction:
          hasUnsupportedFraction ?? this.hasUnsupportedFraction,
      fractionalPart:
          clearFractionalPart ? null : (fractionalPart ?? this.fractionalPart),
      validationError: clearValidationError
          ? null
          : (validationError ?? this.validationError),
      detectedCurrency: clearDetectedCurrency
          ? null
          : (detectedCurrency ?? this.detectedCurrency),
      currencySource: currencySource ?? this.currencySource,
      paymentMethod:
          clearPaymentMethod ? null : (paymentMethod ?? this.paymentMethod),
      paymentProviderCue: clearPaymentProviderCue
          ? null
          : (paymentProviderCue ?? this.paymentProviderCue),
      hasPaymentMethodConflict:
          hasPaymentMethodConflict ?? this.hasPaymentMethodConflict,
      paymentConflictReason: clearPaymentConflictReason
          ? null
          : (paymentConflictReason ?? this.paymentConflictReason),
      isSelfTransferAmbiguous:
          isSelfTransferAmbiguous ?? this.isSelfTransferAmbiguous,
      isDebtRepayment: isDebtRepayment ?? this.isDebtRepayment,
      detectedLanguage: detectedLanguage ?? this.detectedLanguage,
      confidence: confidence ?? this.confidence,
      parserSource: parserSource ?? this.parserSource,
      hasCurrencyAmbiguity: hasCurrencyAmbiguity ?? this.hasCurrencyAmbiguity,
      currencyAmbiguityReason: clearCurrencyAmbiguityReason
          ? null
          : (currencyAmbiguityReason ?? this.currencyAmbiguityReason),
      isAmountAmbiguous: isAmountAmbiguous ?? this.isAmountAmbiguous,
      amountAmbiguityReason: clearAmountAmbiguityReason
          ? null
          : (amountAmbiguityReason ?? this.amountAmbiguityReason),
      candidateAmounts: nextCandidates,
      quantity: clearQuantity ? null : (quantity ?? this.quantity),
      unitPrice: clearUnitPrice ? null : (unitPrice ?? this.unitPrice),
      grossAmount: clearGrossAmount ? null : (grossAmount ?? this.grossAmount),
      discountAmount:
          clearDiscountAmount ? null : (discountAmount ?? this.discountAmount),
      hasPercentageDiscount:
          hasPercentageDiscount ?? this.hasPercentageDiscount,
      resolvedDate:
          clearResolvedDate ? null : (resolvedDate ?? this.resolvedDate),
      dateSource: dateSource ?? this.dateSource,
      datePrecision: datePrecision ?? this.datePrecision,
      hasDateAmbiguity: hasDateAmbiguity ?? this.hasDateAmbiguity,
      isFutureDate: isFutureDate ?? this.isFutureDate,
      dateAmbiguityReason: clearDateAmbiguityReason
          ? null
          : (dateAmbiguityReason ?? this.dateAmbiguityReason),
      detectedDateExpression: clearDetectedDateExpression
          ? null
          : (detectedDateExpression ?? this.detectedDateExpression),
      detectedTimeExpression: clearDetectedTimeExpression
          ? null
          : (detectedTimeExpression ?? this.detectedTimeExpression),
      referenceTimezoneOffsetMinutes:
          referenceTimezoneOffsetMinutes ?? this.referenceTimezoneOffsetMinutes,
      referenceTimezoneName:
          referenceTimezoneName ?? this.referenceTimezoneName,
      suggestedDate:
          clearSuggestedDate ? null : (suggestedDate ?? this.suggestedDate),
      hasNegationSignal: hasNegationSignal ?? this.hasNegationSignal,
      negationKind: negationKind ?? this.negationKind,
      negationReason: clearNegationReason
          ? null
          : (negationReason ?? this.negationReason),
      hasThirdPartyActor: hasThirdPartyActor ?? this.hasThirdPartyActor,
      thirdPartyReason: clearThirdPartyReason
          ? null
          : (thirdPartyReason ?? this.thirdPartyReason),
    );
  }
}

class QuickCaptureParser {
  static const String _multiScriptDigitClass =
      r'[\d\u0660-\u0669\u06F0-\u06F9\uFF10-\uFF19]';

  /// Memetakan satu [ExtractedAmountCandidate] (Phase 2.1/2.2) ke kontrak
  /// publik [AmountCandidate] secara eksplisit tanpa mengonversi mata uang.
  static AmountCandidate mapExtractedCandidate(
    ExtractedAmountCandidate candidate, {
    double? overrideAmount,
    String? currencyCodeOverride,
    CurrencySource? currencySourceOverride,
    String? roleLabel,
  }) {
    final double resolvedAmount = overrideAmount ??
        candidate.normalizedValue ??
        candidate.parsedValue ??
        0.0;
    final CurrencySource mappedSource = switch (candidate.currencySource) {
      ExtractedCurrencySource.none => CurrencySource.none,
      ExtractedCurrencySource.explicit => CurrencySource.explicit,
      ExtractedCurrencySource.contextualId => CurrencySource.contextualId,
    };
    return AmountCandidate(
      amount: resolvedAmount,
      currencyCode: currencyCodeOverride ?? candidate.currencyCode,
      currencySource: currencySourceOverride ?? mappedSource,
      roleLabel: roleLabel,
    );
  }

  /// Ekstraksi teks menjadi satu atau beberapa parsed item secara independen per segmen (multilingual + offline deterministik)
  static List<ParsedItem> parse(
    String text, {
    DateTime? referenceNow,
    int? referenceTimezoneOffsetMinutes,
    String? referenceTimezoneName,
  }) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return [];
    if (MultilingualNormalizer.normalizeForParsing(trimmed).isEmpty) return [];

    final DateTime effectiveNow = referenceNow ?? DateTime.now();
    final int effectiveOffsetMin = (referenceTimezoneOffsetMinutes ??
            effectiveNow.timeZoneOffset.inMinutes)
        .clamp(-720, 840);
    final String effectiveTzName = (referenceTimezoneName != null &&
            referenceTimezoneName.trim().isNotEmpty)
        ? referenceTimezoneName.trim()
        : resolveDeviceTimezoneName(
            offsetMinutes: effectiveOffsetMin,
            referenceNow: effectiveNow,
          );

    // Pertahankan teks segmen asli (sebelum normalisasi global) agar span UTF-16
    // dari AmountCandidateExtractor & AmountContextScorer menunjuk ke string yang sama persis.
    final hardClauses = _splitHardClauses(trimmed);
    final results = <ParsedItem>[];
    RelativeDateResolution? inheritedContext;

    for (final hardClause in hardClauses) {
      final softSegments = _splitSoftSegmentsInClause(hardClause);
      final clauseItems = <ParsedItem>[];

      for (final segment in softSegments) {
        final RelativeDateResolution clauseDate =
            RelativeDateResolver.resolveClause(
          segment,
          referenceNow: effectiveNow,
          referenceTimezoneOffsetMinutes: effectiveOffsetMin,
          referenceTimezoneName: effectiveTzName,
        );
        final RelativeDateResolution effectiveDateResolution;
        if (clauseDate.hasExplicitExpression) {
          effectiveDateResolution = clauseDate;
          inheritedContext = clauseDate;
        } else if (inheritedContext != null) {
          effectiveDateResolution = inheritedContext.asInheritedFromClause();
        } else {
          effectiveDateResolution = clauseDate;
        }

        clauseItems.add(
          _parseSingleSegment(
            segment,
            dateResolution: effectiveDateResolution,
          ),
        );
      }

      results.addAll(_applySoftContextCarryover(clauseItems));
    }

    return results;
  }

  static final RegExp _hardDelimiterRegex = RegExp(
    r'(?<!\b(?:rp|no|dr|mr|mrs))\.(?=\s+\S)|;(?=\s+\S)|[。；！؛](?=\s*\S)|\r?\n+',
    caseSensitive: false,
  );

  static final RegExp _softDelimiterRegex = RegExp(
    '[,，](?!$_multiScriptDigitClass)|[،、]|(?:(?<=^)|(?<=\\s))(?:habis itu|abis itu|setelah itu|selepas itu|and then|after that|kemudian|(?<!(?:hari|minggu|pekan|bulan|tahun|senin|selasa|rabu|kamis|jumat|sabtu|yang)\\s+)lalu|terus|serta|sama|dan|then|plus|and|&)(?=\\s|\$)|(?:それから|そして|あと|然后|接着|还有|并且)|(?:^|[\\s،])وبعدها(?=\\s|\$)|(?:^|[\\s،])ثم(?=\\s|\$)|(?<=[\\s،])و(?=\\s*$_multiScriptDigitClass)',
    caseSensitive: false,
  );

  static final RegExp _commaLeftProtectedTailRegex = RegExp(
    r'(?:^|\s)(?:bukan|antara|sekitar|kurang\s+lebih|kira-kira)$',
    caseSensitive: false,
  );

  static final RegExp _commaRightProtectedHeadRegex = RegExp(
    r'^(?:atau|or|vs|ataupun|total|grand\s+total|subtotal|jadi|jadinya|sisa|sisanya|diskon|discount|disc|potongan|cashback|hemat)\b',
    caseSensitive: false,
  );

  static final RegExp _verbOnlyCountPrefixRegex = RegExp(
    r'^(?:(?:saya|sy|aku|gue|gua|gw|tadi|barusan|sudah|udah)\s+)*(?:beli|membeli|beliin|belikan|bayar|membayar|jajan|makan|minum|pesan|pesen|order|ordered|ambil|buy|bought|paid|pay)\s*$',
    caseSensitive: false,
  );

  static final RegExp _contrastDelimiterRegex = RegExp(
    r'(?:(?<=^)|(?<=\s))(?:tapi|tetapi|namun)(?=\s|$)',
    caseSensitive: false,
  );

  static final RegExp _protectedB1SplitterBlockRegex = RegExp(
    r'[@×%]|(?:^|\s)x\s*\d|\d\s*x(?:\s|$)|\b(?:masing-masing|masing\s+masing|each|apiece|harga\s+satuan|satuan|diskon|potongan|discount|disc|cashback|hemat|potong|total|grand\s+total|subtotal|sejumlah|jumlah|jadi|jadinya|sisa|sisanya|tersisa|atau|ataupun|vs|setara|sama\s+dengan)\b|\d\s*/\s*\d|(?:rb|ribu|jt|juta|k|\d)\s*[-–—]\s*\d',
    caseSensitive: false,
  );

  static final RegExp _implicitActionStartTokenRegex = RegExp(
    r'^(?:beli|membeli|beliin|belikan|bayar|membayar|bayarin|bayarkan|jajan|makan|minum|ngopi|pesan|pesen|belanja|sewa|terima|menerima|nerima|dapat|dapet|gaji|gajian|bonus|transfer|tf|trf|kasih|ngasih|beri|memberi|kirim|kirimin|bought|buy|paid|pay|spent|spend|received|receive|pagi|siang|sore|malam|besok|esok|kemarin|lusa|hari\s+ini|tadi|tomorrow|yesterday|today)\b',
    caseSensitive: false,
  );

  static final RegExp _implicitDistinctItemNounStartRegex = RegExp(
    r'^(?:air|listrik|wifi|internet|pulsa|parkir|tol|bensin|bbm|ongkir|kopi|teh|roti|nasi|bakso|warteg|obat|kos|sewa)\b',
    caseSensitive: false,
  );

  static final RegExp _implicitActionOrItemCueRegex = RegExp(
    r'\b(?:beli|membeli|bayar|membayar|jajan|makan|minum|ngopi|belanja|sewa|terima|menerima|dapat|gaji|bonus|transfer|tf|trf|listrik|air|kopi|teh|roti|nasi|bakso|bubur|warteg|bensin|parkir|tol|kos|pulsa|wifi|internet|obat|bought|buy|paid|pay|spent|spend|received|receive)\b',
    caseSensitive: false,
  );

  static final RegExp _trailingNegationAfterAmountRegex = RegExp(
    r'^\s+(?:batal|dibatalkan|tidak\s+jadi|tak\s+jadi|nggak\s+jadi|gak\s+jadi|ga\s+jadi|gajadi|urung)\b',
    caseSensitive: false,
  );

  static List<String> _splitHardClauses(String text) {
    // 1. Pisahkan kalimat berdasarkan pemisah struktural multi-bahasa (titik/titik koma diikuti teks baru, pemisah kalimat CJK/Arab, newline).
    // Titik akhir kalimat tunggal tetap dipertahankan agar Financial Note tidak berubah bentuk.
    return text
        .split(_hardDelimiterRegex)
        .map((c) => c.trim())
        .where((c) => c.isNotEmpty)
        .toList();
  }

  static List<String> _splitSoftSegmentsInClause(String clause) {
    final softChunks = _splitClauseByConjunctions(clause, _softDelimiterRegex);
    final contrastExpanded = <String>[];
    for (final chunk in softChunks) {
      contrastExpanded.addAll(_splitByContrastIfSeparateActions(chunk));
    }
    final finalSegments = <String>[];
    for (final segment in contrastExpanded) {
      finalSegments.addAll(_splitImplicitMultiActionSegment(segment));
    }
    return finalSegments.where((s) => s.trim().isNotEmpty).toList();
  }

  static List<String> _splitByContrastIfSeparateActions(String clause) {
    final matches = _contrastDelimiterRegex.allMatches(clause).toList();
    if (matches.isEmpty) return [clause];

    final segments = <String>[];
    int start = 0;

    for (final match in matches) {
      final left = clause.substring(start, match.start).trim();
      final right = clause.substring(match.end).trim();
      if (left.isEmpty || right.isEmpty) continue;

      final leftLower = MultilingualNormalizer.normalizeForKeywordMatch(
        MultilingualNormalizer.normalizeForParsing(left),
      );
      final rightLower = MultilingualNormalizer.normalizeForKeywordMatch(
        MultilingualNormalizer.normalizeForParsing(right),
      );

      if (RegExp(r'\b(?:bukan|diskon|potongan|off|atau)\s*$')
              .hasMatch(leftLower) ||
          RegExp(r'^(?:diskon|potongan|jadi|jadinya|off)\b')
              .hasMatch(rightLower)) {
        continue;
      }

      final rightStartsWithActionOrTime =
          _implicitActionStartTokenRegex.hasMatch(rightLower) ||
              _implicitDistinctItemNounStartRegex.hasMatch(rightLower);
      if (rightStartsWithActionOrTime &&
          _hasSelectableMonetarySignal(left) &&
          _hasSelectableMonetarySignal(right)) {
        segments.add(left);
        start = match.end;
      }
    }

    final tail = clause.substring(start).trim();
    if (tail.isNotEmpty) {
      segments.add(tail);
    }
    return segments;
  }

  static List<String> _splitImplicitMultiActionSegment(String segment) {
    final trimmed = segment.trim();
    if (trimmed.isEmpty) return const [];
    if (_protectedB1SplitterBlockRegex.hasMatch(trimmed)) {
      return [trimmed];
    }

    final extracted = AmountCandidateExtractor.extract(trimmed);
    if (extracted.length < 2) return [trimmed];
    final scoring = AmountContextScorer.score(
      sourceText: trimmed,
      candidates: extracted,
    );
    if (scoring.candidateRelations.isNotEmpty) {
      return [trimmed];
    }

    final monetaryOrdered = scoring.rankedCandidates
        .where(
          (ScoredAmountCandidate s) =>
              s.isValid &&
              !s.candidate.isPercentage &&
              s.role != CandidateRole.quantity &&
              s.role != CandidateRole.descriptor &&
              s.role != CandidateRole.discountAmount &&
              s.role != CandidateRole.percentageDiscount,
        )
        .toList()
      ..sort((a, b) => a.candidate.start.compareTo(b.candidate.start));

    if (monetaryOrdered.length < 2) {
      return [trimmed];
    }

    final c0 = monetaryOrdered[0].candidate;
    final c1 = monetaryOrdered[1].candidate;
    if (c0.end >= c1.start) {
      return [trimmed];
    }

    final beforeC0Norm = MultilingualNormalizer.normalizeForKeywordMatch(
      MultilingualNormalizer.normalizeForParsing(trimmed.substring(0, c0.start)),
    ).trim();
    if (c0.currencySource == ExtractedCurrencySource.none &&
        c0.currencyCode == null &&
        c0.scale.kind == CandidateScaleKind.none &&
        c0.normalizedValue != null &&
        c0.normalizedValue! <= 1000 &&
        (beforeC0Norm.isEmpty ||
            _verbOnlyCountPrefixRegex.hasMatch(beforeC0Norm))) {
      return [trimmed];
    }

    int splitPos = c0.end;
    final tailAfterFirst = trimmed.substring(c0.end, c1.start);
    final trailingNeg = _trailingNegationAfterAmountRegex.firstMatch(tailAfterFirst);
    if (trailingNeg != null) {
      splitPos = c0.end + trailingNeg.end;
    }

    final gapRaw = trimmed.substring(splitPos, c1.start);
    final gapNorm = MultilingualNormalizer.normalizeForKeywordMatch(
      MultilingualNormalizer.normalizeForParsing(gapRaw),
    ).trim();
    if (gapNorm.isEmpty) {
      return [trimmed];
    }

    final leftRaw = trimmed.substring(0, splitPos).trim();
    final rightRaw = trimmed.substring(splitPos).trim();
    final leftNorm = MultilingualNormalizer.normalizeForKeywordMatch(
      MultilingualNormalizer.normalizeForParsing(leftRaw),
    );

    final bool leftHasActionOrItem = _implicitActionOrItemCueRegex.hasMatch(leftNorm);
    final bool hasActionOrTimeGap =
        leftHasActionOrItem && _implicitActionStartTokenRegex.hasMatch(gapNorm);
    final bool hasDistinctBillPairGap = leftHasActionOrItem &&
        _implicitDistinctItemNounStartRegex.hasMatch(gapNorm) &&
        !RegExp(r'\b(?:dari|ke|pakai|pake|via|per|untuk)\b').hasMatch(gapNorm);

    if ((hasActionOrTimeGap || hasDistinctBillPairGap) &&
        _hasSelectableMonetarySignal(leftRaw) &&
        _hasSelectableMonetarySignal(rightRaw)) {
      return [
        leftRaw,
        ..._splitImplicitMultiActionSegment(rightRaw),
      ];
    }

    return [trimmed];
  }

  static List<ParsedItem> _applySoftContextCarryover(List<ParsedItem> items) {
    if (items.length <= 1) return items;

    final updated = List<ParsedItem>.from(items);

    // 1. Direction carryover terbatas untuk klausa elipsis tanpa sinyal aktor/negasi sendiri.
    TransactionType? activeDirection;
    for (int i = 0; i < updated.length; i++) {
      final item = updated[i];
      if (item.isNote) {
        activeDirection = null;
        continue;
      }

      if (item.hasNegationSignal ||
          item.hasThirdPartyActor ||
          item.hasDirectionConflict ||
          item.isSelfTransferAmbiguous) {
        activeDirection = null;
        continue;
      }

      if (!item.isAmbiguous &&
          item.confidence >= ParsedItem.confidenceConfirmationThreshold) {
        activeDirection = item.type;
        continue;
      }

      if (item.isAmbiguous &&
          activeDirection != null &&
          !item.isAmountAmbiguous &&
          !item.hasCurrencyAmbiguity &&
          item.amount.isFinite &&
          item.amount > 0) {
        final normMatch = MultilingualNormalizer.normalizeForKeywordMatch(
          MultilingualNormalizer.normalizeForParsing(item.rawSegment),
        );
        if (QuickCaptureNlu.containsUnclearActorOrTransfer(
            QuickCaptureNlu.maskPolitePhrases(normMatch))) {
          activeDirection = null;
          continue;
        }
        final nextCategory = reclassifyCategoryForType(
          item.rawSegment,
          activeDirection,
        );
        updated[i] = item.copyWith(
          type: activeDirection,
          categoryId: nextCategory,
          isAmbiguous: false,
          clearAmbiguityReason: true,
          confidence: 0.80,
        );
      } else if (item.isAmbiguous) {
        activeDirection = null;
      }
    }

    // 2. Payment method & provider carryover dalam satu soft clause hanya jika tunggal & tanpa konflik.
    final bool clauseHasPaymentConflict = updated.any(
      (item) => item.hasPaymentMethodConflict || item.isSelfTransferAmbiguous,
    );
    if (!clauseHasPaymentConflict) {
      final signatures = <({WalletType? method, String? cue})>{};
      for (final item in updated) {
        if (item.isNote || item.hasNegationSignal || item.hasThirdPartyActor) {
          continue;
        }
        if (item.paymentMethod != null || item.paymentProviderCue != null) {
          signatures.add(
            (method: item.paymentMethod, cue: item.paymentProviderCue),
          );
        }
      }

      if (signatures.length == 1) {
        final sig = signatures.single;
        for (int i = 0; i < updated.length; i++) {
          final item = updated[i];
          if (item.isNote ||
              item.hasNegationSignal ||
              item.hasThirdPartyActor ||
              item.isAmbiguous) {
            continue;
          }
          if (item.paymentMethod == null && item.paymentProviderCue == null) {
            updated[i] = item.copyWith(
              paymentMethod: sig.method,
              paymentProviderCue: sig.cue,
            );
          }
        }
      }
    }

    return updated;
  }

  static bool _hasSelectableMonetarySignal(String clause) {
    final String trimmed = clause.trim();
    if (trimmed.isEmpty) return false;
    final extracted = AmountCandidateExtractor.extract(trimmed);
    if (extracted.isEmpty) return false;
    final scoring = AmountContextScorer.score(
      sourceText: trimmed,
      candidates: extracted,
    );
    return scoring.rankedCandidates.any(
      (ScoredAmountCandidate s) =>
          s.isValid &&
          !s.candidate.isPercentage &&
          (s.eligibleForSelection ||
              s.role == CandidateRole.alternativeCandidate),
    );
  }

  static List<String> _splitClauseByConjunctions(
      String clause, RegExp conjunctionRegex) {
    final matches = conjunctionRegex.allMatches(clause).toList();
    if (matches.isEmpty) return [clause];

    final segments = <String>[];
    int start = 0;

    for (final match in matches) {
      final matchedToken = match.group(0) ?? '';
      final left = clause.substring(start, match.start).trim();
      final effectiveRight = clause.substring(match.end).trim();
      final bool isCommaLike =
          matchedToken == ',' || matchedToken == '，' || matchedToken == '،' || matchedToken == '、';
      if (isCommaLike && left.isNotEmpty && effectiveRight.isNotEmpty) {
        final leftNorm = MultilingualNormalizer.normalizeForKeywordMatch(
          MultilingualNormalizer.normalizeForParsing(left),
        ).trim();
        final rightNorm = MultilingualNormalizer.normalizeForKeywordMatch(
          MultilingualNormalizer.normalizeForParsing(effectiveRight),
        ).trim();
        if (_commaLeftProtectedTailRegex.hasMatch(leftNorm) ||
            _commaRightProtectedHeadRegex.hasMatch(rightNorm)) {
          continue;
        }
      }

      if (left.isNotEmpty &&
          effectiveRight.isNotEmpty &&
          _hasSelectableMonetarySignal(left) &&
          _hasSelectableMonetarySignal(effectiveRight)) {
        segments.add(left);
        start = match.end;
      }
    }

    final tail = clause.substring(start).trim();
    if (tail.isNotEmpty) {
      segments.add(tail);
    }
    return segments;
  }

  static ParsedItem _parseSingleSegment(
    String rawText, {
    required RelativeDateResolution dateResolution,
  }) {
    final text = rawText.trim();
    final segmentLang = MultilingualNormalizer.detectLanguage(text);

    // 1. Ekstraksi & Context Scoring terpadu pada string `text` yang identik (OQ-2).
    final amountResult =
        _extractAndResolveAmount(text, languageHint: segmentLang);
    final double amount = amountResult.amount;
    final String textWithoutAmount = amountResult.cleanedText;

    // Note fallback ketat: hanya boleh menjadi Note jika benar-benar tidak ada kandidat/masalah nominal.
    if (amountResult.isNoteCandidate &&
        amount <= 0 &&
        !amountResult.hasUnsupportedFraction &&
        !amountResult.isAmountAmbiguous &&
        !amountResult.hasPercentageDiscount) {
      return ParsedItem(
        description: text,
        amount: 0.0,
        type: TransactionType.note,
        categoryId: 'other_expense',
        isNote: true,
        rawSegment: text,
        detectedCurrency: null,
        currencySource: CurrencySource.none,
        detectedLanguage: segmentLang,
        confidence: 0.9,
        resolvedDate: dateResolution.resolvedDate,
        dateSource: dateResolution.dateSource,
        datePrecision: dateResolution.datePrecision,
        hasDateAmbiguity: dateResolution.hasDateAmbiguity,
        isFutureDate: dateResolution.isFutureDate,
        dateAmbiguityReason: dateResolution.dateAmbiguityReason,
        detectedDateExpression: dateResolution.detectedDateExpression,
        detectedTimeExpression: dateResolution.detectedTimeExpression,
        referenceTimezoneOffsetMinutes:
            dateResolution.referenceTimezoneOffsetMinutes,
        referenceTimezoneName: dateResolution.referenceTimezoneName,
        suggestedDate: dateResolution.suggestedDate,
      );
    }

    final normalizedForKeywords =
        MultilingualNormalizer.normalizeForParsing(text);
    final normalizedWithoutAmount =
        MultilingualNormalizer.normalizeForParsing(textWithoutAmount);
    final normalizedMatchText =
        MultilingualNormalizer.normalizeForKeywordMatch(normalizedForKeywords);
    final normalizedWithoutAmountLower =
        MultilingualNormalizer.normalizeForKeywordMatch(
            normalizedWithoutAmount);

    // 3. Cek apakah segmen memiliki kata benda konsumsi/tagihan pengeluaran yang teridentifikasi
    final preliminaryExpenseCat =
        _inferCategory(normalizedMatchText, TransactionType.expense);
    const consumptionExpenseCategories = {
      'food',
      'transport',
      'bills',
      'health',
      'entertainment',
      'education',
      'housing',
    };
    final hasConsumptionExpenseNoun =
        consumptionExpenseCategories.contains(preliminaryExpenseCat);

    // 4. Klasifikasi Semantik Arah Transaksi (Local NLU + Word Boundary + Tanpa Silent Expense)
    final direction = QuickCaptureNlu.classifyDirection(
      lowerText: normalizedMatchText,
      textWithoutAmountLower: normalizedWithoutAmountLower,
      hasConsumptionExpenseNoun: hasConsumptionExpenseNoun,
    );
    final TransactionType txType = direction.type;
    final bool isAmbiguous = direction.isAmbiguous;
    final bool isDebtRepayment = direction.isDebtRepayment;

    // 2. Deteksi Metode Pembayaran Independen (Cash / Bank / E-Wallet) lintas bahasa
    final paymentAnalysis = _detectPaymentAnalysis(
      lowerNormalized: normalizedMatchText,
      rawCasePreserved: normalizedForKeywords,
      isSelfTransfer: direction.isSelfTransferAmbiguous,
    );
    final WalletType? paymentMethod = paymentAnalysis.paymentMethod;

    // 5. Deteksi Kategori Berdasarkan Kata Kunci & Intent lintas bahasa
    final String categoryId = isDebtRepayment
        ? 'other_income'
        : _inferCategory(normalizedMatchText, txType);

    // 6. Bersihkan Deskripsi
    String cleanDesc = _cleanDescription(textWithoutAmount);
    if (cleanDesc.isEmpty) {
      cleanDesc =
          txType == TransactionType.income ? 'Pemasukan' : 'Pengeluaran';
    }

    // 7. Kalibrasi Confidence yang mencerminkan kualitas interpretasi arah & konteks
    final String strippedProbe =
        normalizedWithoutAmountLower.replaceAll(RegExp(r'[\s.,;!?。、؛،-]+'), '');
    double confidence;
    if (direction.hasDirectionConflict) {
      confidence = 0.40;
    } else if (isAmbiguous) {
      confidence = strippedProbe.isEmpty ? 0.35 : 0.45;
    } else if (direction.hasExplicitSignal) {
      final hasSpecificCategory =
          categoryId != 'other_expense' && categoryId != 'other_income';
      if (amountResult.currencySource == CurrencySource.none) {
        confidence = hasSpecificCategory ? 0.85 : 0.80;
      } else {
        confidence = hasSpecificCategory ? 0.95 : 0.88;
      }
    } else {
      // Shorthand kategori konsumsi tanpa verba ("Kopi 18k", "Bensin gocap", "Parkir seceng")
      confidence =
          amountResult.currencySource == CurrencySource.none ? 0.76 : 0.80;
    }

    final bool hasCurrencyAmbiguity = amountResult.detectedCurrency == null &&
        AmountCandidateExtractor.hasAmbiguousCurrencySymbol(text);
    final String? currencyAmbiguityReason = hasCurrencyAmbiguity
        ? 'Simbol ¥/￥ ambigu (JPY / CNY). Pilih dompet bermata uang yang sesuai secara manual.'
        : null;

    return ParsedItem(
      description: cleanDesc,
      amount: amount,
      type: txType,
      categoryId: categoryId,
      isAmbiguous: isAmbiguous,
      hasDirectionConflict: direction.hasDirectionConflict,
      ambiguityReason: direction.ambiguityReason,
      isNote: false,
      rawSegment: text,
      hasUnsupportedFraction: amountResult.hasUnsupportedFraction,
      fractionalPart: amountResult.fractionalPart,
      validationError: amountResult.validationError,
      detectedCurrency: amountResult.detectedCurrency,
      currencySource: amountResult.currencySource,
      hasCurrencyAmbiguity: hasCurrencyAmbiguity,
      currencyAmbiguityReason: currencyAmbiguityReason,
      paymentMethod: paymentMethod,
      paymentProviderCue: paymentAnalysis.providerCue,
      hasPaymentMethodConflict: paymentAnalysis.hasConflict,
      paymentConflictReason: paymentAnalysis.conflictReason,
      isSelfTransferAmbiguous: direction.isSelfTransferAmbiguous,
      isDebtRepayment: isDebtRepayment,
      detectedLanguage: segmentLang,
      confidence: confidence,
      isAmountAmbiguous: amountResult.isAmountAmbiguous,
      amountAmbiguityReason: amountResult.amountAmbiguityReason,
      candidateAmounts: amountResult.candidateAmounts,
      quantity: amountResult.quantity,
      unitPrice: amountResult.unitPrice,
      grossAmount: amountResult.grossAmount,
      discountAmount: amountResult.discountAmount,
      hasPercentageDiscount: amountResult.hasPercentageDiscount,
      resolvedDate: dateResolution.resolvedDate,
      dateSource: dateResolution.dateSource,
      datePrecision: dateResolution.datePrecision,
      hasDateAmbiguity: dateResolution.hasDateAmbiguity,
      isFutureDate: dateResolution.isFutureDate,
      dateAmbiguityReason: dateResolution.dateAmbiguityReason,
      detectedDateExpression: dateResolution.detectedDateExpression,
      detectedTimeExpression: dateResolution.detectedTimeExpression,
      referenceTimezoneOffsetMinutes:
          dateResolution.referenceTimezoneOffsetMinutes,
      referenceTimezoneName: dateResolution.referenceTimezoneName,
      suggestedDate: dateResolution.suggestedDate,
      hasNegationSignal: direction.hasNegationSignal,
      negationKind: direction.negationKind,
      negationReason: direction.negationReason,
      hasThirdPartyActor: direction.hasThirdPartyActor,
      thirdPartyReason: direction.thirdPartyReason,
    );
  }

  /// Menentukan ulang ID kategori ketika pengguna mengoreksi jenis transaksi di UI konfirmasi.
  static String reclassifyCategoryForType(
    String rawSegment,
    TransactionType newType, {
    bool isDebtRepayment = false,
  }) {
    if (newType == TransactionType.note) return 'other_expense';
    if (newType == TransactionType.income && isDebtRepayment) {
      return 'other_income';
    }
    final normalized = MultilingualNormalizer.normalizeForKeywordMatch(
      MultilingualNormalizer.normalizeForParsing(rawSegment),
    );
    return _inferCategory(normalized, newType);
  }

  static void _validateCandidateSpan(
    String sourceText,
    ExtractedAmountCandidate candidate,
  ) {
    if (candidate.start < 0 ||
        candidate.end > sourceText.length ||
        candidate.start >= candidate.end ||
        sourceText.substring(candidate.start, candidate.end) !=
            candidate.rawText) {
      throw ArgumentError(
        'Invalid candidate span [${candidate.start}, ${candidate.end}) for rawText "${candidate.rawText}".',
      );
    }
  }

  static ({bool hasUnsupportedFraction, String? fractionalPart})
      _evaluatePostCalculationFraction(double value) {
    if (!value.isFinite) {
      return (hasUnsupportedFraction: true, fractionalPart: null);
    }
    final double rounded = value.roundToDouble();
    if ((value - rounded).abs() <= 0.0001) {
      return (hasUnsupportedFraction: false, fractionalPart: null);
    }
    final String fixed = value.toStringAsFixed(6);
    final int dotIdx = fixed.indexOf('.');
    if (dotIdx < 0) {
      return (hasUnsupportedFraction: true, fractionalPart: '.00');
    }
    String tail = fixed.substring(dotIdx + 1);
    while (tail.length > 2 && tail.endsWith('0')) {
      tail = tail.substring(0, tail.length - 1);
    }
    return (hasUnsupportedFraction: true, fractionalPart: '.$tail');
  }

  static String? _fractionValidationMessage(String? fractionalPart) {
    if (fractionalPart == null) {
      return 'Nominal pecahan belum didukung pada penyimpanan saat ini. Masukkan nominal bulat.';
    }
    return 'Nominal pecahan ($fractionalPart) belum didukung pada penyimpanan saat ini. Masukkan nominal bulat.';
  }

  static ({
    double amount,
    String cleanedText,
    bool hasUnsupportedFraction,
    String? fractionalPart,
    String? validationError,
    String? detectedCurrency,
    CurrencySource currencySource,
    bool isAmountAmbiguous,
    String? amountAmbiguityReason,
    List<AmountCandidate> candidateAmounts,
    double? quantity,
    double? unitPrice,
    double? grossAmount,
    double? discountAmount,
    bool hasPercentageDiscount,
    bool isNoteCandidate,
  }) _extractAndResolveAmount(
    String sourceText, {
    required QuickCaptureLanguage languageHint,
  }) {
    final List<ExtractedAmountCandidate> extracted =
        AmountCandidateExtractor.extract(sourceText);
    for (final c in extracted) {
      _validateCandidateSpan(sourceText, c);
    }

    final ContextScoringResult scoring = AmountContextScorer.score(
      sourceText: sourceText,
      candidates: extracted,
      languageHint: languageHint,
    );

    if (extracted.isEmpty ||
        scoring.recommendedNextAction ==
            ScoringNextAction.treatAsNonMonetaryNote) {
      return (
        amount: 0.0,
        cleanedText: sourceText,
        hasUnsupportedFraction: false,
        fractionalPart: null,
        validationError: null,
        detectedCurrency: null,
        currencySource: CurrencySource.none,
        isAmountAmbiguous: false,
        amountAmbiguityReason: null,
        candidateAmounts: const <AmountCandidate>[],
        quantity: null,
        unitPrice: null,
        grossAmount: null,
        discountAmount: null,
        hasPercentageDiscount: false,
        isNoteCandidate: true,
      );
    }

    if (scoring.selectedCandidate != null) {
      _validateCandidateSpan(sourceText, scoring.selectedCandidate!.candidate);
    }

    final Map<String, ScoredAmountCandidate> byId = {
      for (final s in scoring.rankedCandidates) s.candidateId: s,
    };

    final List<ScoredAmountCandidate> monetaryOrdered = scoring.rankedCandidates
        .where(
          (ScoredAmountCandidate s) =>
              s.isValid &&
              !s.candidate.isPercentage &&
              s.role != CandidateRole.quantity &&
              s.role != CandidateRole.descriptor &&
              s.role != CandidateRole.discountAmount &&
              s.role != CandidateRole.percentageDiscount,
        )
        .toList()
      ..sort((a, b) => a.candidate.start.compareTo(b.candidate.start));

    // Gate A — Fixed Discount Relation (PD-3 / OQ-2 / OQ-5)
    if (scoring.recommendedNextAction ==
        ScoringNextAction.resolveDiscountInPhase24) {
      final CandidateRelationLink link = scoring.candidateRelations.firstWhere(
        (l) => l.kind == CandidateRelationKind.discountBaseAmount,
      );
      final ScoredAmountCandidate base = byId[link.primaryCandidateId]!;
      final ScoredAmountCandidate disc = byId[link.secondaryCandidateId]!;
      final double gross = base.candidate.normalizedValue!;
      final double discount = disc.candidate.normalizedValue!;
      final double net = gross - discount;

      final AmountCandidate mappedBase = mapExtractedCandidate(base.candidate);
      final AmountCandidate mappedDisc = mapExtractedCandidate(disc.candidate);
      final String? sharedCurrency =
          mappedBase.currencyCode ?? mappedDisc.currencyCode;
      final CurrencySource sharedSource = mappedBase.currencyCode != null
          ? mappedBase.currencySource
          : mappedDisc.currencySource;

      final String cleaned = _stripConsumedTokens(sourceText, [base, disc]);

      if (net > 0) {
        final frac = _evaluatePostCalculationFraction(net);
        final AmountCandidate brutoChoice = mapExtractedCandidate(
          base.candidate,
          currencyCodeOverride: sharedCurrency,
          currencySourceOverride: sharedSource,
          roleLabel: 'Bruto',
        );
        final AmountCandidate nettoChoice = AmountCandidate(
          amount: net,
          currencyCode: sharedCurrency,
          currencySource: sharedSource,
          roleLabel: 'Netto',
        );
        return (
          amount: net,
          cleanedText: cleaned,
          hasUnsupportedFraction: frac.hasUnsupportedFraction,
          fractionalPart: frac.fractionalPart,
          validationError: frac.hasUnsupportedFraction
              ? _fractionValidationMessage(frac.fractionalPart)
              : null,
          detectedCurrency: sharedCurrency,
          currencySource: sharedSource,
          isAmountAmbiguous: true,
          amountAmbiguityReason:
              'Terdeteksi potongan harga. Pilih nominal bruto atau netto sebelum menyimpan.',
          candidateAmounts: List<AmountCandidate>.unmodifiable(
            <AmountCandidate>[brutoChoice, nettoChoice],
          ),
          quantity: null,
          unitPrice: null,
          grossAmount: gross,
          discountAmount: discount,
          hasPercentageDiscount: false,
          isNoteCandidate: false,
        );
      }

      // OQ-5: net <= 0 must NOT silently clamp negative values to 0 or become a Note.
      const reason =
          'Hasil pengurangan diskon bernilai nol atau negatif. Masukkan nominal bulat positif secara manual.';
      return (
        amount: net,
        cleanedText: cleaned,
        hasUnsupportedFraction: false,
        fractionalPart: null,
        validationError: reason,
        detectedCurrency: sharedCurrency,
        currencySource: sharedSource,
        isAmountAmbiguous: true,
        amountAmbiguityReason: reason,
        candidateAmounts: const <AmountCandidate>[],
        quantity: null,
        unitPrice: null,
        grossAmount: gross,
        discountAmount: discount,
        hasPercentageDiscount: false,
        isNoteCandidate: false,
      );
    }

    // Gate B — Percentage Discount / Unpaired Discount (OQ-3)
    final bool hasDiscountPctRel = scoring.candidateRelations.any(
      (l) => l.kind == CandidateRelationKind.discountBasePercentage,
    );
    final bool hasAnyPct =
        scoring.rankedCandidates.any((s) => s.candidate.isPercentage);
    if (hasDiscountPctRel ||
        scoring.conflictKind ==
            ScoringConflictKind.discountConfirmationRequired ||
        scoring.conflictKind ==
            ScoringConflictKind.percentageDiscountUnsupported ||
        hasAnyPct) {
      if (hasDiscountPctRel) {
        final CandidateRelationLink link =
            scoring.candidateRelations.firstWhere(
          (l) => l.kind == CandidateRelationKind.discountBasePercentage,
        );
        final ScoredAmountCandidate base = byId[link.primaryCandidateId]!;
        final ScoredAmountCandidate pct = byId[link.secondaryCandidateId]!;
        final AmountCandidate mappedBase =
            mapExtractedCandidate(base.candidate);
        final frac = _evaluatePostCalculationFraction(mappedBase.amount);
        final String cleaned = _stripConsumedTokens(sourceText, [base, pct]);
        const reason =
            'Diskon persentase (%) belum didukung otomatis. Klarifikasi atau masukkan nominal akhir secara manual.';
        return (
          amount: mappedBase.amount,
          cleanedText: cleaned,
          hasUnsupportedFraction: frac.hasUnsupportedFraction,
          fractionalPart: frac.fractionalPart,
          validationError: frac.hasUnsupportedFraction
              ? _fractionValidationMessage(frac.fractionalPart)
              : null,
          detectedCurrency: mappedBase.currencyCode,
          currencySource: mappedBase.currencySource,
          isAmountAmbiguous: true,
          amountAmbiguityReason: reason,
          candidateAmounts: const <AmountCandidate>[],
          quantity: null,
          unitPrice: null,
          grossAmount: mappedBase.amount,
          discountAmount: null,
          hasPercentageDiscount: true,
          isNoteCandidate: false,
        );
      }

      final List<ScoredAmountCandidate> consumedPct = scoring.rankedCandidates
          .where(
            (s) =>
                s.candidate.isPercentage ||
                s.role == CandidateRole.discountAmount ||
                s.role == CandidateRole.discountBase ||
                s.role == CandidateRole.primaryAmount,
          )
          .toList()
        ..sort((a, b) => a.candidate.start.compareTo(b.candidate.start));
      final ScoredAmountCandidate? basePreview =
          monetaryOrdered.isNotEmpty ? monetaryOrdered.first : null;
      final AmountCandidate? mappedPreview = basePreview != null
          ? mapExtractedCandidate(basePreview.candidate)
          : null;
      final double previewAmt = mappedPreview?.amount ?? 0.0;
      final frac = previewAmt > 0
          ? _evaluatePostCalculationFraction(previewAmt)
          : (hasUnsupportedFraction: false, fractionalPart: null);
      final String reason = hasAnyPct
          ? 'Diskon persentase (%) belum didukung otomatis. Klarifikasi atau masukkan nominal akhir secara manual.'
          : 'Konteks diskon belum lengkap. Masukkan nominal transaksi secara manual.';
      return (
        amount: previewAmt,
        cleanedText: _stripConsumedTokens(sourceText, consumedPct),
        hasUnsupportedFraction: frac.hasUnsupportedFraction,
        fractionalPart: frac.fractionalPart,
        validationError: frac.hasUnsupportedFraction
            ? _fractionValidationMessage(frac.fractionalPart)
            : (previewAmt <= 0 ? reason : null),
        detectedCurrency: mappedPreview?.currencyCode,
        currencySource: mappedPreview?.currencySource ?? CurrencySource.none,
        isAmountAmbiguous: true,
        amountAmbiguityReason: reason,
        candidateAmounts: const <AmountCandidate>[],
        quantity: null,
        unitPrice: null,
        grossAmount: null,
        discountAmount: null,
        hasPercentageDiscount: hasAnyPct,
        isNoteCandidate: false,
      );
    }

    // Gate C — Binary Minus Without Discount Keyword (PD-4 vs Explicit Stated Result)
    if (scoring.conflictKind == ScoringConflictKind.binaryMinusAmbiguous) {
      final ScoredAmountCandidate? stated = scoring.rankedCandidates
          .where((s) =>
              s.reasonCodes.contains(ScoringReasonCode.explicitStatedResult))
          .firstOrNull;
      final List<ScoredAmountCandidate> operands =
          monetaryOrdered.where((s) => s != stated).toList(growable: false);

      if (stated != null) {
        final AmountCandidate statedCand = mapExtractedCandidate(
          stated.candidate,
          roleLabel: 'Hasil Tertulis',
        );
        final List<AmountCandidate> choices =
            List<AmountCandidate>.unmodifiable([
          statedCand,
          for (final op in operands) mapExtractedCandidate(op.candidate),
        ]);
        final frac = _evaluatePostCalculationFraction(statedCand.amount);
        return (
          amount: statedCand.amount,
          cleanedText: _stripConsumedTokens(sourceText, monetaryOrdered),
          hasUnsupportedFraction: frac.hasUnsupportedFraction,
          fractionalPart: frac.fractionalPart,
          validationError: frac.hasUnsupportedFraction
              ? _fractionValidationMessage(frac.fractionalPart)
              : null,
          detectedCurrency: statedCand.currencyCode,
          currencySource: statedCand.currencySource,
          isAmountAmbiguous: true,
          amountAmbiguityReason:
              'Terdeteksi ekspresi pengurangan dengan hasil tertulis. Konfirmasi nominal akhir sebelum menyimpan.',
          candidateAmounts: choices,
          quantity: null,
          unitPrice: null,
          grossAmount: null,
          discountAmount: null,
          hasPercentageDiscount: false,
          isNoteCandidate: false,
        );
      }

      final List<AmountCandidate> choices = List<AmountCandidate>.unmodifiable([
        for (final op in monetaryOrdered) mapExtractedCandidate(op.candidate),
      ]);
      final AmountCandidate? first = choices.isNotEmpty ? choices.first : null;
      final double previewAmt = first?.amount ?? 0.0;
      final frac = previewAmt > 0
          ? _evaluatePostCalculationFraction(previewAmt)
          : (hasUnsupportedFraction: false, fractionalPart: null);
      return (
        amount: previewAmt,
        cleanedText: _stripConsumedTokens(sourceText, monetaryOrdered),
        hasUnsupportedFraction: frac.hasUnsupportedFraction,
        fractionalPart: frac.fractionalPart,
        validationError: frac.hasUnsupportedFraction
            ? _fractionValidationMessage(frac.fractionalPart)
            : null,
        detectedCurrency: first?.currencyCode,
        currencySource: first?.currencySource ?? CurrencySource.none,
        isAmountAmbiguous: true,
        amountAmbiguityReason:
            'Terdeteksi dua nominal dengan tanda hubung/kurang tanpa keterangan diskon. Pilih atau edit nominal yang benar.',
        candidateAmounts: choices,
        quantity: null,
        unitPrice: null,
        grossAmount: null,
        discountAmount: null,
        hasPercentageDiscount: false,
        isNoteCandidate: false,
      );
    }

    // Gate D — Cross-Currency & Multi-Nominal / Alternative Conflicts (PD-4 / OQ-4)
    if (scoring.conflictKind == ScoringConflictKind.crossCurrencyConflict ||
        scoring.conflictKind == ScoringConflictKind.multiNominalAlternative) {
      final List<AmountCandidate> choices = List<AmountCandidate>.unmodifiable([
        for (final s in monetaryOrdered) mapExtractedCandidate(s.candidate),
      ]);
      final AmountCandidate? preview = _selectConflictPreview(
        monetaryOrdered: monetaryOrdered,
        choices: choices,
      );
      final double previewAmt = preview?.amount ?? 0.0;
      final frac = previewAmt > 0
          ? _evaluatePostCalculationFraction(previewAmt)
          : (hasUnsupportedFraction: false, fractionalPart: null);
      final String reason = scoring.conflictKind ==
              ScoringConflictKind.crossCurrencyConflict
          ? 'Terdeteksi konflik nominal lintas mata uang. Pilih nominal beserta mata uang yang sesuai.'
          : 'Terdeteksi lebih dari satu kandidat nominal. Pilih atau edit nominal transaksi yang benar.';
      return (
        amount: previewAmt,
        cleanedText: _stripConsumedTokens(sourceText, monetaryOrdered),
        hasUnsupportedFraction: frac.hasUnsupportedFraction,
        fractionalPart: frac.fractionalPart,
        validationError: frac.hasUnsupportedFraction
            ? _fractionValidationMessage(frac.fractionalPart)
            : null,
        detectedCurrency: preview?.currencyCode,
        currencySource: preview?.currencySource ?? CurrencySource.none,
        isAmountAmbiguous: true,
        amountAmbiguityReason: reason,
        candidateAmounts: choices,
        quantity: null,
        unitPrice: null,
        grossAmount: null,
        discountAmount: null,
        hasPercentageDiscount: false,
        isNoteCandidate: false,
      );
    }

    // Gate E — Quantity Exceeded Upper Limit (> 1000) (PD-2)
    if (scoring.conflictKind == ScoringConflictKind.unitMultiplierQtyExceeded) {
      final List<ScoredAmountCandidate> targets = monetaryOrdered.isNotEmpty
          ? monetaryOrdered
          : scoring.selectableMonetaryCandidates;
      final List<AmountCandidate> choices = List<AmountCandidate>.unmodifiable([
        for (final s in targets) mapExtractedCandidate(s.candidate),
      ]);
      final AmountCandidate? first = choices.isNotEmpty ? choices.first : null;
      final double previewAmt = first?.amount ?? 0.0;
      final frac = previewAmt > 0
          ? _evaluatePostCalculationFraction(previewAmt)
          : (hasUnsupportedFraction: false, fractionalPart: null);
      return (
        amount: previewAmt,
        cleanedText: _stripConsumedTokens(sourceText, targets),
        hasUnsupportedFraction: frac.hasUnsupportedFraction,
        fractionalPart: frac.fractionalPart,
        validationError: frac.hasUnsupportedFraction
            ? _fractionValidationMessage(frac.fractionalPart)
            : null,
        detectedCurrency: first?.currencyCode,
        currencySource: first?.currencySource ?? CurrencySource.none,
        isAmountAmbiguous: true,
        amountAmbiguityReason:
            'Kuantitas melebihi batas perkalian otomatis (1–1000). Periksa dan konfirmasi nominal.',
        candidateAmounts: choices,
        quantity: null,
        unitPrice: first?.amount,
        grossAmount: null,
        discountAmount: null,
        hasPercentageDiscount: false,
        isNoteCandidate: false,
      );
    }

    // Gate F — OQ-1 Multi-Quantity Shared Price
    if (scoring.conflictKind == ScoringConflictKind.multiQuantitySharedPrice) {
      final List<ScoredAmountCandidate> targets =
          scoring.selectableMonetaryCandidates.isNotEmpty
              ? scoring.selectableMonetaryCandidates
              : monetaryOrdered;
      final List<AmountCandidate> choices = List<AmountCandidate>.unmodifiable([
        for (final s in targets) mapExtractedCandidate(s.candidate),
      ]);
      final AmountCandidate? first = choices.isNotEmpty ? choices.first : null;
      final double previewAmt = first?.amount ?? 0.0;
      final frac = previewAmt > 0
          ? _evaluatePostCalculationFraction(previewAmt)
          : (hasUnsupportedFraction: false, fractionalPart: null);
      return (
        amount: previewAmt,
        cleanedText: _stripConsumedTokens(sourceText, targets),
        hasUnsupportedFraction: frac.hasUnsupportedFraction,
        fractionalPart: frac.fractionalPart,
        validationError: frac.hasUnsupportedFraction
            ? _fractionValidationMessage(frac.fractionalPart)
            : null,
        detectedCurrency: first?.currencyCode,
        currencySource: first?.currencySource ?? CurrencySource.none,
        isAmountAmbiguous: true,
        amountAmbiguityReason:
            'Terdapat beberapa jumlah barang dengan satu nominal. Klarifikasi nominal masing-masing atau total transaksi.',
        candidateAmounts: choices,
        quantity: null,
        unitPrice: null,
        grossAmount: null,
        discountAmount: null,
        hasPercentageDiscount: false,
        isNoteCandidate: false,
      );
    }

    // Gate G — Unit Price Multiplication (PD-2 & PD-5)
    if (scoring.recommendedNextAction ==
            ScoringNextAction.resolveUnitMultiplicationInPhase24 &&
        scoring.selectedCandidate != null) {
      final ScoredAmountCandidate winner = scoring.selectedCandidate!;
      final CandidateRelationLink? rel = scoring.candidateRelations
          .where(
            (l) =>
                l.kind == CandidateRelationKind.unitPriceQuantity &&
                l.primaryCandidateId == winner.candidateId,
          )
          .firstOrNull;
      final ScoredAmountCandidate? qtyScored =
          rel != null ? byId[rel.secondaryCandidateId] : null;
      final double? qtyVal = qtyScored?.candidate.normalizedValue;
      final double unitVal = winner.candidate.normalizedValue!;
      final AmountCandidate mappedUnit =
          mapExtractedCandidate(winner.candidate);

      if (qtyVal != null &&
          qtyVal >= 1.0 &&
          qtyVal <= 1000.0 &&
          (qtyVal - qtyVal.roundToDouble()).abs() < 1e-6) {
        final double total = qtyVal * unitVal;
        final frac = _evaluatePostCalculationFraction(total);
        return (
          amount: total,
          cleanedText: _stripConsumedTokens(sourceText, [winner]),
          hasUnsupportedFraction: frac.hasUnsupportedFraction,
          fractionalPart: frac.fractionalPart,
          validationError: frac.hasUnsupportedFraction
              ? _fractionValidationMessage(frac.fractionalPart)
              : null,
          detectedCurrency: mappedUnit.currencyCode,
          currencySource: mappedUnit.currencySource,
          isAmountAmbiguous: false,
          amountAmbiguityReason: null,
          candidateAmounts: const <AmountCandidate>[],
          quantity: qtyVal,
          unitPrice: unitVal,
          grossAmount: null,
          discountAmount: null,
          hasPercentageDiscount: false,
          isNoteCandidate: false,
        );
      }
    }

    // Gate H — Clean Single Selection (explicitTotal or primaryAmount, plus OQ-A4-1 arithmetic audit)
    if (scoring.recommendedNextAction ==
            ScoringNextAction.selectSingleCandidate &&
        scoring.selectedCandidate != null) {
      final ScoredAmountCandidate winner = scoring.selectedCandidate!;
      final AmountCandidate mappedWinner =
          mapExtractedCandidate(winner.candidate);

      // OQ-A4-1: Check agreement when explicitTotal coexists with unitPriceQuantity
      if (winner.role == CandidateRole.explicitTotal) {
        final CandidateRelationLink? unitRel = scoring.candidateRelations
            .where((l) => l.kind == CandidateRelationKind.unitPriceQuantity)
            .firstOrNull;
        if (unitRel != null) {
          final ScoredAmountCandidate unitCand =
              byId[unitRel.primaryCandidateId]!;
          final ScoredAmountCandidate qtyCand =
              byId[unitRel.secondaryCandidateId]!;
          final double qtyVal = qtyCand.candidate.normalizedValue!;
          final double unitVal = unitCand.candidate.normalizedValue!;
          final double explicitVal = mappedWinner.amount;
          final AmountCandidate mappedUnit =
              mapExtractedCandidate(unitCand.candidate);

          final String? sharedCurrency =
              mappedWinner.currencyCode ?? mappedUnit.currencyCode;
          final CurrencySource sharedSource = mappedWinner.currencyCode != null
              ? mappedWinner.currencySource
              : mappedUnit.currencySource;

          if (qtyVal >= 1.0 &&
              qtyVal <= 1000.0 &&
              (qtyVal - qtyVal.roundToDouble()).abs() < 1e-6) {
            final double calculated = qtyVal * unitVal;
            final String cleaned =
                _stripConsumedTokens(sourceText, [unitCand, winner]);

            if ((calculated - explicitVal).abs() <= 0.0001) {
              final frac = _evaluatePostCalculationFraction(explicitVal);
              return (
                amount: explicitVal,
                cleanedText: cleaned,
                hasUnsupportedFraction: frac.hasUnsupportedFraction,
                fractionalPart: frac.fractionalPart,
                validationError: frac.hasUnsupportedFraction
                    ? _fractionValidationMessage(frac.fractionalPart)
                    : null,
                detectedCurrency: sharedCurrency,
                currencySource: sharedSource,
                isAmountAmbiguous: false,
                amountAmbiguityReason: null,
                candidateAmounts: const <AmountCandidate>[],
                quantity: qtyVal,
                unitPrice: unitVal,
                grossAmount: null,
                discountAmount: null,
                hasPercentageDiscount: false,
                isNoteCandidate: false,
              );
            }

            // Arithmetic conflict between qty * unitPrice and explicitTotal -> require confirmation
            final unitFrac = _evaluatePostCalculationFraction(unitVal);
            final String unitLabel = !unitFrac.hasUnsupportedFraction
                ? '${unitVal.round()}'
                : '${unitVal.truncate()}${unitFrac.fractionalPart ?? ''}';
            final AmountCandidate calcChoice = AmountCandidate(
              amount: calculated,
              currencyCode: sharedCurrency,
              currencySource: sharedSource,
              roleLabel: 'Perhitungan (${qtyVal.toInt()} x $unitLabel)',
            );
            final AmountCandidate explicitChoice = AmountCandidate(
              amount: explicitVal,
              currencyCode: sharedCurrency,
              currencySource: sharedSource,
              roleLabel: 'Total Tertulis',
            );
            final frac = _evaluatePostCalculationFraction(explicitVal);
            return (
              amount: explicitVal,
              cleanedText: cleaned,
              hasUnsupportedFraction: frac.hasUnsupportedFraction,
              fractionalPart: frac.fractionalPart,
              validationError: frac.hasUnsupportedFraction
                  ? _fractionValidationMessage(frac.fractionalPart)
                  : null,
              detectedCurrency: sharedCurrency,
              currencySource: sharedSource,
              isAmountAmbiguous: true,
              amountAmbiguityReason:
                  'Total tertulis berbeda dengan hasil perkalian jumlah x harga satuan. Pilih nominal yang benar.',
              candidateAmounts: List<AmountCandidate>.unmodifiable(
                <AmountCandidate>[calcChoice, explicitChoice],
              ),
              quantity: qtyVal,
              unitPrice: unitVal,
              grossAmount: null,
              discountAmount: null,
              hasPercentageDiscount: false,
              isNoteCandidate: false,
            );
          }
        }
      }

      final frac = _evaluatePostCalculationFraction(mappedWinner.amount);
      return (
        amount: mappedWinner.amount,
        cleanedText: _stripConsumedTokens(sourceText, [winner]),
        hasUnsupportedFraction: frac.hasUnsupportedFraction,
        fractionalPart: frac.fractionalPart,
        validationError: frac.hasUnsupportedFraction
            ? _fractionValidationMessage(frac.fractionalPart)
            : null,
        detectedCurrency: mappedWinner.currencyCode,
        currencySource: mappedWinner.currencySource,
        isAmountAmbiguous: false,
        amountAmbiguityReason: null,
        candidateAmounts: const <AmountCandidate>[],
        quantity: null,
        unitPrice: null,
        grossAmount: null,
        discountAmount: null,
        hasPercentageDiscount: false,
        isNoteCandidate: false,
      );
    }

    // Gate I — Remaining Unresolved / Invalid Monetary Slot / No Selectable Monetary Candidate
    // Never fall through silently to TransactionType.note.
    const fallbackReason =
        'Nominal tidak valid atau masih memerlukan klarifikasi manual sebelum disimpan.';
    return (
      amount: 0.0,
      cleanedText: sourceText,
      hasUnsupportedFraction: false,
      fractionalPart: null,
      validationError: fallbackReason,
      detectedCurrency: null,
      currencySource: CurrencySource.none,
      isAmountAmbiguous: true,
      amountAmbiguityReason: fallbackReason,
      candidateAmounts: const <AmountCandidate>[],
      quantity: null,
      unitPrice: null,
      grossAmount: null,
      discountAmount: null,
      hasPercentageDiscount: false,
      isNoteCandidate: false,
    );
  }

  static final RegExp _unitPrefixCueTail = RegExp(
    r'(?:(?:^|(?<=[\s:]))(?:masing-masing|masing\s+masing|harga\s+satuan|satuan|per\s+(?:unit|item|pcs|buah|botol|box|pack|kg|gr|gram|liter|ml)|per|tiap|setiap|each|apiece|単価|单价|لكل\s+واحدة|للوحدة|للكل|لكل|للقطعة|سعر\s+الوحدة|سعر\s+القطعة)[\s:]*|[@×]\s*)$',
    caseSensitive: false,
  );
  static final RegExp _unitMultiplicationXTail =
      RegExp(r'(?:^|\s)x\s*$', caseSensitive: false);
  static final RegExp _unitSuffixCueHead = RegExp(
    r'^\s*(?:each|apiece|masing-masing|masing\s+masing|per\s+(?:unit|item|pcs|buah|botol|box|pack|kg|gr|gram|liter|ml)|/\s*(?:unit|pcs|pc|item|buah|botol|kg|gr|g|l|ml))(?=$|[^A-Za-z0-9_])',
    caseSensitive: false,
  );
  static final RegExp _totalPrefixCueTail = RegExp(
    r'(?:^|(?<=[\s:(]))(?:grand\s+total|totalnya|total|subtotal|sejumlah|jumlahnya|jumlah|sebesar|senilai|sum|all\s+in)(?:\s+(?:harga|bayar|tagihan|belanja|semua|sebesar|senilai|adalah|yaitu|yakni|amount|is|of))?[\s:=\-(#]*$',
    caseSensitive: false,
  );
  static final RegExp _totalSuffixCueHead = RegExp(
    r'^[\s:=\-)]*(?:grand\s+total|total|subtotal)(?=$|[^A-Za-z0-9_])',
    caseSensitive: false,
  );
  static final RegExp _discountPrefixCueTail = RegExp(
    r'(?:(?:^|(?<=[\s:]))(?:potong\s+harga|diskon|potongan|cashback|hemat|diskaun|discount|disc|rebate|rebat|خصم|تخفيض|حسم|割引|値引き|折扣|优惠)(?:\s+(?:sebesar|senilai|dari))?[\s:=\-(]*|(?:^|(?<=[\s:]))(?:dari\s+harga|dari|from)[\s:]*)$',
    caseSensitive: false,
  );
  static final RegExp _discountSuffixCueHead =
      RegExp(r'^\s*off(?=$|[^A-Za-z0-9_])', caseSensitive: false);
  static final RegExp _statedResultPrefixTail = RegExp(
    r'(?:(?:^|(?<=[\s:]))(?:jadi|jadinya|sisa|sisanya|tinggal|hasil|hasilnya|sama\s+dengan|equals)[\s:=]*|=[\s]*)$',
    caseSensitive: false,
  );
  static final RegExp _alternativePrefixCueTail = RegExp(
    r'(?:^|(?<=[\s:]))(?:sekitar|kurang\s+lebih|kira-kira|antara|approx|approximately|around|about)[\s:=]*$',
    caseSensitive: false,
  );
  static final RegExp _pureBridgeConnector = RegExp(
    r'^(?:[-–—/?~±=]|atau|or|vs|dari\s+harga|dari|from|jadi|jadinya|sisa|sisanya|kurang\s+lebih|kurang|sekitar|kira-kira|diskon|discount|disc|potongan|total)$',
    caseSensitive: false,
  );

  static AmountCandidate? _selectConflictPreview({
    required List<ScoredAmountCandidate> monetaryOrdered,
    required List<AmountCandidate> choices,
  }) {
    if (choices.isEmpty) return null;
    for (int i = 0; i < monetaryOrdered.length; i++) {
      final c = monetaryOrdered[i].candidate;
      final mapped = choices[i];
      if (mapped.amount > 0 &&
          (c.currencyCode != null || c.scale.kind != CandidateScaleKind.none)) {
        return mapped;
      }
    }
    for (final mapped in choices) {
      if (mapped.amount > 0) return mapped;
    }
    return choices.first;
  }

  static String _stripConsumedTokens(
    String sourceText,
    List<ScoredAmountCandidate> tokens,
  ) {
    if (tokens.isEmpty) return sourceText;

    final List<({int start, int end})> intervals = <({int start, int end})>[];
    final List<ScoredAmountCandidate> ordered =
        List<ScoredAmountCandidate>.from(tokens)
          ..sort((a, b) => a.candidate.start.compareTo(b.candidate.start));

    for (final s in ordered) {
      int rmStart = s.candidate.start;
      int rmEnd = s.candidate.end;
      final String left = sourceText.substring(0, rmStart);
      final String right = sourceText.substring(rmEnd);

      if (s.role == CandidateRole.unitPrice) {
        final RegExpMatch? mLeft = _unitPrefixCueTail.firstMatch(left);
        if (mLeft != null) {
          rmStart = mLeft.start;
        } else if (s.contextRelevance
            .contains(ContextFeatureFlag.unitPriceOperatorCue)) {
          final RegExpMatch? mX = _unitMultiplicationXTail.firstMatch(left);
          if (mX != null) {
            rmStart = mX.start;
          }
        }
        final RegExpMatch? mRight = _unitSuffixCueHead.firstMatch(right);
        if (mRight != null) {
          rmEnd += mRight.end;
        }
      } else if (s.role == CandidateRole.explicitTotal) {
        final RegExpMatch? mLeft = _totalPrefixCueTail.firstMatch(left);
        if (mLeft != null) {
          rmStart = mLeft.start;
        }
        final RegExpMatch? mRight = _totalSuffixCueHead.firstMatch(right);
        if (mRight != null) {
          rmEnd += mRight.end;
        }
      } else if (s.role == CandidateRole.discountAmount ||
          s.role == CandidateRole.percentageDiscount) {
        final RegExpMatch? mLeft = _discountPrefixCueTail.firstMatch(left);
        if (mLeft != null) {
          rmStart = mLeft.start;
        }
        final RegExpMatch? mRight = _discountSuffixCueHead.firstMatch(right);
        if (mRight != null) {
          rmEnd += mRight.end;
        }
      } else if (s.reasonCodes
          .contains(ScoringReasonCode.explicitStatedResult)) {
        final RegExpMatch? mLeft = _statedResultPrefixTail.firstMatch(left);
        if (mLeft != null) {
          rmStart = mLeft.start;
        }
      } else if (s.role == CandidateRole.alternativeCandidate) {
        final RegExpMatch? mLeft = _alternativePrefixCueTail.firstMatch(left);
        if (mLeft != null) {
          rmStart = mLeft.start;
        }
      }

      intervals.add((start: rmStart, end: rmEnd));
    }

    intervals.sort((a, b) => a.start.compareTo(b.start));
    final List<({int start, int end})> merged = <({int start, int end})>[];
    for (final cur in intervals) {
      if (merged.isEmpty) {
        merged.add(cur);
        continue;
      }
      final prev = merged.last;
      if (cur.start <= prev.end) {
        merged[merged.length - 1] = (
          start: prev.start,
          end: cur.end > prev.end ? cur.end : prev.end,
        );
      } else {
        final String gap = sourceText.substring(prev.end, cur.start).trim();
        if (gap.isEmpty || _pureBridgeConnector.hasMatch(gap)) {
          merged[merged.length - 1] = (start: prev.start, end: cur.end);
        } else {
          merged.add(cur);
        }
      }
    }

    final buffer = StringBuffer();
    int cursor = 0;
    for (final span in merged) {
      if (span.start > cursor) {
        buffer.write(sourceText.substring(cursor, span.start));
      }
      buffer.write(' ');
      if (span.end > cursor) {
        cursor = span.end;
      }
    }
    if (cursor < sourceText.length) {
      buffer.write(sourceText.substring(cursor));
    }
    return buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static final RegExp _blockedDanaNounPhraseRegex = RegExp(
    r'\bdana\s+(?:darurat|bantuan|sosial|bansos|talangan|pribadi|keluarga|kaget|kas|cadangan|pensiun|pendidikan|usaha|operasional|masyarakat|desa|hibah|pinjaman|tunai|awal|modal|kampanye|anggaran|tak\s+terduga)\b',
    caseSensitive: false,
  );

  static final RegExp _blockedDanaPrefixRegex = RegExp(
    r'\b(?:sumber|pengelolaan|kumpulan|alokasi|pos|sisa|tarik|butuh|perlu|kurang|terima|dapat|beri|kasih|minta)\s+dana\b',
    caseSensitive: false,
  );

  static final RegExp _explicitDanaPrepositionRegex = RegExp(
    r'\b(?:pakai|pake|via|lewat|melalui|ke|dari|menggunakan|guna|using|with|saldo|akun|dompet|top\s*up|topup)\s+dana\b',
  );

  static final RegExp _uppercaseDanaTokenRegex = RegExp(r'\bDANA\b');

  static final RegExp _cashWithdrawalRegex = RegExp(
    r'\b(?:tarik|ambil)\s+(?:uang\s+)?(?:tunai|cash)\b|\b(?:withdraw(?:ing)?\s+cash|cash\s+withdrawal)\b',
  );

  static final RegExp _primaryWithFundingSourceRegex = RegExp(
    r'\b(?:pakai|pake|via|lewat|melalui|menggunakan|guna|using|with)\s+(.+?)\s+(?:dari|from)\s+(.+)$',
  );

  static final RegExp _dualAlternativeRegex = RegExp(
    r'\b(?:atau|or|ataupun|vs|dan|and)\b|/',
  );

  static final RegExp _cashSpecificRegex = RegExp(
    r'\b(?:cash|tunai|uang\s+cash|uang\s+tunai|kas\s+tunai|duit\s+tunai)\b|現金|キャッシュ|现金|现款',
  );

  static final RegExp _cashArabicRegex = QuickCaptureNlu.arabicTokenRegex(
    r'نقدا|نقدي|نقد|كاش',
  );

  static final RegExp _bankGenericRegex = RegExp(
    r'\b(?:bank\s+transfer|transfer\s+bank|bank|rekening|rek|wire|debit|kartu\s+debit|credit\s+card|kartu\s+kredit)\b|銀行|振込|口座|デビット|クレジット|银行|转账|银行卡|储蓄卡',
  );

  static final RegExp _bankArabicGenericRegex = QuickCaptureNlu.arabicTokenRegex(
    r'بنك|مصرف|تحويل\s+بنكي|تحويل\s+مصرفي|بطاق(?:ة|ه|تي|تك)?|حساب(?:\s+بنكي)?',
  );

  static final RegExp _madaArabicRegex = QuickCaptureNlu.arabicTokenRegex(
    r'مدي',
  );

  static final RegExp _ewalletGenericRegex = RegExp(
    r'\b(?:qris|ewallet|e-wallet|dompet\s+digital)\b|電子マネー|キャッシュレス|电子钱包',
  );

  static final RegExp _ewalletArabicGenericRegex =
      QuickCaptureNlu.arabicTokenRegex(
    r'محفظة(?:\s+(?:رقمية|الكترونية))?',
  );

  static final RegExp _genericTransferRegex = RegExp(
    r'\b(?:transfer|tf|trf)\b',
  );

  static final RegExp _genericTransferArabicRegex =
      QuickCaptureNlu.arabicTokenRegex(
    r'تحويل',
  );

  static final RegExp _specificVsGenericTransferConflictRegex = RegExp(
    r'\b(?:(?:cash|tunai|gopay|ovo|dana|shopeepay|linkaja|qris|ewallet|e-wallet)\s+(?:atau|or|ataupun|vs|dan|and|sama)\s+(?:transfer|tf|trf)|(?:transfer|tf|trf)\s+(?:atau|or|ataupun|vs|dan|and|sama)\s+(?:cash|tunai|gopay|ovo|dana|shopeepay|linkaja|qris|ewallet|e-wallet))\b',
  );

  static final List<({String cue, RegExp pattern})> _bankProviderMatchers = [
    (cue: 'maybank', pattern: RegExp(r'\bmaybank\b')),
    (cue: 'cimb', pattern: RegExp(r'\bcimb\b')),
    (cue: 'rhb', pattern: RegExp(r'\brhb\b')),
    (cue: 'dbs', pattern: RegExp(r'\bdbs\b')),
    (cue: 'ocbc', pattern: RegExp(r'\bocbc\b')),
    (cue: 'uob', pattern: RegExp(r'\buob\b')),
    (cue: 'bca', pattern: RegExp(r'\bbca\b')),
    (cue: 'mandiri', pattern: RegExp(r'\bmandiri\b')),
    (cue: 'bri', pattern: RegExp(r'\bbri\b')),
    (cue: 'bni', pattern: RegExp(r'\bbni\b')),
    (cue: 'bsi', pattern: RegExp(r'\bbsi\b')),
    (cue: 'seabank', pattern: RegExp(r'\bseabank\b')),
    (cue: 'jago', pattern: RegExp(r'\bjago\b')),
    (cue: 'jenius', pattern: RegExp(r'\bjenius\b')),
    (cue: 'alrajhi', pattern: RegExp(r'\balrajhi\b')),
    (cue: 'mufg', pattern: RegExp(r'\bmufg\b')),
    (cue: 'mizuho', pattern: RegExp(r'\bmizuho\b')),
    (cue: 'smbc', pattern: RegExp(r'\bsmbc\b')),
    (cue: 'mada', pattern: _madaArabicRegex),
  ];

  static final List<({String cue, RegExp pattern})> _ewalletProviderMatchers = [
    (cue: 'gopay', pattern: RegExp(r'\bgopay\b')),
    (cue: 'ovo', pattern: RegExp(r'\bovo\b')),
    (cue: 'shopeepay', pattern: RegExp(r'\bshopeepay\b')),
    (cue: 'linkaja', pattern: RegExp(r'\blinkaja\b')),
    (
      cue: 'touch n go',
      pattern: RegExp(r'\b(?:tng|touch\s*n\s*go)\b'),
    ),
    (cue: 'grabpay', pattern: RegExp(r'\bgrabpay\b')),
    (cue: 'boost', pattern: RegExp(r'\bboost\b')),
    (cue: 'paylah', pattern: RegExp(r'\bpaylah\b')),
    (cue: 'paynow', pattern: RegExp(r'\bpaynow\b')),
    (cue: 'paypal', pattern: RegExp(r'\bpaypal\b')),
    (cue: 'apple pay', pattern: RegExp(r'\bapple\s+pay\b|ابل\s+باي')),
    (cue: 'google pay', pattern: RegExp(r'\bgoogle\s+pay\b')),
    (cue: 'stcpay', pattern: RegExp(r'\b(?:stcpay|stc\s+pay)\b')),
    (cue: 'paypay', pattern: RegExp(r'\bpaypay\b')),
    (cue: 'suica', pattern: RegExp(r'\bsuica\b')),
    (cue: 'pasmo', pattern: RegExp(r'\bpasmo\b')),
    (cue: 'alipay', pattern: RegExp(r'\balipay\b|支付宝')),
    (cue: 'wechat pay', pattern: RegExp(r'\bwechat\s*pay\b|微信支付|微信')),
  ];

  static String _maskBlockedDanaUses(String text) {
    return text
        .replaceAll(_blockedDanaNounPhraseRegex, ' ')
        .replaceAll(_blockedDanaPrefixRegex, ' ');
  }

  static ({
    bool hasCashSpecific,
    bool hasBankGeneric,
    Set<String> bankProviders,
    bool hasEwalletGeneric,
    Set<String> ewalletProviders,
    bool hasGenericTransfer,
  }) _scanPaymentSignals(String lowerNormalized, {String? rawCasePreserved}) {
    final danaProbeLower = _maskBlockedDanaUses(lowerNormalized);
    final danaProbeRaw =
        rawCasePreserved == null ? null : _maskBlockedDanaUses(rawCasePreserved);

    final hasCashSpecific = _cashSpecificRegex.hasMatch(lowerNormalized) ||
        _cashArabicRegex.hasMatch(lowerNormalized);

    final hasBankGeneric = _bankGenericRegex.hasMatch(lowerNormalized) ||
        _bankArabicGenericRegex.hasMatch(lowerNormalized);

    final bankProviders = <String>{};
    for (final entry in _bankProviderMatchers) {
      if (entry.pattern.hasMatch(lowerNormalized)) {
        bankProviders.add(entry.cue);
      }
    }

    final hasEwalletGeneric =
        _ewalletGenericRegex.hasMatch(lowerNormalized) ||
            _ewalletArabicGenericRegex.hasMatch(lowerNormalized);

    final ewalletProviders = <String>{};
    for (final entry in _ewalletProviderMatchers) {
      if (entry.pattern.hasMatch(lowerNormalized)) {
        ewalletProviders.add(entry.cue);
      }
    }

    final hasExplicitDana =
        _explicitDanaPrepositionRegex.hasMatch(danaProbeLower) ||
            (danaProbeRaw != null &&
                _uppercaseDanaTokenRegex.hasMatch(danaProbeRaw));
    if (hasExplicitDana) {
      ewalletProviders.add('dana');
    }

    final hasGenericTransfer =
        _genericTransferRegex.hasMatch(lowerNormalized) ||
            _genericTransferArabicRegex.hasMatch(lowerNormalized);

    return (
      hasCashSpecific: hasCashSpecific,
      hasBankGeneric: hasBankGeneric,
      bankProviders: bankProviders,
      hasEwalletGeneric: hasEwalletGeneric,
      ewalletProviders: ewalletProviders,
      hasGenericTransfer: hasGenericTransfer,
    );
  }

  static ({
    WalletType? paymentMethod,
    String? providerCue,
    bool hasConflict,
    String? conflictReason,
  }) _detectPaymentAnalysis({
    required String lowerNormalized,
    required String rawCasePreserved,
    required bool isSelfTransfer,
  }) {
    final String paymentProbeLower =
        QuickCaptureNlu.maskNegatedPaymentMethodContrast(lowerNormalized);
    final String paymentProbeRaw =
        QuickCaptureNlu.maskNegatedPaymentMethodContrast(rawCasePreserved);
    final signals = _scanPaymentSignals(
      paymentProbeLower,
      rawCasePreserved: paymentProbeRaw,
    );

    final bool hasBankSpecific =
        signals.hasBankGeneric || signals.bankProviders.isNotEmpty;
    final bool hasEwalletSpecific =
        signals.hasEwalletGeneric || signals.ewalletProviders.isNotEmpty;

    // 1. Pengecualian self-transfer / perpindahan saldo antar-wallet (ditangani OQ-B4-1).
    if (isSelfTransfer) {
      return (
        paymentMethod: null,
        providerCue: null,
        hasConflict: false,
        conflictReason: null,
      );
    }

    // 2. Pengecualian penarikan tunai dari bank ("Tarik tunai dari Bank BCA").
    if (signals.hasCashSpecific &&
        hasBankSpecific &&
        !hasEwalletSpecific &&
        _cashWithdrawalRegex.hasMatch(lowerNormalized)) {
      return (
        paymentMethod: WalletType.bank,
        providerCue: signals.bankProviders.length == 1
            ? signals.bankProviders.first
            : null,
        hasConflict: false,
        conflictReason: null,
      );
    }

    // 3. Pengecualian pola "<pakai metode utama> dari <sumber dana>" (mis. "Bayar pakai GoPay dari BCA").
    final sourceMatch =
        _primaryWithFundingSourceRegex.firstMatch(lowerNormalized);
    if (sourceMatch != null) {
      final primaryPart = sourceMatch.group(1) ?? '';
      if (!_dualAlternativeRegex.hasMatch(primaryPart)) {
        final primarySignals = _scanPaymentSignals(primaryPart);
        final pHasBank = primarySignals.hasBankGeneric ||
            primarySignals.bankProviders.isNotEmpty;
        final pHasEwallet = primarySignals.hasEwalletGeneric ||
            primarySignals.ewalletProviders.isNotEmpty;
        final pSpecificTypes = <WalletType>{
          if (primarySignals.hasCashSpecific) WalletType.cash,
          if (pHasBank) WalletType.bank,
          if (pHasEwallet) WalletType.ewallet,
        };
        if (pSpecificTypes.length == 1) {
          final resolvedType = pSpecificTypes.single;
          String? cue;
          if (resolvedType == WalletType.bank &&
              primarySignals.bankProviders.length == 1) {
            cue = primarySignals.bankProviders.first;
          } else if (resolvedType == WalletType.ewallet &&
              primarySignals.ewalletProviders.length == 1) {
            cue = primarySignals.ewalletProviders.first;
          }
          return (
            paymentMethod: resolvedType,
            providerCue: cue,
            hasConflict: false,
            conflictReason: null,
          );
        }
      }
    }

    // 4. Evaluasi konflik dua metode pembayaran eksplisit pada transaksi yang sama.
    final specificTypes = <WalletType>{
      if (signals.hasCashSpecific) WalletType.cash,
      if (hasBankSpecific) WalletType.bank,
      if (hasEwalletSpecific) WalletType.ewallet,
    };

    final bool hasSpecificVsGenericTransferConflict =
        (signals.hasCashSpecific || hasEwalletSpecific) &&
            signals.hasGenericTransfer &&
            _specificVsGenericTransferConflictRegex.hasMatch(lowerNormalized);

    final bool hasMultiProviderSameTypeConflict =
        signals.bankProviders.length > 1 ||
            signals.ewalletProviders.length > 1;

    if (specificTypes.length > 1 ||
        hasSpecificVsGenericTransferConflict ||
        hasMultiProviderSameTypeConflict) {
      return (
        paymentMethod: null,
        providerCue: null,
        hasConflict: true,
        conflictReason:
            'Terdeteksi lebih dari satu metode pembayaran pada transaksi ini. Pilih dompet secara manual:',
      );
    }

    // 5. Evidence tier 1: Sinyal metode spesifik tunggal (mengalahkan transfer/tf/trf generik).
    if (specificTypes.length == 1) {
      final resolvedType = specificTypes.single;
      String? cue;
      if (resolvedType == WalletType.bank &&
          signals.bankProviders.length == 1) {
        cue = signals.bankProviders.first;
      } else if (resolvedType == WalletType.ewallet &&
          signals.ewalletProviders.length == 1) {
        cue = signals.ewalletProviders.first;
      }
      return (
        paymentMethod: resolvedType,
        providerCue: cue,
        hasConflict: false,
        conflictReason: null,
      );
    }

    // 6. Evidence tier 2: Fallback transfer/tf/trf/تحويل generik ke bank bila tanpa sinyal spesifik.
    if (signals.hasGenericTransfer) {
      return (
        paymentMethod: WalletType.bank,
        providerCue: null,
        hasConflict: false,
        conflictReason: null,
      );
    }

    return (
      paymentMethod: null,
      providerCue: null,
      hasConflict: false,
      conflictReason: null,
    );
  }

  static String _inferCategory(String lower, TransactionType type) {
    final masked = QuickCaptureNlu.maskPolitePhrases(lower);
    if (type == TransactionType.income) {
      if (_matchesCategoryTokens(
        masked,
        latin: const [
          r'gaji',
          r'gajian',
          r'thr',
          r'bonus',
          r'salary',
          r'wage',
          r'wages',
          r'paycheck',
          r'lembur',
        ],
        cjk: const ['給料', '給与', 'ボーナス', '賞与', '工资', '薪水', '薪资', '奖金'],
        arabic: const [r'راتب', r'مكافا', r'مكافاة'],
      )) {
        return 'salary';
      }
      if (_matchesCategoryTokens(
        masked,
        latin: const [
          r'proyek',
          r'freelance',
          r'desain',
          r'project',
          r'client',
          r'klien',
          r'honor'
        ],
        cjk: const ['バイト', '兼职', '自由职业'],
        arabic: const [r'عمل حر', r'مشروع'],
      )) {
        return 'freelance';
      }
      if (_matchesCategoryTokens(
        masked,
        latin: const [
          r'usaha',
          r'toko',
          r'jualan',
          r'omzet',
          r'business',
          r'sales',
          r'revenue'
        ],
        cjk: const ['売上', '营业额', '生意'],
        arabic: const [r'مبيعات', r'تجارة'],
      )) {
        return 'business';
      }
      if (_matchesCategoryTokens(
        masked,
        latin: const [
          r'bunga',
          r'dividen',
          r'saham',
          r'dividend',
          r'interest',
          r'stock'
        ],
        cjk: const ['配当', '株', '分红', '股票'],
        arabic: const [r'استثمار', r'عائد', r'ارباح'],
      )) {
        return 'investment';
      }
      if (_matchesCategoryTokens(
        masked,
        latin: const [
          r'hadiah',
          r'angpao',
          r'dikasih',
          r'diberi',
          r'kasih',
          r'ngasih',
          r'beri',
          r'memberi',
          r'kiriman',
          r'gift',
          r'allowance',
        ],
        cjk: const ['お小遣い', 'プレゼント', '红包', '礼物'],
        arabic: const [r'هدية', r'مكافاة'],
      )) {
        return 'gift';
      }
      return 'other_income';
    } else {
      if (_matchesCategoryTokens(
        masked,
        latin: const [
          r'kopi',
          r'ngopi',
          r'makan',
          r'makanan',
          r'minum',
          r'minuman',
          r'nasi',
          r'batagor',
          r'bakso',
          r'roti',
          r'teh',
          r'warteg',
          r'burger',
          r'ayam',
          r'mie',
          r'jajan',
          r'kantin',
          r'lunch',
          r'dinner',
          r'breakfast',
          r'coffee',
          r'food',
          r'meal',
          r'cafe',
          r'restaurant',
          r'snack',
          r'air\s+mineral',
        ],
        cjk: const [
          '昼ご飯',
          '昼食',
          '朝ご飯',
          '晩ご飯',
          '夕食',
          'ランチ',
          'ラーメン',
          'コーヒー',
          '食事',
          'ご飯',
          'お茶',
          '午餐',
          '午饭',
          '早餐',
          '早饭',
          '晚餐',
          '晚饭',
          '咖啡',
          '吃饭',
          '面条',
          '拉面',
          '餐厅',
          '食物',
        ],
        arabic: const [
          r'غداء',
          r'عشاء',
          r'فطور',
          r'قهو[ةه]?',
          r'مطعم',
          r'طعام',
          r'اكل'
        ],
      )) {
        return 'food';
      }
      if (_matchesCategoryTokens(
        masked,
        latin: const [
          r'bensin',
          r'parkir',
          r'ojek',
          r'grab',
          r'gojek',
          r'mrt',
          r'kereta',
          r'tol',
          r'angkot',
          r'bus',
          r'transport',
          r'transportasi',
          r'ongkir',
          r'ongkos',
          r'minyak',
          r'taxi',
          r'uber',
          r'train',
          r'flight',
          r'fuel',
          r'gas',
          r'petrol',
          r'parking',
          r'toll',
        ],
        cjk: const [
          '電車',
          'バス',
          'タクシー',
          '交通',
          '切符',
          'ガソリン',
          '打车',
          '地铁',
          '公交',
          '车费',
          '机票',
          '停车',
          '加油',
        ],
        arabic: const [
          r'تاكسي',
          r'مواصلات',
          r'قطار',
          r'حافل[ةه]?',
          r'بنزين',
          r'موقف',
          r'اوبر',
          r'تذكرة'
        ],
      )) {
        return 'transport';
      }
      if (_matchesCategoryTokens(
        masked,
        latin: const [
          r'baju',
          r'sepatu',
          r'tas',
          r'tokopedia',
          r'shopee',
          r'belanja',
          r'barang',
          r'shop',
          r'shopping',
          r'clothes',
          r'shoes',
          r'bag',
          r'mall',
          r'amazon',
        ],
        cjk: const [
          '買い物',
          '服',
          '靴',
          'ショッピング',
          '购物',
          '买衣服',
          '鞋子',
          '商城',
          '百货',
        ],
        arabic: const [r'تسوق', r'ملابس', r'احذية', r'متجر'],
      )) {
        return 'shopping';
      }
      if (_matchesCategoryTokens(
        masked,
        latin: const [
          r'listrik',
          r'pln',
          r'air\s+pdam',
          r'tagihan\s+air',
          r'bayar\s+air',
          r'rekening\s+air',
          r'pdam',
          r'wifi',
          r'pulsa',
          r'tagihan',
          r'indihome',
          r'electricity',
          r'water',
          r'internet',
          r'phone',
          r'utility',
          r'bill',
          r'bills',
          r'tax',
        ],
        cjk: const [
          '電気代',
          '水道代',
          '携帯',
          '通信費',
          '光熱費',
          '公共料金',
          '电费',
          '水费',
          '话费',
          '网费',
          '账单',
        ],
        arabic: const [r'كهرباء', r'فاتور[ةه]?', r'ماء', r'انترنت', r'جوال'],
      )) {
        return 'bills';
      }
      if (_matchesCategoryTokens(
        masked,
        latin: const [
          r'obat',
          r'dokter',
          r'klinik',
          r'vitamin',
          r'apotek',
          r'doctor',
          r'medicine',
          r'pharmacy',
          r'clinic',
          r'hospital',
          r'health',
          r'medical',
        ],
        cjk: const ['病院', '薬', '医者', 'クリニック', '医院', '买药', '药店', '看病', '体检'],
        arabic: const [
          r'طبيب',
          r'دواء',
          r'صيدلي[ةه]?',
          r'مستشفى',
          r'عيادة',
          r'علاج'
        ],
      )) {
        return 'health';
      }
      if (_matchesCategoryTokens(
        masked,
        latin: const [
          r'bioskop',
          r'nonton',
          r'game',
          r'steam',
          r'netflix',
          r'spotify',
          r'movie',
          r'cinema',
          r'concert',
          r'entertainment',
        ],
        cjk: const ['映画', 'ゲーム', 'カラオケ', '娯楽', '电影', '游戏', '娱乐', '演唱会'],
        arabic: const [r'سينما', r'فيلم', r'لعب', r'العاب', r'ترفيه'],
      )) {
        return 'entertainment';
      }
      if (_matchesCategoryTokens(
        masked,
        latin: const [
          r'buku',
          r'kursus',
          r'kuliah',
          r'spp',
          r'seminar',
          r'book',
          r'books',
          r'course',
          r'tuition',
          r'school',
          r'university',
          r'study',
        ],
        cjk: const ['教材', '授業料', '学費', '书籍', '课程', '学费', '培训', '本を買', '本代'],
        arabic: const [r'كتاب', r'كتب', r'دورة', r'دراسة', r'مدرسة', r'جامعة'],
      )) {
        return 'education';
      }
      if (_matchesCategoryTokens(
        masked,
        latin: const [
          r'kos',
          r'kosan',
          r'kontrakan',
          r'sewa\s+rumah',
          r'rent',
          r'apartment',
          r'dorm',
          r'housing',
          r'sewa',
        ],
        cjk: const ['家賃', 'マンション', 'アパート', '房租', '租金', '住宿'],
        arabic: const [r'ايجار', r'شقة', r'سكن'],
      )) {
        return 'housing';
      }
      return 'other_expense';
    }
  }

  static bool _matchesCategoryTokens(
    String source, {
    required List<String> latin,
    required List<String> cjk,
    required List<String> arabic,
  }) {
    return QuickCaptureNlu.containsAnyLatinToken(source, latin) ||
        QuickCaptureNlu.containsAnyRawPattern(source, cjk) ||
        QuickCaptureNlu.containsAnyArabicToken(source, arabic);
  }

  static String _cleanDescription(String text) {
    var result = text
        .replaceAll(RegExp(r'[\u200E\u200F\u202A-\u202E\u2066-\u2069]'), '')
        .replaceAll(RegExp(r'(?:^|\s)[¥￥]+(?=\s|$)'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    result = result.replaceAll(RegExp(r'[.,;。、؛،]+$'), '').trim();
    final removePrefixes = [
      RegExp(
        r'^(?:beli|bayar|jajan|buat|untuk|dan|terus|lalu|kemudian|habis itu|abis itu|setelah itu|selepas itu|sama)\s+',
        caseSensitive: false,
      ),
    ];
    for (final reg in removePrefixes) {
      result = result.replaceFirst(reg, '');
    }
    result = result
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'[.,;。、؛،]+$'), '')
        .trim();
    if (result.isNotEmpty && RegExp(r'^[a-z]').hasMatch(result)) {
      result = result[0].toUpperCase() + result.substring(1);
    }
    return result.trim();
  }
}
