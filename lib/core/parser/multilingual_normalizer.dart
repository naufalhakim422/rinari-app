enum QuickCaptureLanguage {
  id,
  ms,
  en,
  ja,
  zh,
  ar,
  mixed,
  unknown,
}

extension QuickCaptureLanguageX on QuickCaptureLanguage {
  String get code {
    switch (this) {
      case QuickCaptureLanguage.id:
        return 'id';
      case QuickCaptureLanguage.ms:
        return 'ms';
      case QuickCaptureLanguage.en:
        return 'en';
      case QuickCaptureLanguage.ja:
        return 'ja';
      case QuickCaptureLanguage.zh:
        return 'zh';
      case QuickCaptureLanguage.ar:
        return 'ar';
      case QuickCaptureLanguage.mixed:
        return 'mixed';
      case QuickCaptureLanguage.unknown:
        return 'unknown';
    }
  }

  String get displayLabel {
    switch (this) {
      case QuickCaptureLanguage.id:
        return 'ID';
      case QuickCaptureLanguage.ms:
        return 'MS';
      case QuickCaptureLanguage.en:
        return 'EN';
      case QuickCaptureLanguage.ja:
        return 'JA';
      case QuickCaptureLanguage.zh:
        return 'ZH';
      case QuickCaptureLanguage.ar:
        return 'AR';
      case QuickCaptureLanguage.mixed:
        return 'MIX';
      case QuickCaptureLanguage.unknown:
        return 'AUTO';
    }
  }
}

class MultilingualNormalizer {
  static final RegExp _arabicScriptRegex = RegExp(r'[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF]');
  static final RegExp _kanaOrJaCurrencyRegex = RegExp(r'[\u3040-\u309F\u30A0-\u30FF\u31F0-\u31FF]|円');
  static final RegExp _hanziRegex = RegExp(r'[\u4E00-\u9FFF]');
  static final RegExp _bidiMarksRegex = RegExp(r'[\u200E\u200F\u202A-\u202E\u2066-\u2069]');
  static final RegExp _arabicDiacriticsRegex = RegExp(r'[\u064B-\u065F\u0670\u0640]');

  static bool containsRtl(String text) => _arabicScriptRegex.hasMatch(text);

  /// Normalizes Arabic-Indic digits, Eastern Arabic-Indic digits, fullwidth numerals,
  /// Arabic decimal/thousands marks, bidi marks, and Arabic diacritics/tatweel
  /// into deterministic parsing form while keeping semantic words intact.
  static String normalizeForParsing(String raw) {
    if (raw.isEmpty) return '';

    final buffer = StringBuffer();
    for (final rune in raw.runes) {
      if (rune >= 0x0660 && rune <= 0x0669) {
        buffer.writeCharCode(0x30 + (rune - 0x0660)); // Arabic-Indic ٠-٩ -> 0-9
      } else if (rune >= 0x06F0 && rune <= 0x06F9) {
        buffer.writeCharCode(0x30 + (rune - 0x06F0)); // Eastern Arabic-Indic ۰-۹ -> 0-9
      } else if (rune >= 0xFF10 && rune <= 0xFF19) {
        buffer.writeCharCode(0x30 + (rune - 0xFF10)); // Fullwidth ０-９ -> 0-9
      } else if (rune == 0x066B || rune == 0xFF0E) {
        buffer.write('.'); // Arabic decimal ٫ or fullwidth ． -> .
      } else if (rune == 0x066C || rune == 0xFF0C) {
        buffer.write(','); // Arabic thousands ٬ or fullwidth ， -> ,
      } else if (rune == 0xFFE5) {
        buffer.write('¥'); // Fullwidth ￥ -> ¥
      } else {
        buffer.writeCharCode(rune);
      }
    }

    return buffer
        .toString()
        .replaceAll(_bidiMarksRegex, '')
        .replaceAll(_arabicDiacriticsRegex, '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Normalizes Arabic Alef variants (أ/إ/آ/ٱ -> ا) and Alef Maksura (ى -> ي)
  /// specifically for resilient keyword/intent matching.
  static String normalizeForKeywordMatch(String normalizedText) {
    return normalizedText
        .toLowerCase()
        .replaceAll(RegExp(r'[أإآٱ]'), 'ا')
        .replaceAll('ى', 'ي');
  }

  static QuickCaptureLanguage detectLanguage(String rawText) {
    final text = normalizeForParsing(rawText);
    if (text.isEmpty) return QuickCaptureLanguage.unknown;

    final bool hasAr = _arabicScriptRegex.hasMatch(text);
    final bool hasJa = _kanaOrJaCurrencyRegex.hasMatch(text);
    final bool hasHanzi = _hanziRegex.hasMatch(text);
    final bool hasZh = hasHanzi && !hasJa;

    // Strip standalone ISO codes & universal currency symbols before checking Latin language cues
    // so e.g. "今天午餐花了15 SGD" stays Chinese (`zh`) instead of being misclassified as `mixed`.
    final latinProbeText = text
        .replaceAll(
          RegExp(
            r'CN¥|\b(?:SGD|MYR|JPY|CNY|RMB|SAR|USD|EUR|IDR|RM|RP)\b',
            caseSensitive: false,
          ),
          ' ',
        )
        .toLowerCase();

    final int enScore = _countMatches(
      latinProbeText,
      RegExp(
        r'\b(?:i|my|we|the|bought|buy|spent|spend|paid|pay|for|using|with|from|lunch|dinner|breakfast|coffee|salary|received|income|debt|repaid|loan|lent|borrowed|transfer|food|groceries|wallet)\b',
      ),
    );

    final int msScore = _countMatches(
      latinProbeText,
      RegExp(
        r'\b(?:menggunakan|tunai|perbelanjaan|pendapatan|baki|bayaran|pinjaman|pulangkan|ringgit|kawan|duit|kereta|minyak|sewa|makan tengahari|makanan|pagi tadi)\b',
      ),
    );

    final int idScore = _countMatches(
      latinProbeText,
      RegExp(
        r'\b(?:gue|gua|gw|aku|ribu|rb|juta|jt|pakai|pake|habis|gajian|utang|piutang|teman|temen|uang|dompet|kantin|warteg|nasi padang|rp|rupiah|cicil|ngembaliin|lunasin|balikin)\b',
      ),
    );

    // Shared ID/MS words only break ties if no stronger cue exists
    final int sharedIdMsScore = _countMatches(
      latinProbeText,
      RegExp(r'\b(?:saya|beli|makan|bayar|gaji|terima|minum|kopi|nasi|hutang|pinjam|belanja)\b'),
    );

    final List<QuickCaptureLanguage> activeSignals = [];
    if (hasAr) activeSignals.add(QuickCaptureLanguage.ar);
    if (hasJa) activeSignals.add(QuickCaptureLanguage.ja);
    if (hasZh) activeSignals.add(QuickCaptureLanguage.zh);

    if (enScore > 0) {
      activeSignals.add(QuickCaptureLanguage.en);
    }

    if (msScore > 0 && msScore >= idScore) {
      activeSignals.add(QuickCaptureLanguage.ms);
    } else if (idScore > 0) {
      activeSignals.add(QuickCaptureLanguage.id);
    } else if (sharedIdMsScore > 0) {
      // Check currency hint on raw text for MS vs ID tie-break when only shared Malay/Indonesian roots exist
      if (RegExp(r'\bRM\.?\s*\d|\bringgit\b', caseSensitive: false).hasMatch(text)) {
        activeSignals.add(QuickCaptureLanguage.ms);
      } else {
        activeSignals.add(QuickCaptureLanguage.id);
      }
    }

    if (activeSignals.isEmpty) {
      return RegExp(r'[a-zA-Z]').hasMatch(latinProbeText)
          ? QuickCaptureLanguage.en
          : QuickCaptureLanguage.unknown;
    }

    final unique = activeSignals.toSet();
    if (unique.length > 1) {
      // Allow common single loanword in ID/MS ("cash"/"transfer") without marking mixed
      if (unique.length == 2 &&
          unique.contains(QuickCaptureLanguage.en) &&
          (unique.contains(QuickCaptureLanguage.id) || unique.contains(QuickCaptureLanguage.ms)) &&
          enScore <= 1 &&
          RegExp(r'\b(?:transfer|lunch|coffee)\b').hasMatch(latinProbeText) &&
          (idScore + msScore + sharedIdMsScore) >= 2) {
        return unique.contains(QuickCaptureLanguage.ms)
            ? QuickCaptureLanguage.ms
            : QuickCaptureLanguage.id;
      }
      return QuickCaptureLanguage.mixed;
    }

    return unique.first;
  }

  static int _countMatches(String text, RegExp regex) {
    return regex.allMatches(text).length;
  }
}
