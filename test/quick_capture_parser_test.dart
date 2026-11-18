import 'package:flutter_test/flutter_test.dart';
import 'package:rinari_app/core/models/category_item.dart';
import 'package:rinari_app/core/parser/quick_capture_parser.dart';

void main() {
  group('QuickCaptureParser Tests', () {
    test('Ekstraksi transaksi sederhana: "Beli batagor 8 ribu"', () {
      final results = QuickCaptureParser.parse('Beli batagor 8 ribu');
      expect(results.length, 1);
      final item = results.first;
      expect(item.amount, 8000.0);
      expect(item.type, TransactionType.expense);
      expect(item.categoryId, 'food');
      expect(item.isNote, false);
      expect(item.description, 'Batagor');
    });

    test('Ekstraksi akhiran "k": "Kopi 18k"', () {
      final results = QuickCaptureParser.parse('Kopi 18k');
      expect(results.length, 1);
      final item = results.first;
      expect(item.amount, 18000.0);
      expect(item.type, TransactionType.expense);
      expect(item.categoryId, 'food');
    });

    test('Ekstraksi pemasukan: "Gaji masuk 5 juta"', () {
      final results = QuickCaptureParser.parse('Gaji masuk 5 juta');
      expect(results.length, 1);
      final item = results.first;
      expect(item.amount, 5000000.0);
      expect(item.type, TransactionType.income);
      expect(item.categoryId, 'salary');
    });

    test('Ekstraksi multi-transaksi: "Beli nasi goreng 15 ribu dan es teh 5 ribu"', () {
      final results = QuickCaptureParser.parse('Beli nasi goreng 15 ribu dan es teh 5 ribu');
      expect(results.length, 2);

      final item1 = results[0];
      expect(item1.amount, 15000.0);
      expect(item1.type, TransactionType.expense);
      expect(item1.categoryId, 'food');

      final item2 = results[1];
      expect(item2.amount, 5000.0);
      expect(item2.type, TransactionType.expense);
      expect(item2.categoryId, 'food');
    });

    test('Ekstraksi slang Indonesia: ceban, gocap, seceng', () {
      final ceban = QuickCaptureParser.parse('Beli pulsa ceban');
      expect(ceban.first.amount, 10000.0);

      final gocap = QuickCaptureParser.parse('Bensin gocap');
      expect(gocap.first.amount, 50000.0);
      expect(gocap.first.categoryId, 'transport');

      final seceng = QuickCaptureParser.parse('Parkir seceng');
      expect(seceng.first.amount, 1000.0);
    });

    test('Ekstraksi catatan reflektif tanpa nominal (Financial Note)', () {
      const noteText = 'Hari ini saya harus lebih hemat karena bulan depan ada pengeluaran besar.';
      final results = QuickCaptureParser.parse(noteText);
      expect(results.length, 1);
      final item = results.first;
      expect(item.isNote, true);
      expect(item.amount, 0.0);
      expect(item.type, TransactionType.note);
      expect(item.description, noteText);
    });

    test('Deteksi masukan ambigu: "50000"', () {
      final results = QuickCaptureParser.parse('50000');
      expect(results.length, 1);
      final item = results.first;
      expect(item.amount, 50000.0);
      expect(item.isAmbiguous, true);
    });

    test('Regression test: Format koma ribuan "Beli baju Rp 25,000" tidak terpecah', () {
      final results = QuickCaptureParser.parse('Beli baju Rp 25,000');
      expect(results.length, 1);
      final item = results.first;
      expect(item.amount, 25000.0);
      expect(item.description, 'Baju');
      expect(item.type, TransactionType.expense);
      expect(item.categoryId, 'shopping');
    });

    test('Regression test: Format koma desimal "Gaji masuk 2,5 juta" tidak terpecah', () {
      final results = QuickCaptureParser.parse('Gaji masuk 2,5 juta');
      expect(results.length, 1);
      final item = results.first;
      expect(item.amount, 2500000.0);
      expect(item.description, 'Gaji masuk');
      expect(item.type, TransactionType.income);
      expect(item.categoryId, 'salary');
    });

    test('Regression test: Pemetaan kategori "Beli barang 100 ribu" ke shopping', () {
      final results = QuickCaptureParser.parse('Beli barang 100 ribu');
      expect(results.length, 1);
      final item = results.first;
      expect(item.amount, 100000.0);
      expect(item.description, 'Barang');
      expect(item.categoryId, 'shopping');
    });

    test('Regression test: Multi-transaksi dengan koma klausa "Beli nasi 15k, es teh 5k"', () {
      final results = QuickCaptureParser.parse('Beli nasi 15k, es teh 5k');
      expect(results.length, 2);
      expect(results[0].amount, 15000.0);
      expect(results[1].amount, 5000.0);
    });

    test('Regression test: Normalisasi spasi ekstra pada "Transfer masuk 500rb dari Budi"', () {
      final results = QuickCaptureParser.parse('Transfer masuk 500rb dari Budi');
      expect(results.length, 1);
      expect(results.first.description, 'Transfer masuk dari Budi');
      expect(results.first.amount, 500000.0);
    });

    test('Phase 1.2 Suite 1: "Beli kopi 18k, roti 12k"', () {
      final results = QuickCaptureParser.parse('Beli kopi 18k, roti 12k');
      expect(results.length, 2);
      expect(results[0].description, 'Kopi');
      expect(results[0].amount, 18000.0);
      expect(results[0].type, TransactionType.expense);
      expect(results[0].categoryId, 'food');
      expect(results[1].description, 'Roti');
      expect(results[1].amount, 12000.0);
      expect(results[1].type, TransactionType.expense);
      expect(results[1].categoryId, 'food');
    });

    test('Phase 1.2 Suite 2: "Beli kopi 18k, dan roti 12k"', () {
      final results = QuickCaptureParser.parse('Beli kopi 18k, dan roti 12k');
      expect(results.length, 2);
      expect(results[0].description, 'Kopi');
      expect(results[0].amount, 18000.0);
      expect(results[1].description, 'Roti');
      expect(results[1].amount, 12000.0);
    });

    test('Phase 1.2 Suite 3: "Gaji 2,5 juta, bonus 500 ribu"', () {
      final results = QuickCaptureParser.parse('Gaji 2,5 juta, bonus 500 ribu');
      expect(results.length, 2);
      expect(results[0].description, 'Gaji');
      expect(results[0].amount, 2500000.0);
      expect(results[0].type, TransactionType.income);
      expect(results[0].categoryId, 'salary');
      expect(results[1].description, 'Bonus');
      expect(results[1].amount, 500000.0);
      expect(results[1].type, TransactionType.income);
      expect(results[1].categoryId, 'salary');
    });

    test('Phase 1.2 Suite 4: "Beli barang 25,000 dan ongkir 5,000"', () {
      final results = QuickCaptureParser.parse('Beli barang 25,000 dan ongkir 5,000');
      expect(results.length, 2);
      expect(results[0].description, 'Barang');
      expect(results[0].amount, 25000.0);
      expect(results[0].type, TransactionType.expense);
      expect(results[0].categoryId, 'shopping');
      expect(results[1].description, 'Ongkir');
      expect(results[1].amount, 5000.0);
      expect(results[1].type, TransactionType.expense);
      expect(results[1].categoryId, 'transport');
    });

    test('Phase 1.2 Suite 5: "Makan 15 ribu, transport 10 ribu, parkir 2 ribu"', () {
      final results = QuickCaptureParser.parse('Makan 15 ribu, transport 10 ribu, parkir 2 ribu');
      expect(results.length, 3);
      expect(results[0].description, 'Makan');
      expect(results[0].amount, 15000.0);
      expect(results[1].description, 'Transport');
      expect(results[1].amount, 10000.0);
      expect(results[2].description, 'Parkir');
      expect(results[2].amount, 2000.0);
    });
  });
}
