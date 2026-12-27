import 'package:flutter/material.dart';
import '../../core/models/category_item.dart';
import '../../core/models/transaction_item.dart';
import '../../core/models/wallet.dart';
import '../../core/parser/multilingual_normalizer.dart';
import '../../core/parser/quick_capture_ai_provider.dart';
import '../../core/parser/quick_capture_parser.dart';
import '../../core/parser/relative_date_resolver.dart';
import '../../core/state/rinari_state.dart';
import '../../core/theme/rinari_colors.dart';
import '../../core/theme/rinari_typography.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/security_sanitizer.dart';
import '../../core/utils/transaction_calendar.dart';
import '../../l10n/app_localizations.dart';
import 'manual_entry_sheet.dart';

class QuickCaptureSheet extends StatefulWidget {
  final RinariState state;
  final HybridQuickCaptureEngine? engine;
  final DateTime Function()? nowProvider;

  const QuickCaptureSheet({
    super.key,
    required this.state,
    this.engine,
    this.nowProvider,
  });

  @override
  State<QuickCaptureSheet> createState() => _QuickCaptureSheetState();
}

class _QuickCaptureSheetState extends State<QuickCaptureSheet> {
  final TextEditingController _inputController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  List<ParsedItem> _parsedResults = [];
  List<int> _itemUiIds = [];
  int _nextItemUiId = 0;
  List<String?> _selectedWalletIds = [];
  List<int?> _selectedCandidateIndices = [];
  List<bool> _amountConfirmed = [];
  List<bool> _manuallyEditedAmounts = [];
  List<bool> _showManualAmountEditor = [];
  List<TextEditingController> _amountEditControllers = [];
  List<String?> _amountEditErrors = [];
  final Set<int> _confirmedDateItemIds = <int>{};
  final Set<int> _confirmedNegationItemIds = <int>{};
  final Set<int> _expandedNegationConfirmItemIds = <int>{};
  DateTime? _parseReferenceNow;
  int? _parseReferenceOffsetMinutes;
  String? _parseReferenceTimezoneName;
  bool _isParsed = false;
  bool _isProcessing = false;
  bool _isSaving = false;
  bool _isInputRtl = false;

  final List<String> _exampleChips = [
    'Beli kopi 18k',
    'Beli nasi goreng 15 ribu dan es teh 5 ribu',
    'Gaji masuk 5 juta',
    'Bayar listrik 250 ribu',
    '50000',
    'Hari ini harus lebih hemat buat liburan',
  ];

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted) {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _disposeAmountEditControllers();
    _inputController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _disposeAmountEditControllers() {
    for (final c in _amountEditControllers) {
      c.dispose();
    }
    _amountEditControllers = [];
  }

  static bool _hasUnresolvedDiscountPair(ParsedItem item) =>
      item.grossAmount != null && item.discountAmount != null;

  static bool _needsInitialAmountGate(ParsedItem item) {
    if (item.isNote) return false;
    return item.requiresAmountConfirmation ||
        item.isAmountAmbiguous ||
        item.hasUnsupportedFraction ||
        item.hasPercentageDiscount ||
        _hasUnresolvedDiscountPair(item) ||
        item.candidateAmounts.isNotEmpty ||
        !item.amount.isFinite ||
        item.amount <= 0;
  }

  bool _isItemAmountConfirmed(int index, ParsedItem item) {
    if (item.isNote) return true;
    if (item.requiresAmountConfirmation ||
        item.isAmountAmbiguous ||
        item.hasUnsupportedFraction ||
        item.hasPercentageDiscount ||
        !item.amount.isFinite ||
        item.amount <= 0) {
      return false;
    }
    if (index >= _amountConfirmed.length) return false;
    return _amountConfirmed[index];
  }

  static ({bool isValid, double? value, bool isFraction, String? error})
      _parseStrictIntegerAmountInput(String rawInput) {
    final normalized =
        MultilingualNormalizer.normalizeForParsing(rawInput).trim();
    if (normalized.isEmpty) {
      return (
        isValid: false,
        value: null,
        isFraction: false,
        error: 'Masukkan nominal bilangan bulat positif.',
      );
    }

    if (!RegExp(r'^\d+(?:[.,]\d+)*$').hasMatch(normalized)) {
      return (
        isValid: false,
        value: null,
        isFraction: false,
        error:
            'Nominal tidak valid. Masukkan bilangan bulat positif tanpa huruf atau tanda minus.',
      );
    }

    int? parsedInt;
    if (RegExp(r'^\d+$').hasMatch(normalized)) {
      parsedInt = int.tryParse(normalized);
    } else if (RegExp(r'^[1-9]\d{0,2}(?:\.\d{3})+$').hasMatch(normalized)) {
      parsedInt = int.tryParse(normalized.replaceAll('.', ''));
    } else if (RegExp(r'^[1-9]\d{0,2}(?:,\d{3})+$').hasMatch(normalized)) {
      parsedInt = int.tryParse(normalized.replaceAll(',', ''));
    } else {
      return (
        isValid: false,
        value: null,
        isFraction: true,
        error:
            'Nominal pecahan belum didukung. Masukkan bilangan bulat positif.',
      );
    }

    if (parsedInt == null) {
      return (
        isValid: false,
        value: null,
        isFraction: false,
        error: 'Nominal melebihi batas angka yang didukung.',
      );
    }
    if (parsedInt <= 0) {
      return (
        isValid: false,
        value: null,
        isFraction: false,
        error: 'Nominal transaksi harus lebih besar dari 0.',
      );
    }

    return (
      isValid: true,
      value: parsedInt.toDouble(),
      isFraction: false,
      error: null,
    );
  }

  static ({
    bool hasUnsupportedFraction,
    String? fractionalPart,
    String? errorMessage
  }) _evaluateNumericFraction(double value) {
    if (!value.isFinite) {
      return (
        hasUnsupportedFraction: true,
        fractionalPart: null,
        errorMessage: 'Nominal tidak valid. Masukkan bilangan bulat positif.',
      );
    }
    final double rounded = value.roundToDouble();
    if ((value - rounded).abs() <= 0.0001) {
      return (
        hasUnsupportedFraction: false,
        fractionalPart: null,
        errorMessage: null,
      );
    }
    final fixed = value.toStringAsFixed(6);
    final dotIdx = fixed.indexOf('.');
    String tail = dotIdx >= 0 ? fixed.substring(dotIdx + 1) : '00';
    while (tail.length > 2 && tail.endsWith('0')) {
      tail = tail.substring(0, tail.length - 1);
    }
    final frac = '.$tail';
    return (
      hasUnsupportedFraction: true,
      fractionalPart: frac,
      errorMessage:
          'Nominal pecahan ($frac) belum didukung pada penyimpanan saat ini. Masukkan nominal bulat.',
    );
  }

  bool _needsDateConfirmation(int? itemUiId, ParsedItem item) {
    if (item.isNote) return false;
    if (item.hasDateAmbiguity || item.resolvedDate == null) return true;
    if (item.isFutureDate &&
        (itemUiId == null || !_confirmedDateItemIds.contains(itemUiId))) {
      return true;
    }
    return false;
  }

  bool _needsNegationConfirmation(int? itemUiId, ParsedItem item) {
    if (item.isNote) return false;
    if (!item.requiresNegationConfirmation) return false;
    if (itemUiId == null) return true;
    return !_confirmedNegationItemIds.contains(itemUiId);
  }

  void _triggerParse() async {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _isProcessing = true;
    });

    // Simulasi proses parsing lokal mikro (< 100ms)
    await Future.delayed(const Duration(milliseconds: 60));

    final DateTime frozenNow = widget.nowProvider?.call() ?? DateTime.now();
    final int frozenOffsetMin =
        frozenNow.timeZoneOffset.inMinutes.clamp(-720, 840);
    final String frozenTzName = resolveDeviceTimezoneName(
      offsetMinutes: frozenOffsetMin,
      referenceNow: frozenNow,
    );

    final engine = widget.engine;
    final List<ParsedItem> results;
    if (engine != null && engine.aiProvider.isConfigured) {
      final hintCurrency = widget.state.activeCurrencies.length == 1
          ? widget.state.activeCurrencies.first
          : null;
      final hybridResult = await engine.parse(
        text,
        activeCurrencyHint: hintCurrency,
        referenceNow: frozenNow,
        referenceTimezoneOffsetMinutes: frozenOffsetMin,
        referenceTimezoneName: frozenTzName,
      );
      results = hybridResult.items;
    } else {
      results = QuickCaptureParser.parse(
        text,
        referenceNow: frozenNow,
        referenceTimezoneOffsetMinutes: frozenOffsetMin,
        referenceTimezoneName: frozenTzName,
      );
    }

    final nextItemUiIds = List<int>.generate(
      results.length,
      (_) => _nextItemUiId++,
      growable: true,
    );
    final resolvedWallets = results
        .map((item) => _resolveWalletSelectionForItem(item).autoSelectedId)
        .toList();
    final nextSelectedCandidates =
        List<int?>.filled(results.length, null, growable: true);
    final nextAmountConfirmed = results
        .map((item) => !_needsInitialAmountGate(item))
        .toList(growable: true);
    final nextManuallyEditedAmounts =
        List<bool>.filled(results.length, false, growable: true);
    final nextShowEditor = results
        .map((item) =>
            !item.isNote &&
            (item.hasUnsupportedFraction ||
                item.hasPercentageDiscount ||
                !item.amount.isFinite ||
                item.amount <= 0 ||
                (item.candidateAmounts.isEmpty &&
                    _needsInitialAmountGate(item))))
        .toList(growable: true);
    final nextControllers = List<TextEditingController>.generate(
      results.length,
      (_) => TextEditingController(),
      growable: true,
    );
    final nextEditErrors =
        List<String?>.filled(results.length, null, growable: true);

    if (!mounted) {
      for (final c in nextControllers) {
        c.dispose();
      }
      return;
    }
    _disposeAmountEditControllers();
    setState(() {
      _isProcessing = false;
      _isParsed = true;
      _parseReferenceNow = frozenNow;
      _parseReferenceOffsetMinutes = frozenOffsetMin;
      _parseReferenceTimezoneName = frozenTzName;
      _confirmedDateItemIds.clear();
      _confirmedNegationItemIds.clear();
      _expandedNegationConfirmItemIds.clear();
      _parsedResults = results;
      _itemUiIds = nextItemUiIds;
      _selectedWalletIds = resolvedWallets;
      _selectedCandidateIndices = nextSelectedCandidates;
      _amountConfirmed = nextAmountConfirmed;
      _manuallyEditedAmounts = nextManuallyEditedAmounts;
      _showManualAmountEditor = nextShowEditor;
      _amountEditControllers = nextControllers;
      _amountEditErrors = nextEditErrors;
    });
  }

  String _paymentMethodLabel(WalletType type) {
    switch (type) {
      case WalletType.cash:
        return 'Cash';
      case WalletType.bank:
        return 'Bank';
      case WalletType.ewallet:
        return 'E-Wallet';
      case WalletType.savings:
        return 'Tabungan';
    }
  }

  ({
    String? autoSelectedId,
    List<Wallet> eligibleWallets,
    String? targetCurrency,
    String? warningMessage,
  }) _resolveWalletSelectionForItem(ParsedItem item) {
    if (item.isNote) {
      return (
        autoSelectedId: widget.state.defaultWalletIdOrNull,
        eligibleWallets: const [],
        targetCurrency: null,
        warningMessage: null,
      );
    }

    final allJournalWallets = widget.state.activeWallets;
    final pendingReconciliationWallets =
        allJournalWallets.where((w) => w.isPendingReconciliation).toList();
    final journalWallets =
        allJournalWallets.where((w) => !w.isPendingReconciliation).toList();

    if (journalWallets.isEmpty) {
      return (
        autoSelectedId: null,
        eligibleWallets: const [],
        targetCurrency: item.detectedCurrency,
        warningMessage: pendingReconciliationWallets.isNotEmpty
            ? 'Dompet aktif pada jurnal ini masih menunggu rekonsiliasi. Selesaikan rekonsiliasi dompet terlebih dahulu.'
            : 'Tambahkan dompet di menu Sumber Dana untuk memilih dompet item ini.',
      );
    }

    if (item.hasCurrencyAmbiguity) {
      return (
        autoSelectedId: null,
        eligibleWallets: journalWallets,
        targetCurrency: null,
        warningMessage: item.currencyAmbiguityReason ??
            'Simbol ¥/￥ ambigu (JPY / CNY). Pilih dompet bermata uang yang sesuai secara manual:',
      );
    }

    String? targetCurrency = item.detectedCurrency?.toUpperCase();
    if (targetCurrency == null) {
      final distinctCurrencies =
          journalWallets.map((w) => w.currency.toUpperCase()).toSet();
      if (distinctCurrencies.length == 1) {
        targetCurrency = distinctCurrencies.first;
      } else {
        return (
          autoSelectedId: null,
          eligibleWallets: journalWallets,
          targetCurrency: null,
          warningMessage:
              'Jurnal memiliki beberapa mata uang dan input tidak menyebut mata uang. Pilih dompet tujuan:',
        );
      }
    }

    final currencyMatches = journalWallets
        .where((w) => w.currency.toUpperCase() == targetCurrency)
        .toList();

    if (currencyMatches.isEmpty) {
      return (
        autoSelectedId: null,
        eligibleWallets: const [],
        targetCurrency: targetCurrency,
        warningMessage:
            'Dompet $targetCurrency tidak ditemukan di jurnal ini. Buat dompet $targetCurrency terlebih dahulu.',
      );
    }

    if (item.hasPaymentMethodConflict) {
      return (
        autoSelectedId: null,
        eligibleWallets: currencyMatches,
        targetCurrency: targetCurrency,
        warningMessage: item.paymentConflictReason ??
            'Terdeteksi lebih dari satu metode pembayaran pada transaksi ini. Pilih dompet ($targetCurrency) secara manual:',
      );
    }

    final nameMatches = _matchWalletsByNameOrCue(item, currencyMatches);
    if (nameMatches.length > 1) {
      return (
        autoSelectedId: null,
        eligibleWallets: nameMatches,
        targetCurrency: targetCurrency,
        warningMessage:
            'Ditemukan ${nameMatches.length} dompet yang cocok (${nameMatches.map((w) => w.name).join(', ')}). Pilih salah satu:',
      );
    }

    if (nameMatches.length == 1) {
      final matched = nameMatches.single;
      if (item.paymentMethod != null && matched.type != item.paymentMethod) {
        return (
          autoSelectedId: null,
          eligibleWallets: currencyMatches,
          targetCurrency: targetCurrency,
          warningMessage:
              'Dompet "${matched.name}" (${matched.typeLabel}) bertentangan dengan metode ${_paymentMethodLabel(item.paymentMethod!)}. Pilih dompet secara manual:',
        );
      }
      return (
        autoSelectedId: matched.id,
        eligibleWallets: currencyMatches,
        targetCurrency: targetCurrency,
        warningMessage: null,
      );
    }

    if (item.paymentProviderCue != null) {
      return (
        autoSelectedId: null,
        eligibleWallets: currencyMatches,
        targetCurrency: targetCurrency,
        warningMessage:
            'Dompet untuk penyedia ${_formatProviderLabel(item.paymentProviderCue!)} ($targetCurrency) belum tersedia. Pilih dompet $targetCurrency secara manual:',
      );
    }

    if (item.paymentMethod != null) {
      final methodMatches =
          currencyMatches.where((w) => w.type == item.paymentMethod).toList();
      if (methodMatches.length == 1) {
        return (
          autoSelectedId: methodMatches.first.id,
          eligibleWallets: currencyMatches,
          targetCurrency: targetCurrency,
          warningMessage: null,
        );
      }
      if (methodMatches.length > 1) {
        return (
          autoSelectedId: null,
          eligibleWallets: methodMatches,
          targetCurrency: targetCurrency,
          warningMessage:
              'Ditemukan ${methodMatches.length} dompet ${_paymentMethodLabel(item.paymentMethod!)} ($targetCurrency). Pilih salah satu:',
        );
      }
      return (
        autoSelectedId: null,
        eligibleWallets: currencyMatches,
        targetCurrency: targetCurrency,
        warningMessage:
            'Dompet ${_paymentMethodLabel(item.paymentMethod!)} ($targetCurrency) belum tersedia. Pilih dompet $targetCurrency secara manual:',
      );
    }

    if (currencyMatches.length == 1) {
      return (
        autoSelectedId: currencyMatches.first.id,
        eligibleWallets: currencyMatches,
        targetCurrency: targetCurrency,
        warningMessage: null,
      );
    }

    return (
      autoSelectedId: null,
      eligibleWallets: currencyMatches,
      targetCurrency: targetCurrency,
      warningMessage:
          'Ditemukan ${currencyMatches.length} dompet $targetCurrency. Pilih dompet yang sesuai:',
    );
  }

  static final RegExp _blockedDanaNameTextRegex = RegExp(
    r'\bdana\s+(?:darurat|bantuan|sosial|bansos|talangan|pribadi|keluarga|kaget|kas|cadangan|pensiun|pendidikan|usaha|operasional|masyarakat|desa|hibah|pinjaman|tunai|awal|modal|kampanye|anggaran|tak\s+terduga)\b',
    caseSensitive: false,
  );

  static String _normalizeWalletMatchText(String text) {
    return MultilingualNormalizer.normalizeForKeywordMatch(
      MultilingualNormalizer.normalizeForParsing(text),
    );
  }

  static bool _containsWholePhrase(String haystack, String phrase) {
    return _findWholePhraseSpan(haystack, phrase) != null;
  }

  static ({int start, int end})? _findWholePhraseSpan(
    String haystack,
    String phrase,
  ) {
    final trimmed = phrase.trim();
    if (trimmed.length < 2) return null;
    final escaped = RegExp.escape(trimmed);
    final startsAscii = RegExp(r'^[a-z0-9_]').hasMatch(trimmed);
    final endsAscii = RegExp(r'[a-z0-9_]$').hasMatch(trimmed);
    final prefix = startsAscii ? r'(?:^|[^a-z0-9_])(' : r'(';
    final suffix = endsAscii ? r')(?=$|[^a-z0-9_])' : r')';
    final match = RegExp('$prefix$escaped$suffix').firstMatch(haystack);
    if (match == null) return null;
    return (start: match.start, end: match.end);
  }

  static String _formatProviderLabel(String cue) {
    switch (cue) {
      case 'bca':
      case 'bri':
      case 'bni':
      case 'bsi':
      case 'cimb':
      case 'rhb':
      case 'dbs':
      case 'ocbc':
      case 'uob':
      case 'mufg':
      case 'smbc':
      case 'dana':
      case 'ovo':
        return cue.toUpperCase();
      case 'gopay':
        return 'GoPay';
      case 'shopeepay':
        return 'ShopeePay';
      case 'paypal':
        return 'PayPal';
      case 'mada':
        return 'Mada';
      default:
        return cue
            .split(' ')
            .where((part) => part.isNotEmpty)
            .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
            .join(' ');
    }
  }

  List<Wallet> _matchWalletsByNameOrCue(
    ParsedItem item,
    List<Wallet> currencyMatches,
  ) {
    final normalizedSegment = _normalizeWalletMatchText(item.rawSegment);
    if (normalizedSegment.isEmpty) return const [];

    // Tahap 1: Pencocokan frasa nama wallet lengkap (frasa terpanjang didahulukan agar
    // "Dana Darurat" tidak salah mencocokkan dompet "DANA").
    final sortedByLength = List<Wallet>.from(currencyMatches)
      ..sort(
        (a, b) => _normalizeWalletMatchText(b.name)
            .length
            .compareTo(_normalizeWalletMatchText(a.name).length),
      );

    final fullPhraseHits =
        <({Wallet wallet, int start, int end, int phraseLen})>[];
    for (final wallet in sortedByLength) {
      final normalizedName = _normalizeWalletMatchText(wallet.name);
      final span = _findWholePhraseSpan(normalizedSegment, normalizedName);
      if (span == null) continue;

      final coveredByLongerHit = fullPhraseHits.any(
        (longer) =>
            longer.phraseLen > normalizedName.length &&
            longer.start <= span.start &&
            span.end <= longer.end,
      );
      if (!coveredByLongerHit) {
        fullPhraseHits.add((
          wallet: wallet,
          start: span.start,
          end: span.end,
          phraseLen: normalizedName.length,
        ));
      }
    }

    if (fullPhraseHits.isNotEmpty) {
      return fullPhraseHits.map((h) => h.wallet).toList();
    }

    // Tahap 2: Pencocokan token penyedia spesifik (mis. "BCA" -> "Bank BCA", "Mada" -> "AlRajhi Mada").
    final cue = item.paymentProviderCue;
    if (cue == null || cue.isEmpty) return const [];

    final cueTokens = <String>[
      cue,
      if (cue == 'mada') 'مدي',
      if (cue == 'stcpay') 'stc pay',
      if (cue == 'touch n go') 'tng',
      if (cue == 'wechat pay') 'wechat',
    ];

    final cueMatches = <Wallet>[];
    for (final wallet in currencyMatches) {
      final normalizedName = _normalizeWalletMatchText(wallet.name);
      if (cue == 'dana' &&
          _blockedDanaNameTextRegex.hasMatch(normalizedName)) {
        continue;
      }
      if (cueTokens.any((t) => _containsWholePhrase(normalizedName, t))) {
        cueMatches.add(wallet);
      }
    }
    return cueMatches;
  }

  String? _resolveCategoryIdForItem(ParsedItem item, String activeJournalId) {
    final journalCats =
        widget.state.categories.where((c) => c.type == item.type).toList();
    if (journalCats.isEmpty) {
      return null;
    }

    final scopedId = activeJournalId == 'journal_default'
        ? item.categoryId
        : 'cat_${activeJournalId}_${item.categoryId}';

    final exactScoped = journalCats.where((c) => c.id == scopedId);
    if (exactScoped.isNotEmpty) {
      return exactScoped.first.id;
    }

    final exactDirect = journalCats.where((c) => c.id == item.categoryId);
    if (exactDirect.isNotEmpty) {
      return exactDirect.first.id;
    }

    final fallbackKey = switch (item.type) {
      TransactionType.expense => 'other_expense',
      TransactionType.income => 'other_income',
      TransactionType.note => 'thought',
    };
    final scopedFallbackId = activeJournalId == 'journal_default'
        ? fallbackKey
        : 'cat_${activeJournalId}_$fallbackKey';

    final typedFallback = journalCats.where(
      (c) => c.id == scopedFallbackId || c.id == fallbackKey,
    );
    if (typedFallback.isNotEmpty) {
      return typedFallback.first.id;
    }

    return journalCats.first.id;
  }

  Future<void> _saveAll() async {
    if (_parsedResults.isEmpty || _isSaving) return;
    final l10n = AppLocalizations.of(context);

    for (int i = 0; i < _parsedResults.length; i++) {
      final p = _parsedResults[i];
      if (p.isNote) continue;

      if (p.hasUnsupportedFraction) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10n?.unsupportedFractionWarning(
                      p.description, p.fractionalPart ?? '') ??
                  'Transaksi "${p.description}" memiliki nominal pecahan (${p.fractionalPart}) yang belum didukung. Hapus atau gunakan nominal bulat.',
            ),
            backgroundColor: RinariColors.expense,
          ),
        );
        return;
      }

      if (p.hasPercentageDiscount) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              p.amountAmbiguityReason ??
                  'Transaksi "${p.description}" memiliki diskon persentase (%) yang perlu diklarifikasi atau diisi nominal bulat secara manual.',
            ),
            backgroundColor: RinariColors.expense,
          ),
        );
        return;
      }

      if (!p.amount.isFinite || p.amount <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              p.validationError ??
                  p.amountAmbiguityReason ??
                  'Nominal transaksi "${p.description}" harus berupa bilangan bulat positif lebih dari 0.',
            ),
            backgroundColor: RinariColors.expense,
          ),
        );
        return;
      }

      final bool unresolvedGrossNet =
          _hasUnresolvedDiscountPair(p) && !_isItemAmountConfirmed(i, p);
      if (p.requiresAmountConfirmation ||
          p.isAmountAmbiguous ||
          unresolvedGrossNet ||
          !_isItemAmountConfirmed(i, p)) {
        final String hintMsg;
        if (p.candidateAmounts.isNotEmpty &&
            (i >= _selectedCandidateIndices.length ||
                _selectedCandidateIndices[i] == null)) {
          hintMsg =
              'Pilih dan konfirmasi nominal untuk "${p.description}" sebelum menyimpan.';
        } else {
          hintMsg = p.amountAmbiguityReason ??
              'Tekan "Konfirmasi Nominal" atau masukkan nominal bulat untuk "${p.description}" terlebih dahulu.';
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(hintMsg),
            backgroundColor: RinariColors.expense,
          ),
        );
        return;
      }

      final int? itemUiId = i < _itemUiIds.length ? _itemUiIds[i] : null;
      if (_needsNegationConfirmation(itemUiId, p)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              p.negationReason ??
                  'Transaksi "${p.description}" terdeteksi dibatalkan atau belum terjadi. Hapus item batal atau konfirmasi "Tetap Simpan" terlebih dahulu.',
            ),
            backgroundColor: RinariColors.expense,
          ),
        );
        return;
      }

      if (p.hasDateAmbiguity || p.resolvedDate == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              p.dateAmbiguityReason ??
                  'Tanggal transaksi "${p.description}" masih ambigu. Pilih tanggal yang sesuai terlebih dahulu.',
            ),
            backgroundColor: RinariColors.expense,
          ),
        );
        return;
      }

      if (_needsDateConfirmation(itemUiId, p)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Konfirmasi tanggal masa depan untuk "${p.description}" sebelum menyimpan.',
            ),
            backgroundColor: RinariColors.expense,
          ),
        );
        return;
      }

      if (!RelativeDateResolver.isWithinDatabaseEpochBounds(p.resolvedDate!)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Tanggal transaksi "${p.description}" di luar rentang tahun penyimpanan yang didukung (2024–2050).',
            ),
            backgroundColor: RinariColors.expense,
          ),
        );
        return;
      }
    }

    final activeJId = widget.state.activeJournalIdOrNull;
    if (activeJId == null ||
        activeJId.isEmpty ||
        !widget.state.hasActiveJournal) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Jurnal aktif tidak ditemukan atau sudah diarsipkan.'),
          backgroundColor: RinariColors.expense,
        ),
      );
      return;
    }

    final hasFinancial = _parsedResults.any((p) => !p.isNote);
    if (hasFinancial && widget.state.activeWallets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n?.noActiveWalletWarning ??
              'Tidak ada dompet aktif. Buat atau aktifkan dompet terlebih dahulu.'),
          backgroundColor: RinariColors.expense,
        ),
      );
      return;
    }

    final unconfirmedItem = _parsedResults
        .where((p) => p.requiresDirectionConfirmation)
        .firstOrNull;
    if (unconfirmedItem != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            unconfirmedItem.ambiguityReason ??
                'Masih ada transaksi yang belum dikonfirmasi (${unconfirmedItem.description}). Pilih Pengeluaran atau Pemasukan terlebih dahulu.',
          ),
          backgroundColor: RinariColors.expense,
        ),
      );
      return;
    }

    final saveNow = DateTime.now();
    final itemsToSave = <TransactionItem>[];

    for (int i = 0; i < _parsedResults.length; i++) {
      final p = _parsedResults[i];
      final DateTime txTimestamp = p.resolvedDate ??
          _parseReferenceNow ??
          saveNow;
      final int txOffsetMin = (p.referenceTimezoneOffsetMinutes ??
              _parseReferenceOffsetMinutes ??
              txTimestamp.timeZoneOffset.inMinutes)
          .clamp(-720, 840);
      final String txTzName = (p.referenceTimezoneName != null &&
              p.referenceTimezoneName!.trim().isNotEmpty)
          ? p.referenceTimezoneName!.trim()
          : (_parseReferenceTimezoneName ??
              resolveDeviceTimezoneName(
                offsetMinutes: txOffsetMin,
                referenceNow: txTimestamp,
              ));
      if (!RelativeDateResolver.isWithinDatabaseEpochBounds(txTimestamp)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Tanggal transaksi "${p.description}" di luar rentang tahun penyimpanan yang didukung (2024–2050).',
            ),
            backgroundColor: RinariColors.expense,
          ),
        );
        return;
      }
      final resolvedCatId = _resolveCategoryIdForItem(p, activeJId);

      if (!p.isNote && (resolvedCatId == null || resolvedCatId.isEmpty)) {
        final typeLabel =
            p.type == TransactionType.income ? 'Pemasukan' : 'Pengeluaran';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Kategori $typeLabel untuk transaksi "${p.description}" tidak tersedia di jurnal aktif. Periksa atau tambahkan kategori terlebih dahulu.',
            ),
            backgroundColor: RinariColors.expense,
          ),
        );
        return;
      }

      String resolvedWalletId = '';
      if (!p.isNote) {
        final resolution = _resolveWalletSelectionForItem(p);
        final pickedId =
            (i < _selectedWalletIds.length ? _selectedWalletIds[i] : null) ??
                resolution.autoSelectedId;
        final matchedWallet = pickedId == null
            ? null
            : widget.state.activeWallets
                .where((w) => w.id == pickedId && !w.isPendingReconciliation)
                .firstOrNull;

        if (matchedWallet == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                resolution.warningMessage ??
                    'Pilih dompet yang sesuai untuk transaksi "${p.description}".',
              ),
              backgroundColor: RinariColors.expense,
            ),
          );
          return;
        }

        if (p.detectedCurrency != null &&
            matchedWallet.currency.toUpperCase() !=
                p.detectedCurrency!.toUpperCase()) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Transaksi "${p.description}" (${p.detectedCurrency}) tidak dapat disimpan ke dompet ${matchedWallet.name} (${matchedWallet.currency}).',
              ),
              backgroundColor: RinariColors.expense,
            ),
          );
          return;
        }

        resolvedWalletId = matchedWallet.id;
      }

      itemsToSave.add(
        TransactionItem(
          id: 'tx_qc_${saveNow.millisecondsSinceEpoch}_$i',
          description: p.description,
          amount: p.amount,
          type: p.type,
          categoryId: resolvedCatId ?? '',
          walletId: resolvedWalletId,
          journalId: activeJId,
          timestamp: txTimestamp,
          timezoneName: txTzName,
          timezoneOffsetMinutes: txOffsetMin,
          rawInputText: p.rawSegment,
          isNote: p.isNote,
        ),
      );
    }

    setState(() => _isSaving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.state.addTransactions(itemsToSave);
      if (!mounted) return;
      Navigator.pop(context);

      messenger.showSnackBar(
        SnackBar(
          content: Text(
            itemsToSave.length == 1
                ? (l10n?.noteSavedSuccess(itemsToSave.first.description) ??
                    'Tersimpan: ${itemsToSave.first.description}')
                : (l10n?.multipleNotesSavedSuccess(itemsToSave.length) ??
                    '${itemsToSave.length} catatan berhasil disimpan'),
          ),
          backgroundColor: RinariColors.brandPrimary,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan transaksi: ${SecuritySanitizer.sanitizeUiError(e)}'),
          backgroundColor: RinariColors.expense,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _openManualEntry() {
    Navigator.pop(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ManualEntrySheet(state: widget.state),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Container(
      decoration: BoxDecoration(
        color: RinariColors.surfaceOf(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        top: 14,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Drag Handle & Manual Switch
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton.icon(
                  onPressed: _openManualEntry,
                  icon: const Icon(Icons.tune, size: 16),
                  label: Text(l10n?.manualFormButton ?? 'Form Manual',
                      style: const TextStyle(fontSize: 13)),
                  style: TextButton.styleFrom(
                    foregroundColor: RinariColors.textSecondaryOf(context),
                    padding: EdgeInsets.zero,
                  ),
                ),
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: RinariColors.borderOf(context),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close,
                      size: 20, color: RinariColors.textSecondaryOf(context)),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Title
            Row(
              children: [
                const Icon(Icons.flash_on,
                    color: RinariColors.emerald, size: 20),
                const SizedBox(width: 6),
                Text(
                  _isParsed
                      ? (l10n?.confirmNoteTitle ?? 'Konfirmasi Catatan')
                      : (l10n?.quickCaptureTitle ?? 'Quick Capture'),
                  style: RinariTypography.titleLargeOf(context),
                ),
              ],
            ),
            const SizedBox(height: 12),

            if (!_isParsed) ...[
              // INPUT STATE
              TextField(
                controller: _inputController,
                focusNode: _focusNode,
                autofocus: true,
                maxLines: 4,
                minLines: 2,
                textDirection: _isInputRtl ? TextDirection.rtl : null,
                textAlign: _isInputRtl ? TextAlign.right : TextAlign.start,
                onChanged: (val) {
                  final nextRtl = MultilingualNormalizer.containsRtl(val);
                  if (nextRtl != _isInputRtl) {
                    setState(() => _isInputRtl = nextRtl);
                  }
                },
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.newline,
                cursorColor: Theme.of(context).brightness == Brightness.dark
                    ? RinariColors.emerald
                    : RinariColors.brandPrimary,
                style: RinariTypography.bodyLargeOf(context).copyWith(
                  fontSize: 16,
                  color: RinariColors.textPrimaryOf(context),
                ),
                decoration: InputDecoration(
                  hintText: l10n?.quickCaptureHint ??
                      'Ketik secepat bercerita...\nContoh: "Beli kopi 18k", "Warteg 25rb sama parkir 2rb"',
                  hintStyle: RinariTypography.bodyMediumOf(context).copyWith(
                    color: RinariColors.textSecondaryOf(context),
                  ),
                  filled: true,
                  fillColor: RinariColors.surfaceVariantOf(context),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                        BorderSide(color: RinariColors.borderOf(context)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                        BorderSide(color: RinariColors.borderOf(context)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? RinariColors.emerald
                          : RinariColors.brandPrimary,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Action Trigger Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isProcessing ? null : _triggerParse,
                  icon: _isProcessing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.auto_awesome, size: 18),
                  label: Text(_isProcessing
                      ? (l10n?.analyzing ?? 'Menganalisis...')
                      : (l10n?.processInput ?? 'Proses Masukan')),
                ),
              ),
              const SizedBox(height: 16),

              // Suggestion Example Chips
              Text(
                l10n?.inspirationExamples ?? 'CONTOH INSPIRASI CEPAT',
                style: RinariTypography.labelSmallOf(context)
                    .copyWith(letterSpacing: 0.8),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _exampleChips.map((chipText) {
                  return ActionChip(
                    label: Text(
                      chipText,
                      style: RinariTypography.bodyMediumOf(context).copyWith(
                        fontSize: 12,
                        color: RinariColors.textPrimaryOf(context),
                      ),
                    ),
                    backgroundColor: RinariColors.surfaceVariantOf(context),
                    side: BorderSide(
                        color: RinariColors.borderOf(context), width: 0.8),
                    onPressed: () {
                      _inputController.text = chipText;
                      _triggerParse();
                    },
                  );
                }).toList(),
              ),
            ] else ...[
              // PREVIEW STATE (Parsed Items List)
              Text(
                l10n?.originalText(_inputController.text) ??
                    'Teks Asli: "${_inputController.text}"',
                style: RinariTypography.bodyMediumOf(context)
                    .copyWith(fontStyle: FontStyle.italic),
              ),
              const SizedBox(height: 12),

              if (_parsedResults.isEmpty)
                Container(
                  key: const ValueKey('qc_empty_after_remove'),
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: RinariColors.surfaceVariantOf(context),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: RinariColors.borderOf(context)),
                  ),
                  child: Text(
                    'Semua item telah dihapus. Tekan "Ketik Ulang" untuk mencatat transaksi lain.',
                    style: RinariTypography.bodyMediumOf(context)
                        .copyWith(fontSize: 13),
                  ),
                ),

              ..._parsedResults.asMap().entries.map((entry) {
                final index = entry.key;
                final item = entry.value;
                return _buildParsedItemCard(index, item);
              }),

              const SizedBox(height: 12),

              if (!widget.state.hasDefaultWallet &&
                  _parsedResults.any((p) => !p.isNote)) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: RinariColors.expense.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: RinariColors.expense.withOpacity(0.25)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.account_balance_wallet_outlined,
                          size: 20, color: RinariColors.expense),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n?.noActiveWalletWarning ??
                              'Belum ada dompet aktif. Tambahkan dompet di menu Sumber Dana sebelum mencatat transaksi finansial.',
                          style: RinariTypography.bodyMediumOf(context)
                              .copyWith(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Action Buttons Row: Simpan / Edit Ulang
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _isParsed = false;
                          _confirmedDateItemIds.clear();
                          _confirmedNegationItemIds.clear();
                          _expandedNegationConfirmItemIds.clear();
                        });
                      },
                      child: Text(l10n?.rewriteInput ?? 'Ketik Ulang'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: (_isSaving ||
                              _parsedResults.isEmpty ||
                              (!widget.state.hasDefaultWallet &&
                                  _parsedResults.any((p) => !p.isNote)))
                          ? null
                          : _saveAll,
                      child: Text(
                        _parsedResults.length > 1
                            ? (l10n?.saveMultipleNotes(_parsedResults.length) ??
                                'Simpan ${_parsedResults.length} Catatan')
                            : (l10n?.saveNote ?? 'Simpan Catatan'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  void _updateParsedItemType(
      int index, ParsedItem item, TransactionType newType) {
    final nextIsDebtRepayment =
        newType == TransactionType.income && item.isDebtRepayment;
    final nextCategoryId = QuickCaptureParser.reclassifyCategoryForType(
      item.rawSegment,
      newType,
      isDebtRepayment: nextIsDebtRepayment,
    );
    setState(() {
      _parsedResults[index] = item.copyWith(
        type: newType,
        categoryId: nextCategoryId,
        isAmbiguous: false,
        hasDirectionConflict: false,
        clearAmbiguityReason: true,
        isDebtRepayment: nextIsDebtRepayment,
        confidence: item.confidence < ParsedItem.confidenceConfirmationThreshold
            ? 0.90
            : item.confidence,
      );
    });
  }

  void _selectAmountCandidate(
    int index,
    int candidateIdx,
    ParsedItem item,
    AmountCandidate candidate,
  ) {
    final frac = _evaluateNumericFraction(candidate.amount);
    final String? validationMsg =
        !candidate.amount.isFinite || candidate.amount <= 0
            ? 'Nominal transaksi harus lebih besar dari 0.'
            : frac.errorMessage;
    final String? nextCurrency =
        candidate.currencyCode ?? item.detectedCurrency;
    final CurrencySource nextCurrencySource = candidate.currencyCode != null
        ? candidate.currencySource
        : item.currencySource;

    final updatedItem = item.copyWith(
      amount: candidate.amount,
      detectedCurrency: nextCurrency,
      clearDetectedCurrency: nextCurrency == null,
      currencySource: nextCurrencySource,
      isAmountAmbiguous: true,
      hasUnsupportedFraction: frac.hasUnsupportedFraction,
      fractionalPart: frac.fractionalPart,
      clearFractionalPart: !frac.hasUnsupportedFraction,
      validationError: validationMsg,
      clearValidationError: validationMsg == null,
    );

    final walletResolution = _resolveWalletSelectionForItem(updatedItem);
    final String? targetCurrency =
        walletResolution.targetCurrency?.toUpperCase();
    final String? prevWalletId =
        index < _selectedWalletIds.length ? _selectedWalletIds[index] : null;
    final prevWallet = prevWalletId == null
        ? null
        : widget.state.activeWallets
            .where((w) => w.id == prevWalletId && !w.isPendingReconciliation)
            .firstOrNull;
    final bool prevCompatible = prevWallet != null &&
        targetCurrency != null &&
        prevWallet.currency.toUpperCase() == targetCurrency;
    final String? nextWalletId =
        prevCompatible ? prevWalletId : walletResolution.autoSelectedId;

    setState(() {
      _parsedResults[index] = updatedItem;
      while (_selectedCandidateIndices.length <= index) {
        _selectedCandidateIndices.add(null);
      }
      _selectedCandidateIndices[index] = candidateIdx;
      while (_amountConfirmed.length <= index) {
        _amountConfirmed.add(false);
      }
      // Selecting a candidate never implicitly confirms; prior confirmation is invalidated.
      _amountConfirmed[index] = false;
      while (_manuallyEditedAmounts.length <= index) {
        _manuallyEditedAmounts.add(false);
      }
      _manuallyEditedAmounts[index] = false;
      while (_selectedWalletIds.length <= index) {
        _selectedWalletIds.add(null);
      }
      _selectedWalletIds[index] = nextWalletId;
      while (_amountEditErrors.length <= index) {
        _amountEditErrors.add(null);
      }
      _amountEditErrors[index] = null;
    });
  }

  void _confirmSelectedCandidate(int index, ParsedItem item) {
    if (item.candidateAmounts.isNotEmpty &&
        (index >= _selectedCandidateIndices.length ||
            _selectedCandidateIndices[index] == null)) {
      return;
    }
    final frac = _evaluateNumericFraction(item.amount);
    if (!item.amount.isFinite ||
        item.amount <= 0 ||
        frac.hasUnsupportedFraction ||
        item.hasPercentageDiscount) {
      return;
    }
    setState(() {
      _parsedResults[index] = item.copyWith(
        isAmountAmbiguous: false,
        hasUnsupportedFraction: false,
        hasPercentageDiscount: false,
        clearAmountAmbiguityReason: true,
        clearValidationError: true,
        clearFractionalPart: true,
      );
      while (_amountConfirmed.length <= index) {
        _amountConfirmed.add(false);
      }
      _amountConfirmed[index] = true;
      while (_amountEditErrors.length <= index) {
        _amountEditErrors.add(null);
      }
      _amountEditErrors[index] = null;
    });
  }

  void _applyManualAmount(int index, ParsedItem item) {
    final controller = index < _amountEditControllers.length
        ? _amountEditControllers[index]
        : null;
    final rawInput = controller?.text ?? '';
    final parsed = _parseStrictIntegerAmountInput(rawInput);

    if (!parsed.isValid || parsed.value == null) {
      setState(() {
        while (_amountEditErrors.length <= index) {
          _amountEditErrors.add(null);
        }
        _amountEditErrors[index] = parsed.error;
      });
      return;
    }

    final updatedItem = item.copyWith(
      amount: parsed.value!,
      isAmountAmbiguous: false,
      hasUnsupportedFraction: false,
      hasPercentageDiscount: false,
      clearAmountAmbiguityReason: true,
      clearValidationError: true,
      clearFractionalPart: true,
    );

    setState(() {
      _parsedResults[index] = updatedItem;
      while (_selectedCandidateIndices.length <= index) {
        _selectedCandidateIndices.add(null);
      }
      _selectedCandidateIndices[index] = null;
      while (_amountConfirmed.length <= index) {
        _amountConfirmed.add(false);
      }
      _amountConfirmed[index] = true;
      while (_manuallyEditedAmounts.length <= index) {
        _manuallyEditedAmounts.add(false);
      }
      _manuallyEditedAmounts[index] = true;
      while (_showManualAmountEditor.length <= index) {
        _showManualAmountEditor.add(false);
      }
      _showManualAmountEditor[index] = false;
      while (_amountEditErrors.length <= index) {
        _amountEditErrors.add(null);
      }
      _amountEditErrors[index] = null;
    });
  }

  Future<void> _pickItemDate(int index, int itemUiId, ParsedItem item) async {
    final DateTime baseNow = _parseReferenceNow ?? DateTime.now();
    final int offsetMin = (item.referenceTimezoneOffsetMinutes ??
            _parseReferenceOffsetMinutes ??
            baseNow.timeZoneOffset.inMinutes)
        .clamp(-720, 840);
    final DateTime refWall =
        RelativeDateResolver.toReferenceWallClock(baseNow, offsetMin);
    final DateTime refDay = DateTime(refWall.year, refWall.month, refWall.day);

    final DateTime? sourceInstant = item.resolvedDate ?? item.suggestedDate;
    final DateTime initialCal = sourceInstant != null
        ? RelativeDateResolver.toReferenceWallClock(sourceInstant, offsetMin)
        : refWall;
    DateTime initialDate =
        DateTime(initialCal.year, initialCal.month, initialCal.day);
    final DateTime minDate = DateTime(2024, 1, 1);
    final DateTime maxDate = DateTime(2049, 12, 31);
    if (initialDate.isBefore(minDate)) initialDate = minDate;
    if (initialDate.isAfter(maxDate)) initialDate = maxDate;

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: minDate,
      lastDate: maxDate,
    );
    if (picked == null || !mounted || index >= _parsedResults.length) return;

    final DateTime pickedDay = DateTime(picked.year, picked.month, picked.day);
    final bool pickedIsFuture = pickedDay.isAfter(refDay);
    final DateTime anchored = RelativeDateResolver.anchorPickedDate(
      pickedDate: pickedDay,
      offsetMinutes: offsetMin,
    );

    setState(() {
      _parsedResults[index] = item.copyWith(
        resolvedDate: anchored,
        dateSource: DateSource.userConfirmed,
        datePrecision: DatePrecision.dateOnly,
        hasDateAmbiguity: false,
        clearDateAmbiguityReason: true,
        isFutureDate: pickedIsFuture,
        clearSuggestedDate: true,
      );
      if (pickedIsFuture) {
        _confirmedDateItemIds.remove(itemUiId);
      } else {
        _confirmedDateItemIds.add(itemUiId);
      }
    });
  }

  void _confirmFutureDate(int index, int itemUiId, ParsedItem item) {
    if (item.resolvedDate == null || item.hasDateAmbiguity) return;
    setState(() {
      _confirmedDateItemIds.add(itemUiId);
      _parsedResults[index] = item.copyWith(
        dateSource: DateSource.userConfirmed,
      );
    });
  }

  void _removeParsedItemAt(int index) {
    setState(() {
      _parsedResults.removeAt(index);
      if (index < _itemUiIds.length) {
        final int removedId = _itemUiIds.removeAt(index);
        _confirmedDateItemIds.remove(removedId);
        _confirmedNegationItemIds.remove(removedId);
        _expandedNegationConfirmItemIds.remove(removedId);
      }
      if (index < _selectedWalletIds.length) {
        _selectedWalletIds.removeAt(index);
      }
      if (index < _selectedCandidateIndices.length) {
        _selectedCandidateIndices.removeAt(index);
      }
      if (index < _amountConfirmed.length) {
        _amountConfirmed.removeAt(index);
      }
      if (index < _manuallyEditedAmounts.length) {
        _manuallyEditedAmounts.removeAt(index);
      }
      if (index < _showManualAmountEditor.length) {
        _showManualAmountEditor.removeAt(index);
      }
      if (index < _amountEditControllers.length) {
        _amountEditControllers.removeAt(index).dispose();
      }
      if (index < _amountEditErrors.length) {
        _amountEditErrors.removeAt(index);
      }
    });
  }

  Widget _buildAmountConfirmationBanner(
    int index,
    ParsedItem item,
    String previewCurrency,
    bool isDark,
  ) {
    final bool hasDiscountPair = _hasUnresolvedDiscountPair(item);
    final bool isManuallyCorrected =
        index < _manuallyEditedAmounts.length && _manuallyEditedAmounts[index];
    final double? computedNet =
        hasDiscountPair ? (item.grossAmount! - item.discountAmount!) : null;
    final bool hasNonPositiveNet =
        !isManuallyCorrected && computedNet != null && computedNet <= 0;
    final bool isConfirmed = _isItemAmountConfirmed(index, item);
    final int? selectedCandIdx = index < _selectedCandidateIndices.length
        ? _selectedCandidateIndices[index]
        : null;
    final bool showEditor = index < _showManualAmountEditor.length &&
        _showManualAmountEditor[index];
    final String? editError =
        index < _amountEditErrors.length ? _amountEditErrors[index] : null;
    final TextEditingController? editController =
        index < _amountEditControllers.length
            ? _amountEditControllers[index]
            : null;
    final bool canConfirmCandidate = item.candidateAmounts.isNotEmpty &&
        selectedCandIdx != null &&
        item.amount.isFinite &&
        item.amount > 0 &&
        !item.hasUnsupportedFraction &&
        !item.hasPercentageDiscount;

    final Color bannerBorderColor = isConfirmed
        ? RinariColors.income.withOpacity(0.4)
        : (item.hasUnsupportedFraction || hasNonPositiveNet
            ? RinariColors.expense.withOpacity(0.4)
            : RinariColors.warning.withOpacity(0.45));
    final Color bannerBgColor = isConfirmed
        ? (isDark
            ? RinariColors.income.withOpacity(0.12)
            : RinariColors.incomeLight)
        : (item.hasUnsupportedFraction || hasNonPositiveNet
            ? (isDark
                ? RinariColors.expense.withOpacity(0.14)
                : RinariColors.expenseLight)
            : (isDark
                ? RinariColors.warning.withOpacity(0.12)
                : const Color(0xFFFFF8E1)));

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: bannerBgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: bannerBorderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isConfirmed
                    ? Icons.check_circle_outline
                    : (item.hasUnsupportedFraction || hasNonPositiveNet
                        ? Icons.warning_amber_rounded
                        : Icons.tune_rounded),
                size: 16,
                color: isConfirmed
                    ? RinariColors.income
                    : (item.hasUnsupportedFraction || hasNonPositiveNet
                        ? RinariColors.expense
                        : RinariColors.warning),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  isConfirmed
                      ? 'Nominal Terkonfirmasi'
                      : (item.validationError ??
                          item.amountAmbiguityReason ??
                          'Perlu Konfirmasi Nominal'),
                  style: RinariTypography.labelSmallOf(context).copyWith(
                    color: isConfirmed
                        ? RinariColors.income
                        : (item.hasUnsupportedFraction || hasNonPositiveNet
                            ? RinariColors.expense
                            : RinariColors.textPrimaryOf(context)),
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          if (hasDiscountPair && !isManuallyCorrected) ...[
            const SizedBox(height: 6),
            Text(
              'Bruto: ${CurrencyFormatter.format(item.grossAmount!, currency: previewCurrency)} • '
              'Diskon: ${CurrencyFormatter.format(item.discountAmount!, currency: previewCurrency)}',
              style: RinariTypography.bodyMediumOf(context).copyWith(
                fontSize: 11,
                color: RinariColors.textSecondaryOf(context),
              ),
            ),
            Text(
              'Rumus diskon: ${CurrencyFormatter.format(item.grossAmount!, currency: previewCurrency)} - '
              '${CurrencyFormatter.format(item.discountAmount!, currency: previewCurrency)} = '
              '${computedNet! >= 0 ? CurrencyFormatter.format(computedNet, currency: previewCurrency) : '-${CurrencyFormatter.format(computedNet.abs(), currency: previewCurrency)}'}',
              style: RinariTypography.labelSmallOf(context).copyWith(
                fontSize: 11,
                color: hasNonPositiveNet
                    ? RinariColors.expense
                    : RinariColors.textPrimaryOf(context),
              ),
            ),
          ] else if (hasDiscountPair && isManuallyCorrected) ...[
            const SizedBox(height: 6),
            Text(
              'Nominal disesuaikan manual menjadi ${CurrencyFormatter.format(item.amount, currency: previewCurrency)} (menggantikan referensi diskon sebelumnya).',
              style: RinariTypography.bodyMediumOf(context).copyWith(
                fontSize: 11,
                color: RinariColors.textSecondaryOf(context),
              ),
            ),
          ],
          if (item.hasPercentageDiscount) ...[
            const SizedBox(height: 6),
            Text(
              item.grossAmount != null
                  ? 'Diskon persentase (%) terdeteksi pada bruto ${CurrencyFormatter.format(item.grossAmount!, currency: previewCurrency)}. '
                      'Potongan % tidak dihitung otomatis; masukkan nominal akhir bulat.'
                  : 'Diskon persentase (%) terdeteksi dan tidak dihitung otomatis. Masukkan nominal akhir bulat.',
              style: RinariTypography.bodyMediumOf(context).copyWith(
                fontSize: 11,
                color: RinariColors.expense,
              ),
            ),
          ],
          if (item.candidateAmounts.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: item.candidateAmounts.asMap().entries.map((entry) {
                final candIdx = entry.key;
                final cand = entry.value;
                final candCurr = cand.currencyCode ?? previewCurrency;
                final formattedAmount = CurrencyFormatter.format(
                  cand.amount,
                  currency: candCurr,
                  decimalDigits:
                      (cand.amount - cand.amount.roundToDouble()).abs() > 0.0001
                          ? 2
                          : null,
                );
                final labelText = cand.roleLabel != null
                    ? '${cand.roleLabel}: $formattedAmount'
                    : formattedAmount;
                final bool isSelected = selectedCandIdx == candIdx;
                return ChoiceChip(
                  label: Text(
                    labelText,
                    style: RinariTypography.labelSmallOf(context).copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? RinariColors.brandPrimary
                          : RinariColors.textPrimaryOf(context),
                    ),
                  ),
                  selected: isSelected,
                  onSelected: (_) =>
                      _selectAmountCandidate(index, candIdx, item, cand),
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (item.candidateAmounts.isNotEmpty && !isConfirmed)
                OutlinedButton.icon(
                  onPressed: canConfirmCandidate
                      ? () => _confirmSelectedCandidate(index, item)
                      : null,
                  icon: const Icon(Icons.check, size: 14),
                  label: const Text('Konfirmasi Nominal',
                      style: TextStyle(fontSize: 11)),
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: RinariColors.income,
                    side: BorderSide(
                      color: canConfirmCandidate
                          ? RinariColors.income
                          : RinariColors.borderOf(context),
                    ),
                  ),
                ),
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    while (_showManualAmountEditor.length <= index) {
                      _showManualAmountEditor.add(false);
                    }
                    _showManualAmountEditor[index] = !showEditor;
                    while (_amountEditErrors.length <= index) {
                      _amountEditErrors.add(null);
                    }
                    _amountEditErrors[index] = null;
                  });
                },
                icon: const Icon(Icons.edit_outlined, size: 14),
                label: Text(
                  showEditor ? 'Tutup Edit Manual' : 'Edit Nominal',
                  style: const TextStyle(fontSize: 11),
                ),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                ),
              ),
            ],
          ),
          if (showEditor && editController != null) ...[
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    key: ValueKey('qc_manual_amount_input_$index'),
                    controller: editController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      isDense: true,
                      labelText: 'Nominal bulat ($previewCurrency)',
                      hintText: 'Contoh: 150000',
                      errorText: editError,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  key: ValueKey('qc_apply_manual_amount_$index'),
                  onPressed: () => _applyManualAmount(index, item),
                  style: ElevatedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                  ),
                  child: const Text('Terapkan', style: TextStyle(fontSize: 11)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  static String _negationHeadline(NegationKind kind) {
    switch (kind) {
      case NegationKind.cancelledAction:
        return 'Transaksi ini terdeteksi dibatalkan';
      case NegationKind.notYetOccurred:
        return 'Transaksi ini mungkin belum terjadi';
      case NegationKind.actorDenial:
        return 'Transaksi ini mungkin bukan milik Anda';
      case NegationKind.none:
        return 'Transaksi ini mungkin belum terjadi';
    }
  }

  static String _negationGuidance(ParsedItem item) {
    switch (item.negationKind) {
      case NegationKind.cancelledAction:
        return 'Kalimatmu untuk "${item.description}" menunjukkan transaksi dibatalkan. Periksa kembali sebelum menyimpan.';
      case NegationKind.notYetOccurred:
        return 'Kalimatmu untuk "${item.description}" menunjukkan transaksi dibatalkan atau belum dilakukan. Periksa kembali sebelum menyimpan.';
      case NegationKind.actorDenial:
        return 'Kalimatmu untuk "${item.description}" menyangkal Anda sebagai pelaku transaksi. Periksa kembali sebelum menyimpan.';
      case NegationKind.none:
        return 'Kalimatmu untuk "${item.description}" menunjukkan transaksi dibatalkan atau belum dilakukan. Periksa kembali sebelum menyimpan.';
    }
  }

  Widget _buildNegationWarningCard({
    required int index,
    required int itemUiId,
    required ParsedItem item,
    required bool isDark,
    required bool isConfirmedByUser,
  }) {
    if (isConfirmedByUser) {
      return Container(
        key: ValueKey('qc_negation_confirmed_badge_$itemUiId'),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: isDark
              ? RinariColors.income.withValues(alpha: 0.14)
              : RinariColors.incomeLight,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: RinariColors.income.withValues(alpha: 0.45),
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.verified_outlined,
                size: 16, color: RinariColors.income),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Konfirmasi negasi disetujui untuk "${item.description}". Sinyal awal tetap tercatat sebelum disimpan.',
                style: RinariTypography.labelSmallOf(context).copyWith(
                  color: RinariColors.income,
                  fontSize: 11,
                ),
              ),
            ),
            TextButton(
              key: ValueKey('qc_negation_delete_$itemUiId'),
              onPressed: () => _removeParsedItemAt(index),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                foregroundColor: RinariColors.expense,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Hapus Item Batal',
                  style: TextStyle(fontSize: 11)),
            ),
          ],
        ),
      );
    }

    final bool isStep2Expanded =
        _expandedNegationConfirmItemIds.contains(itemUiId);

    return Container(
      key: ValueKey('qc_negation_warning_card_$itemUiId'),
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isDark
            ? RinariColors.warning.withValues(alpha: 0.15)
            : const Color(0xFFFFF4E5),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: RinariColors.warning.withValues(alpha: 0.7),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.warning_amber_rounded,
                  size: 18, color: RinariColors.warning),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _negationHeadline(item.negationKind),
                      style: RinariTypography.labelSmallOf(context).copyWith(
                        color: RinariColors.expense,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _negationGuidance(item),
                      style: RinariTypography.bodyMediumOf(context).copyWith(
                        fontSize: 11,
                        color: RinariColors.textPrimaryOf(context),
                      ),
                    ),
                    if (item.negationReason != null &&
                        item.negationReason!.trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        item.negationReason!,
                        style: RinariTypography.labelSmallOf(context).copyWith(
                          fontSize: 10,
                          color: RinariColors.textSecondaryOf(context),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (!isStep2Expanded)
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                OutlinedButton.icon(
                  key: ValueKey('qc_negation_delete_$itemUiId'),
                  onPressed: () => _removeParsedItemAt(index),
                  icon: const Icon(Icons.delete_outline, size: 14),
                  label: const Text('Hapus Item Batal',
                      style: TextStyle(fontSize: 11)),
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: RinariColors.expense,
                    side: const BorderSide(color: RinariColors.expense),
                  ),
                ),
                OutlinedButton.icon(
                  key: ValueKey('qc_negation_keep_$itemUiId'),
                  onPressed: () {
                    setState(() {
                      _expandedNegationConfirmItemIds.add(itemUiId);
                    });
                  },
                  icon: const Icon(Icons.check_circle_outline, size: 14),
                  label: const Text('Tetap Simpan',
                      style: TextStyle(fontSize: 11)),
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: RinariColors.textPrimaryOf(context),
                  ),
                ),
              ],
            )
          else
            Container(
              key: ValueKey('qc_negation_consequence_$itemUiId'),
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isDark
                    ? RinariColors.expense.withValues(alpha: 0.14)
                    : RinariColors.expenseLight,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: RinariColors.expense.withValues(alpha: 0.4),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Konsekuensi: Item "${item.description}" akan tetap diproses sebagai transaksi dan memengaruhi saldo dompet meskipun sebelumnya terdeteksi dibatalkan atau belum terjadi.',
                    style: RinariTypography.labelSmallOf(context).copyWith(
                      color: RinariColors.expense,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      OutlinedButton(
                        key: ValueKey('qc_negation_cancel_confirm_$itemUiId'),
                        onPressed: () {
                          setState(() {
                            _expandedNegationConfirmItemIds.remove(itemUiId);
                          });
                        },
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        child:
                            const Text('Batal', style: TextStyle(fontSize: 11)),
                      ),
                      ElevatedButton.icon(
                        key: ValueKey('qc_negation_confirm_final_$itemUiId'),
                        onPressed: () {
                          setState(() {
                            _confirmedNegationItemIds.add(itemUiId);
                            _expandedNegationConfirmItemIds.remove(itemUiId);
                          });
                        },
                        icon: const Icon(Icons.verified_user_outlined, size: 14),
                        label: const Text('Ya, Tetap Simpan',
                            style: TextStyle(fontSize: 11)),
                        style: ElevatedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          backgroundColor: RinariColors.expense,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildParsedItemCard(int index, ParsedItem item) {
    final int itemUiId = index < _itemUiIds.length ? _itemUiIds[index] : index;
    final category = CategoryItem.getById(item.categoryId);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final walletResolution = _resolveWalletSelectionForItem(item);
    final selectedWalletId = index < _selectedWalletIds.length
        ? _selectedWalletIds[index]
        : walletResolution.autoSelectedId;
    final selectedWallet = selectedWalletId != null
        ? widget.state.activeWallets
            .where(
                (w) => w.id == selectedWalletId && !w.isPendingReconciliation)
            .firstOrNull
        : null;
    final String? effectivePreviewCurrency = item.detectedCurrency ??
        selectedWallet?.currency ??
        (item.hasCurrencyAmbiguity
            ? null
            : (widget.state.activeCurrencies.length == 1
                ? widget.state.activeCurrencies.first
                : widget.state.currencyCode));
    final previewCurrency = effectivePreviewCurrency ?? '¥ / CN¥';
    final bool needsDirectionConfirm = item.requiresDirectionConfirmation;
    final bool needsNegationConfirm = _needsNegationConfirmation(itemUiId, item);
    final bool isNegationConfirmedByUser =
        item.requiresNegationConfirmation &&
            _confirmedNegationItemIds.contains(itemUiId);
    final bool needsDateConfirm = _needsDateConfirmation(itemUiId, item);
    final bool isDateConfirmedByUser = _confirmedDateItemIds.contains(itemUiId);
    final int? displayTzOffset =
        item.referenceTimezoneOffsetMinutes ?? _parseReferenceOffsetMinutes;
    final String dateLabel = item.resolvedDate != null
        ? CurrencyFormatter.formatShortDate(
            item.resolvedDate!,
            pattern: widget.state.dateFormat,
            locale: widget.state.currentLocale.languageCode,
            timezoneOffsetMinutes: displayTzOffset,
          )
        : 'Pilih Tanggal';
    final bool needsAmountConfirm = !item.isNote &&
        (item.requiresAmountConfirmation ||
            item.isAmountAmbiguous ||
            item.hasUnsupportedFraction ||
            item.hasPercentageDiscount ||
            (_hasUnresolvedDiscountPair(item) &&
                !_isItemAmountConfirmed(index, item)) ||
            !_isItemAmountConfirmed(index, item));
    final bool showAmountGateBanner = !item.isNote &&
        (needsAmountConfirm ||
            item.candidateAmounts.isNotEmpty ||
            _hasUnresolvedDiscountPair(item));
    final typeDescription = needsDirectionConfirm
        ? 'Perlu Konfirmasi Arah • Keyakinan ${(item.confidence * 100).round()}%'
        : (item.isDebtRepayment
            ? 'Pelunasan Piutang • Pemasukan'
            : '${category.name} • ${item.type == TransactionType.expense ? "Pengeluaran" : "Pemasukan"}');
    final methodTag = item.hasPaymentMethodConflict
        ? ' • Konflik Metode Pembayaran'
        : (item.paymentMethod != null
            ? ' • ${_paymentMethodLabel(item.paymentMethod!)}'
            : '');
    final l10n = AppLocalizations.of(context);

    return Container(
      key: ValueKey('qc_item_card_$itemUiId'),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: item.isNote
            ? RinariColors.surfaceParchmentOf(context)
            : RinariColors.surfaceVariantOf(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: (needsDirectionConfirm ||
                  needsNegationConfirm ||
                  needsAmountConfirm ||
                  needsDateConfirm ||
                  (!item.isNote && selectedWallet == null))
              ? RinariColors.expense
              : RinariColors.borderOf(context),
          width: (needsDirectionConfirm ||
                  needsNegationConfirm ||
                  needsAmountConfirm ||
                  needsDateConfirm ||
                  (!item.isNote && selectedWallet == null))
              ? 1.5
              : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (item.requiresNegationConfirmation)
            _buildNegationWarningCard(
              index: index,
              itemUiId: itemUiId,
              item: item,
              isDark: isDark,
              isConfirmedByUser: isNegationConfirmedByUser,
            ),

          // Confidence Gate & Ambiguous Input Confirmation Banner
          if (needsDirectionConfirm) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: isDark
                    ? RinariColors.expense.withOpacity(0.14)
                    : RinariColors.expenseLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.help_outline,
                          size: 16, color: RinariColors.expense),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          item.ambiguityReason ??
                              l10n?.ambiguousWarning ??
                              'Arah transaksi belum jelas. Pilih salah satu:',
                          style: RinariTypography.labelSmallOf(context)
                              .copyWith(color: RinariColors.expense),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    alignment: WrapAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: () => _updateParsedItemType(
                            index, item, TransactionType.expense),
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          side: const BorderSide(color: RinariColors.expense),
                          foregroundColor: RinariColors.expense,
                        ),
                        child: Text(l10n?.expense ?? 'Pengeluaran',
                            style: const TextStyle(fontSize: 11)),
                      ),
                      OutlinedButton(
                        onPressed: () => _updateParsedItemType(
                            index, item, TransactionType.income),
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          side: const BorderSide(color: RinariColors.income),
                          foregroundColor: RinariColors.income,
                        ),
                        child: Text(l10n?.income ?? 'Pemasukan',
                            style: const TextStyle(fontSize: 11)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],

          Row(
            children: [
              // Icon Badge
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: item.isNote
                      ? (isDark
                          ? RinariColors.note.withOpacity(0.2)
                          : RinariColors.noteLight)
                      : (item.type == TransactionType.expense
                          ? (isDark
                              ? RinariColors.expense.withOpacity(0.2)
                              : RinariColors.expenseLight)
                          : (isDark
                              ? RinariColors.income.withOpacity(0.2)
                              : RinariColors.incomeLight)),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  item.isNote ? Icons.edit_note : category.icon,
                  size: 18,
                  color: item.isNote
                      ? RinariColors.note
                      : (item.type == TransactionType.expense
                          ? RinariColors.expense
                          : RinariColors.income),
                ),
              ),
              const SizedBox(width: 10),

              // Description Title & Type
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.description,
                      textDirection:
                          MultilingualNormalizer.containsRtl(item.description)
                              ? TextDirection.rtl
                              : null,
                      style: RinariTypography.titleMediumOf(context)
                          .copyWith(fontSize: 15),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      item.isNote
                          ? 'Financial Note'
                          : '$typeDescription$methodTag',
                      style: RinariTypography.bodyMediumOf(context)
                          .copyWith(fontSize: 12),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // Amount or Note Tag
              if (!item.isNote)
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    item.amount.isFinite
                        ? (effectivePreviewCurrency == null
                            ? '¥ / CN¥ ${item.amount < 0 ? '-' : ''}${item.amount.abs() == item.amount.abs().roundToDouble() ? item.amount.abs().toInt() : item.amount.abs()}'
                            : (item.amount < 0
                                ? '-${CurrencyFormatter.format(item.amount.abs(), currency: effectivePreviewCurrency, decimalDigits: item.hasUnsupportedFraction ? 2 : null)}'
                                : CurrencyFormatter.format(
                                    item.amount,
                                    currency: effectivePreviewCurrency,
                                    decimalDigits:
                                        item.hasUnsupportedFraction ? 2 : null,
                                  )))
                        : '0',
                    style: RinariTypography.financialAmount.copyWith(
                      color: item.type == TransactionType.expense
                          ? RinariColors.expense
                          : RinariColors.income,
                    ),
                  ),
                ),

              // Delete parsed item if multi
              if (_parsedResults.length > 1)
                IconButton(
                  key: ValueKey('qc_remove_item_$itemUiId'),
                  icon: Icon(Icons.close,
                      size: 16, color: RinariColors.textSecondaryOf(context)),
                  onPressed: () => _removeParsedItemAt(index),
                ),
            ],
          ),

          // Per-item wallet matching status & selector
          if (!item.isNote) ...[
            const SizedBox(height: 8),
            if (walletResolution.eligibleWallets.isEmpty)
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: isDark
                      ? RinariColors.expense.withOpacity(0.14)
                      : RinariColors.expenseLight,
                  borderRadius: BorderRadius.circular(8),
                  border:
                      Border.all(color: RinariColors.expense.withOpacity(0.35)),
                ),
                child: Text(
                  walletResolution.warningMessage ??
                      'Dompet dengan mata uang yang sesuai tidak tersedia.',
                  style: RinariTypography.labelSmallOf(context).copyWith(
                    color: RinariColors.expense,
                    fontSize: 11,
                  ),
                ),
              )
            else ...[
              if (walletResolution.warningMessage != null &&
                  selectedWallet == null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    walletResolution.warningMessage!,
                    style: RinariTypography.labelSmallOf(context).copyWith(
                      color: RinariColors.warning,
                      fontSize: 11,
                    ),
                  ),
                ),
              DropdownButtonFormField<String>(
                key: ValueKey('qc_wallet_dropdown_$itemUiId'),
                value: walletResolution.eligibleWallets
                        .any((w) => w.id == selectedWalletId)
                    ? selectedWalletId
                    : null,
                isExpanded: true,
                isDense: true,
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  labelText:
                      'Dompet (${walletResolution.targetCurrency ?? "Pilih Mata Uang"})',
                  labelStyle: RinariTypography.labelSmallOf(context),
                ),
                hint: Text(
                  'Pilih dompet (${walletResolution.targetCurrency ?? "Mata uang sesuai"})',
                  overflow: TextOverflow.ellipsis,
                  style: RinariTypography.bodyMediumOf(context)
                      .copyWith(fontSize: 12),
                ),
                items: walletResolution.eligibleWallets.map((w) {
                  return DropdownMenuItem<String>(
                    value: w.id,
                    child: Text(
                      '${w.name} (${w.currency} • ${w.typeLabel})',
                      overflow: TextOverflow.ellipsis,
                      style: RinariTypography.bodyMediumOf(context).copyWith(
                        fontSize: 12,
                        color: RinariColors.textPrimaryOf(context),
                      ),
                    ),
                  );
                }).toList(),
                onChanged: (val) {
                  setState(() {
                    while (_selectedWalletIds.length <= index) {
                      _selectedWalletIds.add(null);
                    }
                    _selectedWalletIds[index] = val;
                  });
                },
              ),
            ],
            if (!needsDirectionConfirm) ...[
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () {
                    final nextType = item.type == TransactionType.expense
                        ? TransactionType.income
                        : TransactionType.expense;
                    _updateParsedItemType(index, item, nextType);
                  },
                  icon: const Icon(Icons.swap_horiz, size: 14),
                  label: Text(
                    item.type == TransactionType.expense
                        ? 'Ubah ke ${l10n?.income ?? 'Pemasukan'}'
                        : 'Ubah ke ${l10n?.expense ?? 'Pengeluaran'}',
                    style: const TextStyle(fontSize: 11),
                  ),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ),
            ],
          ],

          if (showAmountGateBanner)
            _buildAmountConfirmationBanner(
                index, item, previewCurrency, isDark),

          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              InkWell(
                key: ValueKey('qc_date_chip_$itemUiId'),
                onTap: () => _pickItemDate(index, itemUiId, item),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: needsDateConfirm
                        ? (isDark
                            ? RinariColors.warning.withOpacity(0.16)
                            : const Color(0xFFFFF8E1))
                        : RinariColors.surfaceOf(context),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: needsDateConfirm
                          ? RinariColors.warning
                          : RinariColors.borderOf(context),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 13,
                        color: needsDateConfirm
                            ? RinariColors.warning
                            : RinariColors.textSecondaryOf(context),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        dateLabel,
                        style: RinariTypography.labelSmallOf(context).copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: needsDateConfirm
                              ? RinariColors.expense
                              : RinariColors.textPrimaryOf(context),
                        ),
                      ),
                      if (item.detectedDateExpression != null) ...[
                        const SizedBox(width: 4),
                        Text(
                          item.dateSource == DateSource.inheritedFromClause
                              ? '(warisan: ${item.detectedDateExpression})'
                              : '(${item.detectedDateExpression})',
                          style: RinariTypography.labelSmallOf(context)
                              .copyWith(fontSize: 10),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (item.isFutureDate && !item.hasDateAmbiguity && isDateConfirmedByUser)
                Text(
                  'Tanggal masa depan dikonfirmasi',
                  style: RinariTypography.labelSmallOf(context).copyWith(
                    color: RinariColors.income,
                    fontSize: 11,
                  ),
                ),
            ],
          ),

          if (needsDateConfirm)
            Container(
              key: ValueKey('qc_date_gate_banner_$itemUiId'),
              width: double.infinity,
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isDark
                    ? RinariColors.warning.withOpacity(0.14)
                    : const Color(0xFFFFF8E1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: RinariColors.warning.withOpacity(0.5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.dateAmbiguityReason ??
                        (item.isFutureDate
                            ? 'Tanggal transaksi berada di masa depan ($dateLabel). Konfirmasi atau ubah tanggal sebelum menyimpan.'
                            : 'Tanggal transaksi perlu dipilih secara manual.'),
                    style: RinariTypography.labelSmallOf(context).copyWith(
                      color: RinariColors.expense,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      OutlinedButton.icon(
                        key: ValueKey('qc_pick_date_$itemUiId'),
                        onPressed: () => _pickItemDate(index, itemUiId, item),
                        icon: const Icon(Icons.edit_calendar_outlined, size: 14),
                        label: const Text('Pilih Tanggal',
                            style: TextStyle(fontSize: 11)),
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                      if (item.resolvedDate != null &&
                          item.isFutureDate &&
                          !item.hasDateAmbiguity)
                        OutlinedButton.icon(
                          key: ValueKey('qc_confirm_date_$itemUiId'),
                          onPressed: () =>
                              _confirmFutureDate(index, itemUiId, item),
                          icon: const Icon(Icons.check, size: 14),
                          label: const Text('Konfirmasi Tanggal',
                              style: TextStyle(fontSize: 11)),
                          style: OutlinedButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            foregroundColor: RinariColors.income,
                            side: const BorderSide(color: RinariColors.income),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
