import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/category_item.dart';
import '../models/journal_context.dart';
import '../models/rinari_tier.dart';
import '../models/transaction_item.dart';
import '../models/wallet.dart';
import '../services/preferences_service.dart';

enum SyncStatus {
  online('Tersinkronisasi', Icons.cloud_done_outlined, Color(0xFF2E6F40)),
  offline('Mode Offline', Icons.cloud_off_outlined, Color(0xFF75747C)),
  waiting('Menunggu Sinkronisasi', Icons.schedule_outlined, Color(0xFFC88232)),
  syncing('Menyinkronkan...', Icons.sync, Color(0xFF2B5B84)),
  failed('Gagal Sinkronisasi', Icons.error_outline, Color(0xFFC85A32));

  final String label;
  final IconData icon;
  final Color color;

  const SyncStatus(this.label, this.icon, this.color);
}

class RinariState extends ChangeNotifier {
  final PreferencesService _prefs;

  // Data Koleksi
  List<TransactionItem> _transactions = [];
  List<Wallet> _wallets = [];
  List<JournalContext> _journals = [];

  // Konfigurasi & Preferensi Dasar
  String _activeJournalId = 'personal';
  String _defaultWalletId = 'wallet_cash';
  bool _isBalanceMasked = false;
  SyncStatus _syncStatus = SyncStatus.online;

  // Filter & Pencarian
  String _searchQuery = '';
  TransactionType? _selectedTypeFilter;
  String? _selectedCategoryFilter;
  String? _selectedWalletFilter;
  String? _selectedJournalFilter;

  // Preferensi Personalisasi (Persisten)
  ThemeMode _themeMode = ThemeMode.system;
  String _dateFormat = 'dd/MM/yyyy';
  String _currency = 'IDR (Rp)';
  String _language = 'Bahasa Indonesia';

  // Profil Pengguna (Persisten)
  String _userName = 'Pengguna RINARI';
  String _userAvatar = 'rinari_monogram';
  String? _userPhotoPath;
  final bool _isPersonalMode = true;

  // Pengingat Jurnal Harian (Persisten)
  bool _isReminderEnabled = true;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 20, minute: 0);
  Map<String, bool> _reminderDays = {
    'Sen': true,
    'Sel': true,
    'Rab': true,
    'Kam': true,
    'Jum': true,
    'Sab': true,
    'Min': true,
  };

  // Model Fondasi Free & Pro
  final RinariTier _tier = RinariTier.free;

  RinariState({PreferencesService? preferencesService})
      : _prefs = preferencesService ?? PreferencesService() {
    _initializeMockData();
    _initPreferences();
  }

  Future<void> _initPreferences() async {
    await _prefs.init();
    _themeMode = _prefs.getThemeMode();
    _dateFormat = _prefs.getDateFormat();
    _currency = _prefs.getCurrency();
    _language = _prefs.getLanguage();
    _userName = _prefs.getUserName();
    _userAvatar = _prefs.getUserAvatar();
    _userPhotoPath = _prefs.getUserPhotoPath();
    _isReminderEnabled = _prefs.isReminderEnabled();
    _reminderTime = _prefs.getReminderTime();
    _reminderDays = _prefs.getReminderDays();
    notifyListeners();
  }

  // ================= GETTERS =================

  List<TransactionItem> get transactions => List.unmodifiable(_transactions);
  List<Wallet> get wallets => List.unmodifiable(_wallets);
  List<Wallet> get activeWallets => _wallets.where((w) => !w.isArchived).toList();
  List<JournalContext> get journals => List.unmodifiable(_journals);
  String get activeJournalId => _activeJournalId;
  String get defaultWalletId => _defaultWalletId;
  bool get isBalanceMasked => _isBalanceMasked;
  SyncStatus get syncStatus => _syncStatus;

  String get searchQuery => _searchQuery;
  TransactionType? get selectedTypeFilter => _selectedTypeFilter;
  String? get selectedCategoryFilter => _selectedCategoryFilter;
  String? get selectedWalletFilter => _selectedWalletFilter;
  String? get selectedJournalFilter => _selectedJournalFilter;

  ThemeMode get themeMode => _themeMode;
  String get dateFormat => _dateFormat;
  String get currency => _currency;
  String get language => _language;
  String get userName => _userName;
  String get userAvatar => _userAvatar;
  String? get userPhotoPath => _userPhotoPath;
  bool get hasCustomPhoto => _userPhotoPath != null && _userPhotoPath!.isNotEmpty;
  bool get isPersonalMode => _isPersonalMode;
  bool get isReminderEnabled => _isReminderEnabled;
  TimeOfDay get reminderTime => _reminderTime;
  Map<String, bool> get reminderDays => Map.unmodifiable(_reminderDays);
  RinariTier get tier => _tier;

  /// Total saldo riil seluruh dompet aktif
  double get totalBalance {
    return activeWallets.fold(0.0, (sum, w) => sum + w.balance);
  }

  /// Total pemasukan bulan berjalan
  double get monthlyIncome {
    final now = DateTime.now();
    return _transactions
        .where((t) => t.type == TransactionType.income &&
                      t.timestamp.year == now.year &&
                      t.timestamp.month == now.month)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  /// Total pengeluaran bulan berjalan
  double get monthlyExpense {
    final now = DateTime.now();
    return _transactions
        .where((t) => t.type == TransactionType.expense &&
                      t.timestamp.year == now.year &&
                      t.timestamp.month == now.month)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  /// Pengeluaran bulan lalu sebagai acuan perbandingan
  double get lastMonthExpense => 3450000.0;

  /// Selisih pengeluaran vs bulan lalu (dalam persen)
  double get expenseChangePercent {
    if (lastMonthExpense == 0) return 0.0;
    return ((monthlyExpense - lastMonthExpense) / lastMonthExpense) * 100;
  }

  /// 5 Transaksi mutakhir untuk ditampilkan di Home
  List<TransactionItem> get recentTransactions {
    final sorted = List<TransactionItem>.from(_transactions)
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return sorted.take(5).toList();
  }

  /// Transaksi terfilter untuk halaman Journal
  List<TransactionItem> get filteredTransactions {
    return _transactions.where((t) {
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        final matchDesc = t.description.toLowerCase().contains(query);
        final matchAmount = t.amount.toString().contains(query);
        if (!matchDesc && !matchAmount) return false;
      }
      if (_selectedTypeFilter != null) {
        if (t.type != _selectedTypeFilter) return false;
      }
      if (_selectedCategoryFilter != null) {
        if (t.categoryId != _selectedCategoryFilter) return false;
      }
      if (_selectedWalletFilter != null) {
        if (t.walletId != _selectedWalletFilter) return false;
      }
      if (_selectedJournalFilter != null) {
        if (t.journalId != _selectedJournalFilter) return false;
      }
      return true;
    }).toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
  }

  /// Pengelompokan transaksi berdasarkan tanggal kalender (YYYY-MM-DD)
  Map<DateTime, List<TransactionItem>> get groupedTransactions {
    final map = <DateTime, List<TransactionItem>>{};
    for (final tx in filteredTransactions) {
      final dayKey = DateTime(tx.timestamp.year, tx.timestamp.month, tx.timestamp.day);
      map.putIfAbsent(dayKey, () => []).add(tx);
    }
    return map;
  }

  /// Subtotal harian (income & expense) untuk header kelompok tanggal
  ({double income, double expense}) getDailySubtotal(DateTime date) {
    final dayKey = DateTime(date.year, date.month, date.day);
    final items = _transactions.where((t) {
      final tDay = DateTime(t.timestamp.year, t.timestamp.month, t.timestamp.day);
      return tDay == dayKey;
    });

    double inc = 0;
    double exp = 0;
    for (final item in items) {
      if (item.type == TransactionType.income) inc += item.amount;
      if (item.type == TransactionType.expense) exp += item.amount;
    }
    return (income: inc, expense: exp);
  }

  /// Peta komposisi pengeluaran per kategori bulan ini
  Map<String, double> get categoryExpenses {
    final now = DateTime.now();
    final map = <String, double>{};
    for (final tx in _transactions) {
      if (tx.type == TransactionType.expense &&
          tx.timestamp.year == now.year &&
          tx.timestamp.month == now.month) {
        map[tx.categoryId] = (map[tx.categoryId] ?? 0.0) + tx.amount;
      }
    }
    return map;
  }

  // ================= MUTATIONS =================

  void toggleBalanceMask() {
    _isBalanceMasked = !_isBalanceMasked;
    notifyListeners();
  }

  void cycleSyncStatus() {
    final nextIndex = (_syncStatus.index + 1) % SyncStatus.values.length;
    _syncStatus = SyncStatus.values[nextIndex];
    notifyListeners();
  }

  void setSearchQuery(String q) {
    _searchQuery = q;
    notifyListeners();
  }

  void setTypeFilter(TransactionType? type) {
    _selectedTypeFilter = type;
    notifyListeners();
  }

  void setCategoryFilter(String? catId) {
    _selectedCategoryFilter = catId;
    notifyListeners();
  }

  void setWalletFilter(String? wId) {
    _selectedWalletFilter = wId;
    notifyListeners();
  }

  void setJournalFilter(String? jId) {
    _selectedJournalFilter = jId;
    notifyListeners();
  }

  void resetFilters() {
    _searchQuery = '';
    _selectedTypeFilter = null;
    _selectedCategoryFilter = null;
    _selectedWalletFilter = null;
    _selectedJournalFilter = null;
    notifyListeners();
  }

  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    _prefs.setThemeMode(mode);
    notifyListeners();
  }

  void setDateFormat(String format) {
    _dateFormat = format;
    _prefs.setDateFormat(format);
    notifyListeners();
  }

  void setCurrency(String currency) {
    _currency = currency;
    _prefs.setCurrency(currency);
    notifyListeners();
  }

  void setLanguage(String lang) {
    _language = lang;
    _prefs.setLanguage(lang);
    notifyListeners();
  }

  void updateProfile({
    required String name,
    required String avatar,
    String? photoPath,
  }) {
    _userName = name.trim().isEmpty ? 'Pengguna RINARI' : name.trim();
    _userAvatar = avatar;
    _userPhotoPath = photoPath;
    _prefs.setUserName(_userName);
    _prefs.setUserAvatar(_userAvatar);
    _prefs.setUserPhotoPath(_userPhotoPath);
    notifyListeners();
  }

  Future<void> setCustomPhoto(String path) async {
    _userPhotoPath = path;
    await _prefs.setUserPhotoPath(path);
    notifyListeners();
  }

  Future<void> removeCustomPhoto() async {
    if (_userPhotoPath != null) {
      try {
        final f = File(_userPhotoPath!);
        if (f.existsSync()) {
          await f.delete();
        }
      } catch (_) {}
    }
    _userPhotoPath = null;
    await _prefs.setUserPhotoPath(null);
    notifyListeners();
  }

  void updateReminderSettings({
    required bool isEnabled,
    required TimeOfDay time,
    required Map<String, bool> days,
  }) {
    _isReminderEnabled = isEnabled;
    _reminderTime = time;
    _reminderDays = Map.from(days);
    _prefs.setReminderEnabled(isEnabled);
    _prefs.setReminderTime(time);
    _prefs.setReminderDays(days);
    notifyListeners();
  }

  /// Tambah satu transaksi baru
  void addTransaction(TransactionItem item) {
    _transactions.insert(0, item);
    _applyWalletImpact(item, isAddition: true);
    notifyListeners();
  }

  /// Tambah batch transaksi dari multi-item Quick Capture
  void addTransactions(List<TransactionItem> items) {
    for (final item in items) {
      _transactions.insert(0, item);
      _applyWalletImpact(item, isAddition: true);
    }
    notifyListeners();
  }

  /// Update / Edit transaksi
  void updateTransaction(TransactionItem updated) {
    final index = _transactions.indexWhere((t) => t.id == updated.id);
    if (index != -1) {
      final old = _transactions[index];
      _applyWalletImpact(old, isAddition: false);
      _transactions[index] = updated;
      _applyWalletImpact(updated, isAddition: true);
      notifyListeners();
    }
  }

  /// Hapus transaksi
  void deleteTransaction(String id) {
    final index = _transactions.indexWhere((t) => t.id == id);
    if (index != -1) {
      final item = _transactions[index];
      _applyWalletImpact(item, isAddition: false);
      _transactions.removeAt(index);
      notifyListeners();
    }
  }

  void _applyWalletImpact(TransactionItem item, {required bool isAddition}) {
    if (item.isNote || item.amount == 0) return;

    final wIndex = _wallets.indexWhere((w) => w.id == item.walletId);
    if (wIndex != -1) {
      final current = _wallets[wIndex];
      double newBal = current.balance;
      if (item.type == TransactionType.expense) {
        newBal = isAddition ? (newBal - item.amount) : (newBal + item.amount);
      } else if (item.type == TransactionType.income) {
        newBal = isAddition ? (newBal + item.amount) : (newBal - item.amount);
      }
      _wallets[wIndex] = current.copyWith(balance: newBal);
    }
  }

  void addWallet(Wallet wallet) {
    _wallets.add(wallet);
    notifyListeners();
  }

  void archiveWallet(String id) {
    final idx = _wallets.indexWhere((w) => w.id == id);
    if (idx != -1) {
      _wallets[idx] = _wallets[idx].copyWith(isArchived: true);
      notifyListeners();
    }
  }

  void setActiveJournal(String id) {
    _activeJournalId = id;
    notifyListeners();
  }

  void addJournal(JournalContext journal) {
    _journals.add(journal);
    notifyListeners();
  }

  /// Ekspor seluruh data transaksi dalam format CSV standar (RFC 4180)
  String exportTransactionsAsCsv() {
    final buffer = StringBuffer();
    buffer.writeln('ID,Tanggal,Waktu,Tipe,Deskripsi,Kategori,Nominal,Dompet,Jurnal,CatatanReflektif');

    for (final tx in _transactions) {
      final category = CategoryItem.getById(tx.categoryId).name;
      final wallet = _wallets.firstWhere((w) => w.id == tx.walletId, orElse: () => _wallets.first).name;
      final journal = _journals.firstWhere((j) => j.id == tx.journalId, orElse: () => _journals.first).name;
      final dateStr = DateFormat('yyyy-MM-dd').format(tx.timestamp);
      final timeStr = DateFormat('HH:mm:ss').format(tx.timestamp);
      final typeStr = tx.isNote ? 'Catatan' : (tx.type == TransactionType.expense ? 'Pengeluaran' : 'Pemasukan');
      final descEscaped = '"${tx.description.replaceAll('"', '""')}"';
      final noteFlag = tx.isNote ? 'Ya' : 'Tidak';

      buffer.writeln('${tx.id},$dateStr,$timeStr,$typeStr,$descEscaped,"$category",${tx.amount.toStringAsFixed(0)},"$wallet","$journal",$noteFlag');
    }
    return buffer.toString();
  }

  /// Hapus seluruh data dan pulihkan preferensi ke pengaturan awal
  void resetAllData() {
    _transactions.clear();
    _initializeMockData();
    _prefs.clearAll();
    _themeMode = ThemeMode.system;
    _dateFormat = 'dd/MM/yyyy';
    _currency = 'IDR (Rp)';
    _language = 'Bahasa Indonesia';
    _userName = 'Pengguna RINARI';
    _userAvatar = 'rinari_monogram';
    if (_userPhotoPath != null) {
      try {
        final f = File(_userPhotoPath!);
        if (f.existsSync()) {
          f.deleteSync();
        }
      } catch (_) {}
    }
    _userPhotoPath = null;
    _isReminderEnabled = true;
    _reminderTime = const TimeOfDay(hour: 20, minute: 0);
    _reminderDays = {
      'Sen': true,
      'Sel': true,
      'Rab': true,
      'Kam': true,
      'Jum': true,
      'Sab': true,
      'Min': true,
    };
    notifyListeners();
  }

  // ================= MOCK DATA INITIALIZER =================

  void _initializeMockData() {
    _journals = List.from(JournalContext.defaultJournals);

    _wallets = [
      const Wallet(id: 'wallet_cash', name: 'Kas Tunai', type: WalletType.cash, balance: 450000),
      const Wallet(id: 'wallet_bca', name: 'Bank BCA', type: WalletType.bank, balance: 8250000),
      const Wallet(id: 'wallet_gopay', name: 'GoPay', type: WalletType.ewallet, balance: 285000),
      const Wallet(id: 'wallet_savings', name: 'Dana Darurat', type: WalletType.savings, balance: 15000000),
    ];

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final twoDaysAgo = today.subtract(const Duration(days: 2));

    _transactions = [
      // Hari Ini
      TransactionItem(
        id: 'tx_1',
        description: 'Kopi Arabika & Croissant',
        amount: 38000,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: 'wallet_gopay',
        journalId: 'personal',
        timestamp: today.add(const Duration(hours: 9, minutes: 15)),
        rawInputText: 'Kopi 38k',
      ),
      TransactionItem(
        id: 'tx_2',
        description: 'Bensin Motor Shell V-Power',
        amount: 45000,
        type: TransactionType.expense,
        categoryId: 'transport',
        walletId: 'wallet_cash',
        journalId: 'personal',
        timestamp: today.add(const Duration(hours: 13, minutes: 30)),
        rawInputText: 'Bensin 45rb',
      ),
      TransactionItem(
        id: 'tx_note_1',
        description: 'Hari ini saya harus lebih hemat karena bulan depan ada pengeluaran servis berkala.',
        amount: 0,
        type: TransactionType.note,
        categoryId: 'other_expense',
        walletId: 'wallet_cash',
        journalId: 'personal',
        timestamp: today.add(const Duration(hours: 14, minutes: 0)),
        isNote: true,
      ),

      // Kemarin
      TransactionItem(
        id: 'tx_3',
        description: 'Makan Malam Seafood Keluarga',
        amount: 185000,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: 'wallet_bca',
        journalId: 'personal',
        timestamp: yesterday.add(const Duration(hours: 19, minutes: 45)),
        rawInputText: 'Makan malam 185rb di seafood',
      ),
      TransactionItem(
        id: 'tx_4',
        description: 'Belanja Sayur & Buah Segar',
        amount: 72000,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: 'wallet_cash',
        journalId: 'personal',
        timestamp: yesterday.add(const Duration(hours: 10, minutes: 20)),
      ),
      TransactionItem(
        id: 'tx_5',
        description: 'Pembayaran DP Proyek Desain UI Mobile',
        amount: 3500000,
        type: TransactionType.income,
        categoryId: 'freelance',
        walletId: 'wallet_bca',
        journalId: 'business',
        timestamp: yesterday.add(const Duration(hours: 15, minutes: 0)),
        rawInputText: 'DP proyek masuk 3.5jt',
      ),

      // 2 Hari Lalu
      TransactionItem(
        id: 'tx_6',
        description: 'Tagihan Listrik PLN & Wi-Fi',
        amount: 420000,
        type: TransactionType.expense,
        categoryId: 'bills',
        walletId: 'wallet_bca',
        journalId: 'personal',
        timestamp: twoDaysAgo.add(const Duration(hours: 11, minutes: 10)),
        rawInputText: 'Listrik dan wifi 420rb',
      ),
      TransactionItem(
        id: 'tx_7',
        description: 'Tiket Bioskop & Popcorn',
        amount: 95000,
        type: TransactionType.expense,
        categoryId: 'entertainment',
        walletId: 'wallet_gopay',
        journalId: 'personal',
        timestamp: twoDaysAgo.add(const Duration(hours: 20, minutes: 0)),
      ),
    ];
  }
}
