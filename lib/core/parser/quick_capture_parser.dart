import '../models/category_item.dart';

class ParsedItem {
  final String description;
  final double amount;
  final TransactionType type;
  final String categoryId;
  final bool isAmbiguous;
  final bool isNote;
  final String rawSegment;

  const ParsedItem({
    required this.description,
    required this.amount,
    required this.type,
    required this.categoryId,
    this.isAmbiguous = false,
    this.isNote = false,
    required this.rawSegment,
  });

  ParsedItem copyWith({
    String? description,
    double? amount,
    TransactionType? type,
    String? categoryId,
    bool? isAmbiguous,
    bool? isNote,
    String? rawSegment,
  }) {
    return ParsedItem(
      description: description ?? this.description,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      isAmbiguous: isAmbiguous ?? this.isAmbiguous,
      isNote: isNote ?? this.isNote,
      rawSegment: rawSegment ?? this.rawSegment,
    );
  }
}

class QuickCaptureParser {
  /// Ekstraksi teks menjadi satu atau beberapa parsed item
  static List<ParsedItem> parse(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return [];

    // 1. Cek apakah ada multi-transaksi dengan pemisah kata sambung
    final segments = _splitSegments(trimmed);
    final results = <ParsedItem>[];

    for (final segment in segments) {
      final parsed = _parseSingleSegment(segment);
      results.add(parsed);
    }

    return results;
  }

  static List<String> _splitSegments(String text) {
    // Pisahkan berdasarkan konjungsi ",? dan/terus/sama/&" atau koma pemisah klausa (bukan koma di antara digit angka)
    final regex = RegExp(r',?\s*(?:dan|terus|sama|&)\s*|(?<!\d),\s*(?!\d)', caseSensitive: false);
    final parts = text.split(regex);
    return parts.where((p) => p.trim().isNotEmpty).toList();
  }

  static ParsedItem _parseSingleSegment(String rawText) {
    final text = rawText.trim();

    // 1. Ekstraksi Nominal
    final amountResult = _extractAmount(text);
    final double amount = amountResult.amount;
    final String textWithoutAmount = amountResult.cleanedText;

    // Jika tidak ditemukan nominal sama sekali -> Catatan Jurnal (Financial Note)
    if (amount <= 0) {
      return ParsedItem(
        description: text,
        amount: 0.0,
        type: TransactionType.note,
        categoryId: 'other_expense',
        isNote: true,
        rawSegment: text,
      );
    }

    // 2. Deteksi Arah Transaksi (Income / Expense)
    final lower = text.toLowerCase();
    bool isIncome = _isIncomeContext(lower);
    bool isExpense = _isExpenseContext(lower);
    bool isAmbiguous = false;

    // Jika tidak ada kata penentu arah dan deskripsi sangat singkat/hanya angka
    if (!isIncome && !isExpense && textWithoutAmount.trim().isEmpty) {
      isAmbiguous = true;
      isExpense = true; // default ke expense dengan flag konfirmasi
    } else if (!isIncome && !isExpense) {
      // Default pengeluaran harian
      isExpense = true;
    }

    final TransactionType txType = isIncome ? TransactionType.income : TransactionType.expense;

    // 3. Deteksi Kategori Berdasarkan Kata Kunci
    final String categoryId = _inferCategory(lower, txType);

    // 4. Bersihkan Deskripsi
    String cleanDesc = _cleanDescription(textWithoutAmount);
    if (cleanDesc.isEmpty) {
      cleanDesc = isIncome ? 'Pemasukan' : 'Pengeluaran';
    }

    return ParsedItem(
      description: cleanDesc,
      amount: amount,
      type: txType,
      categoryId: categoryId,
      isAmbiguous: isAmbiguous,
      isNote: false,
      rawSegment: text,
    );
  }

  static ({double amount, String cleanedText}) _extractAmount(String text) {
    String workingText = text;

    // 1. Kamus Slang Khusus Indonesia
    final slangMap = {
      RegExp(r'\bceban\b', caseSensitive: false): 10000.0,
      RegExp(r'\bgocap\b', caseSensitive: false): 50000.0,
      RegExp(r'\bseceng\b', caseSensitive: false): 1000.0,
      RegExp(r'\bnoceng\b', caseSensitive: false): 2000.0,
      RegExp(r'\bpego\b', caseSensitive: false): 150000.0,
    };

    for (final entry in slangMap.entries) {
      if (entry.key.hasMatch(workingText)) {
        final cleaned = workingText.replaceAll(entry.key, ' ').trim();
        return (amount: entry.value, cleanedText: cleaned);
      }
    }

    // 2. Ekstraksi Pola: angka + juta/jt (e.g. "5 juta", "2.5jt", "10jt")
    final jutaRegex = RegExp(r'(\d+(?:[.,]\d+)?)\s*(?:juta|jt)\b', caseSensitive: false);
    final jutaMatch = jutaRegex.firstMatch(workingText);
    if (jutaMatch != null) {
      final numStr = jutaMatch.group(1)!.replaceAll(',', '.');
      final val = double.tryParse(numStr) ?? 0.0;
      final cleaned = (workingText.substring(0, jutaMatch.start) + ' ' + workingText.substring(jutaMatch.end)).trim();
      return (amount: val * 1000000, cleanedText: cleaned);
    }

    // 3. Ekstraksi Pola: angka + ribu/rb/k (e.g. "18 ribu", "18rb", "18k")
    final ribuRegex = RegExp(r'(\d+(?:[.,]\d+)?)\s*(?:ribu|rb|k)\b', caseSensitive: false);
    final ribuMatch = ribuRegex.firstMatch(workingText);
    if (ribuMatch != null) {
      final numStr = ribuMatch.group(1)!.replaceAll(',', '.');
      final val = double.tryParse(numStr) ?? 0.0;
      final cleaned = (workingText.substring(0, ribuMatch.start) + ' ' + workingText.substring(ribuMatch.end)).trim();
      return (amount: val * 1000, cleanedText: cleaned);
    }

    // 4. Ekstraksi Pola Angka Standar Rupiah: "Rp 25.000", "25,000", "25000"
    final rawNumberRegex = RegExp(r'(?:rp\.?\s*)?(\d{1,3}(?:[.,]\d{3})+|\d+)', caseSensitive: false);
    final rawMatch = rawNumberRegex.firstMatch(workingText);
    if (rawMatch != null) {
      final numCleaned = rawMatch.group(1)!.replaceAll(RegExp(r'[.,]'), '');
      final val = double.tryParse(numCleaned) ?? 0.0;
      if (val > 0) {
        final cleaned = (workingText.substring(0, rawMatch.start) + ' ' + workingText.substring(rawMatch.end)).trim();
        return (amount: val, cleanedText: cleaned);
      }
    }

    return (amount: 0.0, cleanedText: workingText);
  }

  static bool _isIncomeContext(String lower) {
    final incomeKeywords = [
      'gaji', 'gajian', 'masuk', 'dapat', 'diterima', 'cair', 'bonus', 'thr',
      'invoice', 'pendapatan', 'transfer masuk', 'dikasih', 'angpao', 'untung'
    ];
    return incomeKeywords.any((kw) => lower.contains(kw));
  }

  static bool _isExpenseContext(String lower) {
    final expenseKeywords = [
      'beli', 'bayar', 'jajan', 'makan', 'minum', 'ongkos', 'parkir', 'keluar',
      'belanja', 'nongkrong', 'ngopi', 'bensin', 'isi pulsa'
    ];
    return expenseKeywords.any((kw) => lower.contains(kw));
  }

  static String _inferCategory(String lower, TransactionType type) {
    if (type == TransactionType.income) {
      if (lower.contains('gaji') || lower.contains('thr') || lower.contains('bonus')) return 'salary';
      if (lower.contains('proyek') || lower.contains('freelance') || lower.contains('desain')) return 'freelance';
      if (lower.contains('usaha') || lower.contains('toko') || lower.contains('jualan')) return 'business';
      if (lower.contains('bunga') || lower.contains('dividen') || lower.contains('saham')) return 'investment';
      if (lower.contains('hadiah') || lower.contains('angpao') || lower.contains('dikasih')) return 'gift';
      return 'other_income';
    } else {
      // Expenses
      if (lower.contains('kopi') || lower.contains('makan') || lower.contains('nasi') ||
          lower.contains('batagor') || lower.contains('bakso') || lower.contains('roti') ||
          lower.contains('teh') || lower.contains('warteg') || lower.contains('burger') ||
          lower.contains('ayam') || lower.contains('mie') || lower.contains('jajan')) {
        return 'food';
      }
      if (lower.contains('bensin') || lower.contains('parkir') || lower.contains('ojek') ||
          lower.contains('grab') || lower.contains('gojek') || lower.contains('mrt') ||
          lower.contains('kereta') || lower.contains('tol') || lower.contains('angkot') ||
          lower.contains('bus') || lower.contains('transport') || lower.contains('ongkir')) {
        return 'transport';
      }
      if (lower.contains('baju') || lower.contains('sepatu') || lower.contains('tas') ||
          lower.contains('tokopedia') || lower.contains('shopee') || lower.contains('belanja') ||
          lower.contains('barang')) {
        return 'shopping';
      }
      if (lower.contains('listrik') || lower.contains('pln') || lower.contains('air') ||
          lower.contains('pdam') || lower.contains('wifi') || lower.contains('pulsa') ||
          lower.contains('tagihan') || lower.contains('indihome')) {
        return 'bills';
      }
      if (lower.contains('obat') || lower.contains('dokter') || lower.contains('klinik') ||
          lower.contains('vitamin') || lower.contains('apotek')) {
        return 'health';
      }
      if (lower.contains('bioskop') || lower.contains('nonton') || lower.contains('game') ||
          lower.contains('steam') || lower.contains('netflix') || lower.contains('spotify')) {
        return 'entertainment';
      }
      if (lower.contains('buku') || lower.contains('kursus') || lower.contains('kuliah') ||
          lower.contains('spp') || lower.contains('seminar')) {
        return 'education';
      }
      if (lower.contains('kos') || lower.contains('kontrakan') || lower.contains('sewa rumah')) {
        return 'housing';
      }
      return 'other_expense';
    }
  }

  static String _cleanDescription(String text) {
    // Normalisasi spasi berlebih
    var result = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    final removePrefixes = [
      RegExp(r'^(?:beli|bayar|jajan|buat|untuk|dan|terus|sama)\s+', caseSensitive: false),
    ];
    for (final reg in removePrefixes) {
      result = result.replaceFirst(reg, '');
    }
    result = result.replaceAll(RegExp(r'\s+'), ' ').trim();
    // Kapitalisasi huruf pertama
    if (result.isNotEmpty) {
      result = result[0].toUpperCase() + result.substring(1);
    }
    return result.trim();
  }
}
