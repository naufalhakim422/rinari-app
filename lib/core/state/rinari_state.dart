import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:drift/drift.dart' show QueryExecutor;
import '../models/rinari_tier.dart';
import '../repositories/rinari_repositories.dart';
import '../services/preferences_service.dart';
import '../utils/currency_formatter.dart';

enum StateStatus {
  initial,
  loading,
  ready,
  degraded,
  error,
}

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

enum JournalPeriodFilter {
  allTime('Semua Waktu'),
  today('Hari Ini'),
  last7Days('7 Hari Terakhir'),
  thisMonth('Bulan Ini'),
  custom('Pilih Rentang');

  final String label;
  const JournalPeriodFilter(this.label);
}

class RinariState extends ChangeNotifier {
  final PreferencesService _prefs;
  RinariRepositories? _repos;
  final QueryExecutor? _databaseExecutor;
  final bool _ownsRepositories;
  bool _isDisposed = false;

  // Lifecycle State Status
  StateStatus _status = StateStatus.initial;
  Object? _initializationError;
  Future<void>? _initFuture;
  Future<void>? _disposeFuture;

  // Data Koleksi
  List<TransactionItem> _transactions = [];
  List<Wallet> _wallets = [];
  List<JournalContext> _journals = [];
  List<CategoryItem> _categories = [];

  // Konfigurasi & Preferensi Dasar
  String? _activeJournalId = 'personal';
  String? _defaultWalletId = 'wallet_cash';
  bool _isBalanceMasked = false;
  SyncStatus _syncStatus = SyncStatus.online;

  // Filter & Pencarian
  String _searchQuery = '';
  TransactionType? _selectedTypeFilter;
  String? _selectedCategoryFilter;
  String? _selectedWalletFilter;
  String? _selectedJournalFilter;
  JournalPeriodFilter _selectedPeriodFilter = JournalPeriodFilter.allTime;
  DateTimeRange? _customDateRange;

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

  RinariState({
    PreferencesService? preferencesService,
    RinariRepositories? repositories,
    QueryExecutor? databaseExecutor,
    bool autoInitialize = false,
  })  : _prefs = preferencesService ?? PreferencesService(),
        _repos = repositories,
        _databaseExecutor = databaseExecutor,
        _ownsRepositories = repositories == null {
    _initializeMockData();
    _initPreferences();
    if (autoInitialize) {
      initialize();
    }
  }

  /// Inisialisasi asinkron untuk SQLite/Drift V2 database dan repository layer.
  /// Menjamin seluruh pemanggilan concurrent berbagi Future yang sama (shared in-flight Future)
  /// dan bertransisi bersih: [StateStatus.initial] -> [StateStatus.loading] -> [StateStatus.ready] atau [StateStatus.error].
  Future<void> initialize() async {
    if (_isDisposed) return;
    if (_status == StateStatus.ready) return;
    if (_initFuture != null) {
      return _initFuture!;
    }

    _initFuture = _performInitialize();
    return _initFuture!;
  }

  Future<void> _performInitialize() async {
    _status = StateStatus.loading;
    _initializationError = null;
    if (!_isDisposed) notifyListeners();

    try {
      await _initPreferences();
      if (_isDisposed) {
        await _cleanupOwnedRepositoriesOnAbort();
        return;
      }

      _repos ??= await RinariRepositories.createAsync(executor: _databaseExecutor);
      await _repos!.validateSchema();

      if (_isDisposed) {
        await _cleanupOwnedRepositoriesOnAbort();
        return;
      }

      // Hydrate all data collections from SQLite V2 via repositories in a single consistent read transaction
      late final List<Wallet> loadedWallets;
      late final List<JournalContext> loadedJournals;
      late final List<CategoryItem> loadedCategories;
      late final List<TransactionItem> loadedTransactions;
      late final JournalContext? defaultJournal;

      await _repos!.db.transaction(() async {
        loadedWallets = await _repos!.wallets.getAllWallets(includeArchived: true);
        loadedJournals = await _repos!.journals.getAllJournals();
        loadedCategories = await _repos!.categories.getAllCategories();
        loadedTransactions = await _repos!.transactions.getTransactions(includeDeleted: false);
        defaultJournal = await _repos!.journals.getDefaultJournal();
      });

      if (_isDisposed) {
        await _cleanupOwnedRepositoriesOnAbort();
        return;
      }

      // Resolve Active Journal ID safely
      String? resolvedJournalId;
      if (loadedJournals.isNotEmpty) {
        if (_activeJournalId != null && loadedJournals.any((j) => j.id == _activeJournalId)) {
          resolvedJournalId = _activeJournalId;
        } else if (defaultJournal != null) {
          resolvedJournalId = defaultJournal!.id;
        } else {
          resolvedJournalId = loadedJournals.first.id;
        }
      } else {
        resolvedJournalId = null;
      }

      // Resolve Default Wallet ID safely (must ONLY point to an active, non-archived wallet)
      String? resolvedWalletId;
      if (loadedWallets.isNotEmpty) {
        if (_defaultWalletId != null &&
            loadedWallets.any((w) => w.id == _defaultWalletId && !w.isArchived)) {
          resolvedWalletId = _defaultWalletId;
        } else {
          final activeWalletsList = loadedWallets.where((w) => !w.isArchived);
          if (activeWalletsList.isNotEmpty) {
            resolvedWalletId = activeWalletsList.first.id;
          } else {
            resolvedWalletId = null;
          }
        }
      } else {
        resolvedWalletId = null;
      }

      // Atomic cache publication: commit all loaded collections and status simultaneously
      _wallets = List<Wallet>.from(loadedWallets);
      _journals = List<JournalContext>.from(loadedJournals);
      _categories = List<CategoryItem>.from(loadedCategories);
      _transactions = List<TransactionItem>.from(loadedTransactions);
      _activeJournalId = resolvedJournalId;
      _defaultWalletId = resolvedWalletId;

      _status = StateStatus.ready;
      notifyListeners();
    } catch (e) {
      if (!_isDisposed) {
        _status = StateStatus.error;
        _initializationError = e;
        await _cleanupOwnedRepositoriesOnAbort();
        notifyListeners();
      } else {
        await _cleanupOwnedRepositoriesOnAbort();
      }
    } finally {
      _initFuture = null;
    }
  }

  Future<void> _cleanupOwnedRepositoriesOnAbort() async {
    if (_ownsRepositories && _repos != null) {
      final repoToDispose = _repos;
      _repos = null;
      await repoToDispose?.dispose();
    }
  }

  @override
  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    if (_ownsRepositories && _repos != null) {
      _repos?.dispose();
      _repos = null;
    }
    super.dispose();
  }

  /// Pembersihan asinkron yang menuntaskan penutupan repositori dan basis data.
  /// Bersifat idempoten dan mencegah false completion saat dipanggil bersamaan.
  Future<void> disposeAsync() async {
    if (_disposeFuture != null) return _disposeFuture!;
    if (_isDisposed && _repos == null) return;
    _disposeFuture = _performDisposeAsync();
    return _disposeFuture!;
  }

  Future<void> _performDisposeAsync() async {
    try {
      if (_ownsRepositories && _repos != null) {
        final repoToDispose = _repos;
        _repos = null;
        await repoToDispose?.dispose();
      }
    } finally {
      if (!_isDisposed) {
        _isDisposed = true;
        super.dispose();
      }
      _disposeFuture = null;
    }
  }

  Future<void> _initPreferences() async {
    await _prefs.init();
    if (_isDisposed) return;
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
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  // ================= LIFECYCLE & STATUS GETTERS =================

  StateStatus get status => _status;
  bool get isReady => _status == StateStatus.ready;
  bool get isLoading => _status == StateStatus.loading;
  bool get hasError => _status == StateStatus.error;
  bool get isDisposed => _isDisposed;
  Object? get initializationError => _initializationError;
  String? get errorMessage => _initializationError?.toString();
  RinariRepositories? get repositories => _repos;

  // ================= GETTERS =================

  List<TransactionItem> get transactions => List.unmodifiable(_transactions);
  List<Wallet> get wallets => List.unmodifiable(_wallets);
  List<Wallet> get activeWallets => _wallets.where((w) => !w.isArchived).toList();
  List<JournalContext> get journals => List.unmodifiable(_journals);
  List<CategoryItem> get categories => List.unmodifiable(_categories);

  String get activeJournalId => _activeJournalId ?? '';
  String get defaultWalletId => defaultWallet?.id ?? '';
  String? get activeJournalIdOrNull => _activeJournalId;
  String? get defaultWalletIdOrNull => defaultWallet?.id;
  bool get hasActiveJournal => _activeJournalId != null && _journals.any((j) => j.id == _activeJournalId);
  bool get hasDefaultWallet {
    if (_defaultWalletId != null &&
        _wallets.any((w) => w.id == _defaultWalletId && !w.isArchived)) {
      return true;
    }
    return activeWallets.isNotEmpty;
  }

  JournalContext? get activeJournal {
    if (_activeJournalId == null || _activeJournalId!.isEmpty) return null;
    final match = _journals.where((j) => j.id == _activeJournalId);
    if (match.isNotEmpty) return match.first;
    return null;
  }

  Wallet? get defaultWallet {
    if (_defaultWalletId != null && _defaultWalletId!.isNotEmpty) {
      final match = _wallets.where((w) => w.id == _defaultWalletId && !w.isArchived);
      if (match.isNotEmpty) return match.first;
    }
    if (activeWallets.isNotEmpty) return activeWallets.first;
    return null;
  }

  String get currencyCode => CurrencyFormatter.extractCurrencyCode(_currency);
  JournalPeriodFilter get selectedPeriodFilter => _selectedPeriodFilter;
  DateTimeRange? get customDateRange => _customDateRange;

  String getWalletName(String? walletId) {
    if (walletId == null || walletId.isEmpty) return 'Tanpa Dompet';
    final match = _wallets.where((w) => w.id == walletId);
    if (match.isNotEmpty) return match.first.name;
    return 'Dompet Tidak Dikenal';
  }

  String getWalletCurrency(String? walletId) {
    if (walletId == null || walletId.isEmpty) return currencyCode;
    final match = _wallets.where((w) => w.id == walletId);
    if (match.isNotEmpty) return match.first.currency;
    return currencyCode;
  }

  String getJournalName(String? journalId) {
    if (journalId == null || journalId.isEmpty) return 'Tanpa Jurnal';
    final match = _journals.where((j) => j.id == journalId);
    if (match.isNotEmpty) return match.first.name;
    return 'Jurnal Tidak Dikenal';
  }

  String getCategoryName(String? categoryId) {
    if (categoryId == null || categoryId.isEmpty) return 'Umum';
    final match = _categories.where((c) => c.id == categoryId);
    if (match.isNotEmpty) return match.first.name;
    return CategoryItem.getById(categoryId).name;
  }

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

  /// Kumpulan kode mata uang dari seluruh dompet aktif yang ada
  Set<String> get activeCurrencies {
    return activeWallets
        .map((w) => CurrencyFormatter.extractCurrencyCode(w.currency))
        .toSet();
  }

  /// Menandakan apakah portofolio keuangan mencakup lebih dari satu mata uang
  bool get isMultiCurrency => activeCurrencies.length > 1;

  /// Agregasi saldo per mata uang (menggunakan integer arithmetic akurat)
  Map<String, int> get balancesByCurrency {
    final map = <String, int>{};
    for (final w in activeWallets) {
      final code = CurrencyFormatter.extractCurrencyCode(w.currency);
      map[code] = (map[code] ?? 0) + w.balance.round();
    }
    return Map.unmodifiable(map);
  }

  /// Pemasukan bulan berjalan yang dikelompokkan secara independen per mata uang
  Map<String, int> get monthlyIncomeByCurrency {
    final now = DateTime.now();
    final map = <String, int>{};
    for (final t in _transactions) {
      if (t.isNote || t.type != TransactionType.income) continue;
      if (t.timestamp.year == now.year && t.timestamp.month == now.month) {
        final cur = getWalletCurrency(t.walletId);
        map[cur] = (map[cur] ?? 0) + t.amount.round();
      }
    }
    return Map.unmodifiable(map);
  }

  /// Pengeluaran bulan berjalan yang dikelompokkan secara independen per mata uang
  Map<String, int> get monthlyExpenseByCurrency {
    final now = DateTime.now();
    final map = <String, int>{};
    for (final t in _transactions) {
      if (t.isNote || t.type != TransactionType.expense) continue;
      if (t.timestamp.year == now.year && t.timestamp.month == now.month) {
        final cur = getWalletCurrency(t.walletId);
        map[cur] = (map[cur] ?? 0) + t.amount.round();
      }
    }
    return Map.unmodifiable(map);
  }

  /// Total saldo riil seluruh dompet aktif.
  /// Jika seluruh dompet menggunakan mata uang yang sama, mengembalikan saldo total tersebut.
  /// Jika terdapat multi-mata uang, penjumlahan lintas mata uang dilarang (financial integrity invariant).
  /// Dalam skenario multi-mata uang, getter ini mengembalikan saldo mata uang utama/terpilih (currencyCode).
  double get totalBalance {
    if (activeWallets.isEmpty) return 0.0;
    final distinctCurrencies = activeCurrencies;
    if (distinctCurrencies.length == 1) {
      return (balancesByCurrency[distinctCurrencies.first] ?? 0).toDouble();
    }
    return (balancesByCurrency[currencyCode] ?? 0).toDouble();
  }

  /// Total pemasukan bulan berjalan.
  /// Untuk skenario multi-mata uang, mengembalikan pemasukan untuk mata uang utama (currencyCode).
  double get monthlyIncome {
    final byCur = monthlyIncomeByCurrency;
    if (byCur.isEmpty) return 0.0;
    if (byCur.length == 1) return byCur.values.first.toDouble();
    return (byCur[currencyCode] ?? 0).toDouble();
  }

  /// Total pengeluaran bulan berjalan.
  /// Untuk skenario multi-mata uang, mengembalikan pengeluaran untuk mata uang utama (currencyCode).
  double get monthlyExpense {
    final byCur = monthlyExpenseByCurrency;
    if (byCur.isEmpty) return 0.0;
    if (byCur.length == 1) return byCur.values.first.toDouble();
    return (byCur[currencyCode] ?? 0).toDouble();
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
      if (_selectedPeriodFilter != JournalPeriodFilter.allTime) {
        final now = DateTime.now();
        final txTime = t.timestamp.toLocal();
        switch (_selectedPeriodFilter) {
          case JournalPeriodFilter.today:
            final startOfToday = DateTime(now.year, now.month, now.day);
            final endOfToday = startOfToday.add(const Duration(days: 1));
            if (txTime.isBefore(startOfToday) || !txTime.isBefore(endOfToday)) {
              return false;
            }
            break;
          case JournalPeriodFilter.last7Days:
            final startOfWindow = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 6));
            final endOfWindow = DateTime(now.year, now.month, now.day).add(const Duration(days: 1));
            if (txTime.isBefore(startOfWindow) || !txTime.isBefore(endOfWindow)) {
              return false;
            }
            break;
          case JournalPeriodFilter.thisMonth:
            final startOfMonth = DateTime(now.year, now.month, 1);
            final nextMonth = now.month == 12 ? DateTime(now.year + 1, 1, 1) : DateTime(now.year, now.month + 1, 1);
            if (txTime.isBefore(startOfMonth) || !txTime.isBefore(nextMonth)) {
              return false;
            }
            break;
          case JournalPeriodFilter.custom:
            if (_customDateRange != null) {
              final start = DateTime(_customDateRange!.start.year, _customDateRange!.start.month, _customDateRange!.start.day);
              final end = DateTime(_customDateRange!.end.year, _customDateRange!.end.month, _customDateRange!.end.day).add(const Duration(days: 1));
              if (txTime.isBefore(start) || !txTime.isBefore(end)) {
                return false;
              }
            }
            break;
          case JournalPeriodFilter.allTime:
            break;
        }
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

  /// Subtotal harian yang dikelompokkan secara independen per mata uang
  Map<String, ({int income, int expense})> getDailySubtotalsByCurrency(DateTime date) {
    final dayKey = DateTime(date.year, date.month, date.day);
    final items = _transactions.where((t) {
      final tDay = DateTime(t.timestamp.year, t.timestamp.month, t.timestamp.day);
      return tDay == dayKey && !t.isNote && t.type != TransactionType.note;
    });

    final map = <String, ({int income, int expense})>{};
    for (final item in items) {
      final cur = getWalletCurrency(item.walletId);
      final current = map[cur] ?? (income: 0, expense: 0);
      final amt = item.amount.round();
      if (item.type == TransactionType.income) {
        map[cur] = (income: current.income + amt, expense: current.expense);
      } else if (item.type == TransactionType.expense) {
        map[cur] = (income: current.income, expense: current.expense + amt);
      }
    }
    return Map.unmodifiable(map);
  }

  /// Subtotal harian (income & expense) untuk header kelompok tanggal.
  /// Jika targetCurrency ditentukan, mengembalikan subtotal mata uang tersebut.
  /// Jika tidak ditentukan dan multi-mata uang ada, mengembalikan subtotal mata uang terpilih (currencyCode).
  ({double income, double expense}) getDailySubtotal(DateTime date, [String? targetCurrency]) {
    final byCur = getDailySubtotalsByCurrency(date);
    if (byCur.isEmpty) return (income: 0.0, expense: 0.0);
    final cur = targetCurrency != null
        ? CurrencyFormatter.extractCurrencyCode(targetCurrency)
        : (byCur.length == 1 ? byCur.keys.first : currencyCode);
    final val = byCur[cur];
    return (income: (val?.income ?? 0).toDouble(), expense: (val?.expense ?? 0).toDouble());
  }

  /// Peta komposisi pengeluaran per kategori yang dikelompokkan secara terpisah per mata uang
  Map<String, Map<String, int>> get categoryExpensesByCurrency {
    final now = DateTime.now();
    final result = <String, Map<String, int>>{};
    for (final tx in _transactions) {
      if (tx.isNote || tx.type != TransactionType.expense) continue;
      if (tx.timestamp.year == now.year && tx.timestamp.month == now.month) {
        final cur = getWalletCurrency(tx.walletId);
        final catMap = result.putIfAbsent(cur, () => <String, int>{});
        catMap[tx.categoryId] = (catMap[tx.categoryId] ?? 0) + tx.amount.round();
      }
    }
    return Map.unmodifiable(result);
  }

  /// Peta komposisi pengeluaran per kategori bulan ini berdasarkan mata uang tertentu
  Map<String, double> getCategoryExpenses([String? targetCurrency]) {
    final all = categoryExpensesByCurrency;
    if (all.isEmpty) return {};
    final cur = targetCurrency != null
        ? CurrencyFormatter.extractCurrencyCode(targetCurrency)
        : (all.length == 1 ? all.keys.first : currencyCode);
    final catMap = all[cur] ?? {};
    return catMap.map((k, v) => MapEntry(k, v.toDouble()));
  }

  Map<String, double> get categoryExpenses => getCategoryExpenses();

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

  void setPeriodFilter(JournalPeriodFilter filter, {DateTimeRange? customRange}) {
    _selectedPeriodFilter = filter;
    _customDateRange = customRange;
    notifyListeners();
  }

  void resetFilters() {
    _searchQuery = '';
    _selectedTypeFilter = null;
    _selectedCategoryFilter = null;
    _selectedWalletFilter = null;
    _selectedJournalFilter = null;
    _selectedPeriodFilter = JournalPeriodFilter.allTime;
    _customDateRange = null;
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
      final currentBalInt = current.balance.round();
      final itemAmtInt = item.amount.round();
      int newBalInt = currentBalInt;
      if (item.type == TransactionType.expense) {
        newBalInt = isAddition ? (currentBalInt - itemAmtInt) : (currentBalInt + itemAmtInt);
      } else if (item.type == TransactionType.income) {
        newBalInt = isAddition ? (currentBalInt + itemAmtInt) : (currentBalInt - itemAmtInt);
      }
      _wallets[wIndex] = current.copyWith(balance: newBalInt.toDouble());
    }
  }

  void addWallet(Wallet wallet) {
    _wallets.add(wallet);
    if (!wallet.isArchived) {
      if (_defaultWalletId == null || !_wallets.any((w) => w.id == _defaultWalletId && !w.isArchived)) {
        _defaultWalletId = wallet.id;
      }
    }
    notifyListeners();
  }

  void archiveWallet(String id) {
    final idx = _wallets.indexWhere((w) => w.id == id);
    if (idx != -1) {
      _wallets[idx] = _wallets[idx].copyWith(isArchived: true);
      if (_defaultWalletId == id) {
        final remainingActive = _wallets.where((w) => !w.isArchived);
        _defaultWalletId = remainingActive.isNotEmpty ? remainingActive.first.id : null;
      }
      notifyListeners();
    }
  }

  void setActiveJournal(String id) {
    _activeJournalId = id;
    notifyListeners();
  }

  void setDefaultWallet(String id) {
    _defaultWalletId = id;
    notifyListeners();
  }

  void addJournal(JournalContext journal) {
    _journals.add(journal);
    if (_activeJournalId == null || !_journals.any((j) => j.id == _activeJournalId)) {
      _activeJournalId = journal.id;
    }
    notifyListeners();
  }

  /// Ekspor seluruh data transaksi dalam format CSV standar (RFC 4180)
  String exportTransactionsAsCsv() {
    final buffer = StringBuffer();
    buffer.writeln('ID,Tanggal,Waktu,Tipe,Deskripsi,Kategori,Nominal,Dompet,Jurnal,CatatanReflektif,MataUang');

    for (final tx in _transactions) {
      final category = getCategoryName(tx.categoryId).replaceAll('"', '""');
      final wallet = getWalletName(tx.walletId).replaceAll('"', '""');
      final journal = getJournalName(tx.journalId).replaceAll('"', '""');
      final dateStr = DateFormat('yyyy-MM-dd').format(tx.timestamp);
      final timeStr = DateFormat('HH:mm:ss').format(tx.timestamp);
      final typeStr = tx.isNote ? 'Catatan' : (tx.type == TransactionType.expense ? 'Pengeluaran' : 'Pemasukan');
      final descEscaped = '"${tx.description.replaceAll('"', '""')}"';
      final noteFlag = tx.isNote ? 'Ya' : 'Tidak';
      final currency = tx.isNote ? '' : getWalletCurrency(tx.walletId);
      final nominalStr = tx.isNote ? '0' : tx.amount.round().toString();

      buffer.writeln('${tx.id},$dateStr,$timeStr,$typeStr,$descEscaped,"$category",$nominalStr,"$wallet","$journal",$noteFlag,$currency');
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
    _categories = List.from(CategoryItem.defaultCategories);
    _activeJournalId = 'personal';
    _defaultWalletId = 'wallet_cash';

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
