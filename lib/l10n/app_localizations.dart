import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_id.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('id')
  ];

  /// No description provided for @appTitle.
  ///
  /// In id, this message translates to:
  /// **'RINARI — Your Everyday Money Journal'**
  String get appTitle;

  /// No description provided for @navHome.
  ///
  /// In id, this message translates to:
  /// **'Beranda'**
  String get navHome;

  /// No description provided for @navJournal.
  ///
  /// In id, this message translates to:
  /// **'Jurnal'**
  String get navJournal;

  /// No description provided for @navInsights.
  ///
  /// In id, this message translates to:
  /// **'Wawasan'**
  String get navInsights;

  /// No description provided for @navProfile.
  ///
  /// In id, this message translates to:
  /// **'Profil'**
  String get navProfile;

  /// No description provided for @noJournal.
  ///
  /// In id, this message translates to:
  /// **'Tanpa Jurnal'**
  String get noJournal;

  /// No description provided for @greetingMorning.
  ///
  /// In id, this message translates to:
  /// **'Selamat Pagi'**
  String get greetingMorning;

  /// No description provided for @greetingAfternoon.
  ///
  /// In id, this message translates to:
  /// **'Selamat Siang'**
  String get greetingAfternoon;

  /// No description provided for @greetingEvening.
  ///
  /// In id, this message translates to:
  /// **'Selamat Sore'**
  String get greetingEvening;

  /// No description provided for @greetingNight.
  ///
  /// In id, this message translates to:
  /// **'Selamat Malam'**
  String get greetingNight;

  /// No description provided for @activeJournalPrefix.
  ///
  /// In id, this message translates to:
  /// **'Jurnal: {name}'**
  String activeJournalPrefix(String name);

  /// No description provided for @reconciliationRequiredBadge.
  ///
  /// In id, this message translates to:
  /// **'Rekonsiliasi ({count})'**
  String reconciliationRequiredBadge(int count);

  /// No description provided for @reconciliationWarningBanner.
  ///
  /// In id, this message translates to:
  /// **'Ada {count} dompet perlu rekonsiliasi kepemilikan. Ketuk untuk selesaikan.'**
  String reconciliationWarningBanner(int count);

  /// No description provided for @quickRecordNewExpense.
  ///
  /// In id, this message translates to:
  /// **'Catat Pengeluaran Baru'**
  String get quickRecordNewExpense;

  /// No description provided for @quickRecordHint.
  ///
  /// In id, this message translates to:
  /// **'Ketik \"Kopi 18k\" atau \"Makan siang 25rb\"...'**
  String get quickRecordHint;

  /// No description provided for @walletsAndAccounts.
  ///
  /// In id, this message translates to:
  /// **'Dompet & Rekening'**
  String get walletsAndAccounts;

  /// No description provided for @manage.
  ///
  /// In id, this message translates to:
  /// **'Kelola'**
  String get manage;

  /// No description provided for @recentActivity.
  ///
  /// In id, this message translates to:
  /// **'Aktivitas Terbaru'**
  String get recentActivity;

  /// No description provided for @viewAllJournal.
  ///
  /// In id, this message translates to:
  /// **'Lihat Semua Jurnal'**
  String get viewAllJournal;

  /// No description provided for @noTransactionsToday.
  ///
  /// In id, this message translates to:
  /// **'Belum ada transaksi tercatat hari ini.'**
  String get noTransactionsToday;

  /// No description provided for @totalActiveBalance.
  ///
  /// In id, this message translates to:
  /// **'TOTAL SALDO AKTIF'**
  String get totalActiveBalance;

  /// No description provided for @totalActiveBalanceMulti.
  ///
  /// In id, this message translates to:
  /// **'TOTAL SALDO AKTIF (MULTI-MATA UANG)'**
  String get totalActiveBalanceMulti;

  /// No description provided for @showBalance.
  ///
  /// In id, this message translates to:
  /// **'Tampilkan'**
  String get showBalance;

  /// No description provided for @hideBalance.
  ///
  /// In id, this message translates to:
  /// **'Sembunyikan'**
  String get hideBalance;

  /// No description provided for @income.
  ///
  /// In id, this message translates to:
  /// **'Pemasukan'**
  String get income;

  /// No description provided for @expense.
  ///
  /// In id, this message translates to:
  /// **'Pengeluaran'**
  String get expense;

  /// No description provided for @searchHint.
  ///
  /// In id, this message translates to:
  /// **'Cari catatan, nominal, atau nama...'**
  String get searchHint;

  /// No description provided for @filterAll.
  ///
  /// In id, this message translates to:
  /// **'Semua'**
  String get filterAll;

  /// No description provided for @filterExpense.
  ///
  /// In id, this message translates to:
  /// **'Pengeluaran'**
  String get filterExpense;

  /// No description provided for @filterIncome.
  ///
  /// In id, this message translates to:
  /// **'Pemasukan'**
  String get filterIncome;

  /// No description provided for @filterNote.
  ///
  /// In id, this message translates to:
  /// **'Catatan Refleksi'**
  String get filterNote;

  /// No description provided for @filterReset.
  ///
  /// In id, this message translates to:
  /// **'Reset'**
  String get filterReset;

  /// No description provided for @periodAllTime.
  ///
  /// In id, this message translates to:
  /// **'Semua Waktu'**
  String get periodAllTime;

  /// No description provided for @periodToday.
  ///
  /// In id, this message translates to:
  /// **'Hari Ini'**
  String get periodToday;

  /// No description provided for @period7Days.
  ///
  /// In id, this message translates to:
  /// **'7 Hari'**
  String get period7Days;

  /// No description provided for @periodThisMonth.
  ///
  /// In id, this message translates to:
  /// **'Bulan Ini'**
  String get periodThisMonth;

  /// No description provided for @periodCustom.
  ///
  /// In id, this message translates to:
  /// **'Pilih Tanggal'**
  String get periodCustom;

  /// No description provided for @emptyJournalTitle.
  ///
  /// In id, this message translates to:
  /// **'Tidak Ada Transaksi'**
  String get emptyJournalTitle;

  /// No description provided for @emptyJournalFiltered.
  ///
  /// In id, this message translates to:
  /// **'Tidak ditemukan catatan dengan filter yang dipilih. Coba reset filter.'**
  String get emptyJournalFiltered;

  /// No description provided for @emptyJournalMessage.
  ///
  /// In id, this message translates to:
  /// **'Belum ada catatan jurnal. Mulai dengan satu kalimat singkat.'**
  String get emptyJournalMessage;

  /// No description provided for @emptyJournalRecordNow.
  ///
  /// In id, this message translates to:
  /// **'Catat Sekarang'**
  String get emptyJournalRecordNow;

  /// No description provided for @today.
  ///
  /// In id, this message translates to:
  /// **'Hari Ini'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In id, this message translates to:
  /// **'Kemarin'**
  String get yesterday;

  /// No description provided for @reflectiveJournalNote.
  ///
  /// In id, this message translates to:
  /// **'Catatan Jurnal Reflektif'**
  String get reflectiveJournalNote;

  /// No description provided for @quickCaptureTitle.
  ///
  /// In id, this message translates to:
  /// **'Quick Capture'**
  String get quickCaptureTitle;

  /// No description provided for @confirmNoteTitle.
  ///
  /// In id, this message translates to:
  /// **'Konfirmasi Catatan'**
  String get confirmNoteTitle;

  /// No description provided for @manualFormButton.
  ///
  /// In id, this message translates to:
  /// **'Form Manual'**
  String get manualFormButton;

  /// No description provided for @quickCaptureHint.
  ///
  /// In id, this message translates to:
  /// **'Ketik secepat bercerita...\nContoh: \"Beli kopi 18k\", \"Warteg 25rb sama parkir 2rb\"'**
  String get quickCaptureHint;

  /// No description provided for @analyzing.
  ///
  /// In id, this message translates to:
  /// **'Menganalisis...'**
  String get analyzing;

  /// No description provided for @processInput.
  ///
  /// In id, this message translates to:
  /// **'Proses Masukan'**
  String get processInput;

  /// No description provided for @inspirationExamples.
  ///
  /// In id, this message translates to:
  /// **'CONTOH INSPIRASI CEPAT'**
  String get inspirationExamples;

  /// No description provided for @originalText.
  ///
  /// In id, this message translates to:
  /// **'Teks Asli: \"{text}\"'**
  String originalText(String text);

  /// No description provided for @rewriteInput.
  ///
  /// In id, this message translates to:
  /// **'Ketik Ulang'**
  String get rewriteInput;

  /// No description provided for @saveNote.
  ///
  /// In id, this message translates to:
  /// **'Simpan Catatan'**
  String get saveNote;

  /// No description provided for @saveTransaction.
  ///
  /// In id, this message translates to:
  /// **'Simpan Transaksi'**
  String get saveTransaction;

  /// No description provided for @saveMultipleNotes.
  ///
  /// In id, this message translates to:
  /// **'Simpan {count} Catatan'**
  String saveMultipleNotes(int count);

  /// No description provided for @ambiguousWarning.
  ///
  /// In id, this message translates to:
  /// **'Arah transaksi belum jelas. Pilih salah satu:'**
  String get ambiguousWarning;

  /// No description provided for @noActiveWalletWarning.
  ///
  /// In id, this message translates to:
  /// **'Belum ada dompet aktif. Tambahkan dompet di menu Sumber Dana sebelum mencatat transaksi finansial.'**
  String get noActiveWalletWarning;

  /// No description provided for @unsupportedFractionWarning.
  ///
  /// In id, this message translates to:
  /// **'Transaksi \"{desc}\" memiliki nominal pecahan ({part}) yang belum didukung. Hapus atau gunakan nominal bulat.'**
  String unsupportedFractionWarning(String desc, String part);

  /// No description provided for @noteSavedSuccess.
  ///
  /// In id, this message translates to:
  /// **'Tersimpan: {desc}'**
  String noteSavedSuccess(String desc);

  /// No description provided for @multipleNotesSavedSuccess.
  ///
  /// In id, this message translates to:
  /// **'{count} catatan berhasil disimpan'**
  String multipleNotesSavedSuccess(int count);

  /// No description provided for @manualEntryTitle.
  ///
  /// In id, this message translates to:
  /// **'Pencatatan Manual'**
  String get manualEntryTitle;

  /// No description provided for @noteTypeTab.
  ///
  /// In id, this message translates to:
  /// **'Catatan'**
  String get noteTypeTab;

  /// No description provided for @descLabel.
  ///
  /// In id, this message translates to:
  /// **'Deskripsi Transaksi'**
  String get descLabel;

  /// No description provided for @descNoteLabel.
  ///
  /// In id, this message translates to:
  /// **'Isi Catatan Refleksi'**
  String get descNoteLabel;

  /// No description provided for @descHint.
  ///
  /// In id, this message translates to:
  /// **'Misal: Kopi, Makan Siang...'**
  String get descHint;

  /// No description provided for @descNoteHint.
  ///
  /// In id, this message translates to:
  /// **'Tulis rencanamu...'**
  String get descNoteHint;

  /// No description provided for @amountLabel.
  ///
  /// In id, this message translates to:
  /// **'Nominal'**
  String get amountLabel;

  /// No description provided for @categoryLabel.
  ///
  /// In id, this message translates to:
  /// **'Kategori'**
  String get categoryLabel;

  /// No description provided for @walletLabel.
  ///
  /// In id, this message translates to:
  /// **'Sumber Dompet'**
  String get walletLabel;

  /// No description provided for @descEmptyError.
  ///
  /// In id, this message translates to:
  /// **'Deskripsi catatan tidak boleh kosong'**
  String get descEmptyError;

  /// No description provided for @selectActiveWalletError.
  ///
  /// In id, this message translates to:
  /// **'Pilih dompet aktif sebelum menyimpan transaksi finansial'**
  String get selectActiveWalletError;

  /// No description provided for @invalidAmountError.
  ///
  /// In id, this message translates to:
  /// **'Masukkan nominal transaksi yang valid'**
  String get invalidAmountError;

  /// No description provided for @save.
  ///
  /// In id, this message translates to:
  /// **'Simpan'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In id, this message translates to:
  /// **'Batal'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In id, this message translates to:
  /// **'Hapus'**
  String get delete;

  /// No description provided for @close.
  ///
  /// In id, this message translates to:
  /// **'Tutup'**
  String get close;

  /// No description provided for @transactionDetailTitle.
  ///
  /// In id, this message translates to:
  /// **'Detail Catatan'**
  String get transactionDetailTitle;

  /// No description provided for @edit.
  ///
  /// In id, this message translates to:
  /// **'Ubah'**
  String get edit;

  /// No description provided for @deletePermanently.
  ///
  /// In id, this message translates to:
  /// **'Hapus Permanen'**
  String get deletePermanently;

  /// No description provided for @deleteConfirmTitle.
  ///
  /// In id, this message translates to:
  /// **'Hapus Catatan?'**
  String get deleteConfirmTitle;

  /// No description provided for @deleteConfirmMessage.
  ///
  /// In id, this message translates to:
  /// **'Catatan \"{desc}\" akan dihapus permanen dan saldo dompet akan dikembalikan.'**
  String deleteConfirmMessage(String desc);

  /// No description provided for @deleteSuccess.
  ///
  /// In id, this message translates to:
  /// **'Catatan berhasil dihapus'**
  String get deleteSuccess;

  /// No description provided for @saveChangesSuccess.
  ///
  /// In id, this message translates to:
  /// **'Perubahan catatan berhasil disimpan'**
  String get saveChangesSuccess;

  /// No description provided for @amountMustBePositive.
  ///
  /// In id, this message translates to:
  /// **'Nominal transaksi harus lebih dari 0'**
  String get amountMustBePositive;

  /// No description provided for @timeCreated.
  ///
  /// In id, this message translates to:
  /// **'Waktu Dicatat'**
  String get timeCreated;

  /// No description provided for @journalContext.
  ///
  /// In id, this message translates to:
  /// **'Konteks Jurnal'**
  String get journalContext;

  /// No description provided for @rawInputTextLabel.
  ///
  /// In id, this message translates to:
  /// **'Teks Input Asli'**
  String get rawInputTextLabel;

  /// No description provided for @reflectiveNoteBadge.
  ///
  /// In id, this message translates to:
  /// **'CATATAN REFLEKSI'**
  String get reflectiveNoteBadge;

  /// No description provided for @saveChanges.
  ///
  /// In id, this message translates to:
  /// **'Simpan Perubahan'**
  String get saveChanges;

  /// No description provided for @journalContextTitle.
  ///
  /// In id, this message translates to:
  /// **'Konteks Jurnal'**
  String get journalContextTitle;

  /// No description provided for @financialContextSeparation.
  ///
  /// In id, this message translates to:
  /// **'Pemisahan Konteks Keuangan'**
  String get financialContextSeparation;

  /// No description provided for @journalSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Gunakan jurnal berbeda untuk memisahkan pengeluaran pribadi dari usaha freelance atau rencana liburan.'**
  String get journalSubtitle;

  /// No description provided for @activeBadge.
  ///
  /// In id, this message translates to:
  /// **'AKTIF'**
  String get activeBadge;

  /// No description provided for @createJournal.
  ///
  /// In id, this message translates to:
  /// **'Buat Jurnal Baru'**
  String get createJournal;

  /// No description provided for @createJournalDialogTitle.
  ///
  /// In id, this message translates to:
  /// **'Buat Jurnal Konteks Baru'**
  String get createJournalDialogTitle;

  /// No description provided for @journalNameLabel.
  ///
  /// In id, this message translates to:
  /// **'Nama Jurnal'**
  String get journalNameLabel;

  /// No description provided for @journalNameHint.
  ///
  /// In id, this message translates to:
  /// **'Misal: Usaha Kopi, Liburan Jepang'**
  String get journalNameHint;

  /// No description provided for @journalDescLabel.
  ///
  /// In id, this message translates to:
  /// **'Deskripsi Singkat'**
  String get journalDescLabel;

  /// No description provided for @journalDescHint.
  ///
  /// In id, this message translates to:
  /// **'Tujuan pemisahan catatan ini...'**
  String get journalDescHint;

  /// No description provided for @createJournalSubmit.
  ///
  /// In id, this message translates to:
  /// **'Buat Jurnal'**
  String get createJournalSubmit;

  /// No description provided for @renameJournalTitle.
  ///
  /// In id, this message translates to:
  /// **'Ubah Nama Jurnal'**
  String get renameJournalTitle;

  /// No description provided for @renameAndDesc.
  ///
  /// In id, this message translates to:
  /// **'Ubah Nama & Deskripsi'**
  String get renameAndDesc;

  /// No description provided for @archiveJournalOption.
  ///
  /// In id, this message translates to:
  /// **'Arsipkan Jurnal'**
  String get archiveJournalOption;

  /// No description provided for @archiveJournalTitle.
  ///
  /// In id, this message translates to:
  /// **'Arsipkan Jurnal?'**
  String get archiveJournalTitle;

  /// No description provided for @archiveJournalMessage.
  ///
  /// In id, this message translates to:
  /// **'Jurnal \"{name}\" akan diarsipkan dan disembunyikan dari daftar aktif. Seluruh data transaksi dan dompet historis tetap aman.'**
  String archiveJournalMessage(String name);

  /// No description provided for @cannotArchiveDefaultJournal.
  ///
  /// In id, this message translates to:
  /// **'Jurnal utama tidak dapat diarsipkan.'**
  String get cannotArchiveDefaultJournal;

  /// No description provided for @journalArchivedSuccess.
  ///
  /// In id, this message translates to:
  /// **'Jurnal \"{name}\" berhasil diarsipkan'**
  String journalArchivedSuccess(String name);

  /// No description provided for @journalSwitchedSuccess.
  ///
  /// In id, this message translates to:
  /// **'Jurnal aktif beralih ke \"{name}\"'**
  String journalSwitchedSuccess(String name);

  /// No description provided for @archivedJournalsSection.
  ///
  /// In id, this message translates to:
  /// **'Jurnal Diarsipkan ({count})'**
  String archivedJournalsSection(int count);

  /// No description provided for @archivedJournalsSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Jurnal yang diarsipkan disembunyikan dari pilihan aktif. Data historis transaksi dan dompetnya tetap aman dan utuh.'**
  String get archivedJournalsSubtitle;

  /// No description provided for @unarchive.
  ///
  /// In id, this message translates to:
  /// **'Aktifkan'**
  String get unarchive;

  /// No description provided for @unarchiveSuccess.
  ///
  /// In id, this message translates to:
  /// **'Jurnal \"{name}\" telah diaktifkan kembali'**
  String unarchiveSuccess(String name);

  /// No description provided for @manageFundsTitle.
  ///
  /// In id, this message translates to:
  /// **'Kelola Sumber Dana'**
  String get manageFundsTitle;

  /// No description provided for @activeJournalPrefixLabel.
  ///
  /// In id, this message translates to:
  /// **'Jurnal Aktif: '**
  String get activeJournalPrefixLabel;

  /// No description provided for @pendingReconTitle.
  ///
  /// In id, this message translates to:
  /// **'Rekonsiliasi Kepemilikan Dompet'**
  String get pendingReconTitle;

  /// No description provided for @pendingReconDesc.
  ///
  /// In id, this message translates to:
  /// **'Ditemukan {count} dompet yang memerlukan penegasan alokasi kepemilikan antarjurnal. Selesaikan segera agar saldo terhitung akurat.'**
  String pendingReconDesc(int count);

  /// No description provided for @resolveNow.
  ///
  /// In id, this message translates to:
  /// **'Selesaikan Sekarang'**
  String get resolveNow;

  /// No description provided for @activeWalletsSection.
  ///
  /// In id, this message translates to:
  /// **'Dompet Aktif Jurnal Ini'**
  String get activeWalletsSection;

  /// No description provided for @activeWalletsSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Sumber dana yang langsung dapat digunakan untuk mencatat pengeluaran di jurnal {name}.'**
  String activeWalletsSubtitle(String name);

  /// No description provided for @addNewWallet.
  ///
  /// In id, this message translates to:
  /// **'Tambah Dompet Baru'**
  String get addNewWallet;

  /// No description provided for @defaultWalletBadge.
  ///
  /// In id, this message translates to:
  /// **'DEFAULT'**
  String get defaultWalletBadge;

  /// No description provided for @archivedWalletsSection.
  ///
  /// In id, this message translates to:
  /// **'Dompet Diarsipkan'**
  String get archivedWalletsSection;

  /// No description provided for @archivedWalletsSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Dompet yang dinonaktifkan tidak muncul pada pilihan input transaksi baru. Data historis transaksi tetap aman dan utuh.'**
  String get archivedWalletsSubtitle;

  /// No description provided for @noArchivedWallets.
  ///
  /// In id, this message translates to:
  /// **'Tidak ada dompet yang diarsipkan.'**
  String get noArchivedWallets;

  /// No description provided for @archiveWallet.
  ///
  /// In id, this message translates to:
  /// **'Arsipkan Dompet'**
  String get archiveWallet;

  /// No description provided for @setAsDefaultWallet.
  ///
  /// In id, this message translates to:
  /// **'Jadikan Dompet Utama'**
  String get setAsDefaultWallet;

  /// No description provided for @archiveWalletConfirmTitle.
  ///
  /// In id, this message translates to:
  /// **'Arsipkan Dompet?'**
  String get archiveWalletConfirmTitle;

  /// No description provided for @archiveWalletConfirmMessage.
  ///
  /// In id, this message translates to:
  /// **'Dompet \"{name}\" akan disembunyikan dari pilihan transaksi baru. Riwayat transaksi masa lalu tetap tersimpan utuh.'**
  String archiveWalletConfirmMessage(String name);

  /// No description provided for @walletArchivedSuccess.
  ///
  /// In id, this message translates to:
  /// **'Dompet \"{name}\" berhasil diarsipkan'**
  String walletArchivedSuccess(String name);

  /// No description provided for @walletSetDefaultSuccess.
  ///
  /// In id, this message translates to:
  /// **'Dompet \"{name}\" sekarang menjadi dompet default'**
  String walletSetDefaultSuccess(String name);

  /// No description provided for @walletUnarchivedSuccess.
  ///
  /// In id, this message translates to:
  /// **'Dompet \"{name}\" diaktifkan kembali'**
  String walletUnarchivedSuccess(String name);

  /// No description provided for @cannotArchiveSingleWallet.
  ///
  /// In id, this message translates to:
  /// **'Tidak dapat mengarsipkan satu-satunya dompet aktif.'**
  String get cannotArchiveSingleWallet;

  /// No description provided for @addWalletTitle.
  ///
  /// In id, this message translates to:
  /// **'Tambah Dompet Baru'**
  String get addWalletTitle;

  /// No description provided for @walletNameLabel.
  ///
  /// In id, this message translates to:
  /// **'Nama Dompet'**
  String get walletNameLabel;

  /// No description provided for @walletNameHint.
  ///
  /// In id, this message translates to:
  /// **'Misal: Dompet Saku, BCA Utama, GoPay'**
  String get walletNameHint;

  /// No description provided for @walletTypeLabel.
  ///
  /// In id, this message translates to:
  /// **'Jenis Dompet'**
  String get walletTypeLabel;

  /// No description provided for @typeCash.
  ///
  /// In id, this message translates to:
  /// **'Kas Tunai (Cash)'**
  String get typeCash;

  /// No description provided for @typeBank.
  ///
  /// In id, this message translates to:
  /// **'Rekening Bank (Bank)'**
  String get typeBank;

  /// No description provided for @typeEwallet.
  ///
  /// In id, this message translates to:
  /// **'Dompet Digital (E-Wallet)'**
  String get typeEwallet;

  /// No description provided for @typeSavings.
  ///
  /// In id, this message translates to:
  /// **'Tabungan Khusus (Savings)'**
  String get typeSavings;

  /// No description provided for @initialBalanceLabel.
  ///
  /// In id, this message translates to:
  /// **'Saldo Awal'**
  String get initialBalanceLabel;

  /// No description provided for @initialBalanceHint.
  ///
  /// In id, this message translates to:
  /// **'0 jika belum ada saldo'**
  String get initialBalanceHint;

  /// No description provided for @currencyLabel.
  ///
  /// In id, this message translates to:
  /// **'Mata Uang Dompet'**
  String get currencyLabel;

  /// No description provided for @currencyHint.
  ///
  /// In id, this message translates to:
  /// **'Mata uang bawaan mengikuti pengaturan profil ({code}).'**
  String currencyHint(String code);

  /// No description provided for @walletNameEmptyError.
  ///
  /// In id, this message translates to:
  /// **'Nama dompet tidak boleh kosong'**
  String get walletNameEmptyError;

  /// No description provided for @initialBalanceNegativeError.
  ///
  /// In id, this message translates to:
  /// **'Saldo awal tidak boleh negatif'**
  String get initialBalanceNegativeError;

  /// No description provided for @walletAddedSuccess.
  ///
  /// In id, this message translates to:
  /// **'Dompet \"{name}\" berhasil ditambahkan ke jurnal {journal}'**
  String walletAddedSuccess(String name, String journal);

  /// No description provided for @saveWallet.
  ///
  /// In id, this message translates to:
  /// **'Simpan Dompet'**
  String get saveWallet;

  /// No description provided for @reconcileWalletTitle.
  ///
  /// In id, this message translates to:
  /// **'Rekonsiliasi Kepemilikan Dompet'**
  String get reconcileWalletTitle;

  /// No description provided for @reconcileWalletSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Dompet ini digunakan sebelum pemisahan jurnal multi-konteks. Tentukan apakah dompet ini sepenuhnya milik satu jurnal atau saldo awalnya dibagi ke beberapa jurnal.'**
  String get reconcileWalletSubtitle;

  /// No description provided for @modeSingleTitle.
  ///
  /// In id, this message translates to:
  /// **'Milik Sepenuhnya 1 Jurnal'**
  String get modeSingleTitle;

  /// No description provided for @modeSingleSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Seluruh saldo awal historis dialokasikan ke jurnal yang Anda pilih.'**
  String get modeSingleSubtitle;

  /// No description provided for @modeSplitTitle.
  ///
  /// In id, this message translates to:
  /// **'Bagi Saldo Awal ke Beberapa Jurnal'**
  String get modeSplitTitle;

  /// No description provided for @modeSplitSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Buat companion wallet otomatis pada jurnal lain dengan membagi saldo awal secara sadar.'**
  String get modeSplitSubtitle;

  /// No description provided for @selectOwnerJournal.
  ///
  /// In id, this message translates to:
  /// **'Pilih Jurnal Pemilik'**
  String get selectOwnerJournal;

  /// No description provided for @allocateInitialBalance.
  ///
  /// In id, this message translates to:
  /// **'Alokasikan Saldo Awal ({currency})'**
  String allocateInitialBalance(String currency);

  /// No description provided for @historicalTotal.
  ///
  /// In id, this message translates to:
  /// **'Total Historis: {amount}'**
  String historicalTotal(String amount);

  /// No description provided for @currentTotal.
  ///
  /// In id, this message translates to:
  /// **'Total Alokasi: {amount}'**
  String currentTotal(String amount);

  /// No description provided for @remainingAllocation.
  ///
  /// In id, this message translates to:
  /// **'Selisih: {amount}'**
  String remainingAllocation(String amount);

  /// No description provided for @allocationNegativeError.
  ///
  /// In id, this message translates to:
  /// **'Nilai alokasi tidak boleh negatif'**
  String get allocationNegativeError;

  /// No description provided for @allocationMismatchError.
  ///
  /// In id, this message translates to:
  /// **'Total alokasi harus persis sama dengan total saldo historis'**
  String get allocationMismatchError;

  /// No description provided for @confirmReconciliation.
  ///
  /// In id, this message translates to:
  /// **'Konfirmasi Rekonsiliasi'**
  String get confirmReconciliation;

  /// No description provided for @reconciliationSuccess.
  ///
  /// In id, this message translates to:
  /// **'Rekonsiliasi dompet \"{name}\" berhasil diselesaikan'**
  String reconciliationSuccess(String name);

  /// No description provided for @insightsTitle.
  ///
  /// In id, this message translates to:
  /// **'Wawasan & Refleksi Keuangan'**
  String get insightsTitle;

  /// No description provided for @insightsSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Analisis pengeluaran dan arus kas bulan berjalan.'**
  String get insightsSubtitle;

  /// No description provided for @weeklyReflectionTitle.
  ///
  /// In id, this message translates to:
  /// **'Refleksi Keuangan Minggu Ini'**
  String get weeklyReflectionTitle;

  /// No description provided for @reflectionWithData.
  ///
  /// In id, this message translates to:
  /// **'Pengeluaran terbesarmu dialokasikan ke \"{category}\". Kamu berhasil mempertahankan tingkat tabungan di angka {rate}%.'**
  String reflectionWithData(String category, String rate);

  /// No description provided for @reflectionEmpty.
  ///
  /// In id, this message translates to:
  /// **'Belum cukup transaksi untuk membentuk pola analisis. Terus catat aktivitas harianmu!'**
  String get reflectionEmpty;

  /// No description provided for @cashFlowMonthly.
  ///
  /// In id, this message translates to:
  /// **'Arus Kas Bulan Berjalan'**
  String get cashFlowMonthly;

  /// No description provided for @cashFlowMonthlyWithCurrency.
  ///
  /// In id, this message translates to:
  /// **'Arus Kas Bulan Berjalan ({currency})'**
  String cashFlowMonthlyWithCurrency(String currency);

  /// No description provided for @totalIncome.
  ///
  /// In id, this message translates to:
  /// **'Total Pemasukan'**
  String get totalIncome;

  /// No description provided for @totalExpense.
  ///
  /// In id, this message translates to:
  /// **'Total Pengeluaran'**
  String get totalExpense;

  /// No description provided for @netCashFlow.
  ///
  /// In id, this message translates to:
  /// **'Sisa Arus Kas Bersih'**
  String get netCashFlow;

  /// No description provided for @expenseComposition.
  ///
  /// In id, this message translates to:
  /// **'Distribusi Kategori Pengeluaran'**
  String get expenseComposition;

  /// No description provided for @expenseCompositionWithCurrency.
  ///
  /// In id, this message translates to:
  /// **'Distribusi Kategori Pengeluaran ({currency})'**
  String expenseCompositionWithCurrency(String currency);

  /// No description provided for @noExpenseData.
  ///
  /// In id, this message translates to:
  /// **'Belum ada data pengeluaran bulan ini.'**
  String get noExpenseData;

  /// No description provided for @editUserProfile.
  ///
  /// In id, this message translates to:
  /// **'Ubah Profil Pengguna'**
  String get editUserProfile;

  /// No description provided for @changePhoto.
  ///
  /// In id, this message translates to:
  /// **'Ganti Foto'**
  String get changePhoto;

  /// No description provided for @chooseGalleryPhoto.
  ///
  /// In id, this message translates to:
  /// **'Pilih Foto Galeri'**
  String get chooseGalleryPhoto;

  /// No description provided for @deletePersonalPhoto.
  ///
  /// In id, this message translates to:
  /// **'Hapus Foto Pribadi'**
  String get deletePersonalPhoto;

  /// No description provided for @userNameLabel.
  ///
  /// In id, this message translates to:
  /// **'Nama Pengguna'**
  String get userNameLabel;

  /// No description provided for @userNameHint.
  ///
  /// In id, this message translates to:
  /// **'Masukkan nama Anda'**
  String get userNameHint;

  /// No description provided for @rinariAvatarOptions.
  ///
  /// In id, this message translates to:
  /// **'Pilihan Avatar Ilustratif RINARI'**
  String get rinariAvatarOptions;

  /// No description provided for @profileUpdatedSuccess.
  ///
  /// In id, this message translates to:
  /// **'Profil berhasil diperbarui'**
  String get profileUpdatedSuccess;

  /// No description provided for @personalModeOffline.
  ///
  /// In id, this message translates to:
  /// **'Personal Mode • Offline-First'**
  String get personalModeOffline;

  /// No description provided for @editProfileTooltip.
  ///
  /// In id, this message translates to:
  /// **'Ubah Profil'**
  String get editProfileTooltip;

  /// No description provided for @totalTransactions.
  ///
  /// In id, this message translates to:
  /// **'Total Transaksi'**
  String get totalTransactions;

  /// No description provided for @activeWallets.
  ///
  /// In id, this message translates to:
  /// **'Dompet Aktif'**
  String get activeWallets;

  /// No description provided for @journalContexts.
  ///
  /// In id, this message translates to:
  /// **'Konteks Jurnal'**
  String get journalContexts;

  /// No description provided for @accountPackageTitle.
  ///
  /// In id, this message translates to:
  /// **'Paket Akun RINARI'**
  String get accountPackageTitle;

  /// No description provided for @freeTierActive.
  ///
  /// In id, this message translates to:
  /// **'FREE TIER AKTIF'**
  String get freeTierActive;

  /// No description provided for @freeTierDesc.
  ///
  /// In id, this message translates to:
  /// **'Semua fitur esensial pencatatan, multi-dompet, refleksi jurnal, dan ekspor CSV dapat Anda nikmati tanpa batas dan tanpa biaya.'**
  String get freeTierDesc;

  /// No description provided for @viewProRoadmap.
  ///
  /// In id, this message translates to:
  /// **'Lihat Rencana Fitur Pro (Masa Depan)'**
  String get viewProRoadmap;

  /// No description provided for @managementSection.
  ///
  /// In id, this message translates to:
  /// **'MANAJEMEN'**
  String get managementSection;

  /// No description provided for @walletManagement.
  ///
  /// In id, this message translates to:
  /// **'Manajemen Dompet'**
  String get walletManagement;

  /// No description provided for @walletsSavedSubtitle.
  ///
  /// In id, this message translates to:
  /// **'{count} dompet tersimpan'**
  String walletsSavedSubtitle(int count);

  /// No description provided for @journalContextSubtitle.
  ///
  /// In id, this message translates to:
  /// **'{count} konteks pembukuan aktif'**
  String journalContextSubtitle(int count);

  /// No description provided for @fullSettings.
  ///
  /// In id, this message translates to:
  /// **'Pengaturan Lengkap'**
  String get fullSettings;

  /// No description provided for @fullSettingsSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Personalisasi tema, tanggal, pengingat, dan data'**
  String get fullSettingsSubtitle;

  /// No description provided for @settingsTitle.
  ///
  /// In id, this message translates to:
  /// **'Pengaturan'**
  String get settingsTitle;

  /// No description provided for @appearanceSection.
  ///
  /// In id, this message translates to:
  /// **'TAMPILAN & PREFERENSI'**
  String get appearanceSection;

  /// No description provided for @displayMode.
  ///
  /// In id, this message translates to:
  /// **'Mode Tampilan'**
  String get displayMode;

  /// No description provided for @themeSystem.
  ///
  /// In id, this message translates to:
  /// **'Mengikuti Sistem'**
  String get themeSystem;

  /// No description provided for @themeSystemDesc.
  ///
  /// In id, this message translates to:
  /// **'Tema otomatis menyesuaikan pengaturan perangkat'**
  String get themeSystemDesc;

  /// No description provided for @themeLight.
  ///
  /// In id, this message translates to:
  /// **'Terang (Light Mode)'**
  String get themeLight;

  /// No description provided for @themeLightDesc.
  ///
  /// In id, this message translates to:
  /// **'Latar bersih #FAF9F6 dengan tinta gelap'**
  String get themeLightDesc;

  /// No description provided for @themeDark.
  ///
  /// In id, this message translates to:
  /// **'Gelap (OLED Dark Mode)'**
  String get themeDark;

  /// No description provided for @themeDarkDesc.
  ///
  /// In id, this message translates to:
  /// **'Latar hitam pekat #0D0D0F ramah baterai OLED'**
  String get themeDarkDesc;

  /// No description provided for @dateFormat.
  ///
  /// In id, this message translates to:
  /// **'Format Tanggal'**
  String get dateFormat;

  /// No description provided for @selectDateFormat.
  ///
  /// In id, this message translates to:
  /// **'Pilih Format Tanggal'**
  String get selectDateFormat;

  /// No description provided for @defaultWalletCurrency.
  ///
  /// In id, this message translates to:
  /// **'Mata Uang Bawaan Dompet Baru'**
  String get defaultWalletCurrency;

  /// No description provided for @defaultWalletCurrencyDesc.
  ///
  /// In id, this message translates to:
  /// **'Menentukan mata uang awal secara otomatis saat Anda membuat dompet baru. Mengubah preferensi ini TIDAK akan mengubah mata uang, nominal, atau saldo dompet dan riwayat transaksi yang sudah ada.'**
  String get defaultWalletCurrencyDesc;

  /// No description provided for @appLanguage.
  ///
  /// In id, this message translates to:
  /// **'Bahasa Aplikasi'**
  String get appLanguage;

  /// No description provided for @reminderSection.
  ///
  /// In id, this message translates to:
  /// **'PENGINGAT & KEBIASAAN'**
  String get reminderSection;

  /// No description provided for @dailyJournalReminder.
  ///
  /// In id, this message translates to:
  /// **'Pengingat Jurnal Harian'**
  String get dailyJournalReminder;

  /// No description provided for @dailyJournalReminderDesc.
  ///
  /// In id, this message translates to:
  /// **'Notifikasi santai setiap malam untuk membantu membangun kebiasaan mencatat tanpa rasa bersalah.'**
  String get dailyJournalReminderDesc;

  /// No description provided for @reminderActive.
  ///
  /// In id, this message translates to:
  /// **'Aktif pukul {time}'**
  String reminderActive(String time);

  /// No description provided for @reminderInactive.
  ///
  /// In id, this message translates to:
  /// **'Nonaktif'**
  String get reminderInactive;

  /// No description provided for @reminderTime.
  ///
  /// In id, this message translates to:
  /// **'Waktu Pengingat'**
  String get reminderTime;

  /// No description provided for @activeDays.
  ///
  /// In id, this message translates to:
  /// **'Hari Aktif'**
  String get activeDays;

  /// No description provided for @saveReminder.
  ///
  /// In id, this message translates to:
  /// **'Simpan Pengingat'**
  String get saveReminder;

  /// No description provided for @reminderSavedSuccess.
  ///
  /// In id, this message translates to:
  /// **'Pengaturan pengingat berhasil disimpan'**
  String get reminderSavedSuccess;

  /// No description provided for @dataAndPrivacySection.
  ///
  /// In id, this message translates to:
  /// **'DATA & PRIVASI'**
  String get dataAndPrivacySection;

  /// No description provided for @exportTransactionsCsv.
  ///
  /// In id, this message translates to:
  /// **'Ekspor Transaksi (CSV)'**
  String get exportTransactionsCsv;

  /// No description provided for @exportTransactionsSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Unduh atau bagikan seluruh riwayat jurnal ini ke CSV'**
  String get exportTransactionsSubtitle;

  /// No description provided for @exportTransactionsDialogTitle.
  ///
  /// In id, this message translates to:
  /// **'Ekspor Data Transaksi'**
  String get exportTransactionsDialogTitle;

  /// No description provided for @exportEmptyMessage.
  ///
  /// In id, this message translates to:
  /// **'Belum ada catatan transaksi di jurnal \"{journal}\" untuk diekspor ke file CSV.'**
  String exportEmptyMessage(String journal);

  /// No description provided for @exportReadyMessage.
  ///
  /// In id, this message translates to:
  /// **'{count} catatan transaksi dari jurnal \"{journal}\" siap diekspor dalam format file CSV standar (RFC 4180).'**
  String exportReadyMessage(int count, String journal);

  /// No description provided for @exportColumnsPreview.
  ///
  /// In id, this message translates to:
  /// **'Kolom: ID, Tanggal, Waktu, Tipe, Deskripsi, Kategori, Nominal, Dompet, Jurnal, Catatan, MataUang'**
  String get exportColumnsPreview;

  /// No description provided for @copyCsv.
  ///
  /// In id, this message translates to:
  /// **'Salin'**
  String get copyCsv;

  /// No description provided for @saveOrShareCsv.
  ///
  /// In id, this message translates to:
  /// **'Simpan / Bagikan CSV'**
  String get saveOrShareCsv;

  /// No description provided for @csvCopiedSuccess.
  ///
  /// In id, this message translates to:
  /// **'Berhasil: {count} baris CSV jurnal \"{journal}\" telah disalin ke Clipboard!'**
  String csvCopiedSuccess(int count, String journal);

  /// No description provided for @csvFileReady.
  ///
  /// In id, this message translates to:
  /// **'File {fileName} siap disimpan atau dibagikan.'**
  String csvFileReady(String fileName);

  /// No description provided for @csvExportFailed.
  ///
  /// In id, this message translates to:
  /// **'Gagal mengekspor file CSV: {error}'**
  String csvExportFailed(String error);

  /// No description provided for @offlineStorageAndPrivacy.
  ///
  /// In id, this message translates to:
  /// **'Penyimpanan Offline & Privasi'**
  String get offlineStorageAndPrivacy;

  /// No description provided for @offlineStorageSubtitle.
  ///
  /// In id, this message translates to:
  /// **'100% data tersimpan lokal di perangkat Anda'**
  String get offlineStorageSubtitle;

  /// No description provided for @offlineStorageExplanation.
  ///
  /// In id, this message translates to:
  /// **'RINARI dibangun dengan arsitektur Offline-First murni:\n\n• Seluruh data dompet, transaksi, dan refleksi jurnal hanya disimpan di memori internal perangkat Anda.\n• Tidak ada transmisi data ke server analitik atau pihak ketiga.\n• Anda memegang kendali penuh untuk mengekspor atau menghapus seluruh catatan kapan saja.'**
  String get offlineStorageExplanation;

  /// No description provided for @iUnderstand.
  ///
  /// In id, this message translates to:
  /// **'Saya Mengerti'**
  String get iUnderstand;

  /// No description provided for @dangerZoneSection.
  ///
  /// In id, this message translates to:
  /// **'ZONA BAHAYA'**
  String get dangerZoneSection;

  /// No description provided for @resetAllData.
  ///
  /// In id, this message translates to:
  /// **'Hapus & Reset Seluruh Data'**
  String get resetAllData;

  /// No description provided for @resetAllDataSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Bersihkan semua catatan, dompet, dan kembalikan ke awal'**
  String get resetAllDataSubtitle;

  /// No description provided for @resetAllDataConfirmTitle.
  ///
  /// In id, this message translates to:
  /// **'Hapus Seluruh Data?'**
  String get resetAllDataConfirmTitle;

  /// No description provided for @resetAllDataConfirmMessage.
  ///
  /// In id, this message translates to:
  /// **'Peringatan: Seluruh data catatan, riwayat transaksi, dompet, dan profil akan dibersihkan permanen dan dikembalikan ke kondisi awal aplikasi.\n\nTindakan ini tidak dapat dibatalkan.'**
  String get resetAllDataConfirmMessage;

  /// No description provided for @resetAllDataSuccess.
  ///
  /// In id, this message translates to:
  /// **'Seluruh data lokal telah dibersihkan dan dipulihkan ke awal.'**
  String get resetAllDataSuccess;

  /// No description provided for @supportSection.
  ///
  /// In id, this message translates to:
  /// **'DUKUNGAN & TENTANG'**
  String get supportSection;

  /// No description provided for @helpCenter.
  ///
  /// In id, this message translates to:
  /// **'Pusat Bantuan & FAQ'**
  String get helpCenter;

  /// No description provided for @helpCenterSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Panduan penggunaan dan pertanyaan umum'**
  String get helpCenterSubtitle;

  /// No description provided for @helpCenterTitle.
  ///
  /// In id, this message translates to:
  /// **'Pusat Bantuan RINARI'**
  String get helpCenterTitle;

  /// No description provided for @sendFeedback.
  ///
  /// In id, this message translates to:
  /// **'Kirim Masukan'**
  String get sendFeedback;

  /// No description provided for @sendFeedbackSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Beri tahu kami saran perbaikan atau ide fitur'**
  String get sendFeedbackSubtitle;

  /// No description provided for @sendFeedbackDialogTitle.
  ///
  /// In id, this message translates to:
  /// **'Kirim Masukan'**
  String get sendFeedbackDialogTitle;

  /// No description provided for @sendFeedbackPrompt.
  ///
  /// In id, this message translates to:
  /// **'Kami senang mendengar masukan Anda untuk menyempurnakan RINARI.'**
  String get sendFeedbackPrompt;

  /// No description provided for @sendFeedbackHint.
  ///
  /// In id, this message translates to:
  /// **'Tulis ide, kritik, atau saran Anda...'**
  String get sendFeedbackHint;

  /// No description provided for @sendFeedbackSuccess.
  ///
  /// In id, this message translates to:
  /// **'Terima kasih! Masukan Anda sangat berharga bagi kami.'**
  String get sendFeedbackSuccess;

  /// No description provided for @privacyPolicy.
  ///
  /// In id, this message translates to:
  /// **'Kebijakan Privasi'**
  String get privacyPolicy;

  /// No description provided for @privacyPolicySubtitle.
  ///
  /// In id, this message translates to:
  /// **'Transparansi perlindungan data pribadi Anda'**
  String get privacyPolicySubtitle;

  /// No description provided for @aboutRinari.
  ///
  /// In id, this message translates to:
  /// **'Tentang RINARI'**
  String get aboutRinari;

  /// No description provided for @aboutRinariSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Versi 1.0.0+1 (Offline-First Edition)'**
  String get aboutRinariSubtitle;

  /// No description provided for @aboutRinariDescription.
  ///
  /// In id, this message translates to:
  /// **'Aplikasi jurnal keuangan harian berbasis refleksi dan bahasa alami. Dirancang untuk membangun kesadaran finansial yang tenang dan bermakna.'**
  String get aboutRinariDescription;

  /// No description provided for @proRoadmapTitle.
  ///
  /// In id, this message translates to:
  /// **'Rencana Masa Depan: RINARI Pro'**
  String get proRoadmapTitle;

  /// No description provided for @proRoadmapDesc.
  ///
  /// In id, this message translates to:
  /// **'RINARI berkomitmen menjaga seluruh fitur dasar gratis dan offline selamanya. Di masa mendatang, paket Pro opsional akan menghadirkan kapabilitas AI lanjutan:'**
  String get proRoadmapDesc;

  /// No description provided for @failedPickPhoto.
  ///
  /// In id, this message translates to:
  /// **'Gagal memilih foto: format tidak didukung atau dibatalkan.'**
  String get failedPickPhoto;

  /// No description provided for @appMotto.
  ///
  /// In id, this message translates to:
  /// **'RINARI — Your Everyday Money Journal'**
  String get appMotto;

  /// No description provided for @appVersionInfo.
  ///
  /// In id, this message translates to:
  /// **'Versi 1.0.0+1 (Offline-First Edition)'**
  String get appVersionInfo;

  /// No description provided for @personalizationSection.
  ///
  /// In id, this message translates to:
  /// **'PERSONALISASI'**
  String get personalizationSection;

  /// No description provided for @accountAndSecuritySection.
  ///
  /// In id, this message translates to:
  /// **'AKUN & KEAMANAN'**
  String get accountAndSecuritySection;

  /// No description provided for @profileInfo.
  ///
  /// In id, this message translates to:
  /// **'Informasi Profil'**
  String get profileInfo;

  /// No description provided for @customPhotoSubtitle.
  ///
  /// In id, this message translates to:
  /// **'{name} (Foto Pribadi)'**
  String customPhotoSubtitle(String name);

  /// No description provided for @presetAvatarSubtitle.
  ///
  /// In id, this message translates to:
  /// **'{name} ({preset})'**
  String presetAvatarSubtitle(String name, String preset);

  /// No description provided for @personalModeStatus.
  ///
  /// In id, this message translates to:
  /// **'Status Personal Mode'**
  String get personalModeStatus;

  /// No description provided for @personalModeStatusSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Aktif • 100% Offline di Perangkat'**
  String get personalModeStatusSubtitle;

  /// No description provided for @cloudAccountTitle.
  ///
  /// In id, this message translates to:
  /// **'Akun Cloud & Kata Sandi'**
  String get cloudAccountTitle;

  /// No description provided for @cloudAccountSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Segera Hadir di Rilis Mendatang (Opsional)'**
  String get cloudAccountSubtitle;

  /// No description provided for @cloudAccountNotice.
  ///
  /// In id, this message translates to:
  /// **'Fitur akun cloud opsional akan hadir di versi mendatang tanpa mengubah model offline saat ini.'**
  String get cloudAccountNotice;

  /// No description provided for @exportJournalCsvTitle.
  ///
  /// In id, this message translates to:
  /// **'Ekspor Data Jurnal (CSV)'**
  String get exportJournalCsvTitle;

  /// No description provided for @exportJournalCsvSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Salin seluruh riwayat pembukuan format CSV'**
  String get exportJournalCsvSubtitle;

  /// No description provided for @localStorageInfoTitle.
  ///
  /// In id, this message translates to:
  /// **'Informasi Penyimpanan Lokal'**
  String get localStorageInfoTitle;

  /// No description provided for @localStorageInfoSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Tersimpan lokal di memori internal perangkat'**
  String get localStorageInfoSubtitle;

  /// No description provided for @deleteAllDataTitle.
  ///
  /// In id, this message translates to:
  /// **'Hapus Seluruh Data'**
  String get deleteAllDataTitle;

  /// No description provided for @deleteAllDataSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Bersihkan seluruh riwayat transaksi & reset akun'**
  String get deleteAllDataSubtitle;

  /// No description provided for @helpAndInfoSection.
  ///
  /// In id, this message translates to:
  /// **'BANTUAN & INFORMASI'**
  String get helpAndInfoSection;

  /// No description provided for @faqQ1.
  ///
  /// In id, this message translates to:
  /// **'Bagaimana cara kerja Quick Capture?'**
  String get faqQ1;

  /// No description provided for @faqA1.
  ///
  /// In id, this message translates to:
  /// **'Cukup ketik pengeluaran atau pemasukan dengan bahasa santai, seperti \"Beli kopi 18k\" atau \"Makan siang 25rb sama parkir 2rb\". Sistem akan otomatis mengekstrak nominal, kategori, dan deskripsi.'**
  String get faqA1;

  /// No description provided for @faqQ2.
  ///
  /// In id, this message translates to:
  /// **'Apa bedanya transaksi dengan catatan jurnal?'**
  String get faqQ2;

  /// No description provided for @faqA2.
  ///
  /// In id, this message translates to:
  /// **'Catatan jurnal adalah renungan emosional tentang uang (\"Hari ini harus lebih hemat\") tanpa nominal, sedangkan transaksi mencatat nominal riil yang memengaruhi saldo dompet.'**
  String get faqA2;

  /// No description provided for @faqQ3.
  ///
  /// In id, this message translates to:
  /// **'Apakah data saya aman?'**
  String get faqQ3;

  /// No description provided for @faqA3.
  ///
  /// In id, this message translates to:
  /// **'Sangat aman. Data tersimpan 100% di penyimpanan internal perangkat Anda tanpa pelacakan atau server backend.'**
  String get faqA3;

  /// No description provided for @privacyPolicyTitle.
  ///
  /// In id, this message translates to:
  /// **'Kebijakan Privasi RINARI'**
  String get privacyPolicyTitle;

  /// No description provided for @privacyPolicyContent.
  ///
  /// In id, this message translates to:
  /// **'Prinsip Privasi Kami Sederhana:\n\n1. Data Keuangan adalah Hak Pribadi: Tidak ada data transaksi yang dijual, disewakan, atau dianalisis untuk profil iklan.\n2. Nol Pelacakan Pihak Ketiga: RINARI tidak memasang SDK analitik invasif.\n3. Hak Ekspor & Hapus Penuh: Anda memiliki kontrol mutlak untuk mengekspor data ke CSV atau menghapusnya kapan pun.'**
  String get privacyPolicyContent;

  /// No description provided for @sendFeedbackButton.
  ///
  /// In id, this message translates to:
  /// **'Kirim'**
  String get sendFeedbackButton;

  /// No description provided for @defaultWalletCurrencySubtitle.
  ///
  /// In id, this message translates to:
  /// **'{currency} • Hanya untuk dompet baru'**
  String defaultWalletCurrencySubtitle(String currency);

  /// No description provided for @reminderSubtitleActive.
  ///
  /// In id, this message translates to:
  /// **'Aktif • Setiap hari pukul {time}'**
  String reminderSubtitleActive(String time);

  /// No description provided for @reminderSubtitleInactive.
  ///
  /// In id, this message translates to:
  /// **'Nonaktif'**
  String get reminderSubtitleInactive;

  /// No description provided for @dayMon.
  ///
  /// In id, this message translates to:
  /// **'Sen'**
  String get dayMon;

  /// No description provided for @dayTue.
  ///
  /// In id, this message translates to:
  /// **'Sel'**
  String get dayTue;

  /// No description provided for @dayWed.
  ///
  /// In id, this message translates to:
  /// **'Rab'**
  String get dayWed;

  /// No description provided for @dayThu.
  ///
  /// In id, this message translates to:
  /// **'Kam'**
  String get dayThu;

  /// No description provided for @dayFri.
  ///
  /// In id, this message translates to:
  /// **'Jum'**
  String get dayFri;

  /// No description provided for @daySat.
  ///
  /// In id, this message translates to:
  /// **'Sab'**
  String get daySat;

  /// No description provided for @daySun.
  ///
  /// In id, this message translates to:
  /// **'Min'**
  String get daySun;

  /// No description provided for @reconConfirmDialogTitle.
  ///
  /// In id, this message translates to:
  /// **'Konfirmasi Rekonsiliasi Dompet'**
  String get reconConfirmDialogTitle;

  /// No description provided for @reconConfirmDialogMessage.
  ///
  /// In id, this message translates to:
  /// **'Anda akan menyelesaikan rekonsiliasi untuk dompet \"{name}\" dengan alokasi saldo awal:'**
  String reconConfirmDialogMessage(String name);

  /// No description provided for @reconConfirmDialogLockNotice.
  ///
  /// In id, this message translates to:
  /// **'Tindakan ini akan mengunci kepemilikan dompet dan menyelaraskan seluruh transaksi historis. Lanjutkan?'**
  String get reconConfirmDialogLockNotice;

  /// No description provided for @reconSelectMethodTitle.
  ///
  /// In id, this message translates to:
  /// **'Pilih Metode Rekonsiliasi'**
  String get reconSelectMethodTitle;

  /// No description provided for @reconExcludedLiquidityNotice.
  ///
  /// In id, this message translates to:
  /// **'Perhatian: Saldo dompet ini sementara dikecualikan dari total likuiditas seluruh jurnal hingga rekonsiliasi selesai.'**
  String get reconExcludedLiquidityNotice;

  /// No description provided for @statusAmbiguousBadge.
  ///
  /// In id, this message translates to:
  /// **'STATUS AMBIGU'**
  String get statusAmbiguousBadge;

  /// No description provided for @allocateForJournal.
  ///
  /// In id, this message translates to:
  /// **'Alokasi untuk {journal} ({currency})'**
  String allocateForJournal(String journal, String currency);

  /// No description provided for @journalCreatedSuccess.
  ///
  /// In id, this message translates to:
  /// **'Jurnal \"{name}\" berhasil dibuat'**
  String journalCreatedSuccess(String name);

  /// No description provided for @journalRenamedSuccess.
  ///
  /// In id, this message translates to:
  /// **'Jurnal diubah menjadi \"{name}\"'**
  String journalRenamedSuccess(String name);

  /// No description provided for @journalOptionsTooltip.
  ///
  /// In id, this message translates to:
  /// **'Opsi Jurnal'**
  String get journalOptionsTooltip;

  /// No description provided for @journalBadgeArchived.
  ///
  /// In id, this message translates to:
  /// **'DIARSIPKAN'**
  String get journalBadgeArchived;

  /// No description provided for @noWalletsInJournalDesc.
  ///
  /// In id, this message translates to:
  /// **'Jurnal \"{name}\" belum memiliki dompet atau rekening. Tambahkan dompet (Cash, Bank, E-Wallet, Savings) untuk mulai mencatat keuangan.'**
  String noWalletsInJournalDesc(String name);

  /// No description provided for @walletBadgeNeedsReconciliation.
  ///
  /// In id, this message translates to:
  /// **'Perlu Rekonsiliasi'**
  String get walletBadgeNeedsReconciliation;

  /// No description provided for @destinationJournalPrefix.
  ///
  /// In id, this message translates to:
  /// **'Dimasukkan ke Jurnal: {name}'**
  String destinationJournalPrefix(String name);

  /// No description provided for @archivedItemLabel.
  ///
  /// In id, this message translates to:
  /// **'{name} (Diarsipkan)'**
  String archivedItemLabel(String name);

  /// No description provided for @avatarPresetMonogram.
  ///
  /// In id, this message translates to:
  /// **'Monogram R'**
  String get avatarPresetMonogram;

  /// No description provided for @avatarPresetLeaf.
  ///
  /// In id, this message translates to:
  /// **'Daun Tumbuh'**
  String get avatarPresetLeaf;

  /// No description provided for @avatarPresetVault.
  ///
  /// In id, this message translates to:
  /// **'Brankas Aman'**
  String get avatarPresetVault;

  /// No description provided for @avatarPresetGrowth.
  ///
  /// In id, this message translates to:
  /// **'Pertumbuhan'**
  String get avatarPresetGrowth;

  /// No description provided for @avatarPresetCompass.
  ///
  /// In id, this message translates to:
  /// **'Kompas Arah'**
  String get avatarPresetCompass;

  /// No description provided for @avatarPresetJournal.
  ///
  /// In id, this message translates to:
  /// **'Buku Jurnal'**
  String get avatarPresetJournal;

  /// No description provided for @avatarPresetZen.
  ///
  /// In id, this message translates to:
  /// **'Ketenangan'**
  String get avatarPresetZen;

  /// No description provided for @avatarPresetUser.
  ///
  /// In id, this message translates to:
  /// **'Siluet Profil'**
  String get avatarPresetUser;

  /// No description provided for @reminderNotificationTitle.
  ///
  /// In id, this message translates to:
  /// **'Jurnal Keuangan RINARI'**
  String get reminderNotificationTitle;

  /// No description provided for @reminderNotificationBody.
  ///
  /// In id, this message translates to:
  /// **'Ada pengeluaran atau pemasukan yang belum dicatat hari ini? Yuk luangkan waktu sejenak.'**
  String get reminderNotificationBody;

  /// No description provided for @reminderPermissionDenied.
  ///
  /// In id, this message translates to:
  /// **'Izin notifikasi belum diaktifkan. Buka Pengaturan untuk mengizinkan.'**
  String get reminderPermissionDenied;

  /// No description provided for @reminderPermissionRequired.
  ///
  /// In id, this message translates to:
  /// **'Izin Notifikasi Diperlukan'**
  String get reminderPermissionRequired;

  /// No description provided for @reminderPermissionDesc.
  ///
  /// In id, this message translates to:
  /// **'Aktifkan izin notifikasi agar RINARI dapat mengingatkanmu mengisi jurnal keuangan tepat waktu.'**
  String get reminderPermissionDesc;

  /// No description provided for @reminderPermissionSettingsButton.
  ///
  /// In id, this message translates to:
  /// **'Buka Pengaturan'**
  String get reminderPermissionSettingsButton;

  /// No description provided for @reminderNoDaysSelected.
  ///
  /// In id, this message translates to:
  /// **'Pilih minimal satu hari untuk mengaktifkan pengingat'**
  String get reminderNoDaysSelected;

  /// No description provided for @reminderScheduledStatus.
  ///
  /// In id, this message translates to:
  /// **'Pengingat dijadwalkan untuk {daysCount} hari pada {time}'**
  String reminderScheduledStatus(String daysCount, String time);

  /// No description provided for @reminderScheduleFailed.
  ///
  /// In id, this message translates to:
  /// **'Gagal menjadwalkan pengingat'**
  String get reminderScheduleFailed;

  /// No description provided for @addReminder.
  ///
  /// In id, this message translates to:
  /// **'Tambah Pengingat'**
  String get addReminder;

  /// No description provided for @deleteReminder.
  ///
  /// In id, this message translates to:
  /// **'Hapus Pengingat'**
  String get deleteReminder;

  /// No description provided for @deleteReminderConfirmTitle.
  ///
  /// In id, this message translates to:
  /// **'Hapus Pengingat?'**
  String get deleteReminderConfirmTitle;

  /// No description provided for @deleteReminderConfirmMessage.
  ///
  /// In id, this message translates to:
  /// **'Apakah kamu yakin ingin menghapus pengingat \"{title}\"?'**
  String deleteReminderConfirmMessage(String title);

  /// No description provided for @reminderTitleLabel.
  ///
  /// In id, this message translates to:
  /// **'Judul Pengingat'**
  String get reminderTitleLabel;

  /// No description provided for @reminderTitleHint.
  ///
  /// In id, this message translates to:
  /// **'Contoh: Jurnal Malam'**
  String get reminderTitleHint;

  /// No description provided for @reminderTitleRequired.
  ///
  /// In id, this message translates to:
  /// **'Judul tidak boleh kosong'**
  String get reminderTitleRequired;

  /// No description provided for @reminderBodyLabel.
  ///
  /// In id, this message translates to:
  /// **'Pesan Pengingat'**
  String get reminderBodyLabel;

  /// No description provided for @reminderBodyHint.
  ///
  /// In id, this message translates to:
  /// **'Contoh: Sudah catat pengeluaran hari ini?'**
  String get reminderBodyHint;

  /// No description provided for @reminderBodyRequired.
  ///
  /// In id, this message translates to:
  /// **'Pesan tidak boleh kosong'**
  String get reminderBodyRequired;

  /// No description provided for @reminderSoundSection.
  ///
  /// In id, this message translates to:
  /// **'Pilihan Suara Notifikasi'**
  String get reminderSoundSection;

  /// No description provided for @reminderSoundCustom.
  ///
  /// In id, this message translates to:
  /// **'Melodi Khas RINARI'**
  String get reminderSoundCustom;

  /// No description provided for @reminderSoundCustomDesc.
  ///
  /// In id, this message translates to:
  /// **'Nada santai dan ramah bawaan RINARI'**
  String get reminderSoundCustomDesc;

  /// No description provided for @reminderSoundDefault.
  ///
  /// In id, this message translates to:
  /// **'Bawaan Sistem'**
  String get reminderSoundDefault;

  /// No description provided for @reminderSoundDefaultDesc.
  ///
  /// In id, this message translates to:
  /// **'Suara notifikasi standar perangkat'**
  String get reminderSoundDefaultDesc;

  /// No description provided for @reminderSoundSilent.
  ///
  /// In id, this message translates to:
  /// **'Hening'**
  String get reminderSoundSilent;

  /// No description provided for @reminderSoundSilentDesc.
  ///
  /// In id, this message translates to:
  /// **'Tanpa nada dering dan getaran'**
  String get reminderSoundSilentDesc;

  /// No description provided for @reminderListTitle.
  ///
  /// In id, this message translates to:
  /// **'Daftar Pengingat'**
  String get reminderListTitle;

  /// No description provided for @reminderListEmpty.
  ///
  /// In id, this message translates to:
  /// **'Belum ada pengingat terjadwal'**
  String get reminderListEmpty;

  /// No description provided for @reminderListEmptyDesc.
  ///
  /// In id, this message translates to:
  /// **'Tambahkan pengingat untuk membantumu mencatat keuangan tepat waktu.'**
  String get reminderListEmptyDesc;

  /// No description provided for @reminderSaved.
  ///
  /// In id, this message translates to:
  /// **'Pengingat berhasil disimpan'**
  String get reminderSaved;

  /// No description provided for @reminderDeleted.
  ///
  /// In id, this message translates to:
  /// **'Pengingat berhasil dihapus'**
  String get reminderDeleted;

  /// No description provided for @reminderSubtitleMultiple.
  ///
  /// In id, this message translates to:
  /// **'{count} pengingat aktif'**
  String reminderSubtitleMultiple(String count);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'id'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'id':
      return AppLocalizationsId();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
