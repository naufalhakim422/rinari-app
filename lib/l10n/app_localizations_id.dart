// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get appTitle => 'RINARI — Your Everyday Money Journal';

  @override
  String get navHome => 'Beranda';

  @override
  String get navJournal => 'Jurnal';

  @override
  String get navInsights => 'Wawasan';

  @override
  String get navProfile => 'Profil';

  @override
  String get noJournal => 'Tanpa Jurnal';

  @override
  String get greetingMorning => 'Selamat Pagi';

  @override
  String get greetingAfternoon => 'Selamat Siang';

  @override
  String get greetingEvening => 'Selamat Sore';

  @override
  String get greetingNight => 'Selamat Malam';

  @override
  String activeJournalPrefix(String name) {
    return 'Jurnal: $name';
  }

  @override
  String reconciliationRequiredBadge(int count) {
    return 'Rekonsiliasi ($count)';
  }

  @override
  String reconciliationWarningBanner(int count) {
    return 'Ada $count dompet perlu rekonsiliasi kepemilikan. Ketuk untuk selesaikan.';
  }

  @override
  String get quickRecordNewExpense => 'Catat Pengeluaran Baru';

  @override
  String get quickRecordHint =>
      'Ketik \"Kopi 18k\" atau \"Makan siang 25rb\"...';

  @override
  String get walletsAndAccounts => 'Dompet & Rekening';

  @override
  String get manage => 'Kelola';

  @override
  String get recentActivity => 'Aktivitas Terbaru';

  @override
  String get viewAllJournal => 'Lihat Semua Jurnal';

  @override
  String get noTransactionsToday => 'Belum ada transaksi tercatat hari ini.';

  @override
  String get totalActiveBalance => 'TOTAL SALDO AKTIF';

  @override
  String get totalActiveBalanceMulti => 'TOTAL SALDO AKTIF (MULTI-MATA UANG)';

  @override
  String get showBalance => 'Tampilkan';

  @override
  String get hideBalance => 'Sembunyikan';

  @override
  String get income => 'Pemasukan';

  @override
  String get expense => 'Pengeluaran';

  @override
  String get searchHint => 'Cari catatan, nominal, atau nama...';

  @override
  String get filterAll => 'Semua';

  @override
  String get filterExpense => 'Pengeluaran';

  @override
  String get filterIncome => 'Pemasukan';

  @override
  String get filterNote => 'Catatan Refleksi';

  @override
  String get filterReset => 'Reset';

  @override
  String get periodAllTime => 'Semua Waktu';

  @override
  String get periodToday => 'Hari Ini';

  @override
  String get period7Days => '7 Hari';

  @override
  String get periodThisMonth => 'Bulan Ini';

  @override
  String get periodCustom => 'Pilih Tanggal';

  @override
  String get emptyJournalTitle => 'Tidak Ada Transaksi';

  @override
  String get emptyJournalFiltered =>
      'Tidak ditemukan catatan dengan filter yang dipilih. Coba reset filter.';

  @override
  String get emptyJournalMessage =>
      'Belum ada catatan jurnal. Mulai dengan satu kalimat singkat.';

  @override
  String get emptyJournalRecordNow => 'Catat Sekarang';

  @override
  String get today => 'Hari Ini';

  @override
  String get yesterday => 'Kemarin';

  @override
  String get reflectiveJournalNote => 'Catatan Jurnal Reflektif';

  @override
  String get quickCaptureTitle => 'Quick Capture';

  @override
  String get confirmNoteTitle => 'Konfirmasi Catatan';

  @override
  String get manualFormButton => 'Form Manual';

  @override
  String get quickCaptureHint =>
      'Ketik secepat bercerita...\nContoh: \"Beli kopi 18k\", \"Warteg 25rb sama parkir 2rb\"';

  @override
  String get analyzing => 'Menganalisis...';

  @override
  String get processInput => 'Proses Masukan';

  @override
  String get inspirationExamples => 'CONTOH INSPIRASI CEPAT';

  @override
  String originalText(String text) {
    return 'Teks Asli: \"$text\"';
  }

  @override
  String get rewriteInput => 'Ketik Ulang';

  @override
  String get saveNote => 'Simpan Catatan';

  @override
  String get saveTransaction => 'Simpan Transaksi';

  @override
  String saveMultipleNotes(int count) {
    return 'Simpan $count Catatan';
  }

  @override
  String get ambiguousWarning =>
      'Arah transaksi belum jelas. Pilih salah satu:';

  @override
  String get noActiveWalletWarning =>
      'Belum ada dompet aktif. Tambahkan dompet di menu Sumber Dana sebelum mencatat transaksi finansial.';

  @override
  String unsupportedFractionWarning(String desc, String part) {
    return 'Transaksi \"$desc\" memiliki nominal pecahan ($part) yang belum didukung. Hapus atau gunakan nominal bulat.';
  }

  @override
  String noteSavedSuccess(String desc) {
    return 'Tersimpan: $desc';
  }

  @override
  String multipleNotesSavedSuccess(int count) {
    return '$count catatan berhasil disimpan';
  }

  @override
  String get manualEntryTitle => 'Pencatatan Manual';

  @override
  String get noteTypeTab => 'Catatan';

  @override
  String get descLabel => 'Deskripsi Transaksi';

  @override
  String get descNoteLabel => 'Isi Catatan Refleksi';

  @override
  String get descHint => 'Misal: Kopi, Makan Siang...';

  @override
  String get descNoteHint => 'Tulis rencanamu...';

  @override
  String get amountLabel => 'Nominal';

  @override
  String get categoryLabel => 'Kategori';

  @override
  String get walletLabel => 'Sumber Dompet';

  @override
  String get descEmptyError => 'Deskripsi catatan tidak boleh kosong';

  @override
  String get selectActiveWalletError =>
      'Pilih dompet aktif sebelum menyimpan transaksi finansial';

  @override
  String get invalidAmountError => 'Masukkan nominal transaksi yang valid';

  @override
  String get save => 'Simpan';

  @override
  String get cancel => 'Batal';

  @override
  String get delete => 'Hapus';

  @override
  String get close => 'Tutup';

  @override
  String get transactionDetailTitle => 'Detail Catatan';

  @override
  String get edit => 'Ubah';

  @override
  String get deletePermanently => 'Hapus Permanen';

  @override
  String get deleteConfirmTitle => 'Hapus Catatan?';

  @override
  String deleteConfirmMessage(String desc) {
    return 'Catatan \"$desc\" akan dihapus permanen dan saldo dompet akan dikembalikan.';
  }

  @override
  String get deleteSuccess => 'Catatan berhasil dihapus';

  @override
  String get saveChangesSuccess => 'Perubahan catatan berhasil disimpan';

  @override
  String get amountMustBePositive => 'Nominal transaksi harus lebih dari 0';

  @override
  String get timeCreated => 'Waktu Dicatat';

  @override
  String get journalContext => 'Konteks Jurnal';

  @override
  String get rawInputTextLabel => 'Teks Input Asli';

  @override
  String get reflectiveNoteBadge => 'CATATAN REFLEKSI';

  @override
  String get saveChanges => 'Simpan Perubahan';

  @override
  String get journalContextTitle => 'Konteks Jurnal';

  @override
  String get financialContextSeparation => 'Pemisahan Konteks Keuangan';

  @override
  String get journalSubtitle =>
      'Gunakan jurnal berbeda untuk memisahkan pengeluaran pribadi dari usaha freelance atau rencana liburan.';

  @override
  String get activeBadge => 'AKTIF';

  @override
  String get createJournal => 'Buat Jurnal Baru';

  @override
  String get createJournalDialogTitle => 'Buat Jurnal Konteks Baru';

  @override
  String get journalNameLabel => 'Nama Jurnal';

  @override
  String get journalNameHint => 'Misal: Usaha Kopi, Liburan Jepang';

  @override
  String get journalDescLabel => 'Deskripsi Singkat';

  @override
  String get journalDescHint => 'Tujuan pemisahan catatan ini...';

  @override
  String get createJournalSubmit => 'Buat Jurnal';

  @override
  String get renameJournalTitle => 'Ubah Nama Jurnal';

  @override
  String get renameAndDesc => 'Ubah Nama & Deskripsi';

  @override
  String get archiveJournalOption => 'Arsipkan Jurnal';

  @override
  String get archiveJournalTitle => 'Arsipkan Jurnal?';

  @override
  String archiveJournalMessage(String name) {
    return 'Jurnal \"$name\" akan diarsipkan dan disembunyikan dari daftar aktif. Seluruh data transaksi dan dompet historis tetap aman.';
  }

  @override
  String get cannotArchiveDefaultJournal =>
      'Jurnal utama tidak dapat diarsipkan.';

  @override
  String journalArchivedSuccess(String name) {
    return 'Jurnal \"$name\" berhasil diarsipkan';
  }

  @override
  String journalSwitchedSuccess(String name) {
    return 'Jurnal aktif beralih ke \"$name\"';
  }

  @override
  String archivedJournalsSection(int count) {
    return 'Jurnal Diarsipkan ($count)';
  }

  @override
  String get archivedJournalsSubtitle =>
      'Jurnal yang diarsipkan disembunyikan dari pilihan aktif. Data historis transaksi dan dompetnya tetap aman dan utuh.';

  @override
  String get unarchive => 'Aktifkan';

  @override
  String unarchiveSuccess(String name) {
    return 'Jurnal \"$name\" telah diaktifkan kembali';
  }

  @override
  String get manageFundsTitle => 'Kelola Sumber Dana';

  @override
  String get activeJournalPrefixLabel => 'Jurnal Aktif: ';

  @override
  String get pendingReconTitle => 'Rekonsiliasi Kepemilikan Dompet';

  @override
  String pendingReconDesc(int count) {
    return 'Ditemukan $count dompet yang memerlukan penegasan alokasi kepemilikan antarjurnal. Selesaikan segera agar saldo terhitung akurat.';
  }

  @override
  String get resolveNow => 'Selesaikan Sekarang';

  @override
  String get activeWalletsSection => 'Dompet Aktif Jurnal Ini';

  @override
  String activeWalletsSubtitle(String name) {
    return 'Sumber dana yang langsung dapat digunakan untuk mencatat pengeluaran di jurnal $name.';
  }

  @override
  String get addNewWallet => 'Tambah Dompet Baru';

  @override
  String get defaultWalletBadge => 'DEFAULT';

  @override
  String get archivedWalletsSection => 'Dompet Diarsipkan';

  @override
  String get archivedWalletsSubtitle =>
      'Dompet yang dinonaktifkan tidak muncul pada pilihan input transaksi baru. Data historis transaksi tetap aman dan utuh.';

  @override
  String get noArchivedWallets => 'Tidak ada dompet yang diarsipkan.';

  @override
  String get archiveWallet => 'Arsipkan Dompet';

  @override
  String get setAsDefaultWallet => 'Jadikan Dompet Utama';

  @override
  String get archiveWalletConfirmTitle => 'Arsipkan Dompet?';

  @override
  String archiveWalletConfirmMessage(String name) {
    return 'Dompet \"$name\" akan disembunyikan dari pilihan transaksi baru. Riwayat transaksi masa lalu tetap tersimpan utuh.';
  }

  @override
  String walletArchivedSuccess(String name) {
    return 'Dompet \"$name\" berhasil diarsipkan';
  }

  @override
  String walletSetDefaultSuccess(String name) {
    return 'Dompet \"$name\" sekarang menjadi dompet default';
  }

  @override
  String walletUnarchivedSuccess(String name) {
    return 'Dompet \"$name\" diaktifkan kembali';
  }

  @override
  String get cannotArchiveSingleWallet =>
      'Tidak dapat mengarsipkan satu-satunya dompet aktif.';

  @override
  String get addWalletTitle => 'Tambah Dompet Baru';

  @override
  String get walletNameLabel => 'Nama Dompet';

  @override
  String get walletNameHint => 'Misal: Dompet Saku, BCA Utama, GoPay';

  @override
  String get walletTypeLabel => 'Jenis Dompet';

  @override
  String get typeCash => 'Kas Tunai (Cash)';

  @override
  String get typeBank => 'Rekening Bank (Bank)';

  @override
  String get typeEwallet => 'Dompet Digital (E-Wallet)';

  @override
  String get typeSavings => 'Tabungan Khusus (Savings)';

  @override
  String get initialBalanceLabel => 'Saldo Awal';

  @override
  String get initialBalanceHint => '0 jika belum ada saldo';

  @override
  String get currencyLabel => 'Mata Uang Dompet';

  @override
  String currencyHint(String code) {
    return 'Mata uang bawaan mengikuti pengaturan profil ($code).';
  }

  @override
  String get walletNameEmptyError => 'Nama dompet tidak boleh kosong';

  @override
  String get initialBalanceNegativeError => 'Saldo awal tidak boleh negatif';

  @override
  String walletAddedSuccess(String name, String journal) {
    return 'Dompet \"$name\" berhasil ditambahkan ke jurnal $journal';
  }

  @override
  String get saveWallet => 'Simpan Dompet';

  @override
  String get reconcileWalletTitle => 'Rekonsiliasi Kepemilikan Dompet';

  @override
  String get reconcileWalletSubtitle =>
      'Dompet ini digunakan sebelum pemisahan jurnal multi-konteks. Tentukan apakah dompet ini sepenuhnya milik satu jurnal atau saldo awalnya dibagi ke beberapa jurnal.';

  @override
  String get modeSingleTitle => 'Milik Sepenuhnya 1 Jurnal';

  @override
  String get modeSingleSubtitle =>
      'Seluruh saldo awal historis dialokasikan ke jurnal yang Anda pilih.';

  @override
  String get modeSplitTitle => 'Bagi Saldo Awal ke Beberapa Jurnal';

  @override
  String get modeSplitSubtitle =>
      'Buat companion wallet otomatis pada jurnal lain dengan membagi saldo awal secara sadar.';

  @override
  String get selectOwnerJournal => 'Pilih Jurnal Pemilik';

  @override
  String allocateInitialBalance(String currency) {
    return 'Alokasikan Saldo Awal ($currency)';
  }

  @override
  String historicalTotal(String amount) {
    return 'Total Historis: $amount';
  }

  @override
  String currentTotal(String amount) {
    return 'Total Alokasi: $amount';
  }

  @override
  String remainingAllocation(String amount) {
    return 'Selisih: $amount';
  }

  @override
  String get allocationNegativeError => 'Nilai alokasi tidak boleh negatif';

  @override
  String get allocationMismatchError =>
      'Total alokasi harus persis sama dengan total saldo historis';

  @override
  String get confirmReconciliation => 'Konfirmasi Rekonsiliasi';

  @override
  String reconciliationSuccess(String name) {
    return 'Rekonsiliasi dompet \"$name\" berhasil diselesaikan';
  }

  @override
  String get insightsTitle => 'Wawasan & Refleksi Keuangan';

  @override
  String get insightsSubtitle =>
      'Analisis pengeluaran dan arus kas bulan berjalan.';

  @override
  String get weeklyReflectionTitle => 'Refleksi Keuangan Minggu Ini';

  @override
  String reflectionWithData(String category, String rate) {
    return 'Pengeluaran terbesarmu dialokasikan ke \"$category\". Kamu berhasil mempertahankan tingkat tabungan di angka $rate%.';
  }

  @override
  String get reflectionEmpty =>
      'Belum cukup transaksi untuk membentuk pola analisis. Terus catat aktivitas harianmu!';

  @override
  String get cashFlowMonthly => 'Arus Kas Bulan Berjalan';

  @override
  String cashFlowMonthlyWithCurrency(String currency) {
    return 'Arus Kas Bulan Berjalan ($currency)';
  }

  @override
  String get totalIncome => 'Total Pemasukan';

  @override
  String get totalExpense => 'Total Pengeluaran';

  @override
  String get netCashFlow => 'Sisa Arus Kas Bersih';

  @override
  String get expenseComposition => 'Distribusi Kategori Pengeluaran';

  @override
  String expenseCompositionWithCurrency(String currency) {
    return 'Distribusi Kategori Pengeluaran ($currency)';
  }

  @override
  String get noExpenseData => 'Belum ada data pengeluaran bulan ini.';

  @override
  String get editUserProfile => 'Ubah Profil Pengguna';

  @override
  String get changePhoto => 'Ganti Foto';

  @override
  String get chooseGalleryPhoto => 'Pilih Foto Galeri';

  @override
  String get deletePersonalPhoto => 'Hapus Foto Pribadi';

  @override
  String get userNameLabel => 'Nama Pengguna';

  @override
  String get userNameHint => 'Masukkan nama Anda';

  @override
  String get rinariAvatarOptions => 'Pilihan Avatar Ilustratif RINARI';

  @override
  String get profileUpdatedSuccess => 'Profil berhasil diperbarui';

  @override
  String get personalModeOffline => 'Personal Mode • Offline-First';

  @override
  String get editProfileTooltip => 'Ubah Profil';

  @override
  String get totalTransactions => 'Total Transaksi';

  @override
  String get activeWallets => 'Dompet Aktif';

  @override
  String get journalContexts => 'Konteks Jurnal';

  @override
  String get accountPackageTitle => 'Paket Akun RINARI';

  @override
  String get freeTierActive => 'FREE TIER AKTIF';

  @override
  String get freeTierDesc =>
      'Semua fitur esensial pencatatan, multi-dompet, refleksi jurnal, dan ekspor CSV dapat Anda nikmati tanpa batas dan tanpa biaya.';

  @override
  String get viewProRoadmap => 'Lihat Rencana Fitur Pro (Masa Depan)';

  @override
  String get managementSection => 'MANAJEMEN';

  @override
  String get walletManagement => 'Manajemen Dompet';

  @override
  String walletsSavedSubtitle(int count) {
    return '$count dompet tersimpan';
  }

  @override
  String journalContextSubtitle(int count) {
    return '$count konteks pembukuan aktif';
  }

  @override
  String get fullSettings => 'Pengaturan Lengkap';

  @override
  String get fullSettingsSubtitle =>
      'Personalisasi tema, tanggal, pengingat, dan data';

  @override
  String get settingsTitle => 'Pengaturan';

  @override
  String get appearanceSection => 'TAMPILAN & PREFERENSI';

  @override
  String get displayMode => 'Mode Tampilan';

  @override
  String get themeSystem => 'Mengikuti Sistem';

  @override
  String get themeSystemDesc =>
      'Tema otomatis menyesuaikan pengaturan perangkat';

  @override
  String get themeLight => 'Terang (Light Mode)';

  @override
  String get themeLightDesc => 'Latar bersih #FAF9F6 dengan tinta gelap';

  @override
  String get themeDark => 'Gelap (OLED Dark Mode)';

  @override
  String get themeDarkDesc => 'Latar hitam pekat #0D0D0F ramah baterai OLED';

  @override
  String get dateFormat => 'Format Tanggal';

  @override
  String get selectDateFormat => 'Pilih Format Tanggal';

  @override
  String get defaultWalletCurrency => 'Mata Uang Bawaan Dompet Baru';

  @override
  String get defaultWalletCurrencyDesc =>
      'Menentukan mata uang awal secara otomatis saat Anda membuat dompet baru. Mengubah preferensi ini TIDAK akan mengubah mata uang, nominal, atau saldo dompet dan riwayat transaksi yang sudah ada.';

  @override
  String get appLanguage => 'Bahasa Aplikasi';

  @override
  String get reminderSection => 'PENGINGAT & KEBIASAAN';

  @override
  String get dailyJournalReminder => 'Pengingat Jurnal Harian';

  @override
  String get dailyJournalReminderDesc =>
      'Notifikasi santai setiap malam untuk membantu membangun kebiasaan mencatat tanpa rasa bersalah.';

  @override
  String reminderActive(String time) {
    return 'Aktif pukul $time';
  }

  @override
  String get reminderInactive => 'Nonaktif';

  @override
  String get reminderTime => 'Waktu Pengingat';

  @override
  String get activeDays => 'Hari Aktif';

  @override
  String get saveReminder => 'Simpan Pengingat';

  @override
  String get reminderSavedSuccess => 'Pengaturan pengingat berhasil disimpan';

  @override
  String get dataAndPrivacySection => 'DATA & PRIVASI';

  @override
  String get exportTransactionsCsv => 'Ekspor Transaksi (CSV)';

  @override
  String get exportTransactionsSubtitle =>
      'Unduh atau bagikan seluruh riwayat jurnal ini ke CSV';

  @override
  String get exportTransactionsDialogTitle => 'Ekspor Data Transaksi';

  @override
  String exportEmptyMessage(String journal) {
    return 'Belum ada catatan transaksi di jurnal \"$journal\" untuk diekspor ke file CSV.';
  }

  @override
  String exportReadyMessage(int count, String journal) {
    return '$count catatan transaksi dari jurnal \"$journal\" siap diekspor dalam format file CSV standar (RFC 4180).';
  }

  @override
  String get exportColumnsPreview =>
      'Kolom: ID, Tanggal, Waktu, Tipe, Deskripsi, Kategori, Nominal, Dompet, Jurnal, Catatan, MataUang';

  @override
  String get copyCsv => 'Salin';

  @override
  String get saveOrShareCsv => 'Simpan / Bagikan CSV';

  @override
  String csvCopiedSuccess(int count, String journal) {
    return 'Berhasil: $count baris CSV jurnal \"$journal\" telah disalin ke Clipboard!';
  }

  @override
  String csvFileReady(String fileName) {
    return 'File $fileName siap disimpan atau dibagikan.';
  }

  @override
  String csvExportFailed(String error) {
    return 'Gagal mengekspor file CSV: $error';
  }

  @override
  String get offlineStorageAndPrivacy => 'Penyimpanan Offline & Privasi';

  @override
  String get offlineStorageSubtitle =>
      '100% data tersimpan lokal di perangkat Anda';

  @override
  String get offlineStorageExplanation =>
      'RINARI dibangun dengan arsitektur Offline-First murni:\n\n• Seluruh data dompet, transaksi, dan refleksi jurnal hanya disimpan di memori internal perangkat Anda.\n• Tidak ada transmisi data ke server analitik atau pihak ketiga.\n• Anda memegang kendali penuh untuk mengekspor atau menghapus seluruh catatan kapan saja.';

  @override
  String get iUnderstand => 'Saya Mengerti';

  @override
  String get dangerZoneSection => 'ZONA BAHAYA';

  @override
  String get resetAllData => 'Hapus & Reset Seluruh Data';

  @override
  String get resetAllDataSubtitle =>
      'Bersihkan semua catatan, dompet, dan kembalikan ke awal';

  @override
  String get resetAllDataConfirmTitle => 'Hapus Seluruh Data?';

  @override
  String get resetAllDataConfirmMessage =>
      'Peringatan: Seluruh data catatan, riwayat transaksi, dompet, dan profil akan dibersihkan permanen dan dikembalikan ke kondisi awal aplikasi.\n\nTindakan ini tidak dapat dibatalkan.';

  @override
  String get resetAllDataSuccess =>
      'Seluruh data lokal telah dibersihkan dan dipulihkan ke awal.';

  @override
  String get supportSection => 'DUKUNGAN & TENTANG';

  @override
  String get helpCenter => 'Pusat Bantuan & FAQ';

  @override
  String get helpCenterSubtitle => 'Panduan penggunaan dan pertanyaan umum';

  @override
  String get helpCenterTitle => 'Pusat Bantuan RINARI';

  @override
  String get sendFeedback => 'Kirim Masukan';

  @override
  String get sendFeedbackSubtitle =>
      'Beri tahu kami saran perbaikan atau ide fitur';

  @override
  String get sendFeedbackDialogTitle => 'Kirim Masukan';

  @override
  String get sendFeedbackPrompt =>
      'Kami senang mendengar masukan Anda untuk menyempurnakan RINARI.';

  @override
  String get sendFeedbackHint => 'Tulis ide, kritik, atau saran Anda...';

  @override
  String get sendFeedbackSuccess =>
      'Terima kasih! Masukan Anda sangat berharga bagi kami.';

  @override
  String get privacyPolicy => 'Kebijakan Privasi';

  @override
  String get privacyPolicySubtitle =>
      'Transparansi perlindungan data pribadi Anda';

  @override
  String get aboutRinari => 'Tentang RINARI';

  @override
  String get aboutRinariSubtitle => 'Versi 1.0.0+1 (Offline-First Edition)';

  @override
  String get aboutRinariDescription =>
      'Aplikasi jurnal keuangan harian berbasis refleksi dan bahasa alami. Dirancang untuk membangun kesadaran finansial yang tenang dan bermakna.';

  @override
  String get proRoadmapTitle => 'Rencana Masa Depan: RINARI Pro';

  @override
  String get proRoadmapDesc =>
      'RINARI berkomitmen menjaga seluruh fitur dasar gratis dan offline selamanya. Di masa mendatang, paket Pro opsional akan menghadirkan kapabilitas AI lanjutan:';

  @override
  String get failedPickPhoto =>
      'Gagal memilih foto: format tidak didukung atau dibatalkan.';

  @override
  String get appMotto => 'RINARI — Your Everyday Money Journal';

  @override
  String get appVersionInfo => 'Versi 1.0.0+1 (Offline-First Edition)';

  @override
  String get personalizationSection => 'PERSONALISASI';

  @override
  String get accountAndSecuritySection => 'AKUN & KEAMANAN';

  @override
  String get profileInfo => 'Informasi Profil';

  @override
  String customPhotoSubtitle(String name) {
    return '$name (Foto Pribadi)';
  }

  @override
  String presetAvatarSubtitle(String name, String preset) {
    return '$name ($preset)';
  }

  @override
  String get personalModeStatus => 'Status Personal Mode';

  @override
  String get personalModeStatusSubtitle => 'Aktif • 100% Offline di Perangkat';

  @override
  String get cloudAccountTitle => 'Akun Cloud & Kata Sandi';

  @override
  String get cloudAccountSubtitle =>
      'Segera Hadir di Rilis Mendatang (Opsional)';

  @override
  String get cloudAccountNotice =>
      'Fitur akun cloud opsional akan hadir di versi mendatang tanpa mengubah model offline saat ini.';

  @override
  String get exportJournalCsvTitle => 'Ekspor Data Jurnal (CSV)';

  @override
  String get exportJournalCsvSubtitle =>
      'Salin seluruh riwayat pembukuan format CSV';

  @override
  String get localStorageInfoTitle => 'Informasi Penyimpanan Lokal';

  @override
  String get localStorageInfoSubtitle =>
      'Tersimpan lokal di memori internal perangkat';

  @override
  String get deleteAllDataTitle => 'Hapus Seluruh Data';

  @override
  String get deleteAllDataSubtitle =>
      'Bersihkan seluruh riwayat transaksi & reset akun';

  @override
  String get helpAndInfoSection => 'BANTUAN & INFORMASI';

  @override
  String get faqQ1 => 'Bagaimana cara kerja Quick Capture?';

  @override
  String get faqA1 =>
      'Cukup ketik pengeluaran atau pemasukan dengan bahasa santai, seperti \"Beli kopi 18k\" atau \"Makan siang 25rb sama parkir 2rb\". Sistem akan otomatis mengekstrak nominal, kategori, dan deskripsi.';

  @override
  String get faqQ2 => 'Apa bedanya transaksi dengan catatan jurnal?';

  @override
  String get faqA2 =>
      'Catatan jurnal adalah renungan emosional tentang uang (\"Hari ini harus lebih hemat\") tanpa nominal, sedangkan transaksi mencatat nominal riil yang memengaruhi saldo dompet.';

  @override
  String get faqQ3 => 'Apakah data saya aman?';

  @override
  String get faqA3 =>
      'Sangat aman. Data tersimpan 100% di penyimpanan internal perangkat Anda tanpa pelacakan atau server backend.';

  @override
  String get privacyPolicyTitle => 'Kebijakan Privasi RINARI';

  @override
  String get privacyPolicyContent =>
      'Prinsip Privasi Kami Sederhana:\n\n1. Data Keuangan adalah Hak Pribadi: Tidak ada data transaksi yang dijual, disewakan, atau dianalisis untuk profil iklan.\n2. Nol Pelacakan Pihak Ketiga: RINARI tidak memasang SDK analitik invasif.\n3. Hak Ekspor & Hapus Penuh: Anda memiliki kontrol mutlak untuk mengekspor data ke CSV atau menghapusnya kapan pun.';

  @override
  String get sendFeedbackButton => 'Kirim';

  @override
  String defaultWalletCurrencySubtitle(String currency) {
    return '$currency • Hanya untuk dompet baru';
  }

  @override
  String reminderSubtitleActive(String time) {
    return 'Aktif • Setiap hari pukul $time';
  }

  @override
  String get reminderSubtitleInactive => 'Nonaktif';

  @override
  String get dayMon => 'Sen';

  @override
  String get dayTue => 'Sel';

  @override
  String get dayWed => 'Rab';

  @override
  String get dayThu => 'Kam';

  @override
  String get dayFri => 'Jum';

  @override
  String get daySat => 'Sab';

  @override
  String get daySun => 'Min';

  @override
  String get reconConfirmDialogTitle => 'Konfirmasi Rekonsiliasi Dompet';

  @override
  String reconConfirmDialogMessage(String name) {
    return 'Anda akan menyelesaikan rekonsiliasi untuk dompet \"$name\" dengan alokasi saldo awal:';
  }

  @override
  String get reconConfirmDialogLockNotice =>
      'Tindakan ini akan mengunci kepemilikan dompet dan menyelaraskan seluruh transaksi historis. Lanjutkan?';

  @override
  String get reconSelectMethodTitle => 'Pilih Metode Rekonsiliasi';

  @override
  String get reconExcludedLiquidityNotice =>
      'Perhatian: Saldo dompet ini sementara dikecualikan dari total likuiditas seluruh jurnal hingga rekonsiliasi selesai.';

  @override
  String get statusAmbiguousBadge => 'STATUS AMBIGU';

  @override
  String allocateForJournal(String journal, String currency) {
    return 'Alokasi untuk $journal ($currency)';
  }

  @override
  String journalCreatedSuccess(String name) {
    return 'Jurnal \"$name\" berhasil dibuat';
  }

  @override
  String journalRenamedSuccess(String name) {
    return 'Jurnal diubah menjadi \"$name\"';
  }

  @override
  String get journalOptionsTooltip => 'Opsi Jurnal';

  @override
  String get journalBadgeArchived => 'DIARSIPKAN';

  @override
  String noWalletsInJournalDesc(String name) {
    return 'Jurnal \"$name\" belum memiliki dompet atau rekening. Tambahkan dompet (Cash, Bank, E-Wallet, Savings) untuk mulai mencatat keuangan.';
  }

  @override
  String get walletBadgeNeedsReconciliation => 'Perlu Rekonsiliasi';

  @override
  String destinationJournalPrefix(String name) {
    return 'Dimasukkan ke Jurnal: $name';
  }

  @override
  String archivedItemLabel(String name) {
    return '$name (Diarsipkan)';
  }

  @override
  String get avatarPresetMonogram => 'Monogram R';

  @override
  String get avatarPresetLeaf => 'Daun Tumbuh';

  @override
  String get avatarPresetVault => 'Brankas Aman';

  @override
  String get avatarPresetGrowth => 'Pertumbuhan';

  @override
  String get avatarPresetCompass => 'Kompas Arah';

  @override
  String get avatarPresetJournal => 'Buku Jurnal';

  @override
  String get avatarPresetZen => 'Ketenangan';

  @override
  String get avatarPresetUser => 'Siluet Profil';

  @override
  String get reminderNotificationTitle => 'Jurnal Keuangan RINARI';

  @override
  String get reminderNotificationBody =>
      'Ada pengeluaran atau pemasukan yang belum dicatat hari ini? Yuk luangkan waktu sejenak.';

  @override
  String get reminderPermissionDenied =>
      'Izin notifikasi belum diaktifkan. Buka Pengaturan untuk mengizinkan.';

  @override
  String get reminderPermissionRequired => 'Izin Notifikasi Diperlukan';

  @override
  String get reminderPermissionDesc =>
      'Aktifkan izin notifikasi agar RINARI dapat mengingatkanmu mengisi jurnal keuangan tepat waktu.';

  @override
  String get reminderPermissionSettingsButton => 'Buka Pengaturan';

  @override
  String get reminderNoDaysSelected =>
      'Pilih minimal satu hari untuk mengaktifkan pengingat';

  @override
  String reminderScheduledStatus(String daysCount, String time) {
    return 'Pengingat dijadwalkan untuk $daysCount hari pada $time';
  }

  @override
  String get reminderScheduleFailed => 'Gagal menjadwalkan pengingat';

  @override
  String get addReminder => 'Tambah Pengingat';

  @override
  String get deleteReminder => 'Hapus Pengingat';

  @override
  String get deleteReminderConfirmTitle => 'Hapus Pengingat?';

  @override
  String deleteReminderConfirmMessage(String title) {
    return 'Apakah kamu yakin ingin menghapus pengingat \"$title\"?';
  }

  @override
  String get reminderTitleLabel => 'Judul Pengingat';

  @override
  String get reminderTitleHint => 'Contoh: Jurnal Malam';

  @override
  String get reminderTitleRequired => 'Judul tidak boleh kosong';

  @override
  String get reminderBodyLabel => 'Pesan Pengingat';

  @override
  String get reminderBodyHint => 'Contoh: Sudah catat pengeluaran hari ini?';

  @override
  String get reminderBodyRequired => 'Pesan tidak boleh kosong';

  @override
  String get reminderSoundSection => 'Pilihan Suara Notifikasi';

  @override
  String get reminderSoundCustom => 'Melodi Khas RINARI';

  @override
  String get reminderSoundCustomDesc => 'Nada santai dan ramah bawaan RINARI';

  @override
  String get reminderSoundDefault => 'Bawaan Sistem';

  @override
  String get reminderSoundDefaultDesc => 'Suara notifikasi standar perangkat';

  @override
  String get reminderSoundSilent => 'Hening';

  @override
  String get reminderSoundSilentDesc => 'Tanpa nada dering dan getaran';

  @override
  String get reminderListTitle => 'Daftar Pengingat';

  @override
  String get reminderListEmpty => 'Belum ada pengingat terjadwal';

  @override
  String get reminderListEmptyDesc =>
      'Tambahkan pengingat untuk membantumu mencatat keuangan tepat waktu.';

  @override
  String get reminderSaved => 'Pengingat berhasil disimpan';

  @override
  String get reminderDeleted => 'Pengingat berhasil dihapus';

  @override
  String reminderSubtitleMultiple(String count) {
    return '$count pengingat aktif';
  }
}
