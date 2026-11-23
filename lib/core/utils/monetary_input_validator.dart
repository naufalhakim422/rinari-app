import 'currency_formatter.dart';

class MonetaryValidationResult {
  final double? amount;
  final bool isValid;
  final bool hasUnsupportedFraction;
  final String? fractionalPart;
  final String? errorMessage;

  const MonetaryValidationResult({
    this.amount,
    required this.isValid,
    this.hasUnsupportedFraction = false,
    this.fractionalPart,
    this.errorMessage,
  });
}

class MonetaryInputValidator {
  /// Memvalidasi dan mengekstrak nominal input dari teks berdasarkan mata uang dompet.
  /// Menolak nilai pecahan jika mata uang belum mendukung penyimpanan sub-unit akurat pada SQLite saat ini.
  static MonetaryValidationResult parseAndValidate({
    required String rawText,
    required String currencyCode,
  }) {
    final text = rawText.trim();
    if (text.isEmpty) {
      return const MonetaryValidationResult(
        isValid: false,
        errorMessage: 'Nominal transaksi tidak boleh kosong',
      );
    }

    final cleanCode = CurrencyFormatter.extractCurrencyCode(currencyCode);

    // 1. Format dengan titik dan koma (misal 1,250.50 atau 1.250,50)
    if (text.contains('.') && text.contains(',')) {
      final lastDot = text.lastIndexOf('.');
      final lastComma = text.lastIndexOf(',');

      if (lastDot > lastComma) {
        // Format US/UK: koma ribuan, titik desimal (1,250.50)
        final decPart = text.substring(lastDot + 1);
        if (decPart.isNotEmpty && int.tryParse(decPart) != null && int.parse(decPart) > 0) {
          return MonetaryValidationResult(
            isValid: false,
            hasUnsupportedFraction: true,
            fractionalPart: '.$decPart',
            errorMessage:
                'Nominal pecahan sen (.$decPart) belum didukung pada penyimpanan saat ini. Masukkan nominal bulat.',
          );
        }
        final wholeStr = text.substring(0, lastDot).replaceAll(',', '');
        final val = double.tryParse(wholeStr);
        if (val == null || val <= 0) {
          return const MonetaryValidationResult(
            isValid: false,
            errorMessage: 'Masukkan nominal transaksi yang valid',
          );
        }
        return MonetaryValidationResult(amount: val, isValid: true);
      } else {
        // Format EU/ID: titik ribuan, koma desimal (1.250,50)
        final decPart = text.substring(lastComma + 1);
        if (decPart.isNotEmpty && int.tryParse(decPart) != null && int.parse(decPart) > 0) {
          return MonetaryValidationResult(
            isValid: false,
            hasUnsupportedFraction: true,
            fractionalPart: ',$decPart',
            errorMessage:
                'Nominal pecahan sen (,$decPart) belum didukung pada penyimpanan saat ini. Masukkan nominal bulat.',
          );
        }
        final wholeStr = text.substring(0, lastComma).replaceAll('.', '');
        final val = double.tryParse(wholeStr);
        if (val == null || val <= 0) {
          return const MonetaryValidationResult(
            isValid: false,
            errorMessage: 'Masukkan nominal transaksi yang valid',
          );
        }
        return MonetaryValidationResult(amount: val, isValid: true);
      }
    }

    // 2. Format dengan koma saja (misal 250,75 atau 150,000)
    if (text.contains(',')) {
      final parts = text.split(',');
      if (parts.length == 2 && parts[1].length <= 2) {
        // Desimal koma: 250,75 atau 10,5
        final decPart = parts[1];
        if (decPart.isNotEmpty && int.tryParse(decPart) != null && int.parse(decPart) > 0) {
          return MonetaryValidationResult(
            isValid: false,
            hasUnsupportedFraction: true,
            fractionalPart: ',$decPart',
            errorMessage:
                'Nominal pecahan sen (,$decPart) belum didukung pada penyimpanan saat ini. Masukkan nominal bulat.',
          );
        }
        // Desimal nol (misal 250,00)
        final whole = double.tryParse(parts[0]);
        if (whole == null || whole <= 0) {
          return const MonetaryValidationResult(
            isValid: false,
            errorMessage: 'Masukkan nominal transaksi yang valid',
          );
        }
        return MonetaryValidationResult(amount: whole, isValid: true);
      } else {
        // Pemisah ribuan koma (misal 150,000)
        final sanitized = text.replaceAll(',', '');
        final val = double.tryParse(sanitized);
        if (val == null || val <= 0) {
          return const MonetaryValidationResult(
            isValid: false,
            errorMessage: 'Masukkan nominal transaksi yang valid',
          );
        }
        return MonetaryValidationResult(amount: val, isValid: true);
      }
    }

    // 3. Format dengan titik saja (misal 150.50 atau 150.000)
    if (text.contains('.')) {
      final parts = text.split('.');
      if (parts.length == 2 && parts[1].length <= 2) {
        // Desimal titik: 150.50 atau 19.99
        final decPart = parts[1];
        if (decPart.isNotEmpty && int.tryParse(decPart) != null && int.parse(decPart) > 0) {
          return MonetaryValidationResult(
            isValid: false,
            hasUnsupportedFraction: true,
            fractionalPart: '.$decPart',
            errorMessage:
                'Nominal pecahan sen (.$decPart) belum didukung pada penyimpanan saat ini. Masukkan nominal bulat.',
          );
        }
        // Desimal nol (misal 150.00)
        final whole = double.tryParse(parts[0]);
        if (whole == null || whole <= 0) {
          return const MonetaryValidationResult(
            isValid: false,
            errorMessage: 'Masukkan nominal transaksi yang valid',
          );
        }
        return MonetaryValidationResult(amount: whole, isValid: true);
      } else {
        // Pemisah ribuan titik (misal 150.000)
        final sanitized = text.replaceAll('.', '');
        final val = double.tryParse(sanitized);
        if (val == null || val <= 0) {
          return const MonetaryValidationResult(
            isValid: false,
            errorMessage: 'Masukkan nominal transaksi yang valid',
          );
        }
        return MonetaryValidationResult(amount: val, isValid: true);
      }
    }

    // 4. Angka bulat biasa tanpa titik/koma (misal 150000 atau 1500)
    final val = double.tryParse(text);
    if (val == null || val <= 0) {
      return const MonetaryValidationResult(
        isValid: false,
        errorMessage: 'Masukkan nominal transaksi yang valid',
      );
    }
    return MonetaryValidationResult(amount: val, isValid: true);
  }
}
