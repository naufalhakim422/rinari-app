import '../models/category_item.dart';
import '../models/wallet.dart';
import '../utils/transaction_calendar.dart';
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
        .replaceAll(
            RegExp(r'[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]'), ' ')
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

    final defaultCategoryIds =
        CategoryItem.defaultCategories.map((c) => c.id).toList(growable: false);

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
  Future<QuickCaptureAiResponse> parseComplexInput(
      QuickCaptureAiRequest request);
}

/// Safe default provider when no authenticated backend proxy is configured.
/// Ensures 100% offline deterministic operation without network dependency or secrets in client APK.
class DisabledGeminiAiProvider implements QuickCaptureAiProvider {
  const DisabledGeminiAiProvider();

  @override
  bool get isConfigured => false;

  @override
  Future<QuickCaptureAiResponse> parseComplexInput(
      QuickCaptureAiRequest request) async {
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
    final normalizedOriginal =
        MultilingualNormalizer.normalizeForParsing(originalInputText);
    final rawSeg = (candidate.rawSegment ?? candidate.description).trim();
    final desc = candidate.description.trim();
    final detectedLang = MultilingualNormalizer.detectLanguage(
        rawSeg.isNotEmpty ? rawSeg : desc);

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
    if (candidate.detectedCurrency != null &&
        candidate.detectedCurrency!.trim().isNotEmpty) {
      final upper = candidate.detectedCurrency!.trim().toUpperCase();
      if (RegExp(r'^[A-Z]{3}$').hasMatch(upper)) {
        safeCurrency = upper;
        currencySource = CurrencySource.explicit;
      }
    }

    final safeCategoryId =
        _validateCategoryId(candidate.categoryId, candidate.type);
    final clampedConfidence = candidate.confidence.clamp(0.0, 1.0);
    final bool lowConfidence =
        clampedConfidence < ParsedItem.confidenceConfirmationThreshold;
    final bool needsConfirmation = lowConfidence || safeCurrency == null;

    return ParsedItem(
      description: desc.isNotEmpty
          ? desc
          : (candidate.type == TransactionType.income
              ? 'Pemasukan'
              : 'Pengeluaran'),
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
      isDebtRepayment:
          candidate.isDebtRepayment && candidate.type == TransactionType.income,
      detectedLanguage: detectedLang,
      confidence: clampedConfidence,
      parserSource: 'gemini_validated',
    );
  }

  static String _validateCategoryId(
      String candidateCategoryId, TransactionType type) {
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

  static bool hasLocalFinancialProtection(ParsedItem item) {
    final distinctCurrencies = item.candidateAmounts
        .map((c) => c.currencyCode?.trim().toUpperCase())
        .whereType<String>()
        .where((code) => code.isNotEmpty)
        .toSet();
    return item.isAmountAmbiguous ||
        item.hasCurrencyAmbiguity ||
        item.requiresAmountConfirmation ||
        item.requiresDateConfirmation ||
        item.hasNegationSignal ||
        item.hasThirdPartyActor ||
        item.dateSource != DateSource.defaultToday ||
        item.hasUnsupportedFraction ||
        item.hasPercentageDiscount ||
        item.grossAmount != null ||
        item.discountAmount != null ||
        item.candidateAmounts.isNotEmpty ||
        distinctCurrencies.length >= 2;
  }

  static bool _hasMonetaryDisagreement(
      ParsedItem localItem, ParsedItem aiItem) {
    if (!localItem.isNote && aiItem.isNote) {
      return true;
    }
    if (localItem.amount.isFinite &&
        localItem.amount > 0 &&
        (localItem.amount - aiItem.amount).abs() > 0.0001) {
      return true;
    }
    final localCurrency = localItem.detectedCurrency?.trim().toUpperCase();
    final aiCurrency = aiItem.detectedCurrency?.trim().toUpperCase();
    if (localCurrency != null &&
        localCurrency.isNotEmpty &&
        aiCurrency != null &&
        aiCurrency.isNotEmpty &&
        localCurrency != aiCurrency) {
      return true;
    }
    return false;
  }

  static bool _hasConcreteLocalMonetaryTransaction(ParsedItem item) =>
      !item.isNote && item.amount.isFinite && item.amount > 0;

  static String _normalizeSegmentKey(String raw) =>
      raw.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  /// Aligns AI candidates 1-to-1 to local items strictly via distinct
  /// source-segment provenance (`rawSegment`). Returns `null` whenever alignment
  /// is uncertain so multi-item AI order/boundary mismatches never
  /// cross-contaminate transactions.
  static List<ParsedItem>? _alignMultiItemsByProvenance(
    List<ParsedItem> localItems,
    List<ParsedItem> aiItems,
  ) {
    if (localItems.length != aiItems.length || localItems.isEmpty) {
      return null;
    }

    final Map<String, int> aiIndexBySeg = <String, int>{};
    for (int i = 0; i < aiItems.length; i++) {
      final String key = _normalizeSegmentKey(aiItems[i].rawSegment);
      if (key.isEmpty || aiIndexBySeg.containsKey(key)) {
        return null;
      }
      aiIndexBySeg[key] = i;
    }

    final Set<String> seenLocalKeys = <String>{};
    final List<ParsedItem> aligned = <ParsedItem>[];
    for (final local in localItems) {
      final String key = _normalizeSegmentKey(local.rawSegment);
      if (key.isEmpty || !seenLocalKeys.add(key)) {
        return null;
      }
      final int? matchedIdx = aiIndexBySeg[key];
      if (matchedIdx == null) {
        return null;
      }
      aligned.add(aiItems[matchedIdx]);
    }

    return aligned;
  }

  static ParsedItem _mergeProtectedLocalWithAiContext(
    ParsedItem localItem,
    ParsedItem aiItem, {
    required bool forceMonetaryClarification,
  }) {
    final bool keepLocalAmountDispute =
        forceMonetaryClarification || hasLocalFinancialProtection(localItem);
    // Security/integrity invariant: whenever AI disagrees monetarily, NEVER
    // copy AI direction, category, confidence, payment method, or debt metadata.
    // Also preserve local payment conflicts, provider cues, and self-transfer ambiguity.
    final bool allowAiDirectionContext = !forceMonetaryClarification &&
        !localItem.isSelfTransferAmbiguous &&
        !localItem.hasNegationSignal &&
        !localItem.hasThirdPartyActor &&
        localItem.isAmbiguous &&
        !aiItem.isAmbiguous &&
        !aiItem.isNote;

    final TransactionType resolvedType =
        allowAiDirectionContext ? aiItem.type : localItem.type;
    final String resolvedCategory =
        allowAiDirectionContext ? aiItem.categoryId : localItem.categoryId;
    final bool resolvedDirectionAmbiguous =
        allowAiDirectionContext ? false : localItem.isAmbiguous;
    final bool resolvedDirectionConflict =
        allowAiDirectionContext ? false : localItem.hasDirectionConflict;
    final String? resolvedDirectionReason =
        allowAiDirectionContext ? null : localItem.ambiguityReason;
    final double resolvedConfidence =
        allowAiDirectionContext ? aiItem.confidence : localItem.confidence;
    final WalletType? resolvedPaymentMethod =
        localItem.hasPaymentMethodConflict
            ? null
            : (forceMonetaryClarification
                ? localItem.paymentMethod
                : (localItem.paymentMethod ?? aiItem.paymentMethod));
    final String resolvedDescription = (aiItem.description.trim().isNotEmpty &&
            !hasLocalFinancialProtection(localItem) &&
            !forceMonetaryClarification)
        ? aiItem.description.trim()
        : localItem.description;

    final String? disagreementReason = forceMonetaryClarification &&
            localItem.amountAmbiguityReason == null
        ? 'Hasil nominal AI berbeda dengan analisis lokal. Periksa dan konfirmasi nominal yang benar.'
        : localItem.amountAmbiguityReason;

    return localItem.copyWith(
      description: resolvedDescription,
      type: resolvedType,
      categoryId: resolvedCategory,
      isAmbiguous: resolvedDirectionAmbiguous,
      hasDirectionConflict: resolvedDirectionConflict,
      ambiguityReason: resolvedDirectionReason,
      clearAmbiguityReason: resolvedDirectionReason == null,
      paymentMethod: resolvedPaymentMethod,
      clearPaymentMethod: resolvedPaymentMethod == null,
      paymentProviderCue: localItem.paymentProviderCue,
      hasPaymentMethodConflict: localItem.hasPaymentMethodConflict,
      paymentConflictReason: localItem.paymentConflictReason,
      isSelfTransferAmbiguous: localItem.isSelfTransferAmbiguous,
      isDebtRepayment: allowAiDirectionContext
          ? aiItem.isDebtRepayment
          : localItem.isDebtRepayment,
      confidence: resolvedConfidence,
      parserSource: 'local_protected_hybrid',
      hasCurrencyAmbiguity: localItem.hasCurrencyAmbiguity,
      currencyAmbiguityReason: localItem.currencyAmbiguityReason,
      resolvedDate: localItem.resolvedDate,
      dateSource: localItem.dateSource,
      datePrecision: localItem.datePrecision,
      hasDateAmbiguity: localItem.hasDateAmbiguity,
      isFutureDate: localItem.isFutureDate,
      dateAmbiguityReason: localItem.dateAmbiguityReason,
      detectedDateExpression: localItem.detectedDateExpression,
      detectedTimeExpression: localItem.detectedTimeExpression,
      referenceTimezoneOffsetMinutes: localItem.referenceTimezoneOffsetMinutes,
      referenceTimezoneName: localItem.referenceTimezoneName,
      suggestedDate: localItem.suggestedDate,
      hasNegationSignal: localItem.hasNegationSignal,
      negationKind: localItem.negationKind,
      negationReason: localItem.negationReason,
      hasThirdPartyActor: localItem.hasThirdPartyActor,
      thirdPartyReason: localItem.thirdPartyReason,
      isAmountAmbiguous: keepLocalAmountDispute || localItem.isAmountAmbiguous,
      amountAmbiguityReason: disagreementReason,
      clearAmountAmbiguityReason:
          !(keepLocalAmountDispute || localItem.isAmountAmbiguous) &&
              disagreementReason == null,
    );
  }

  Future<HybridParseResult> parse(
    String rawText, {
    String? activeCurrencyHint,
    bool allowAiFallback = true,
    DateTime? referenceNow,
    int? referenceTimezoneOffsetMinutes,
    String? referenceTimezoneName,
  }) async {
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
    final localItems = QuickCaptureParser.parse(
      rawText,
      referenceNow: effectiveNow,
      referenceTimezoneOffsetMinutes: effectiveOffsetMin,
      referenceTimezoneName: effectiveTzName,
    );
    if (rawText.trim().isEmpty) {
      return const HybridParseResult(
        items: [],
        usedRemoteAi: false,
        providerName: 'local_offline',
      );
    }

    final bool hasAnyProtectedLocal =
        localItems.any(hasLocalFinancialProtection);
    final bool hasAnyConcreteMonetaryLocal =
        localItems.any(_hasConcreteLocalMonetaryTransaction);
    final needsAiAssist = localItems.isEmpty ||
        hasAnyProtectedLocal ||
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

      // Guard 1: If local items carry financial protection or concrete monetary
      // transactions and AI segment count differs, preserve local boundaries/amounts.
      if ((hasAnyProtectedLocal || hasAnyConcreteMonetaryLocal) &&
          validatedItems.length != localItems.length) {
        return HybridParseResult(
          items: localItems,
          usedRemoteAi: false,
          providerName: 'local_protected_after_ai_guard',
          fallbackReason:
              'Batas dan nominal transaksi lokal dipertahankan tanpa penimpaan jumlah item AI.',
        );
      }

      // Guard 2: Multi-item provenance alignment + financial/monetary protection.
      if (localItems.length == validatedItems.length && localItems.isNotEmpty) {
        final List<ParsedItem>? alignedAiItems = localItems.length == 1
            ? validatedItems
            : _alignMultiItemsByProvenance(localItems, validatedItems);

        if (alignedAiItems == null) {
          return HybridParseResult(
            items: localItems,
            usedRemoteAi: false,
            providerName: 'local_protected_after_alignment_guard',
            fallbackReason:
                'Penyelarasan multi-transaksi AI tidak pasti; transaksi lokal dan gate konfirmasi dipertahankan.',
          );
        }

        final guardedItems = <ParsedItem>[];
        bool appliedLocalProtection = false;

        for (int i = 0; i < localItems.length; i++) {
          final localItem = localItems[i];
          final aiItem = alignedAiItems[i];
          final bool protectedLocal = hasLocalFinancialProtection(localItem);
          final bool monetaryDisagreement =
              _hasMonetaryDisagreement(localItem, aiItem);

          if (protectedLocal ||
              monetaryDisagreement ||
              localItem.isSelfTransferAmbiguous ||
              localItem.hasPaymentMethodConflict) {
            appliedLocalProtection = true;
            guardedItems.add(
              _mergeProtectedLocalWithAiContext(
                localItem,
                aiItem,
                forceMonetaryClarification: monetaryDisagreement,
              ),
            );
          } else {
            final WalletType? preservedMethod =
                aiItem.paymentMethod ?? localItem.paymentMethod;
            final String? preservedCue =
                localItem.paymentProviderCue ?? aiItem.paymentProviderCue;
            guardedItems.add(
              aiItem.copyWith(
                paymentMethod: preservedMethod,
                paymentProviderCue: preservedCue,
                resolvedDate: localItem.resolvedDate,
                clearResolvedDate: localItem.resolvedDate == null,
                dateSource: localItem.dateSource,
                datePrecision: localItem.datePrecision,
                hasDateAmbiguity: localItem.hasDateAmbiguity,
                isFutureDate: localItem.isFutureDate,
                dateAmbiguityReason: localItem.dateAmbiguityReason,
                clearDateAmbiguityReason:
                    localItem.dateAmbiguityReason == null,
                detectedDateExpression: localItem.detectedDateExpression,
                clearDetectedDateExpression:
                    localItem.detectedDateExpression == null,
                detectedTimeExpression: localItem.detectedTimeExpression,
                clearDetectedTimeExpression:
                    localItem.detectedTimeExpression == null,
                referenceTimezoneOffsetMinutes:
                    localItem.referenceTimezoneOffsetMinutes,
                referenceTimezoneName: localItem.referenceTimezoneName,
                suggestedDate: localItem.suggestedDate,
                clearSuggestedDate: localItem.suggestedDate == null,
                hasNegationSignal: localItem.hasNegationSignal,
                negationKind: localItem.negationKind,
                negationReason: localItem.negationReason,
                clearNegationReason: localItem.negationReason == null,
                hasThirdPartyActor: localItem.hasThirdPartyActor,
                thirdPartyReason: localItem.thirdPartyReason,
                clearThirdPartyReason: localItem.thirdPartyReason == null,
              ),
            );
          }
        }

        return HybridParseResult(
          items: List<ParsedItem>.unmodifiable(guardedItems),
          usedRemoteAi: !appliedLocalProtection || response.usedRemoteAi,
          providerName: appliedLocalProtection
              ? 'local_protected_hybrid'
              : response.providerName,
          fallbackReason: appliedLocalProtection
              ? 'Ambiguitas nominal/diskon lokal tetap dipertahankan dan wajib dikonfirmasi pengguna.'
              : response.fallbackReason,
        );
      }

      return HybridParseResult(
        items: validatedItems
            .map(
              (v) => v.copyWith(
                resolvedDate: v.resolvedDate ?? effectiveNow,
                referenceTimezoneOffsetMinutes:
                    v.referenceTimezoneOffsetMinutes ?? effectiveOffsetMin,
                referenceTimezoneName:
                    v.referenceTimezoneName ?? effectiveTzName,
              ),
            )
            .toList(growable: false),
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
