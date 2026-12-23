import 'package:intl/intl.dart';

class CurrencyFormatter {
  static final Map<String, NumberFormat> _formatters = {};

  static NumberFormat _getFormatter(String currencyCode, {int? decimalDigits}) {
    final cleanCode = extractCurrencyCode(currencyCode);
    final key = '$cleanCode-${decimalDigits ?? 'def'}';
    if (_formatters.containsKey(key)) return _formatters[key]!;

    NumberFormat nf;
    switch (cleanCode) {
      case 'USD':
        nf = NumberFormat.currency(
          locale: 'en_US',
          symbol: '\$ ',
          decimalDigits: decimalDigits ?? 0,
        );
        break;
      case 'EUR':
        nf = NumberFormat.currency(
          locale: 'de_DE',
          symbol: '€ ',
          decimalDigits: decimalDigits ?? 0,
        );
        break;
      case 'SGD':
        nf = NumberFormat.currency(
          locale: 'en_SG',
          symbol: 'S\$ ',
          decimalDigits: decimalDigits ?? 0,
        );
        break;
      case 'MYR':
        nf = NumberFormat.currency(
          locale: 'ms_MY',
          symbol: 'RM ',
          decimalDigits: decimalDigits ?? 0,
        );
        break;
      case 'JPY':
        nf = NumberFormat.currency(
          locale: 'ja_JP',
          symbol: '¥ ',
          decimalDigits: decimalDigits ?? 0,
        );
        break;
      case 'CNY':
        nf = NumberFormat.currency(
          locale: 'zh_CN',
          symbol: 'CN¥ ',
          decimalDigits: decimalDigits ?? 0,
        );
        break;
      case 'SAR':
        nf = NumberFormat.currency(
          locale: 'en_SA',
          symbol: 'SAR ',
          decimalDigits: decimalDigits ?? 0,
        );
        break;
      case 'IDR':
        nf = NumberFormat.currency(
          locale: 'id_ID',
          symbol: 'Rp ',
          decimalDigits: decimalDigits ?? 0,
        );
        break;
      default:
        // Multi-currency safety: NEVER silently fallback to IDR (Rp) for unknown currencies
        nf = NumberFormat.currency(
          locale: 'en_US',
          symbol: '$cleanCode ',
          decimalDigits: decimalDigits ?? 0,
        );
        break;
    }
    _formatters[key] = nf;
    return nf;
  }

  static String extractCurrencyCode(String? currency) {
    if (currency == null || currency.trim().isEmpty) return 'IDR';
    final upper = currency.toUpperCase().trim();
    if (upper.contains('USD')) return 'USD';
    if (upper.contains('EUR')) return 'EUR';
    if (upper.contains('SGD')) return 'SGD';
    if (upper.contains('MYR')) return 'MYR';
    if (upper.contains('CNY') || upper.contains('RMB') || upper.contains('CN¥')) {
      return 'CNY';
    }
    if (upper.contains('JPY')) return 'JPY';
    if (upper.contains('SAR')) return 'SAR';
    if (upper.contains('IDR')) return 'IDR';
    final match = RegExp(r'[A-Z]{3}').firstMatch(upper);
    if (match != null) return match.group(0)!;
    return upper.length <= 4 ? upper : 'IDR';
  }

  /// Mengembalikan simbol resmi atau representasi mata uang yang ramah pengguna
  static String getSymbol(String? currency) {
    final cleanCode = extractCurrencyCode(currency);
    switch (cleanCode) {
      case 'USD':
        return '\$';
      case 'EUR':
        return '€';
      case 'SGD':
        return 'S\$';
      case 'MYR':
        return 'RM';
      case 'JPY':
        return '¥';
      case 'CNY':
        return 'CN¥';
      case 'SAR':
        return 'SAR';
      case 'IDR':
        return 'Rp';
      default:
        return cleanCode;
    }
  }

  static String format(
    num amount, {
    String? currency = 'IDR',
    bool showSign = false,
    bool isExpense = false,
    int? decimalDigits,
  }) {
    final cleanCode = extractCurrencyCode(currency);
    final int resolvedDigits;
    if (decimalDigits != null) {
      resolvedDigits = decimalDigits;
    } else if (cleanCode == 'IDR' || cleanCode == 'JPY') {
      resolvedDigits = 0;
    } else {
      // Aturan integritas penyimpanan whole-unit integer RINARI:
      // Jika nominal merupakan bilangan bulat (amount == amount.roundToDouble()),
      // tampilkan dengan 0 digit desimal sehingga tidak memunculkan presisi desimal palsu (.00 / .000).
      // Jika nominal memiliki pecahan (non-zero fraction), pertahankan 2 digit desimal tanpa menambah pembulatan.
      resolvedDigits = (amount == amount.roundToDouble()) ? 0 : 2;
    }

    final formatter = _getFormatter(cleanCode, decimalDigits: resolvedDigits);
    final formatted = formatter.format(amount.abs());
    if (showSign) {
      if (isExpense) {
        return '-$formatted';
      } else {
        return '+$formatted';
      }
    }
    return formatted;
  }

  static DateTime _resolveCalendarDate(
    DateTime date, {
    int? timezoneOffsetMinutes,
  }) {
    if (timezoneOffsetMinutes != null) {
      return DateTime.fromMillisecondsSinceEpoch(
        date.millisecondsSinceEpoch + timezoneOffsetMinutes * 60000,
        isUtc: true,
      );
    }
    return date.isUtc ? date.toLocal() : date;
  }

  static String formatDate(
    DateTime date, {
    String? pattern,
    String? locale,
    int? timezoneOffsetMinutes,
  }) {
    final resolved = _resolveCalendarDate(
      date,
      timezoneOffsetMinutes: timezoneOffsetMinutes,
    );
    final loc = locale ?? 'id_ID';
    if (pattern != null && pattern.isNotEmpty) {
      return DateFormat(pattern, loc).format(resolved);
    }
    return DateFormat('EEEE, d MMMM yyyy', loc).format(resolved);
  }

  static String formatShortDate(
    DateTime date, {
    String? pattern,
    String? locale,
    int? timezoneOffsetMinutes,
  }) {
    final resolved = _resolveCalendarDate(
      date,
      timezoneOffsetMinutes: timezoneOffsetMinutes,
    );
    final loc = locale ?? 'id_ID';
    if (pattern != null && pattern.isNotEmpty) {
      return DateFormat(pattern, loc).format(resolved);
    }
    return DateFormat('d MMM yyyy', loc).format(resolved);
  }

  static String formatTime(
    DateTime date, {
    int? timezoneOffsetMinutes,
  }) {
    final resolved = _resolveCalendarDate(
      date,
      timezoneOffsetMinutes: timezoneOffsetMinutes,
    );
    return DateFormat('HH:mm').format(resolved);
  }

  static String formatRelativeDay(
    DateTime date, {
    String? pattern,
    String? locale,
    String? todayLabel,
    String? yesterdayLabel,
    int? timezoneOffsetMinutes,
    DateTime? referenceNow,
  }) {
    final resolved = _resolveCalendarDate(
      date,
      timezoneOffsetMinutes: timezoneOffsetMinutes,
    );
    final now = referenceNow ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(resolved.year, resolved.month, resolved.day);

    final difference = today.difference(target).inDays;
    final isEn = (locale != null && locale.toLowerCase().startsWith('en'));
    if (difference == 0) return todayLabel ?? (isEn ? 'Today' : 'Hari Ini');
    if (difference == 1) return yesterdayLabel ?? (isEn ? 'Yesterday' : 'Kemarin');
    final loc = locale ?? 'id_ID';
    if (pattern != null && pattern.isNotEmpty) {
      return DateFormat(pattern, loc).format(resolved);
    }
    return DateFormat('d MMMM yyyy', loc).format(resolved);
  }
}
