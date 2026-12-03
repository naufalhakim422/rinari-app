import '../models/category_item.dart';
import '../models/wallet.dart';
import 'multilingual_normalizer.dart';
import 'quick_capture_nlu.dart';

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
  final bool isDebtRepayment;
  final QuickCaptureLanguage detectedLanguage;
  final double confidence;
  final String parserSource;
  final bool isAmountAmbiguous;
  final String? amountAmbiguityReason;
  final List<AmountCandidate> _candidateAmounts;
  final double? quantity;
  final double? unitPrice;
  final double? grossAmount;
  final double? discountAmount;
  final bool hasPercentageDiscount;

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
    this.isDebtRepayment = false,
    this.detectedLanguage = QuickCaptureLanguage.unknown,
    this.confidence = 1.0,
    this.parserSource = 'local',
    this.isAmountAmbiguous = false,
    this.amountAmbiguityReason,
    List<AmountCandidate> candidateAmounts = const [],
    this.quantity,
    this.unitPrice,
    this.grossAmount,
    this.discountAmount,
    this.hasPercentageDiscount = false,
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
    bool? isDebtRepayment,
    QuickCaptureLanguage? detectedLanguage,
    double? confidence,
    String? parserSource,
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
      ambiguityReason:
          clearAmbiguityReason ? null : (ambiguityReason ?? this.ambiguityReason),
      isNote: isNote ?? this.isNote,
      rawSegment: rawSegment ?? this.rawSegment,
      hasUnsupportedFraction:
          hasUnsupportedFraction ?? this.hasUnsupportedFraction,
      fractionalPart:
          clearFractionalPart ? null : (fractionalPart ?? this.fractionalPart),
      validationError:
          clearValidationError ? null : (validationError ?? this.validationError),
      detectedCurrency: clearDetectedCurrency
          ? null
          : (detectedCurrency ?? this.detectedCurrency),
      currencySource: currencySource ?? this.currencySource,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      isDebtRepayment: isDebtRepayment ?? this.isDebtRepayment,
      detectedLanguage: detectedLanguage ?? this.detectedLanguage,
      confidence: confidence ?? this.confidence,
      parserSource: parserSource ?? this.parserSource,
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
    );
  }
}

class QuickCaptureParser {
  static final RegExp _amountProbeRegex = RegExp(
    r'(?:\d+(?:[.,]\d+)?(?:\s*(?:juta|jt|ribu|rb|k|万|千)\b)?|\b(?:ceban|gocap|seceng|noceng|pego)\b)',
    caseSensitive: false,
  );

  /// Ekstraksi teks menjadi satu atau beberapa parsed item secara independen per segmen (multilingual + offline deterministik)
  static List<ParsedItem> parse(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return [];

    final normalizedInput = MultilingualNormalizer.normalizeForParsing(trimmed);
    if (normalizedInput.isEmpty) return [];

    final segments = _splitSegments(normalizedInput);
    final results = <ParsedItem>[];

    for (final segment in segments) {
      final parsed = _parseSingleSegment(segment);
      results.add(parsed);
    }

    return results;
  }

  static List<String> _splitSegments(String text) {
    // 1. Pisahkan kalimat berdasarkan pemisah struktural multi-bahasa (titik/titik koma diikuti teks baru, pemisah kalimat CJK/Arab, newline).
    // Titik akhir kalimat tunggal tetap dipertahankan agar Financial Note tidak berubah bentuk.
    final hardDelimiter = RegExp(
      r'(?<!\b(?:rp|no|dr|mr|mrs))\.(?=\s+\S)|;(?=\s+\S)|[。；！؛](?=\s*\S)|\r?\n+',
      caseSensitive: false,
    );
    final primaryClauses = text
        .split(hardDelimiter)
        .map((c) => c.trim())
        .where((c) => c.isNotEmpty)
        .toList();

    final finalSegments = <String>[];
    // 2. Di dalam setiap klausa, pisahkan pada koma non-angka (ASCII `,`, Arab `،`, CJK `、`) atau konjungsi naratif lintas bahasa
    // HANYA jika kedua sisi memang memuat nominal transaksi (mencegah pemotongan "Today, ...", "今日、...", "nasi Padang", atau "bread and butter 10 USD").
    final softDelimiterRegex = RegExp(
      r'(?<!\d),(?!\d)|[،、]|(?:(?<=^)|(?<=\s))(?:habis itu|abis itu|setelah itu|selepas itu|and then|after that|kemudian|lalu|terus|serta|sama|dan|then|plus|and|&)(?=\s|$)|(?:それから|そして|あと|然后|接着|还有|并且)|(?:^|[\s،])وبعدها(?=\s|$)|(?:^|[\s،])ثم(?=\s|$)|(?<=[\s،])و(?=\s*\d)',
      caseSensitive: false,
    );

    for (final clause in primaryClauses) {
      finalSegments.addAll(_splitClauseByConjunctions(clause, softDelimiterRegex));
    }

    return finalSegments.where((s) => s.trim().isNotEmpty).toList();
  }

  static List<String> _splitClauseByConjunctions(String clause, RegExp conjunctionRegex) {
    final matches = conjunctionRegex.allMatches(clause).toList();
    if (matches.isEmpty) return [clause];

    final segments = <String>[];
    int start = 0;

    for (final match in matches) {
      final left = clause.substring(start, match.start).trim();
      final matchedToken = clause.substring(match.start, match.end).trim();
      final right = clause.substring(match.end).trim();

      // Untuk kata sambung Arab 'و' yang langsung diikuti angka ("و10 ريال"), sisakan teks di kanan apa adanya
      final effectiveRight = (matchedToken == 'و' || matchedToken == 'ثم' || matchedToken == 'وبعدها')
          ? right
          : right;

      if (left.isNotEmpty &&
          effectiveRight.isNotEmpty &&
          _amountProbeRegex.hasMatch(left) &&
          _amountProbeRegex.hasMatch(effectiveRight)) {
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

  static ParsedItem _parseSingleSegment(String rawText) {
    final text = rawText.trim();
    final segmentLang = MultilingualNormalizer.detectLanguage(text);

    // 1. Ekstraksi Nominal & Mata Uang (eksplisit -> konteks satuan ID -> netral)
    final amountResult = _extractAmountAndCurrency(text);
    final double amount = amountResult.amount;
    final String textWithoutAmount = amountResult.cleanedText;

    // Jika tidak ditemukan nominal sama sekali dan bukan pecahan ditolak -> Catatan Jurnal (Financial Note)
    if (amount <= 0 && !amountResult.hasUnsupportedFraction) {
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
      );
    }

    // 2. Deteksi Metode Pembayaran Independen (Cash / Bank / E-Wallet) lintas bahasa
    final normalizedMatchText = MultilingualNormalizer.normalizeForKeywordMatch(text);
    final WalletType? paymentMethod = _detectPaymentMethod(normalizedMatchText);

    // 3. Cek apakah segmen memiliki kata benda konsumsi/tagihan pengeluaran yang teridentifikasi
    final preliminaryExpenseCat = _inferCategory(normalizedMatchText, TransactionType.expense);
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
      textWithoutAmountLower: MultilingualNormalizer.normalizeForKeywordMatch(textWithoutAmount),
      hasConsumptionExpenseNoun: hasConsumptionExpenseNoun,
    );
    final TransactionType txType = direction.type;
    final bool isAmbiguous = direction.isAmbiguous;
    final bool isDebtRepayment = direction.isDebtRepayment;

    // 5. Deteksi Kategori Berdasarkan Kata Kunci & Intent lintas bahasa
    final String categoryId = isDebtRepayment
        ? 'other_income'
        : _inferCategory(normalizedMatchText, txType);

    // 6. Bersihkan Deskripsi
    String cleanDesc = _cleanDescription(textWithoutAmount);
    if (cleanDesc.isEmpty) {
      cleanDesc = txType == TransactionType.income ? 'Pemasukan' : 'Pengeluaran';
    }

    // 7. Kalibrasi Confidence yang mencerminkan kualitas interpretasi
    final String strippedProbe = MultilingualNormalizer.normalizeForKeywordMatch(textWithoutAmount)
        .replaceAll(RegExp(r'[\s.,;!?。、؛،-]+'), '');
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
      confidence = amountResult.currencySource == CurrencySource.none ? 0.76 : 0.80;
    }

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
      validationError: amountResult.hasUnsupportedFraction
          ? 'Nominal pecahan (${amountResult.fractionalPart}) belum didukung pada penyimpanan saat ini. Masukkan nominal bulat.'
          : null,
      detectedCurrency: amountResult.detectedCurrency,
      currencySource: amountResult.currencySource,
      paymentMethod: paymentMethod,
      isDebtRepayment: isDebtRepayment,
      detectedLanguage: segmentLang,
      confidence: confidence,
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

  static ({
    double amount,
    String cleanedText,
    bool hasUnsupportedFraction,
    String? fractionalPart,
    String? detectedCurrency,
    CurrencySource currencySource,
  }) _extractAmountAndCurrency(String text) {
    String workingText = text;
    String? explicitCurrency;

    // Prioritas 1: Deteksi kode ISO / simbol / kata mata uang eksplisit lintas 6 bahasa
    // (SGD/S$ dicek sebelum USD/$ agar S$15 atau "20新币" tidak jatuh ke USD!)
    final explicitCurrencyRules = <(String code, RegExp pattern)>[
      (
        'SGD',
        RegExp(
          r'(?:\bSGD\b|S\$\s*(?=\d)|(?<=\d)\s*S\$|\bdolar\s+singapura\b|\bsingapore\s+dollars?\b|新币|新加坡元|新元|シンガポールドル|دولار\s+سنغافوري)',
          caseSensitive: false,
        ),
      ),
      (
        'MYR',
        RegExp(
          r'(?:\bMYR\b|\bRM\.?\s*(?=\d)|(?<=\d)\s*RM\b|\bringgit\b|令吉|马币|リンギット|رينغيت)',
          caseSensitive: false,
        ),
      ),
      (
        'JPY',
        RegExp(
          r'(?:\bJPY\b|¥\s*(?=\d)|(?<=\d)\s*¥|\byen\b|円|日元|(?:^|(?<=[\s\d]))ين(?=$|\s|[.،!؛]))',
          caseSensitive: false,
        ),
      ),
      (
        'SAR',
        RegExp(
          r'(?:\bSAR\b|\briyals?\b|リヤル|(?:^|(?<=[\s\d]))(?:ريالات|ريالا|ريال)(?=$|\s|[.،!؛]))',
          caseSensitive: false,
        ),
      ),
      (
        'EUR',
        RegExp(
          r'(?:\bEUR\b|€\s*(?=\d)|(?<=\d)\s*€|\beuros?\b|欧元|ユーロ|يورو)',
          caseSensitive: false,
        ),
      ),
      (
        'USD',
        RegExp(
          r'(?:\bUSD\b|(?<![A-Za-z])US\$\s*(?=\d)|(?<![A-Za-z])\$\s*(?=\d)|\b(?:us\s+)?dollars?\b|\bdolar\b|美元|美金|ドル|دولارات|دولار)',
          caseSensitive: false,
        ),
      ),
      (
        'IDR',
        RegExp(
          r'(?:\bIDR\b|(?<!\w)Rp\.?\s*(?=\d)|(?<=\d)\s*Rp\b|\brupiah\b|印尼盾|ルピア|روبية)',
          caseSensitive: false,
        ),
      ),
    ];

    for (final rule in explicitCurrencyRules) {
      if (rule.$2.hasMatch(workingText)) {
        explicitCurrency = rule.$1;
        workingText = workingText.replaceAll(rule.$2, ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
        break;
      }
    }

    String? contextualCurrency;
    CurrencySource resolveSource() {
      if (explicitCurrency != null) return CurrencySource.explicit;
      if (contextualCurrency != null) return CurrencySource.contextualId;
      return CurrencySource.none;
    }

    String? resolveCurrency() => explicitCurrency ?? contextualCurrency;

    // 1. Kamus Slang Khusus Indonesia (konteks IDR)
    final slangMap = {
      RegExp(r'\bceban\b', caseSensitive: false): 10000.0,
      RegExp(r'\bgocap\b', caseSensitive: false): 50000.0,
      RegExp(r'\bseceng\b', caseSensitive: false): 1000.0,
      RegExp(r'\bnoceng\b', caseSensitive: false): 2000.0,
      RegExp(r'\bpego\b', caseSensitive: false): 150000.0,
    };

    for (final entry in slangMap.entries) {
      if (entry.key.hasMatch(workingText)) {
        contextualCurrency = 'IDR';
        final cleaned = workingText.replaceAll(entry.key, ' ').trim();
        return (
          amount: entry.value,
          cleanedText: cleaned,
          hasUnsupportedFraction: false,
          fractionalPart: null,
          detectedCurrency: resolveCurrency(),
          currencySource: resolveSource(),
        );
      }
    }

    // 2. Ekstraksi Pola: angka + juta/jt (e.g. "5 juta", "2.5jt", "10jt") -> konteks IDR jika tanpa mata uang eksplisit lain
    final jutaRegex = RegExp(r'(\d+(?:[.,]\d+)?)\s*(?:juta|jt)\b', caseSensitive: false);
    final jutaMatch = jutaRegex.firstMatch(workingText);
    if (jutaMatch != null) {
      contextualCurrency = 'IDR';
      final numStr = jutaMatch.group(1)!.replaceAll(',', '.');
      final val = double.tryParse(numStr) ?? 0.0;
      final cleaned = '${workingText.substring(0, jutaMatch.start)} ${workingText.substring(jutaMatch.end)}'.trim();
      return (
        amount: val * 1000000,
        cleanedText: cleaned,
        hasUnsupportedFraction: false,
        fractionalPart: null,
        detectedCurrency: resolveCurrency(),
        currencySource: resolveSource(),
      );
    }

    // 3. Ekstraksi Pola: angka + ribu/rb/k (e.g. "18 ribu", "18rb", "18k") -> konteks IDR jika tanpa mata uang eksplisit lain
    final ribuRegex = RegExp(r'(\d+(?:[.,]\d+)?)\s*(?:ribu|rb|k)\b', caseSensitive: false);
    final ribuMatch = ribuRegex.firstMatch(workingText);
    if (ribuMatch != null) {
      contextualCurrency = 'IDR';
      final numStr = ribuMatch.group(1)!.replaceAll(',', '.');
      final val = double.tryParse(numStr) ?? 0.0;
      final cleaned = '${workingText.substring(0, ribuMatch.start)} ${workingText.substring(ribuMatch.end)}'.trim();
      return (
        amount: val * 1000,
        cleanedText: cleaned,
        hasUnsupportedFraction: false,
        fractionalPart: null,
        detectedCurrency: resolveCurrency(),
        currencySource: resolveSource(),
      );
    }

    // 3a. Ekstraksi skala CJK (万 = *10.000, 千 = *1.000) tanpa mengasumsikan mata uang lokal bila tidak disebut eksplisit
    final cjkScaleRegex = RegExp(r'(\d+(?:[.,]\d+)?)\s*(万|千)');
    final cjkScaleMatch = cjkScaleRegex.firstMatch(workingText);
    if (cjkScaleMatch != null) {
      final numStr = cjkScaleMatch.group(1)!.replaceAll(',', '.');
      final multiplier = cjkScaleMatch.group(2) == '万' ? 10000.0 : 1000.0;
      final val = (double.tryParse(numStr) ?? 0.0) * multiplier;
      if (val > 0) {
        final cleaned =
            '${workingText.substring(0, cjkScaleMatch.start)} ${workingText.substring(cjkScaleMatch.end)}'.trim();
        return (
          amount: val,
          cleanedText: cleaned,
          hasUnsupportedFraction: false,
          fractionalPart: null,
          detectedCurrency: resolveCurrency(),
          currencySource: resolveSource(),
        );
      }
    }

    // 3b. Jika mata uang eksplisit menempel langsung ke nominal (misal "Beli 2 ramen JPY 500", "1000円", "20新币", "RM12.50", "20 ريالا"),
    // prioritaskan angka di sebelah token mata uang agar angka kuantitas ("2", "4") tidak salah terpilih.
    if (explicitCurrency != null) {
      final attachedCurrencyNumRegex = RegExp(
        r'(?:(?:SGD|MYR|JPY|SAR|EUR|USD|IDR|Rp|RM|S\$|US\$|\$|¥|€)\.?\s*(\d{1,3}(?:[.,]\d{3})*(?:[.,]\d{1,2})?|\d+(?:[.,]\d{1,2})?)(?!\d)|(\d{1,3}(?:[.,]\d{3})*(?:[.,]\d{1,2})?|\d+(?:[.,]\d{1,2})?)(?!\d)\s*(?:(?:SGD|MYR|JPY|SAR|EUR|USD|IDR|Rp|RM|rupiah|ringgit|yen|riyals?|euros?|singapore\s+dollars?|us\s+dollars?|dollars?|dolar(?:\s+singapura)?)\b|¥|€|円|日元|新币|新加坡元|新元|令吉|马币|美元|美金|欧元|印尼盾|リンギット|シンガポールドル|リヤル|ユーロ|ルピア|ドル|ريالات|ريالا|ريال|دولارات|دولار(?:\s+سنغافوري)?|رينغيت|يورو|روبية|ين))',
        caseSensitive: false,
      );
      final attachedMatch = attachedCurrencyNumRegex.firstMatch(text);
      if (attachedMatch != null) {
        final rawNum = (attachedMatch.group(1) ?? attachedMatch.group(2))!;
        final cleanedFromOrig =
            '${text.substring(0, attachedMatch.start)} ${text.substring(attachedMatch.end)}'
                .replaceAll(RegExp(r'\s+'), ' ')
                .trim();

        final decTailMatch = RegExp(r'[.,](\d{1,2})$').firstMatch(rawNum);
        if (decTailMatch != null) {
          final decPart = decTailMatch.group(1)!;
          final isNonZeroFraction = (int.tryParse(decPart) ?? 0) > 0;
          String normalizedNum = rawNum;
          if (normalizedNum.contains(',') && normalizedNum.contains('.')) {
            if (normalizedNum.lastIndexOf('.') > normalizedNum.lastIndexOf(',')) {
              normalizedNum = normalizedNum.replaceAll(',', '');
            } else {
              normalizedNum = normalizedNum.replaceAll('.', '').replaceAll(',', '.');
            }
          } else if (normalizedNum.contains(',')) {
            normalizedNum = normalizedNum.replaceAll(',', '.');
          }
          final val = double.tryParse(normalizedNum) ?? 0.0;
          if (val > 0) {
            return (
              amount: val,
              cleanedText: cleanedFromOrig,
              hasUnsupportedFraction: isNonZeroFraction,
              fractionalPart: isNonZeroFraction ? '.$decPart' : null,
              detectedCurrency: resolveCurrency(),
              currencySource: resolveSource(),
            );
          }
        } else {
          final numCleaned = rawNum.replaceAll(RegExp(r'[.,]'), '');
          final val = double.tryParse(numCleaned) ?? 0.0;
          if (val > 0) {
            return (
              amount: val,
              cleanedText: cleanedFromOrig,
              hasUnsupportedFraction: false,
              fractionalPart: null,
              detectedCurrency: resolveCurrency(),
              currencySource: resolveSource(),
            );
          }
        }
      }
    }

    // 4. Deteksi Angka Desimal / Pecahan (misal "150.50", "250,75", "19.99", "1234.50")
    final decimalRegex = RegExp(
      r'(?:(?:rp|sgd|usd|rm|myr|jpy|eur|sar|\$)\.?\s*)?(\d{1,3}(?:[.,]\d{3})*[.,]\d{1,2}|\d+[.,]\d{1,2})(?!\d)',
      caseSensitive: false,
    );
    final decMatch = decimalRegex.firstMatch(workingText);
    if (decMatch != null) {
      final rawNum = decMatch.group(1)!;

      String decPart = '';
      if (rawNum.contains('.') && rawNum.contains(',')) {
        if (rawNum.lastIndexOf('.') > rawNum.lastIndexOf(',')) {
          decPart = rawNum.substring(rawNum.lastIndexOf('.') + 1);
        } else {
          decPart = rawNum.substring(rawNum.lastIndexOf(',') + 1);
        }
      } else if (rawNum.contains('.')) {
        decPart = rawNum.substring(rawNum.indexOf('.') + 1);
      } else if (rawNum.contains(',')) {
        decPart = rawNum.substring(rawNum.indexOf(',') + 1);
      }

      final isNonZeroFraction = decPart.isNotEmpty && (int.tryParse(decPart) ?? 0) > 0;
      final cleaned = '${workingText.substring(0, decMatch.start)} ${workingText.substring(decMatch.end)}'.trim();

      String normalizedNum = rawNum;
      if (normalizedNum.contains(',') && normalizedNum.contains('.')) {
        if (normalizedNum.lastIndexOf('.') > normalizedNum.lastIndexOf(',')) {
          normalizedNum = normalizedNum.replaceAll(',', '');
        } else {
          normalizedNum = normalizedNum.replaceAll('.', '').replaceAll(',', '.');
        }
      } else if (normalizedNum.contains(',')) {
        normalizedNum = normalizedNum.replaceAll(',', '.');
      }

      final val = double.tryParse(normalizedNum) ?? 0.0;

      return (
        amount: val,
        cleanedText: cleaned,
        hasUnsupportedFraction: isNonZeroFraction,
        fractionalPart: isNonZeroFraction ? '.$decPart' : null,
        detectedCurrency: resolveCurrency(),
        currencySource: resolveSource(),
      );
    }

    // 5. Ekstraksi Pola Angka Standar: "25.000", "25,000", "25000", "1500"
    final rawNumberRegex = RegExp(r'(?:rp\.?\s*)?(\d{1,3}(?:[.,]\d{3})+|\d+)', caseSensitive: false);
    final rawMatch = rawNumberRegex.firstMatch(workingText);
    if (rawMatch != null) {
      final numCleaned = rawMatch.group(1)!.replaceAll(RegExp(r'[.,]'), '');
      final val = double.tryParse(numCleaned) ?? 0.0;
      if (val > 0) {
        final cleaned = '${workingText.substring(0, rawMatch.start)} ${workingText.substring(rawMatch.end)}'.trim();
        return (
          amount: val,
          cleanedText: cleaned,
          hasUnsupportedFraction: false,
          fractionalPart: null,
          detectedCurrency: resolveCurrency(),
          currencySource: resolveSource(),
        );
      }
    }

    return (
      amount: 0.0,
      cleanedText: workingText,
      hasUnsupportedFraction: false,
      fractionalPart: null,
      detectedCurrency: null,
      currencySource: CurrencySource.none,
    );
  }

  static WalletType? _detectPaymentMethod(String lower) {
    // Cash (ID / MS / EN / JA / ZH / AR)
    if (RegExp(
          r'\b(?:cash|tunai|uang\s+cash|uang\s+tunai|kas\s+tunai|duit\s+tunai)\b|現金|キャッシュ|现金|现款|نقدا|نقدي|نقد|كاش',
        ).hasMatch(lower)) {
      return WalletType.cash;
    }
    // Bank / Transfer / Debit / Card (ID / MS / EN / JA / ZH / AR)
    if (RegExp(
          r'\b(?:bank(?:\s+transfer)?|rekening|rek|transfer(?:\s+bank)?|tf|wire|debit|credit\s+card|maybank|cimb|rhb|dbs|ocbc|uob|bca|mandiri|bri|bni|bsi|seabank|jago|jenius|alrajhi|mufg|mizuho|smbc)\b|銀行|振込|口座|デビット|クレジット|银行|转账|银行卡|储蓄卡|بنك|مصرف|تحويل|بطاق|حساب',
        ).hasMatch(lower)) {
      return WalletType.bank;
    }
    // E-Wallet (ID / MS / EN / JA / ZH / AR)
    if (RegExp(
          r'(?:\b(?:gopay|ovo|shopeepay|linkaja|qris|ewallet|e-wallet|tng|touch\s*n\s*go|grabpay|boost|paylah|paynow|paypal|apple\s+pay|google\s+pay|stcpay|stc\s+pay|paypay|suica|pasmo)\b|\b(?:pakai|pake|via|lewat|ke|dari|menggunakan|guna|using|with)\s+dana\b)|電子マネー|キャッシュレス|支付宝|微信|微信支付|电子钱包|محفظة|ابل\s+باي|مدى',
        ).hasMatch(lower)) {
      return WalletType.ewallet;
    }
    return null;
  }

  static String _inferCategory(String lower, TransactionType type) {
    final masked = QuickCaptureNlu.maskPolitePhrases(lower);
    if (type == TransactionType.income) {
      if (_matchesCategoryTokens(
        masked,
        latin: const [
          r'gaji', r'gajian', r'thr', r'bonus', r'salary', r'wage', r'wages', r'paycheck', r'lembur',
        ],
        cjk: const ['給料', '給与', 'ボーナス', '賞与', '工资', '薪水', '薪资', '奖金'],
        arabic: const [r'راتب', r'مكافا', r'مكافاة'],
      )) {
        return 'salary';
      }
      if (_matchesCategoryTokens(
        masked,
        latin: const [r'proyek', r'freelance', r'desain', r'project', r'client', r'klien', r'honor'],
        cjk: const ['バイト', '兼职', '自由职业'],
        arabic: const [r'عمل حر', r'مشروع'],
      )) {
        return 'freelance';
      }
      if (_matchesCategoryTokens(
        masked,
        latin: const [r'usaha', r'toko', r'jualan', r'omzet', r'business', r'sales', r'revenue'],
        cjk: const ['売上', '营业额', '生意'],
        arabic: const [r'مبيعات', r'تجارة'],
      )) {
        return 'business';
      }
      if (_matchesCategoryTokens(
        masked,
        latin: const [r'bunga', r'dividen', r'saham', r'dividend', r'interest', r'stock'],
        cjk: const ['配当', '株', '分红', '股票'],
        arabic: const [r'استثمار', r'عائد', r'ارباح'],
      )) {
        return 'investment';
      }
      if (_matchesCategoryTokens(
        masked,
        latin: const [
          r'hadiah', r'angpao', r'dikasih', r'diberi', r'kasih', r'ngasih', r'beri', r'memberi',
          r'kiriman', r'gift', r'allowance',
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
          r'kopi', r'ngopi', r'makan', r'makanan', r'minum', r'minuman', r'nasi', r'batagor',
          r'bakso', r'roti', r'teh', r'warteg', r'burger', r'ayam', r'mie', r'jajan', r'kantin',
          r'lunch', r'dinner', r'breakfast', r'coffee', r'food', r'meal', r'cafe', r'restaurant',
          r'snack', r'air\s+mineral',
        ],
        cjk: const [
          '昼ご飯', '昼食', '朝ご飯', '晩ご飯', '夕食', 'ランチ', 'ラーメン', 'コーヒー',
          '食事', 'ご飯', 'お茶', '午餐', '午饭', '早餐', '早饭', '晚餐', '晚饭',
          '咖啡', '吃饭', '面条', '拉面', '餐厅', '食物',
        ],
        arabic: const [r'غداء', r'عشاء', r'فطور', r'قهو[ةه]?', r'مطعم', r'طعام', r'اكل'],
      )) {
        return 'food';
      }
      if (_matchesCategoryTokens(
        masked,
        latin: const [
          r'bensin', r'parkir', r'ojek', r'grab', r'gojek', r'mrt', r'kereta', r'tol',
          r'angkot', r'bus', r'transport', r'transportasi', r'ongkir', r'ongkos', r'minyak',
          r'taxi', r'uber', r'train', r'flight', r'fuel', r'gas', r'petrol', r'parking', r'toll',
        ],
        cjk: const [
          '電車', 'バス', 'タクシー', '交通', '切符', 'ガソリン',
          '打车', '地铁', '公交', '车费', '机票', '停车', '加油',
        ],
        arabic: const [r'تاكسي', r'مواصلات', r'قطار', r'حافل[ةه]?', r'بنزين', r'موقف', r'اوبر', r'تذكرة'],
      )) {
        return 'transport';
      }
      if (_matchesCategoryTokens(
        masked,
        latin: const [
          r'baju', r'sepatu', r'tas', r'tokopedia', r'shopee', r'belanja', r'barang',
          r'shop', r'shopping', r'clothes', r'shoes', r'bag', r'mall', r'amazon',
        ],
        cjk: const [
          '買い物', '服', '靴', 'ショッピング', '购物', '买衣服', '鞋子', '商城', '百货',
        ],
        arabic: const [r'تسوق', r'ملابس', r'احذية', r'متجر'],
      )) {
        return 'shopping';
      }
      if (_matchesCategoryTokens(
        masked,
        latin: const [
          r'listrik', r'pln', r'air\s+pdam', r'tagihan\s+air', r'bayar\s+air',
          r'rekening\s+air', r'pdam', r'wifi', r'pulsa', r'tagihan', r'indihome',
          r'electricity', r'water', r'internet', r'phone', r'utility', r'bill', r'bills', r'tax',
        ],
        cjk: const [
          '電気代', '水道代', '携帯', '通信費', '光熱費', '公共料金',
          '电费', '水费', '话费', '网费', '账单',
        ],
        arabic: const [r'كهرباء', r'فاتور[ةه]?', r'ماء', r'انترنت', r'جوال'],
      )) {
        return 'bills';
      }
      if (_matchesCategoryTokens(
        masked,
        latin: const [
          r'obat', r'dokter', r'klinik', r'vitamin', r'apotek', r'doctor',
          r'medicine', r'pharmacy', r'clinic', r'hospital', r'health', r'medical',
        ],
        cjk: const ['病院', '薬', '医者', 'クリニック', '医院', '买药', '药店', '看病', '体检'],
        arabic: const [r'طبيب', r'دواء', r'صيدلي[ةه]?', r'مستشفى', r'عيادة', r'علاج'],
      )) {
        return 'health';
      }
      if (_matchesCategoryTokens(
        masked,
        latin: const [
          r'bioskop', r'nonton', r'game', r'steam', r'netflix', r'spotify',
          r'movie', r'cinema', r'concert', r'entertainment',
        ],
        cjk: const ['映画', 'ゲーム', 'カラオケ', '娯楽', '电影', '游戏', '娱乐', '演唱会'],
        arabic: const [r'سينما', r'فيلم', r'لعب', r'العاب', r'ترفيه'],
      )) {
        return 'entertainment';
      }
      if (_matchesCategoryTokens(
        masked,
        latin: const [
          r'buku', r'kursus', r'kuliah', r'spp', r'seminar', r'book', r'books',
          r'course', r'tuition', r'school', r'university', r'study',
        ],
        cjk: const ['教材', '授業料', '学費', '书籍', '课程', '学费', '培训', '本を買', '本代'],
        arabic: const [r'كتاب', r'كتب', r'دورة', r'دراسة', r'مدرسة', r'جامعة'],
      )) {
        return 'education';
      }
      if (_matchesCategoryTokens(
        masked,
        latin: const [
          r'kos', r'kosan', r'kontrakan', r'sewa\s+rumah', r'rent', r'apartment', r'dorm', r'housing', r'sewa',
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
    var result = text.replaceAll(RegExp(r'\s+'), ' ').trim();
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
    result = result.replaceAll(RegExp(r'\s+'), ' ').replaceAll(RegExp(r'[.,;。、؛،]+$'), '').trim();
    if (result.isNotEmpty && RegExp(r'^[a-z]').hasMatch(result)) {
      result = result[0].toUpperCase() + result.substring(1);
    }
    return result.trim();
  }
}
