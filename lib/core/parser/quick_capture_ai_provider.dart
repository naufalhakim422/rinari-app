import '../models/category_item.dart';
import '../models/wallet.dart';
import 'multilingual_normalizer.dart';
import 'quick_capture_parser.dart';

/// Sanitized AI request payload for Quick Capture complex-language fallback.
/// Security contract:
/// - Contains ONLY the current user note text (strictly capped) and optional active currency hint.
/// - NEVER carries transaction history, balances, wallet IDs, account identifiers, or API secrets.
class QuickCaptureAiRequest {
  static const int maxRawTextLength = 500;

  final String rawText;
  final String? activeCurrencyHint;
  final List<String> allowedCategoryIds;

  const QuickCaptureAiRequest._({
    required this.rawText,
    required this.activeCurrencyHint,
    required this.allowedCategoryIds,
  });

  factory QuickCaptureAiRequest.sanitized({
    required String rawText,
    String? activeCurrencyHint,
    List<String>? allowedCategoryIds,
  }) {
    final cleanedControl = rawText
        .replaceAll(RegExp(r'[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]'), ' ')
        .trim();
    final boundedText = cleanedControl.length > maxRawTextLength
        ? cleanedControl.substring(0, maxRawTextLength)
        : cleanedControl;

    String? safeCurrency;
    if (activeCurrencyHint != null) {
      final upper = activeCurrencyHint.trim().toUpperCase();
      if (RegExp(r'^[A-Z]{3}$').hasMatch(upper)) {
        safeCurrency = upper;
      }
    }

    final defaultCategoryIds = CategoryItem.defaultCategories.map((c) => c.id).toList(growable: false);

    return QuickCaptureAiRequest._(
      rawText: boundedText,
      activeCurrencyHint: safeCurrency,
      allowedCategoryIds: allowedCategoryIds ?? defaultCategoryIds,
    );
  }
}

class QuickCaptureAiCandidate {
  final String description;
  final double? amount;
  final TransactionType type;
  final String categoryId;
  final String? detectedCurrency;
  final WalletType? paymentMethod;
  final bool isDebtRepayment;
  final double confidence;
  final String? rawSegment;
  final bool isNote;

  const QuickCaptureAiCandidate({
    required this.description,
    required this.amount,
    required this.type,
    required this.categoryId,
    this.detectedCurrency,
    this.paymentMethod,
    this.isDebtRepayment = false,
    required this.confidence,
    this.rawSegment,
    this.isNote = false,
  });
}

class QuickCaptureAiResponse {
  final bool usedRemoteAi;
  final String providerName;
  final List<QuickCaptureAiCandidate> candidates;
  final String? fallbackReason;

  const QuickCaptureAiResponse({
    required this.usedRemoteAi,
    required this.providerName,
    required this.candidates,
    this.fallbackReason,
  });
}

/// Abstract provider for future secure backend-proxied Gemini AI integration.
/// Client builds must NEVER hold a direct Gemini API key.
abstract class QuickCaptureAiProvider {
  bool get isConfigured;
  Future<QuickCaptureAiResponse> parseComplexInput(QuickCaptureAiRequest request);
}

/// Safe default provider when no authenticated backend proxy is configured.
/// Ensures 100% offline deterministic operation without network dependency or secrets in client APK.
class DisabledGeminiAiProvider implements QuickCaptureAiProvider {
  const DisabledGeminiAiProvider();

  @override
  bool get isConfigured => false;

  @override
  Future<QuickCaptureAiResponse> parseComplexInput(QuickCaptureAiRequest request) async {
    return const QuickCaptureAiResponse(
      usedRemoteAi: false,
      providerName: 'disabled_offline_fallback',
      candidates: [],
      fallbackReason:
          'Backend proxy Gemini belum dikonfigurasi. Menggunakan parser lokal deterministik (offline).',
    );
  }
}

/// Strict local financial validator that sanitizes and bounds any remote AI candidate
/// before it can ever be previewed to the user for manual confirmation.
class QuickCaptureLocalValidator {
  static final RegExp _numericEvidenceRegex = RegExp(
    r'(?:\d|\b(?:ceban|gocap|seceng|noceng|pego)\b)',
    caseSensitive: false,
  );

  static ParsedItem? validateCandidate(
    QuickCaptureAiCandidate candidate, {
    required String originalInputText,
  }) {
    final normalizedOriginal = MultilingualNormalizer.normalizeForParsing(originalInputText);
    final rawSeg = (candidate.rawSegment ?? candidate.description).trim();
    final desc = candidate.description.trim();
    final detectedLang = MultilingualNormalizer.detectLanguage(rawSeg.isNotEmpty ? rawSeg : desc);

    if (candidate.isNote || candidate.type == TransactionType.note) {
      if (desc.isEmpty && rawSeg.isEmpty) return null;
      return ParsedItem(
        description: desc.isNotEmpty ? desc : rawSeg,
        amount: 0.0,
        type: TransactionType.note,
        categoryId: 'other_expense',
        isNote: true,
        rawSegment: rawSeg.isNotEmpty ? rawSeg : desc,
        detectedLanguage: detectedLang,
        confidence: candidate.confidence.clamp(0.0, 1.0),
        parserSource: 'gemini_validated',
      );
    }

    final amount = candidate.amount;
    if (amount == null || !amount.isFinite || amount <= 0) {
      return null;
    }

    // Security & financial integrity guard: AI must NEVER fabricate an amount when
    // the normalized user input contains no numeric or local slang-numeral evidence.
    if (!_numericEvidenceRegex.hasMatch(normalizedOriginal)) {
      return null;
    }

    final double rounded = amount.roundToDouble();
    final bool hasUnsupportedFraction = (amount - rounded).abs() > 0.0001;
    String? fractionalPart;
    if (hasUnsupportedFraction) {
      final fixed = amount.toStringAsFixed(2);
      final dotIdx = fixed.indexOf('.');
      if (dotIdx >= 0) {
        fractionalPart = fixed.substring(dotIdx);
      }
    }

    String? safeCurrency;
    CurrencySource currencySource = CurrencySource.none;
    if (candidate.detectedCurrency != null && candidate.detectedCurrency!.trim().isNotEmpty) {
      final upper = candidate.detectedCurrency!.trim().toUpperCase();
      if (RegExp(r'^[A-Z]{3}$').hasMatch(upper)) {
        safeCurrency = upper;
        currencySource = CurrencySource.explicit;
      }
    }

    final safeCategoryId = _validateCategoryId(candidate.categoryId, candidate.type);
    final clampedConfidence = candidate.confidence.clamp(0.0, 1.0);
    final bool lowConfidence =
        clampedConfidence < ParsedItem.confidenceConfirmationThreshold;
    final bool needsConfirmation = lowConfidence || safeCurrency == null;

    return ParsedItem(
      description: desc.isNotEmpty
          ? desc
          : (candidate.type == TransactionType.income ? 'Pemasukan' : 'Pengeluaran'),
      amount: amount,
      type: candidate.type,
      categoryId: safeCategoryId,
      isAmbiguous: lowConfidence,
      ambiguityReason: lowConfidence
          ? 'Hasil interpretasi AI memiliki keyakinan rendah (${(clampedConfidence * 100).round()}%). Mohon konfirmasi ulang.'
          : null,
      isNote: false,
      rawSegment: rawSeg.isNotEmpty ? rawSeg : desc,
      hasUnsupportedFraction: hasUnsupportedFraction,
      fractionalPart: fractionalPart,
      validationError: hasUnsupportedFraction
          ? 'Nominal pecahan ($fractionalPart) belum didukung pada penyimpanan saat ini. Masukkan nominal bulat.'
          : (needsConfirmation && lowConfidence
              ? 'Hasil interpretasi AI memiliki keyakinan rendah. Mohon konfirmasi ulang.'
              : null),
      detectedCurrency: safeCurrency,
      currencySource: currencySource,
      paymentMethod: candidate.paymentMethod,
      isDebtRepayment: candidate.isDebtRepayment && candidate.type == TransactionType.income,
      detectedLanguage: detectedLang,
      confidence: clampedConfidence,
      parserSource: 'gemini_validated',
    );
  }

  static String _validateCategoryId(String candidateCategoryId, TransactionType type) {
    final matchingDefaults = CategoryItem.defaultCategories.where(
      (c) => c.id == candidateCategoryId && c.type == type,
    );
    if (matchingDefaults.isNotEmpty) {
      return matchingDefaults.first.id;
    }
    return type == TransactionType.income ? 'other_income' : 'other_expense';
  }
}

class HybridParseResult {
  final List<ParsedItem> items;
  final bool usedRemoteAi;
  final String providerName;
  final String? fallbackReason;

  const HybridParseResult({
    required this.items,
    required this.usedRemoteAi,
    required this.providerName,
    this.fallbackReason,
  });
}

/// Hybrid orchestrator:
/// 1. Runs offline deterministic [QuickCaptureParser] first.
/// 2. Only invokes [QuickCaptureAiProvider] when configured AND local parse needs disambiguation.
/// 3. Validates every AI candidate through [QuickCaptureLocalValidator].
/// 4. Falls back cleanly to deterministic local results on unconfigured backend or errors.
/// 5. NEVER persists directly to SQLite; user confirmation in [QuickCaptureSheet] is mandatory.
class HybridQuickCaptureEngine {
  final QuickCaptureAiProvider aiProvider;

  const HybridQuickCaptureEngine({
    this.aiProvider = const DisabledGeminiAiProvider(),
  });

  Future<HybridParseResult> parse(
    String rawText, {
    String? activeCurrencyHint,
    bool allowAiFallback = true,
  }) async {
    final localItems = QuickCaptureParser.parse(rawText);
    if (rawText.trim().isEmpty) {
      return const HybridParseResult(
        items: [],
        usedRemoteAi: false,
        providerName: 'local_offline',
      );
    }

    final needsAiAssist = localItems.isEmpty ||
        localItems.any((item) => item.isAmbiguous || item.confidence < 0.75);

    if (!allowAiFallback || !aiProvider.isConfigured || !needsAiAssist) {
      return HybridParseResult(
        items: localItems,
        usedRemoteAi: false,
        providerName: 'local_offline',
        fallbackReason: aiProvider.isConfigured
            ? null
            : 'Offline local parser aktif (backend Gemini belum dikonfigurasi).',
      );
    }

    try {
      final request = QuickCaptureAiRequest.sanitized(
        rawText: rawText,
        activeCurrencyHint: activeCurrencyHint,
      );
      final response = await aiProvider.parseComplexInput(request);

      if (!response.usedRemoteAi || response.candidates.isEmpty) {
        return HybridParseResult(
          items: localItems,
          usedRemoteAi: false,
          providerName: response.providerName,
          fallbackReason: response.fallbackReason,
        );
      }

      final validatedItems = <ParsedItem>[];
      for (final candidate in response.candidates) {
        final validated = QuickCaptureLocalValidator.validateCandidate(
          candidate,
          originalInputText: rawText,
        );
        if (validated != null) {
          validatedItems.add(validated);
        }
      }

      if (validatedItems.isEmpty) {
        return HybridParseResult(
          items: localItems,
          usedRemoteAi: false,
          providerName: 'local_fallback_after_validation',
          fallbackReason:
              'Kandidat AI ditolak oleh validasi keuangan lokal; kembali ke hasil parser lokal.',
        );
      }

      return HybridParseResult(
        items: validatedItems,
        usedRemoteAi: true,
        providerName: response.providerName,
      );
    } catch (e) {
      return HybridParseResult(
        items: localItems,
        usedRemoteAi: false,
        providerName: 'local_fallback_on_error',
        fallbackReason: 'Fallback ke parser lokal karena gangguan AI provider.',
      );
    }
  }
}
