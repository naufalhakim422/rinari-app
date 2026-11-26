import 'package:flutter_test/flutter_test.dart';
import 'package:rinari_app/core/models/transaction_item.dart';
import 'package:rinari_app/core/models/wallet.dart';
import 'package:rinari_app/core/parser/quick_capture_parser.dart';
import 'package:rinari_app/core/state/rinari_state.dart';
import 'package:rinari_app/core/utils/monetary_input_validator.dart';

void main() {
  group('RINARI Step 3.5.5.3: Monetary Precision & Input Safety Regression Tests', () {
    group('1. Manual Entry MonetaryInputValidator Safety', () {
      test('150.50 SGD ditolak dengan pesan validasi jelas, tidak membengkak ke 15050', () {
        final result = MonetaryInputValidator.parseAndValidate(
          rawText: '150.50',
          currencyCode: 'SGD',
        );

        expect(result.isValid, isFalse);
        expect(result.hasUnsupportedFraction, isTrue);
        expect(result.fractionalPart, '.50');
        expect(result.errorMessage, contains('Nominal pecahan sen (.50) belum didukung'));
        // Nilai tidak boleh menggelembung menjadi 15050
        expect(result.amount, isNot(15050.0));
      });

      test('250,75 MYR ditolak dengan pesan validasi jelas, tidak menjadi 0 tanpa penjelasan', () {
        final result = MonetaryInputValidator.parseAndValidate(
          rawText: '250,75',
          currencyCode: 'MYR',
        );

        expect(result.isValid, isFalse);
        expect(result.hasUnsupportedFraction, isTrue);
        expect(result.fractionalPart, ',75');
        expect(result.errorMessage, contains('Nominal pecahan sen (,75) belum didukung'));
        expect(result.amount, isNot(0.0));
      });

      test('19.99 USD ditolak dengan pesan validasi jelas, tidak membengkak ke 1999', () {
        final result = MonetaryInputValidator.parseAndValidate(
          rawText: '19.99',
          currencyCode: 'USD',
        );

        expect(result.isValid, isFalse);
        expect(result.hasUnsupportedFraction, isTrue);
        expect(result.fractionalPart, '.99');
        expect(result.amount, isNot(1999.0));
      });

      test('150000 IDR dan 150.000 IDR unit utuh diterima tanpa eror', () {
        final resultPlain = MonetaryInputValidator.parseAndValidate(
          rawText: '150000',
          currencyCode: 'IDR',
        );
        expect(resultPlain.isValid, isTrue);
        expect(resultPlain.amount, 150000.0);

        final resultDotted = MonetaryInputValidator.parseAndValidate(
          rawText: '150.000',
          currencyCode: 'IDR',
        );
        expect(resultDotted.isValid, isTrue);
        expect(resultDotted.amount, 150000.0);
      });

      test('1500 JPY unit utuh diterima tanpa eror', () {
        final result = MonetaryInputValidator.parseAndValidate(
          rawText: '1500',
          currencyCode: 'JPY',
        );
        expect(result.isValid, isTrue);
        expect(result.amount, 1500.0);
      });

      test('150.00 SGD dengan pecahan nol diterima sebagai unit bulat 150', () {
        final result = MonetaryInputValidator.parseAndValidate(
          rawText: '150.00',
          currencyCode: 'SGD',
        );
        expect(result.isValid, isTrue);
        expect(result.amount, 150.0);
      });

      test('Input kosong atau tidak valid menghasilkan pesan error yang benar', () {
        final emptyRes = MonetaryInputValidator.parseAndValidate(
          rawText: '   ',
          currencyCode: 'IDR',
        );
        expect(emptyRes.isValid, isFalse);
        expect(emptyRes.errorMessage, contains('tidak boleh kosong'));

        final invalidRes = MonetaryInputValidator.parseAndValidate(
          rawText: 'abc',
          currencyCode: 'IDR',
        );
        expect(invalidRes.isValid, isFalse);
        expect(invalidRes.errorMessage, contains('valid'));
      });
    });

    group('2. Quick Capture Parser Safety', () {
      test('Input nominal pecahan "Kopi 150.50" terdeteksi pecahan dan tidak mencemari deskripsi', () {
        final parsedList = QuickCaptureParser.parse('Kopi 150.50');
        expect(parsedList.length, 1);

        final item = parsedList.first;
        expect(item.hasUnsupportedFraction, isTrue);
        expect(item.fractionalPart, '.50');
        expect(item.validationError, contains('Nominal pecahan (.50) belum didukung'));
        // Deskripsi tidak boleh memuat sisa ".50"
        expect(item.description, 'Kopi');
        expect(item.description, isNot(contains('.50')));
        expect(item.amount, 150.50);
      });

      test('Input nominal pecahan "Makan 250,75" terdeteksi pecahan', () {
        final parsedList = QuickCaptureParser.parse('Makan 250,75');
        expect(parsedList.length, 1);

        final item = parsedList.first;
        expect(item.hasUnsupportedFraction, isTrue);
        expect(item.fractionalPart, '.75');
        expect(item.description, 'Makan');
        expect(item.description, isNot(contains(',75')));
      });

      test('Input nominal "Langganan \$ 19.99" terdeteksi pecahan', () {
        final parsedList = QuickCaptureParser.parse('Langganan \$ 19.99');
        expect(parsedList.length, 1);

        final item = parsedList.first;
        expect(item.hasUnsupportedFraction, isTrue);
        expect(item.fractionalPart, '.99');
      });

      test('Unit utuh IDR/JPY pada Quick Capture tetap berfungsi sempurna', () {
        final p1 = QuickCaptureParser.parse('Kopi 18k').first;
        expect(p1.amount, 18000.0);
        expect(p1.hasUnsupportedFraction, isFalse);

        final p2 = QuickCaptureParser.parse('Gaji masuk 5 juta').first;
        expect(p2.amount, 5000000.0);
        expect(p2.hasUnsupportedFraction, isFalse);

        final p3 = QuickCaptureParser.parse('Beli batagor 8 ribu').first;
        expect(p3.amount, 8000.0);
        expect(p3.hasUnsupportedFraction, isFalse);

        final p4 = QuickCaptureParser.parse('Makan siang 150.000').first;
        expect(p4.amount, 150000.0);
        expect(p4.hasUnsupportedFraction, isFalse);

        final p5 = QuickCaptureParser.parse('Beli buku 1500').first;
        expect(p5.amount, 1500.0);
        expect(p5.hasUnsupportedFraction, isFalse);
      });
    });

    group('3. CSV Export Currency Code Verification', () {
      test('CSV export menyertakan header MataUang dan kode currency tiap baris', () {
        final state = RinariState();

        // Clear mock transactions
        while (state.transactions.isNotEmpty) {
          state.deleteTransaction(state.transactions.first.id);
        }

        final walletIdr = const Wallet(
          id: 'w_csv_idr',
          name: 'Dompet IDR',
          type: WalletType.cash,
          balance: 100000,
          currency: 'IDR',
        );
        final walletSgd = const Wallet(
          id: 'w_csv_sgd',
          name: 'Dompet SGD',
          type: WalletType.bank,
          balance: 50,
          currency: 'SGD',
        );
        state.addWallet(walletIdr);
        state.addWallet(walletSgd);

        state.addTransaction(TransactionItem(
          id: 'tx_csv_1',
          description: 'Makan Bakso',
          amount: 25000,
          type: TransactionType.expense,
          categoryId: 'food',
          walletId: walletIdr.id,
          journalId: state.activeJournalId,
          timestamp: DateTime(2026, 5, 20, 12, 0),
        ));

        state.addTransaction(TransactionItem(
          id: 'tx_csv_2',
          description: 'MRT Ride SGD',
          amount: 3,
          type: TransactionType.expense,
          categoryId: 'transport',
          walletId: walletSgd.id,
          journalId: state.activeJournalId,
          timestamp: DateTime(2026, 5, 20, 14, 0),
        ));

        final csv = state.exportTransactionsAsCsv();

        // Verifikasi header
        expect(csv, contains('ID,Tanggal,Waktu,Tipe,Deskripsi,Kategori,Nominal,Dompet,Jurnal,CatatanReflektif,MataUang'));

        // Verifikasi baris transaksi
        expect(csv, contains('tx_csv_1'));
        expect(csv, contains('25000'));
        expect(csv, contains('IDR'));

        expect(csv, contains('tx_csv_2'));
        expect(csv, contains('3'));
        expect(csv, contains('SGD'));
      });
    });
  });
}
