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
          decimalDigits: decimalDigits ?? 2,
        );
        break;
      case 'EUR':
        nf = NumberFormat.currency(
          locale: 'de_DE',
          symbol: '€ ',
          decimalDigits: decimalDigits ?? 2,
        );
        break;
      case 'SGD':
        nf = NumberFormat.currency(
          locale: 'en_SG',
          symbol: 'S\$ ',
          decimalDigits: decimalDigits ?? 2,
        );
        break;
      case 'MYR':
        nf = NumberFormat.currency(
          locale: 'ms_MY',
          symbol: 'RM ',
          decimalDigits: decimalDigits ?? 2,
        );
        break;
      case 'JPY':
        nf = NumberFormat.currency(
          locale: 'ja_JP',
          symbol: '¥ ',
          decimalDigits: decimalDigits ?? 0,
        );
        break;
      case 'SAR':
        nf = NumberFormat.currency(
          locale: 'en_SA',
          symbol: 'SAR ',
          decimalDigits: decimalDigits ?? 2,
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
          decimalDigits: decimalDigits ?? 2,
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
    if (upper.contains('JPY')) return 'JPY';
    if (upper.contains('SAR')) return 'SAR';
    if (upper.contains('IDR')) return 'IDR';
    final match = RegExp(r'[A-Z]{3}').firstMatch(upper);
    if (match != null) return match.group(0)!;
    return upper.length <= 4 ? upper : 'IDR';
  }

  static String format(
    num amount, {
    String? currency = 'IDR',
    bool showSign = false,
    bool isExpense = false,
    int? decimalDigits,
  }) {
    final cleanCode = extractCurrencyCode(currency);
    final formatter = _getFormatter(cleanCode, decimalDigits: decimalDigits);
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

  static String formatDate(DateTime date, {String? pattern}) {
    if (pattern != null && pattern.isNotEmpty) {
      return DateFormat(pattern, 'id_ID').format(date);
    }
    return DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(date);
  }

  static String formatShortDate(DateTime date, {String? pattern}) {
    if (pattern != null && pattern.isNotEmpty) {
      return DateFormat(pattern, 'id_ID').format(date);
    }
    return DateFormat('d MMM yyyy', 'id_ID').format(date);
  }

  static String formatTime(DateTime date) {
    return DateFormat('HH:mm').format(date);
  }

  static String formatRelativeDay(DateTime date, {String? pattern}) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);

    final difference = today.difference(target).inDays;
    if (difference == 0) return 'Hari Ini';
    if (difference == 1) return 'Kemarin';
    if (pattern != null && pattern.isNotEmpty) {
      return DateFormat(pattern, 'id_ID').format(date);
    }
    return DateFormat('d MMMM yyyy', 'id_ID').format(date);
  }
}
