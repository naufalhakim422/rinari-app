import 'package:intl/intl.dart';

class CurrencyFormatter {
  static final NumberFormat _idrFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static String format(double amount, {bool showSign = false, bool isExpense = false}) {
    final formatted = _idrFormat.format(amount.abs());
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
