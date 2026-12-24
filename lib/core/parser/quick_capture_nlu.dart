import '../models/category_item.dart';

enum NegationKind {
  none,
  cancelledAction,
  notYetOccurred,
  actorDenial,
}

/// Hasil analisis arah semantik oleh Local NLU untuk satu segmen Quick Capture.
class NluDirectionResult {
  final TransactionType type;
  final bool isAmbiguous;
  final bool isDebtRepayment;
  final bool hasExplicitSignal;
  final bool hasDirectionConflict;
  final bool isSelfTransferAmbiguous;
  final String? ambiguityReason;
  final bool hasNegationSignal;
  final NegationKind negationKind;
  final String? negationReason;
  final bool hasThirdPartyActor;
  final String? thirdPartyReason;

  const NluDirectionResult({
    required this.type,
    required this.isAmbiguous,
    required this.isDebtRepayment,
    required this.hasExplicitSignal,
    this.hasDirectionConflict = false,
    this.isSelfTransferAmbiguous = false,
    this.ambiguityReason,
    this.hasNegationSignal = false,
    this.negationKind = NegationKind.none,
    this.negationReason,
    this.hasThirdPartyActor = false,
    this.thirdPartyReason,
  });
}

/// Modul Local NLU deterministik (Step 3.5.6.24 Phase A — P0):
/// - Pencocokan kata/frasa berbasis word boundary (bebas false positive substring).
/// - Pemahaman peran pelaku, aksi transfer/pemberian, dan penerima lintas bahasa.
/// - Peniadaan silent fallback Expense ketika arah transaksi tidak diketahui atau konflik.
class QuickCaptureNlu {
  static const String _firstPersonSelfPattern =
      r'(?:saya|sy|aku|ak|gue|gua|gw|ane|kami|kita|i|me|we|us)';

  static const String _possessiveSelfPattern =
      r'(?:saya|sy|aku|gue|gua|gw|ku|kami|kita|my|our)';

  static const String _thirdPartyRelationPattern =
      r'(?:mama|mamah|mami|ibu|bunda|nyokap|emak|mak|ayah|bapak|bokap|papa|papah|papi|ortu|orang\s+tua|suami|istri|bini|kakak|kaka|abang|bang|mas|mbak|adek|adik|om|tante|bibi|paman|nenek|kakek|saudara|sepupu|keponakan|teman|temen|kawan|sahabat|rekan|kolega|tetangga|bos|atasan|manager|klien|client|customer|pelanggan|pembeli|pacar|orang|mom|mother|mommy|dad|father|daddy|parent|parents|brother|sister|wife|husband|uncle|aunt|friend|colleague|coworker|boss|someone|somebody|he|she|they)';

  static const String _giveTransferVerbPattern =
      r'(?:kasih|ngasih|mengasih|beri|memberi|bagi|kirim|kirimin|kirimkan|mengirim|transfer|transferin|mentransfer|tf|trf|give|gave|gives|send|sent|transfer(?:red)?)';

  static const String _passiveReceiveVerbPattern =
      r'(?:dikasih|diberi|diberikan|dikirim(?:in|kan)?|ditransfer(?:in)?|dibayarin|dibelikan|dibeliin|diterima|didapat)';

  static final RegExp _terimaKasihMaskRegex = RegExp(
    r'(?:^|[^a-z0-9_])terima\s+kasih(?=$|[^a-z0-9_])',
    caseSensitive: false,
  );

  /// Membungkus pola kata/frasa Latin agar hanya cocok pada batas kata yang sah
  /// (mencegah "keluarga" cocok "keluar", "PayPal" cocok "pay", "repair" cocok "air", dll.).
  static RegExp latinTokenRegex(String alternationPattern) {
    return RegExp('(?:^|[^a-z0-9_])(?:$alternationPattern)(?=\$|[^a-z0-9_])');
  }

  /// Pencocokan token Arab dengan dukungan prefiks terikat umum (`و`, `ف`, `ل`, `ب`, `ك`)
  /// dan sandang definitif `ال` pada batas spasi/tanda baca.
  static RegExp arabicTokenRegex(String alternationPattern) {
    return RegExp(
      '(?:^|[\\s،.!؟؛\\-+()"\'])(?:و|ف|ل|ب|ك)?(?:ال)?(?:$alternationPattern)(?=\$|[\\s،.!؟؛\\-+()"\'])',
    );
  }

  static bool containsAnyLatinToken(String lowerText, List<String> tokens) {
    if (tokens.isEmpty) return false;
    return latinTokenRegex(tokens.join('|')).hasMatch(lowerText);
  }

  static bool containsAnyArabicToken(String normalizedText, List<String> tokens) {
    if (tokens.isEmpty) return false;
    return arabicTokenRegex(tokens.join('|')).hasMatch(normalizedText);
  }

  static bool containsAnyRawPattern(String normalizedText, List<String> cjkPatterns) {
    return cjkPatterns.any((kw) => normalizedText.contains(kw));
  }

  /// Menghapus ungkapan kesopanan "terima kasih" agar tidak memicu kata "terima" / "kasih".
  static String maskPolitePhrases(String lowerText) {
    return lowerText.replaceAll(_terimaKasihMaskRegex, ' ');
  }

  static final RegExp _relativeUnpaidModifierRegex = RegExp(
    r'(?:^|[^a-z0-9_])(?:yang|yg)\s+belum\s+(?:lunas|dibayar|bayar|selesai|tuntas)(?=$|[^a-z0-9_])',
    caseSensitive: false,
  );

  static final RegExp _methodContrastNegationRegex = RegExp(
    r'(?:^|[^a-z0-9_])bukan\s+(?:pakai\s+|pake\s+|via\s+|lewat\s+)?(?:cash|tunai|uang\s+tunai|gopay|ovo|dana|shopeepay|linkaja|qris|bank|rekening|bca|bri|bni|mandiri|bsi|seabank|jago|jenius|ewallet|e-wallet|transfer|tf|trf|debit|kredit|kartu(?:\s+kredit|\s+debit)?)(?=\s+(?:tapi|tetapi|melainkan|melainkan\s+pakai|pakai|via|lewat|,)|$|[^a-z0-9_])',
    caseSensitive: false,
  );

  static final RegExp _cancelledActionRegex = latinTokenRegex(
    r'batal|dibatalkan|batalkan|tidak\s+jadi|tak\s+jadi|gak\s+jadi|ga\s+jadi|nggak\s+jadi|nga\s+jadi|gajadi|urung|cancel(?:led|ed)?',
  );

  static final RegExp _notYetOccurredRegex = latinTokenRegex(
    r'belum\s+(?:sempat\s+|pernah\s+|mau\s+|bisa\s+|jadi\s+)?(?:beli|membeli|beliin|belikan|bayar|membayar|bayarin|bayarkan|menerima|terima|nerima|dapat|dapet|masuk|cair|transfer|tf|trf|kirim|kirimin|kasih|ngasih|beri|memberi|lunasin|lunasi|cicil|balikin|ngembaliin|mengembalikan|dibayar|diterima|dikasih|diberi|dibeli|ditransfer|dikirim)|not\s+yet\s+(?:paid|bought|received|sent|transferred)|haven\x27?t\s+(?:paid|bought|received)|didn\x27?t\s+(?:pay|buy|receive)',
  );

  static final RegExp _actorDenialRegex = latinTokenRegex(
    'bukan\\s+$_firstPersonSelfPattern(?:\\s+(?:yang|yg))?\\b|bukan\\s+(?:uang|duit|dana|saldo|milik|punya)\\s+$_firstPersonSelfPattern\\b',
  );

  static String maskNegatedPaymentMethodContrast(String lowerText) {
    if (!RegExp(r'\b(?:tapi|tetapi|melainkan)\b', caseSensitive: false)
        .hasMatch(lowerText)) {
      return lowerText;
    }
    return lowerText
        .replaceAll(_methodContrastNegationRegex, ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static bool containsUnclearActorOrTransfer(String maskedLowerText) {
    return latinTokenRegex(
      '$_thirdPartyRelationPattern|transfer|tf|trf|kasih|ngasih|beri|memberi|kirim|kirimin|bagi|uang|duit|dana',
    ).hasMatch(maskedLowerText);
  }

  static ({NegationKind kind, String reason})? _detectNegation(
      String maskedText) {
    final String probe = maskedText
        .replaceAll(_relativeUnpaidModifierRegex, ' ')
        .replaceAll(_methodContrastNegationRegex, ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (_cancelledActionRegex.hasMatch(probe)) {
      return (
        kind: NegationKind.cancelledAction,
        reason:
            'Transaksi terdeteksi dibatalkan ("batal/tidak jadi"). Hapus item atau konfirmasi bila tetap ingin dicatat.',
      );
    }
    if (_actorDenialRegex.hasMatch(probe)) {
      return (
        kind: NegationKind.actorDenial,
        reason:
            'Teks menyatakan pelaku atau sumber dana bukan Anda ("bukan saya"). Hapus item atau konfirmasi kepemilikan transaksi.',
      );
    }
    if (_notYetOccurredRegex.hasMatch(probe)) {
      return (
        kind: NegationKind.notYetOccurred,
        reason:
            'Transaksi terdeteksi belum terjadi ("belum ..."). Hapus item atau konfirmasi bila sudah terealisasi.',
      );
    }
    return null;
  }

  /// Klasifikasi arah transaksi untuk satu segmen teks yang sudah ternormalisasi.
  static NluDirectionResult classifyDirection({
    required String lowerText,
    required String textWithoutAmountLower,
    required bool hasConsumptionExpenseNoun,
  }) {
    final maskedText = maskPolitePhrases(lowerText);
    final rawResult = _classifyDirectionCore(
      maskedText: maskedText,
      textWithoutAmountLower: textWithoutAmountLower,
      hasConsumptionExpenseNoun: hasConsumptionExpenseNoun,
    );

    final negation = _detectNegation(maskedText);
    if (negation != null) {
      return NluDirectionResult(
        type: rawResult.type,
        isAmbiguous: true,
        isDebtRepayment: false,
        hasExplicitSignal: false,
        hasDirectionConflict: rawResult.hasDirectionConflict,
        isSelfTransferAmbiguous: rawResult.isSelfTransferAmbiguous,
        ambiguityReason: negation.reason,
        hasNegationSignal: true,
        negationKind: negation.kind,
        negationReason: negation.reason,
        hasThirdPartyActor: rawResult.hasThirdPartyActor,
        thirdPartyReason: rawResult.thirdPartyReason,
      );
    }

    return rawResult;
  }

  static NluDirectionResult _classifyDirectionCore({
    required String maskedText,
    required String textWithoutAmountLower,
    required bool hasConsumptionExpenseNoun,
  }) {

    // 1. Cek semantik utang / piutang lintas 6 bahasa sebelum kata kerja generik.
    final hasDebtTermLatin = latinTokenRegex(
      r'h?utang|piutang|kasbon|debt|loan|owed|repaid|paid\s+back',
    ).hasMatch(maskedText);
    final hasDebtTermCjkAr = containsAnyRawPattern(
      maskedText,
      const [
        '借金', '返済', '返してもら', '返してくれ', '還', '还钱', '还我', '归还', '还清', '还款', '欠款', '债务', '贷款',
      ],
    ) ||
        containsAnyArabicToken(maskedText, const ['دين', 'ديني', 'قرض', 'سدد', 'سددت', 'سداد']);

    if (hasDebtTermLatin || hasDebtTermCjkAr) {
      final thirdPartyRepayingUser = latinTokenRegex(
            r'(?:teman|temen|kawan|dia|doi|orang|bos|klien|client|adik|adek|kakak|saudara|sepupu|rekan)(?:\s+(?:gue|gua|gw|aku|saya|kami|kita))?\s+(?:bayar|lunasin|lunasi|cicil|balikin|ngembaliin|mengembalikan|pulangkan|transfer|kirim|kasih)',
          ).hasMatch(maskedText) ||
          latinTokenRegex(r'(?:ke|sama|buat|kepada)\s+(?:gue|gua|gw|aku|saya|kami|kita)')
              .hasMatch(maskedText) ||
          latinTokenRegex(r'(?:balikin|ngembaliin|mengembalikan|pulangkan)\s+(?:h?utang|uang|duit)')
              .hasMatch(maskedText) ||
          latinTokenRegex(r'paid\s+me\s+back|repaid\s+me|paid\s+back\s+my\s+loan|debt\s+repayment\s+from')
              .hasMatch(maskedText) ||
          latinTokenRegex(
            r'(?:friend|colleague|coworker|he|she|they|someone)\s+(?:repaid|paid\s+back|returned|settled|paid)',
          ).hasMatch(maskedText) ||
          RegExp(r'(?:返してくれた|返済してくれた|返してもらった|返金してもらった|貸したお金が戻)').hasMatch(maskedText) ||
          RegExp(r'(?:还钱给我|还了我|还清给我|还款给我|还我|收到还款|(?:朋友|同事|他|她).*?(?:还了|归还|还清|还款))')
              .hasMatch(maskedText) ||
          RegExp(r'(?:سدد\s+لي|رد\s+لي|ارجع\s+لي|استلمت\s+سداد|(?:صديق|زميل|اخ|هو|هي).*?(?:سدد|رد|ارجع|دفع\s+لي))')
              .hasMatch(maskedText);

      final hasRepayAction = latinTokenRegex(
            r'bayar|lunasin|lunasi|cicil|balikin|ngembaliin|mengembalikan|pulangkan|transfer|kirim|kasih|repaid|paid|returned|settled',
          ).hasMatch(maskedText) ||
          RegExp(r'返|还|سدد|رد|ارجع|دفع').hasMatch(maskedText);

      if (thirdPartyRepayingUser && hasRepayAction) {
        return const NluDirectionResult(
          type: TransactionType.income,
          isAmbiguous: false,
          isDebtRepayment: true,
          hasExplicitSignal: true,
        );
      }

      final userPayingDebt = latinTokenRegex(
            r'(?:gue|gua|gw|aku|saya|kami|kita)\s+(?:bayar|lunasin|lunasi|cicil|transfer|balikin)',
          ).hasMatch(maskedText) ||
          latinTokenRegex(
            r'(?:bayar|lunasin|cicil)\s+(?:h?utang|cicilan)\s+(?:ke|sama|kepada)\s+(?!gue|gua|gw|aku|saya|kami|kita)\w+',
          ).hasMatch(maskedText) ||
          latinTokenRegex(r'(?:i|we)\s+(?:repaid|paid\s+back|paid\s+off|settled)').hasMatch(maskedText) ||
          latinTokenRegex(r'(?:repaid|paid\s+debt\s+to)\s+(?!me\b)\w+').hasMatch(maskedText) ||
          RegExp(r'(?:借金を返した|返済した|我还|偿还|还债|还贷款|سددت\s+دين|دفعت\s+(?:الدين|ديني)|سداد\s+قرض)')
              .hasMatch(maskedText);

      if (userPayingDebt) {
        return const NluDirectionResult(
          type: TransactionType.expense,
          isAmbiguous: false,
          isDebtRepayment: false,
          hasExplicitSignal: true,
        );
      }

      return const NluDirectionResult(
        type: TransactionType.expense,
        isAmbiguous: true,
        isDebtRepayment: false,
        hasExplicitSignal: false,
        ambiguityReason:
            'Transaksi terkait utang/piutang belum menyebut pemberi atau penerima secara jelas.',
      );
    }

    // 2. Pemberian pinjaman keluar lintas bahasa (lending out) vs pinjaman ambigu.
    final isLendingOut = latinTokenRegex(
          r'pinj[ae]min|minj[ae]min|kasih\s+pinjam|bagi\s+pinjam|ngutangin|lent|loaned',
        ).hasMatch(maskedText) ||
        latinTokenRegex(
          r'(?:pinj[ae]m|ngutang|borrowed)\s+(?:uang|duit|money)?\s*(?:dari|sama|ke|from)\s+(?:gue|gua|gw|aku|saya|me)',
        ).hasMatch(maskedText) ||
        RegExp(r'貸した|借给|اقرضت|سلفت').hasMatch(maskedText);
    if (isLendingOut) {
      return const NluDirectionResult(
        type: TransactionType.expense,
        isAmbiguous: false,
        isDebtRepayment: false,
        hasExplicitSignal: true,
      );
    }

    // Bare or ambiguous borrowing ("pinjam uang 100rb" / "saya pinjam dari budi") -> konfirmasi
    if (latinTokenRegex(r'pinj[ae]m|ngutang|borrowed').hasMatch(maskedText)) {
      return const NluDirectionResult(
        type: TransactionType.expense,
        isAmbiguous: true,
        isDebtRepayment: false,
        hasExplicitSignal: false,
        ambiguityReason:
            'Transaksi pinjaman perlu konfirmasi apakah menambah saldo (Pemasukan) atau mengurangi saldo (Pengeluaran).',
      );
    }

    // 2b. Transfer / perpindahan saldo antar-wallet milik sendiri (OQ-B4-1).
    if (isSelfTransferInput(maskedText) ||
        isSelfTransferInput(maskPolitePhrases(textWithoutAmountLower))) {
      return const NluDirectionResult(
        type: TransactionType.expense,
        isAmbiguous: true,
        isDebtRepayment: false,
        hasExplicitSignal: false,
        isSelfTransferAmbiguous: true,
        ambiguityReason:
            'Transfer antar-wallet belum didukung sebagai satu transaksi. Catat manual per sisi (Pengeluaran dari dompet asal dan Pemasukan ke dompet tujuan).',
      );
    }

    // 3. Analisis Semantik Pelaku – Aksi Transfer/Pemberian – Penerima.
    final actorRoleDirection = _analyzeActorActionRecipient(maskedText);
    if (actorRoleDirection != null) {
      return actorRoleDirection;
    }

    // 4. Evaluasi sinyal kata kunci berbasis word boundary / token.
    final bool hasIncome = _hasIncomeToken(maskedText);
    final bool hasExpense = _hasExpenseToken(maskedText);

    if (hasIncome && hasExpense) {
      return const NluDirectionResult(
        type: TransactionType.expense,
        isAmbiguous: true,
        isDebtRepayment: false,
        hasExplicitSignal: false,
        hasDirectionConflict: true,
        ambiguityReason:
            'Terdapat sinyal pemasukan dan pengeluaran sekaligus. Pilih jenis transaksi yang benar.',
      );
    }

    if (hasIncome) {
      return const NluDirectionResult(
        type: TransactionType.income,
        isAmbiguous: false,
        isDebtRepayment: false,
        hasExplicitSignal: true,
      );
    }

    if (hasExpense) {
      return const NluDirectionResult(
        type: TransactionType.expense,
        isAmbiguous: false,
        isDebtRepayment: false,
        hasExplicitSignal: true,
      );
    }

    // 5. Shorthand item konsumsi/tagihan yang tidak ambigu ("Kopi 18k", "Bensin gocap", "Parkir seceng").
    // Catatan: Hanya diizinkan jika tidak mengandung kata ganti orang/relasi/transfer yang belum jelas.
    final hasUnclearActorOrTransferWord =
        containsUnclearActorOrTransfer(maskedText);

    if (hasConsumptionExpenseNoun && !hasUnclearActorOrTransferWord) {
      return const NluDirectionResult(
        type: TransactionType.expense,
        isAmbiguous: false,
        isDebtRepayment: false,
        hasExplicitSignal: false,
      );
    }

    // 6. Tidak ada sinyal arah yang dapat dipastikan -> WAJIB AMBIGU (hilangkan silent Expense fallback).
    final bool mentionsThirdParty =
        latinTokenRegex(_thirdPartyRelationPattern).hasMatch(maskedText);
    final cleanedProbe = textWithoutAmountLower.replaceAll(RegExp(r'[\s.,;!?。、؛،-]+'), '');
    final reason = cleanedProbe.isEmpty
        ? 'Input hanya berisi nominal tanpa keterangan. Pilih Pengeluaran atau Pemasukan.'
        : (mentionsThirdParty
            ? 'Transaksi menyebut pihak lain tanpa kejelasan aliran dana. Pilih Pengeluaran atau Pemasukan.'
            : 'Arah transaksi tidak dapat dipastikan dari teks ini. Pilih Pengeluaran atau Pemasukan.');

    return NluDirectionResult(
      type: TransactionType.expense,
      isAmbiguous: true,
      isDebtRepayment: false,
      hasExplicitSignal: false,
      ambiguityReason: reason,
      hasThirdPartyActor: mentionsThirdParty,
      thirdPartyReason: mentionsThirdParty ? reason : null,
    );
  }

  /// Menganalisis relasi pemberi (Actor), verba transfer/pemberian, dan penerima (Recipient).
  /// Mengembalikan `null` jika segmen tidak memuat pola pelaku–aksi transfer.
  static NluDirectionResult? _analyzeActorActionRecipient(String maskedText) {
    // Kasus permintaan dibelikan oleh pihak lain ("Istri gue minta dibeliin nasi Padang 20 ribu") -> Expense
    if (latinTokenRegex(r'minta\s+(?:di)?(?:beliin|belikan|bayarin|kirimin|transferin)')
        .hasMatch(maskedText)) {
      return const NluDirectionResult(
        type: TransactionType.expense,
        isAmbiguous: false,
        isDebtRepayment: false,
        hasExplicitSignal: true,
      );
    }

    // A. Penerima eksplisit adalah diri sendiri ("Mama kasih saya uang", "Mama transfer uang ke saya", "Mom gave me")
    final explicitRecipientIsSelf =
        latinTokenRegex(
          '(?:ke|kepada|buat|untuk|sama|to|for)\\s+$_firstPersonSelfPattern',
        ).hasMatch(maskedText) &&
            latinTokenRegex(_giveTransferVerbPattern).hasMatch(maskedText);

    final directVerbToSelf = latinTokenRegex(
      '(?:$_giveTransferVerbPattern)\\s+(?:saya|aku|gue|gua|gw|me|us)',
    ).hasMatch(maskedText);

    // Pastikan tidak bentrok dengan "Mama kasih saya uang untuk saya bayar..." (hanya cek transfer aktif)
    if (explicitRecipientIsSelf || directVerbToSelf) {
      // Pastikan pelakunya bukan diri sendiri ("saya kasih ke saya")
      final selfGiverToSelf = RegExp(
        '(?:^|(?:,|dan|lalu|terus|kemudian)\\s+)$_firstPersonSelfPattern\\s+(?:sudah\\s+|udah\\s+|baru\\s+)?(?:$_giveTransferVerbPattern)\\s+(?:uang|duit|dana)?\\s*(?:ke|kepada|untuk|to)\\s+$_firstPersonSelfPattern\\b',
      ).hasMatch(maskedText);
      if (!selfGiverToSelf) {
        return const NluDirectionResult(
          type: TransactionType.income,
          isAmbiguous: false,
          isDebtRepayment: false,
          hasExplicitSignal: true,
        );
      }
    }

    // B. Verba pasif penerimaan ("Saya dikasih Mama 20 ribu", "Ditransfer orang tua", "Diberi bos")
    if (latinTokenRegex(_passiveReceiveVerbPattern).hasMatch(maskedText)) {
      return const NluDirectionResult(
        type: TransactionType.income,
        isAmbiguous: false,
        isDebtRepayment: false,
        hasExplicitSignal: true,
      );
    }

    // C. Pelaku 1st-person memberi/mengirim ke target pihak ke-3 ("Saya kasih Mama uang", "Saya memberi Mama", "Saya transfer uang ke Mama")
    // Penting: Gunakan lookahead/posisi awal klausa agar "Mama saya kasih" TIDAK pernah dianggap sebagai "saya kasih"!
    final selfAsClauseActor = RegExp(
      '(?:^|(?:,|;|\\b(?:tadi|kemarin|pagi|siang|sore|malam|dan|lalu|terus|kemudian|habis\\s+itu|and|then))\\s+)$_firstPersonSelfPattern\\s+(?:(?:sudah|udah|baru|telah|pernah|mau|habis|just|already)\\s+)?(?:$_giveTransferVerbPattern)(?=\$|[^a-z0-9_])',
    );
    final verbToExternalTarget = latinTokenRegex(
      '(?:$_giveTransferVerbPattern)(?:\\s+[a-z]+){0,3}\\s+(?:(?:ke|kepada|sama|buat|untuk|to|for)\\s+$_thirdPartyRelationPattern|(?:ke|kepada|to)\\s+(?!(?:$_firstPersonSelfPattern|rekening|dompet|tabungan|bank|rumah|kantor|sini|situ|dana|ovo|gopay|shopeepay|bca|mandiri|bri|bni)\\b)[a-z]{2,})',
    );

    // Pastikan subjeknya bukan pihak ke-3 ("Mama kasih ke saya" sudah ditangani di A)
    final hasThirdPartyActorPrefix = RegExp(
      '(?:^|[^a-z0-9_])(?:$_thirdPartyRelationPattern)(?:\\s+$_possessiveSelfPattern)?\\s+(?:(?:sudah|udah|baru|telah|tadi|kemarin|juga|just|already)\\s+)?(?:$_giveTransferVerbPattern)(?=\$|[^a-z0-9_])',
    ).hasMatch(maskedText);

    if (selfAsClauseActor.hasMatch(maskedText) ||
        (!hasThirdPartyActorPrefix && verbToExternalTarget.hasMatch(maskedText))) {
      // Pastikan target bukan "transfer masuk" atau metode pembayaran ("transfer bank") tanpa orang
      final isJustMethodTransfer = RegExp(
            r'(?:^|[^a-z0-9_])(?:transfer|tf|trf)\s+(?:bank|masuk|dari)\b',
          ).hasMatch(maskedText) &&
          !selfAsClauseActor.hasMatch(maskedText) &&
          !latinTokenRegex(
            '(?:transfer|tf|trf)(?:\\s+uang|\\s+duit)?\\s+(?:ke|kepada|sama|to)\\s+$_thirdPartyRelationPattern',
          ).hasMatch(maskedText);
      if (!isJustMethodTransfer) {
        return const NluDirectionResult(
          type: TransactionType.expense,
          isAmbiguous: false,
          isDebtRepayment: false,
          hasExplicitSignal: true,
        );
      }
    }

    // D. Pelaku pihak ke-3 melakukan verba memberi/transfer aktif tanpa target pihak ke-3 lain
    // Contoh wajib: "Mama saya kasih uang 20 ribu", "Mama saya kasih uang tadi malam 20 ribu",
    // "Mak saya bagi duit", "Bos kirimin bonus", "Budi kasih uang 20 ribu".
    final thirdPartyWithRelationActor = RegExp(
      '(?:^|[^a-z0-9_])(?:$_thirdPartyRelationPattern)(?:\\s+$_possessiveSelfPattern)?\\s+(?:(?:sudah|udah|baru|telah|tadi|kemarin|juga|just|already)\\s+)?(?:$_giveTransferVerbPattern)(?=\$|[^a-z0-9_])',
    );
    // Nama diri (bukan kata kerja/kata benda transaksi/saya) sebelum verba memberi, mis. "Budi kasih uang 20 ribu"
    final namedSubjectBeforeGive = RegExp(
      '(?:^|(?:,|\\b(?:terus|lalu|kemudian|dan|tadi|kemarin))\\s+)(?!$_firstPersonSelfPattern\\b|ke\\b|untuk\\b|buat\\b|sama\\b|mau\\b|sudah\\b|udah\\b|baru\\b|lagi\\b|belum\\b|tidak\\b|nggak\\b|gak\\b|bukan\\b)[a-z]{2,}(?:\\s+$_possessiveSelfPattern)?\\s+(?:$_giveTransferVerbPattern)\\s+(?:uang|duit|dana|bonus|gaji|saku|jajan|thr|hadiah|angpao)\\b',
    );

    if (thirdPartyWithRelationActor.hasMatch(maskedText) || namedSubjectBeforeGive.hasMatch(maskedText)) {
      // Tolak auto-Income bila penerima eksplisit justru pihak ketiga lain ("Mama kasih adik uang")
      final explicitOtherRecipientAfterVerb = RegExp(
        '(?:$_giveTransferVerbPattern)\\s+(?:(?:uang|duit|dana)\\s+)?(?:(?:ke|kepada|untuk|buat|sama|to)\\s+)?(?!(?:$_firstPersonSelfPattern|uang|duit|dana|tadi|kemarin|semalam|pagi|siang|sore|malam|rp|idr|usd|sgd|myr|jpy|sar|eur|k|rb|ribu|jt|juta)\\b)(?:$_thirdPartyRelationPattern)\\b',
      ).hasMatch(maskedText);

      if (explicitOtherRecipientAfterVerb) {
        const reason =
            'Pemberian dana melibatkan dua pihak lain. Konfirmasi apakah transaksi ini memengaruhi saldo Anda.';
        return const NluDirectionResult(
          type: TransactionType.expense,
          isAmbiguous: true,
          isDebtRepayment: false,
          hasExplicitSignal: false,
          ambiguityReason: reason,
          hasThirdPartyActor: true,
          thirdPartyReason: reason,
        );
      }

      // Hindari salah menganggap "Transfer bank" sebagai pemberi
      final isTransferBankNoun = RegExp(
        '(?:$_thirdPartyRelationPattern).*\\btransfer\\s+bank\\b',
      ).hasMatch(maskedText);
      if (!isTransferBankNoun) {
        return const NluDirectionResult(
          type: TransactionType.income,
          isAmbiguous: false,
          isDebtRepayment: false,
          hasExplicitSignal: true,
        );
      }
    }

    // E. Pola pemberi–penerima lintas bahasa (JA / ZH / AR)
    if (RegExp(r'もらった|くれた|いただいた|振り込まれ').hasMatch(maskedText) ||
        RegExp(r'给了我|转给我|发给我|打给我|收到.*?(?:转|发|给)').hasMatch(maskedText) ||
        containsAnyArabicToken(maskedText, const ['اعطاني', 'اعطتني', 'وصلني', 'حول لي'])) {
      return const NluDirectionResult(
        type: TransactionType.income,
        isAmbiguous: false,
        isDebtRepayment: false,
        hasExplicitSignal: true,
      );
    }

    if (RegExp(r'あげた|渡した|送った|支払った').hasMatch(maskedText) ||
        RegExp(r'我(?:转给|发给|给了|送给)').hasMatch(maskedText) ||
        containsAnyArabicToken(maskedText, const ['اعطيت', 'حولت', 'ارسلت'])) {
      return const NluDirectionResult(
        type: TransactionType.expense,
        isAmbiguous: false,
        isDebtRepayment: false,
        hasExplicitSignal: true,
      );
    }

    // F. Kata "transfer" / "tf" / "trf" masuk atau dari sumber dana eksternal
    if (latinTokenRegex(r'(?:transfer|tf|trf)\s+(?:masuk|dari)')
        .hasMatch(maskedText)) {
      return const NluDirectionResult(
        type: TransactionType.income,
        isAmbiguous: false,
        isDebtRepayment: false,
        hasExplicitSignal: true,
      );
    }

    // G. Aktor pihak ke-3 menerima atau membelanjakan uang tanpa kepemilikan pengguna (D-1)
    final bool hasExplicitUserFunding = latinTokenRegex(
          '(?:pakai|pake|dari|menggunakan)\\s+(?:uang|duit|dana|saldo|dompet|rekening|rek|kartu)\\s+$_firstPersonSelfPattern',
        ).hasMatch(maskedText) ||
        RegExp(
          '(?:^|(?:,|;|\\b(?:terus|lalu|kemudian|dan|habis\\s+itu|tadi|kemarin))\\s+)$_firstPersonSelfPattern\\s+(?:bayarin|bayarkan|beliin|belikan|traktir|nraktir)\\b',
        ).hasMatch(maskedText);

    if (!hasExplicitUserFunding) {
      final thirdPartyReceiveRegex = RegExp(
        '(?:^|[^a-z0-9_])(?:$_thirdPartyRelationPattern)(?:\\s+$_possessiveSelfPattern)?\\s+(?:(?:sudah|udah|baru|telah|tadi|kemarin|pagi|siang|sore|malam|juga|just|already)\\s+)*(?:menerima|terima|nerima|dapat|dapet|diterima|didapat|gajian|receive[sd]?|received|got\\s+paid|earn(?:ed)?)(?=\$|[^a-z0-9_])',
      );
      if (thirdPartyReceiveRegex.hasMatch(maskedText)) {
        const reason =
            'Penerimaan dana dilakukan oleh pihak lain. Konfirmasi apakah transaksi memengaruhi dompet Anda.';
        return const NluDirectionResult(
          type: TransactionType.income,
          isAmbiguous: true,
          isDebtRepayment: false,
          hasExplicitSignal: false,
          ambiguityReason: reason,
          hasThirdPartyActor: true,
          thirdPartyReason: reason,
        );
      }

      final thirdPartySpendRegex = RegExp(
        '(?:^|[^a-z0-9_])(?:$_thirdPartyRelationPattern)(?:\\s+$_possessiveSelfPattern)?\\s+(?:(?:sudah|udah|baru|telah|tadi|kemarin|pagi|siang|sore|malam|juga|just|already)\\s+)*(?:beli|membeli|bought|buy|bayar|membayar|paid|pay|jajan|belanja|shopping|makan|minum|ngopi|pesan|pesen|order(?:ed)?|sewa|rent|spent|spend|habis(?:kan)?)(?=\$|[^a-z0-9_])',
      );
      if (thirdPartySpendRegex.hasMatch(maskedText)) {
        const reason =
            'Transaksi dilakukan oleh pihak lain. Konfirmasi apakah dibayar dari dompet Anda.';
        return const NluDirectionResult(
          type: TransactionType.expense,
          isAmbiguous: true,
          isDebtRepayment: false,
          hasExplicitSignal: false,
          ambiguityReason: reason,
          hasThirdPartyActor: true,
          thirdPartyReason: reason,
        );
      }
    }

    return null;
  }

  static bool _hasIncomeToken(String maskedText) {
    final latinIncome = containsAnyLatinToken(maskedText, const [
      // ID / MS
      r'gaji', r'gajian', r'masuk', r'dapat', r'dapet', r'diterima', r'terima', r'menerima',
      r'nerima', r'cair', r'bonus', r'thr', r'invoice', r'pendapatan', r'transfer\s+masuk',
      r'dikasih', r'diberi', r'angpao', r'untung', r'omzet', r'penjualan', r'elaun', r'dividen',
      r'jualan', r'jual', r'laku', r'masuk\s+duit', r'cashback', r'beasiswa', r'honor', r'komisi',
      r'royalti', r'kiriman',
      // EN
      r'salary', r'wage', r'wages', r'paycheck', r'income', r'received', r'receive', r'earned',
      r'earn', r'refund', r'reimbursement', r'reimbursed', r'dividend', r'got\s+paid',
      r'allowance', r'stipend', r'revenue', r'sales', r'sold',
    ]);
    if (latinIncome) return true;

    final cjkIncome = containsAnyRawPattern(maskedText, const [
      // JA
      '給料', '給与', '収入', 'ボーナス', '賞与', '入金', '振り込まれ', '受け取っ', '売上', 'バイト代', 'お小遣い', '配当',
      // ZH
      '工资', '薪水', '薪资', '收入', '奖金', '红包', '收到', '入账', '报销', '分红', '营业额', '进账', '赚了',
    ]);
    if (cjkIncome) return true;

    return containsAnyArabicToken(maskedText, const [
      'راتب', 'دخل', 'مكافا', 'مكافاة', 'استلمت', 'وصلني', 'حوالة', 'ارباح', 'عائد', 'مبيعات',
    ]);
  }

  static bool _hasExpenseToken(String maskedText) {
    final latinExpense = containsAnyLatinToken(maskedText, const [
      // ID / MS
      r'beli', r'membeli', r'beliin', r'belikan', r'bayar', r'membayar', r'bayarin', r'bayarkan', r'jajan',
      r'makan', r'minum', r'keluar', r'pengeluaran', r'belanja', r'perbelanjaan', r'nongkrong',
      r'ngopi', r'habis', r'habiskan', r'sewa', r'menyewa', r'tagihan', r'traktir', r'nraktir',
      r'kepotong', r'potongan', r'langganan', r'subscribe', r'servis', r'cicil', r'cicilan',
      r'denda', r'iuran', r'laundry', r'cuci', r'nonton', r'pesen', r'pesan',
      // EN
      r'bought', r'buy', r'purchase', r'purchased', r'spent', r'spend', r'paid', r'pay',
      r'expense', r'ate', r'ordered', r'order', r'treated', r'treat', r'tipped', r'bill',
      r'rent', r'groceries', r'shopping', r'took\s+(?:grab|uber|taxi|mrt|train|bus)',
    ]);
    if (latinExpense) return true;

    final cjkExpense = containsAnyRawPattern(maskedText, const [
      // JA
      '使った', '買った', '払った', '支払', '支出', '購入', '出費', '買い物',
      // ZH
      '花了', '买了', '付了', '支付', '消费', '支出', '花费', '购物',
    ]);
    if (cjkExpense) return true;

    return containsAnyArabicToken(maskedText, const [
      'انفقت', 'دفع', 'دفعت', 'اشتريت', 'شراء', 'صرف', 'صرفت', 'مصروف', 'تسوق', 'فاتورة', 'ايجار',
    ]);
  }

  static const String _knownProviderNamePattern =
      r'(?:(?:bank|rekening|rek|tabungan|dompet|ewallet|e-wallet|akun)\s+)?(?:dana\s+darurat|kas\s+tunai|maybank|cimb|rhb|dbs|ocbc|uob|bca|mandiri|bri|bni|bsi|seabank|jago|jenius|alrajhi|mufg|mizuho|smbc|gopay|ovo|dana|shopeepay|linkaja|paypal|tng|touch\s*n\s*go|grabpay|boost|paylah|paynow|stcpay|stc\s+pay|paypay|suica|pasmo)';

  static const String _explicitSelfAccountPattern =
      r'(?:rekening|rek|tabungan|dompet|ewallet|e-wallet|wallet|bank|akun)(?:\s+(?:utama|lain|kedua|pertama|cadangan|khusus))?\s+(?:sendiri|saya|sy|aku|gue|gua|gw|kami|kita|pribadi|milik\s+sendiri)';

  static const String _ownTransferRefPattern =
      '(?:$_knownProviderNamePattern|$_explicitSelfAccountPattern|my\\s+(?:bank|account|wallet))';

  /// Mendeteksi transfer / perpindahan saldo antar rekening atau antar dompet milik sendiri
  /// (mis. "Transfer antar rekening sendiri", "Pindah saldo BCA ke GoPay", "Top up GoPay dari BCA").
  static bool isSelfTransferInput(String lowerOrMaskedText) {
    final masked = maskPolitePhrases(lowerOrMaskedText);

    // 1. Pola eksplisit antar rekening/dompet atau tujuan eksplisit milik sendiri (tanpa menangkap "ke rekening Mama/Budi")
    if (latinTokenRegex(
      '(?:transfer|tf|trf|pindah(?:in)?|memindahkan|geser)\\s+(?:saldo\\s+|uang\\s+|duit\\s+|dana\\s+)?(?:antar|antark[ae])\\s+(?:rekening|rek|dompet|wallet|tabungan|bank|akun)(?:\\s+(?:sendiri|pribadi|saya|aku|gue|gua|gw))?'
      '|(?:transfer|tf|trf|pindah(?:in)?|memindahkan|geser)\\s+(?:saldo\\s+|uang\\s+|duit\\s+|dana\\s+)?(?:ke|kepada)\\s+$_explicitSelfAccountPattern'
      '|self[-\\s]+transfer|internal\\s+transfer|between\\s+(?:my\\s+)?accounts?',
    ).hasMatch(masked)) {
      return true;
    }

    // 2. Transfer / pindah saldo dari dompet/provider sendiri A ke dompet/provider sendiri B
    if (latinTokenRegex(
      '(?:transfer|tf|trf|pindah(?:\\s+saldo)?|geser(?:\\s+saldo)?|mutasi)(?:\\s+(?:uang|duit|dana|saldo))?\\s+(?:dari\\s+)?$_ownTransferRefPattern(?:\\s+[a-z0-9]+){0,2}\\s+(?:ke|menuju|to)\\s+$_ownTransferRefPattern',
    ).hasMatch(masked)) {
      return true;
    }

    // 3. Top up / isi saldo wallet tujuan dari rekening/wallet sumber milik sendiri
    if (latinTokenRegex(
      '(?:top\\s*up|topup|isi(?:\\s+saldo)?|isi\\s+ulang)\\s+(?:saldo\\s+)?$_ownTransferRefPattern(?:\\s+[a-z0-9]+){0,2}\\s+(?:dari|via|lewat|from|using)\\s+$_ownTransferRefPattern',
    ).hasMatch(masked)) {
      return true;
    }

    return false;
  }
}
