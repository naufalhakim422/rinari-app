import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MissingPluginException;
import 'package:intl/intl.dart';
import 'package:drift/drift.dart' show QueryExecutor;
import 'package:drift/native.dart' show NativeDatabase;
import '../database/rinari_database.dart';
import '../models/rinari_tier.dart';
import '../models/reminder_item.dart';
import '../repositories/rinari_repositories.dart';
import '../services/backup_restore_service.dart';
import '../services/preferences_service.dart';
import '../services/notification_service.dart';
import '../utils/currency_formatter.dart';
import '../utils/security_sanitizer.dart';
import '../utils/transaction_calendar.dart';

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
  final bool _ownsPreferences;
  bool _prefsLoaded = false;
  Future<void>? _prefsInitFuture;
  RinariRepositories? _repos;
  final QueryExecutor? _databaseExecutor;
  final QueryExecutor Function()? _databaseExecutorFactory;
  final Future<File> Function()? _databaseFileProvider;
  final BackupRestoreService _backupService;
  final bool _ownsRepositories;
  bool _isDisposed = false;

  // Lifecycle State Status
  StateStatus _status = StateStatus.initial;
  Object? _initializationError;
  StartupRecoveryResult? _lastStartupRecoveryResult;
  Future<void>? _initFuture;
  Future<void>? _disposeFuture;
  final Set<String> _archivingWalletIds = <String>{};
  final Set<String> _mutatingJournalIds = <String>{};
  bool _isResetting = false;
  bool _isRestoring = false;
  bool _persistenceRequired = false;

  bool get _isHeadlessMemoryOnlyHarness =>
      _ownsPreferences &&
      !_persistenceRequired &&
      _repos == null &&
      !_prefs.isInitialized &&
      !_prefsLoaded;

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

  // Pengingat Jurnal Harian (Persisten & Mandiri)
  List<ReminderItem> _reminders = const [
    ReminderItem(
      id: 'rem_default',
      title: 'Jurnal Keuangan RINARI',
      body:
          'Ada pengeluaran atau pemasukan yang belum dicatat hari ini? Yuk luangkan waktu sejenak.',
      time: TimeOfDay(hour: 20, minute: 0),
      days: {
        'Sen': true,
        'Sel': true,
        'Rab': true,
        'Kam': true,
        'Jum': true,
        'Sab': true,
        'Min': true,
      },
      isEnabled: true,
      soundType: ReminderSoundType.custom,
    ),
  ];

  // Model Fondasi Free & Pro
  final RinariTier _tier = RinariTier.free;

  final NotificationService _notificationService;

  RinariState({
    PreferencesService? preferencesService,
    RinariRepositories? repositories,
    QueryExecutor? databaseExecutor,
    QueryExecutor Function()? databaseExecutorFactory,
    Future<File> Function()? databaseFileProvider,
    BackupRestoreService? backupRestoreService,
    NotificationService? notificationService,
    bool autoInitialize = false,
  })  : _prefs = preferencesService ?? PreferencesService(),
        _ownsPreferences = preferencesService == null,
        _repos = repositories,
        _databaseExecutor = databaseExecutor,
        _databaseExecutorFactory = databaseExecutorFactory,
        _databaseFileProvider = databaseFileProvider,
        _backupService = backupRestoreService ?? BackupRestoreService(),
        _notificationService =
            notificationService ?? LocalNotificationService(),
        _ownsRepositories = repositories == null,
        _persistenceRequired = repositories != null ||
            databaseExecutor != null ||
            databaseExecutorFactory != null ||
            autoInitialize {
    if (autoInitialize) {
      _activeJournalId = null;
      _defaultWalletId = null;
      initialize();
    } else {
      _initializeMockData();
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

    _persistenceRequired = true;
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

      final preOpenDbFile = await _resolvePreOpenDatabaseFile();
      if (preOpenDbFile != null && preOpenDbFile.parent.existsSync()) {
        _lastStartupRecoveryResult =
            await _backupService.recoverPendingRestoreIfNeeded(preOpenDbFile);
      }

      _repos ??= await RinariRepositories.createAsync(
        executor: _databaseExecutorFactory?.call() ?? _databaseExecutor,
      );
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

      // Backfill idempoten kategori default untuk jurnal lama yang belum berkategori
      await _repos!.db.backfillMissingDefaultCategories();

      await _repos!.db.transaction(() async {
        loadedWallets = await _repos!.wallets.getAllWallets(includeArchived: true);
        loadedJournals = await _repos!.journals.getAllJournals(includeArchived: true);
        loadedCategories = await _repos!.categories.getAllCategories();
        loadedTransactions = await _repos!.transactions.getTransactions(includeDeleted: false);
        defaultJournal = await _repos!.journals.getDefaultJournal();
      });

      if (_isDisposed) {
        await _cleanupOwnedRepositoriesOnAbort();
        return;
      }

      // Resolve Active Journal ID safely (must NEVER pick an archived journal)
      final activeLoadedJournals = loadedJournals.where((j) => !j.isArchived).toList();
      String? resolvedJournalId;
      if (activeLoadedJournals.isNotEmpty) {
        if (defaultJournal != null && !defaultJournal!.isArchived) {
          resolvedJournalId = defaultJournal!.id;
        } else if (_activeJournalId != null &&
            activeLoadedJournals.any((j) => j.id == _activeJournalId)) {
          resolvedJournalId = _activeJournalId;
        } else {
          resolvedJournalId = activeLoadedJournals.first.id;
        }
      } else {
        resolvedJournalId = null;
      }

      // Resolve Default Wallet ID safely (must ONLY point to an active, non-archived wallet belonging to active journal)
      String? resolvedWalletId;
      if (loadedWallets.isNotEmpty) {
        final journalWallets = resolvedJournalId != null
            ? loadedWallets.where((w) => !w.isArchived && w.journalId == resolvedJournalId).toList()
            : loadedWallets.where((w) => !w.isArchived).toList();

        if (journalWallets.isNotEmpty) {
          if (_status != StateStatus.initial &&
              _defaultWalletId != null &&
              journalWallets.any((w) => w.id == _defaultWalletId)) {
            resolvedWalletId = _defaultWalletId;
          } else {
            resolvedWalletId = journalWallets.first.id;
          }
        } else {
          resolvedWalletId = null;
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

      // Inisialisasi & sinkronisasi notifikasi pengingat jika diaktifkan
      try {
        await _notificationService.initialize();
        await _migrateRemindersIfNeeded();
        if (_reminders.any((r) => r.isEnabled)) {
          await _syncScheduledReminders();
        }
      } catch (e) {
        SecuritySanitizer.logDebugOnly('RinariState: notification initialization error: ${e.runtimeType}');
      }

      notifyListeners();
    } catch (e) {
      if (!_isDisposed) {
        _clearFinancialCollectionsOnPersistenceFailure();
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

  void _clearFinancialCollectionsOnPersistenceFailure() {
    _wallets = [];
    _transactions = [];
    _journals = [];
    _categories = [];
    _activeJournalId = null;
    _defaultWalletId = null;
  }

  void _assertPersistenceReadyForMutation(String operation) {
    if (!_persistenceRequired) return;
    if (_status == StateStatus.error ||
        _status != StateStatus.ready ||
        _repos == null) {
      final errDetail = _initializationError != null
          ? ' (${SecuritySanitizer.sanitizeUiError(_initializationError!)})'
          : '';
      throw StateError(
        'PERSISTENCE_UNAVAILABLE: Operasi $operation diblokir karena penyimpanan basis data belum siap atau gagal diinisialisasi$errDetail.',
      );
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
    if (_prefsLoaded) return;
    if (_prefsInitFuture != null) return _prefsInitFuture!;
    _prefsInitFuture = _performInitPreferences();
    try {
      await _prefsInitFuture;
    } finally {
      _prefsInitFuture = null;
    }
  }

  Future<void> _performInitPreferences() async {
    await _prefs.init();
    if (_isDisposed || _prefsLoaded) return;
    _themeMode = _prefs.getThemeMode();
    _dateFormat = _prefs.getDateFormat();
    _currency = _prefs.getCurrency();
    _language = _prefs.getLanguage();
    _userName = _prefs.getUserName();
    _userAvatar = _prefs.getUserAvatar();
    _userPhotoPath = _prefs.getUserPhotoPath();
    _reminders = _prefs.getReminders();
    _prefsLoaded = true;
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
  bool get isPersistenceMode => _persistenceRequired;
  Object? get initializationError => _initializationError;
  String? get errorMessage => _initializationError == null
      ? null
      : SecuritySanitizer.sanitizeUiError(_initializationError!);
  RinariRepositories? get repositories => _repos;

  // ================= GETTERS =================

  /// Transaksi milik jurnal aktif
  List<TransactionItem> get transactions {
    if (_activeJournalId == null || _activeJournalId!.isEmpty) {
      return List.unmodifiable(_transactions);
    }
    return _transactions.where((t) => t.journalId == _activeJournalId).toList();
  }

  /// Seluruh transaksi global (tanpa memandang jurnal, untuk audit/ekspor global)
  List<TransactionItem> get allTransactionsGlobal => List.unmodifiable(_transactions);

  /// Seluruh transaksi milik jurnal aktif (kompatibilitas)
  List<TransactionItem> get activeJournalTransactions => transactions;

  /// Seluruh dompet milik jurnal aktif
  List<Wallet> get wallets {
    if (_activeJournalId == null || _activeJournalId!.isEmpty) {
      return List.unmodifiable(_wallets);
    }
    return _wallets.where((w) => w.journalId == _activeJournalId).toList();
  }

  /// Seluruh dompet global (tanpa memandang jurnal, untuk audit/recovery)
  List<Wallet> get allWalletsGlobal => List.unmodifiable(_wallets);

  /// Dompet aktif non-arsip milik jurnal aktif
  List<Wallet> get activeWallets {
    if (_activeJournalId == null || _activeJournalId!.isEmpty) {
      return _wallets.where((w) => !w.isArchived).toList();
    }
    return _wallets.where((w) => !w.isArchived && w.journalId == _activeJournalId).toList();
  }

  /// Seluruh jurnal (non-arsip secara default)
  List<JournalContext> get journals => List.unmodifiable(_journals.where((j) => !j.isArchived));

  /// Alias eksplisit untuk jurnal aktif non-arsip
  List<JournalContext> get activeJournals => journals;

  /// Seluruh jurnal yang diarsipkan
  List<JournalContext> get archivedJournals => List.unmodifiable(_journals.where((j) => j.isArchived));

  /// Seluruh jurnal termasuk yang diarsipkan
  List<JournalContext> get allJournalsWithArchived => List.unmodifiable(_journals);

  /// Kategori milik jurnal aktif
  List<CategoryItem> get categories {
    if (_activeJournalId == null || _activeJournalId!.isEmpty) {
      return List.unmodifiable(_categories);
    }
    return _categories.where((c) => c.journalId == _activeJournalId).toList();
  }

  /// Seluruh kategori global (tanpa filter jurnal)
  List<CategoryItem> get allCategoriesGlobal => List.unmodifiable(_categories);

  String get activeJournalId => _activeJournalId ?? '';
  String get defaultWalletId => defaultWallet?.id ?? '';
  String? get activeJournalIdOrNull => _activeJournalId;
  String? get defaultWalletIdOrNull => defaultWallet?.id;
  bool get hasActiveJournal => _activeJournalId != null && _journals.any((j) => j.id == _activeJournalId && !j.isArchived);
  bool get hasDefaultWallet {
    return defaultWallet != null;
  }

  JournalContext? get activeJournal {
    if (_activeJournalId == null || _activeJournalId!.isEmpty) return null;
    final match = _journals.where((j) => j.id == _activeJournalId && !j.isArchived);
    if (match.isNotEmpty) return match.first;
    return null;
  }

  Wallet? get defaultWallet {
    final scopedActive = activeWallets;
    if (scopedActive.isEmpty) return null;
    if (_defaultWalletId != null && _defaultWalletId!.isNotEmpty) {
      final match = scopedActive.where((w) => w.id == _defaultWalletId);
      if (match.isNotEmpty) return match.first;
    }
    return scopedActive.first;
  }

  /// Preferensi mata uang bawaan untuk pembuatan dompet baru
  String get currencyCode => CurrencyFormatter.extractCurrencyCode(_currency);

  /// Alias semantik untuk preferensi mata uang pembuatan dompet baru
  String get defaultNewWalletCurrency => currencyCode;

  /// Mata uang utama untuk jurnal aktif.
  /// Jika seluruh dompet aktif pada jurnal ini memiliki 1 mata uang seragam, mengembalikan mata uang tersebut.
  /// Jika belum ada dompet aktif atau terdapat multi-mata uang, mengembalikan preferensi mata uang bawaan (currencyCode).
  String get activeJournalCurrency {
    final currs = activeCurrencies;
    if (currs.length == 1) {
      return currs.first;
    }
    return currencyCode;
  }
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
  Locale get currentLocale {
    if (_language.toLowerCase().contains('english') || _language == 'en') {
      return const Locale('en');
    }
    return const Locale('id');
  }
  String get userName => _userName;
  String get userAvatar => _userAvatar;
  String? get userPhotoPath => _userPhotoPath;
  bool get hasCustomPhoto => _userPhotoPath != null && _userPhotoPath!.isNotEmpty;
  bool get isPersonalMode => _isPersonalMode;
  List<ReminderItem> get reminders => List.unmodifiable(_reminders);
  bool get isReminderEnabled => _reminders.any((r) => r.isEnabled);
  TimeOfDay get reminderTime =>
      _reminders.isNotEmpty ? _reminders.first.time : const TimeOfDay(hour: 20, minute: 0);
  Map<String, bool> get reminderDays =>
      _reminders.isNotEmpty
          ? Map.unmodifiable(_reminders.first.days)
          : const {
              'Sen': true,
              'Sel': true,
              'Rab': true,
              'Kam': true,
              'Jum': true,
              'Sab': true,
              'Min': true,
            };
  NotificationService get notificationService => _notificationService;
  RinariTier get tier => _tier;

  /// Seluruh dompet yang memerlukan rekonsiliasi pengguna (PENDING_USER_RESOLUTION)
  List<Wallet> get pendingReconciliationWallets =>
      _wallets.where((w) => w.isPendingReconciliation).toList();

  /// Menandakan apakah terdapat dompet ambigu yang belum direkonsiliasi
  bool get hasPendingReconciliation => pendingReconciliationWallets.isNotEmpty;

  /// Kumpulan kode mata uang dari seluruh dompet aktif yang ada (mengecualikan saldo ambigu)
  Set<String> get activeCurrencies {
    return activeWallets
        .where((w) => !w.isPendingReconciliation)
        .map((w) => CurrencyFormatter.extractCurrencyCode(w.currency))
        .toSet();
  }

  /// Menandakan apakah portofolio keuangan mencakup lebih dari satu mata uang
  bool get isMultiCurrency => activeCurrencies.length > 1;

  /// Agregasi saldo per mata uang (menggunakan integer arithmetic akurat)
  /// Saldo dompet ambigu (PENDING_USER_RESOLUTION) dikecualikan sampai direkonsiliasi oleh pengguna
  Map<String, int> get balancesByCurrency {
    final map = <String, int>{};
    for (final w in activeWallets) {
      if (w.isPendingReconciliation) continue;
      final code = CurrencyFormatter.extractCurrencyCode(w.currency);
      map[code] = (map[code] ?? 0) + w.balance.round();
    }
    return Map.unmodifiable(map);
  }

  /// Pemasukan bulan berjalan yang dikelompokkan secara independen per mata uang (jurnal aktif)
  Map<String, int> get monthlyIncomeByCurrency {
    final now = DateTime.now();
    final map = <String, int>{};
    for (final t in activeJournalTransactions) {
      if (t.isNote || t.type != TransactionType.income) continue;
      final txCal = effectiveWallClockDateTime(t);
      if (txCal.year == now.year && txCal.month == now.month) {
        final cur = getWalletCurrency(t.walletId);
        map[cur] = (map[cur] ?? 0) + t.effectiveWalletAmount;
      }
    }
    return Map.unmodifiable(map);
  }

  /// Pengeluaran bulan berjalan yang dikelompokkan secara independen per mata uang (jurnal aktif)
  Map<String, int> get monthlyExpenseByCurrency =>
      _computeMonthlyExpenseByCurrency(DateTime.now());

  Map<String, int> _computeMonthlyExpenseByCurrency(DateTime referenceNow) {
    final map = <String, int>{};
    for (final t in activeJournalTransactions) {
      if (t.isNote || t.type != TransactionType.expense) continue;
      final txCal = effectiveWallClockDateTime(t);
      if (txCal.year == referenceNow.year && txCal.month == referenceNow.month) {
        final cur = getWalletCurrency(t.walletId);
        map[cur] = (map[cur] ?? 0) + t.effectiveWalletAmount;
      }
    }
    return Map.unmodifiable(map);
  }

  static ({int year, int month}) _previousCalendarMonth(DateTime reference) {
    if (reference.month == 1) {
      return (year: reference.year - 1, month: 12);
    }
    return (year: reference.year, month: reference.month - 1);
  }

  /// Pengeluaran bulan kalender sebelumnya yang dikelompokkan secara independen per mata uang (jurnal aktif)
  Map<String, int> get lastMonthExpenseByCurrency =>
      getPreviousMonthExpenseByCurrency();

  @visibleForTesting
  Map<String, int> getPreviousMonthExpenseByCurrency([DateTime? referenceNow]) {
    final now = referenceNow ?? DateTime.now();
    final prev = _previousCalendarMonth(now);
    final map = <String, int>{};
    for (final t in activeJournalTransactions) {
      if (t.isNote || t.type != TransactionType.expense) continue;
      final txCal = effectiveWallClockDateTime(t);
      if (txCal.year == prev.year && txCal.month == prev.month) {
        final cur = getWalletCurrency(t.walletId);
        map[cur] = (map[cur] ?? 0) + t.effectiveWalletAmount;
      }
    }
    return Map.unmodifiable(map);
  }

  String _resolveExpenseComparisonCurrency(
    Map<String, int> currentByCur,
    Map<String, int> previousByCur,
  ) {
    final currs = activeCurrencies;
    if (currs.length == 1) return currs.first;
    if (currs.isEmpty) {
      if (currentByCur.length == 1 &&
          (previousByCur.isEmpty ||
              previousByCur.containsKey(currentByCur.keys.first))) {
        return currentByCur.keys.first;
      }
      if (currentByCur.isEmpty && previousByCur.length == 1) {
        return previousByCur.keys.first;
      }
    }
    return activeJournalCurrency;
  }

  /// Total saldo riil seluruh dompet aktif pada jurnal aktif.
  /// Jika seluruh dompet menggunakan mata uang yang sama, mengembalikan saldo total tersebut.
  /// Jika terdapat multi-mata uang, penjumlahan lintas mata uang dilarang (financial integrity invariant).
  /// Dalam skenario multi-mata uang, getter ini mengembalikan saldo mata uang utama jurnal/terpilih (activeJournalCurrency).
  double get totalBalance {
    if (activeWallets.isEmpty) return 0.0;
    final distinctCurrencies = activeCurrencies;
    if (distinctCurrencies.length == 1) {
      return (balancesByCurrency[distinctCurrencies.first] ?? 0).toDouble();
    }
    return (balancesByCurrency[activeJournalCurrency] ?? 0).toDouble();
  }

  /// Total pemasukan bulan berjalan.
  /// Untuk skenario multi-mata uang, mengembalikan pemasukan untuk mata uang utama (activeJournalCurrency).
  double get monthlyIncome {
    final byCur = monthlyIncomeByCurrency;
    if (byCur.isEmpty) return 0.0;
    if (activeCurrencies.isEmpty && byCur.length == 1) {
      return byCur.values.first.toDouble();
    }
    return (byCur[activeJournalCurrency] ?? 0).toDouble();
  }

  /// Total pengeluaran bulan berjalan.
  /// Untuk skenario multi-mata uang, mengembalikan pengeluaran untuk mata uang utama (activeJournalCurrency).
  double get monthlyExpense {
    final byCur = monthlyExpenseByCurrency;
    if (byCur.isEmpty) return 0.0;
    if (activeCurrencies.isEmpty && byCur.length == 1) {
      return byCur.values.first.toDouble();
    }
    return (byCur[activeJournalCurrency] ?? 0).toDouble();
  }

  /// Pengeluaran bulan kalender sebelumnya sebagai acuan perbandingan pada mata uang yang sama.
  double get lastMonthExpense => getLastMonthExpense();

  @visibleForTesting
  double getLastMonthExpense([DateTime? referenceNow]) {
    final currentByCur = referenceNow == null
        ? monthlyExpenseByCurrency
        : _computeMonthlyExpenseByCurrency(referenceNow);
    final previousByCur = getPreviousMonthExpenseByCurrency(referenceNow);
    final targetCur = _resolveExpenseComparisonCurrency(currentByCur, previousByCur);
    return (previousByCur[targetCur] ?? 0).toDouble();
  }

  /// Selisih pengeluaran vs bulan sebelumnya pada mata uang yang sama (dalam persen).
  /// Mengembalikan 0.0 jika tidak ada data pengeluaran pada bulan sebelumnya.
  double get expenseChangePercent => getExpenseChangePercent();

  @visibleForTesting
  double getExpenseChangePercent([DateTime? referenceNow]) {
    final currentByCur = referenceNow == null
        ? monthlyExpenseByCurrency
        : _computeMonthlyExpenseByCurrency(referenceNow);
    final previousByCur = getPreviousMonthExpenseByCurrency(referenceNow);
    final targetCur = _resolveExpenseComparisonCurrency(currentByCur, previousByCur);
    final prevAmt = (previousByCur[targetCur] ?? 0).toDouble();
    if (prevAmt <= 0) return 0.0;
    final currAmt = (currentByCur[targetCur] ?? 0).toDouble();
    return ((currAmt - prevAmt) / prevAmt) * 100;
  }

  /// 5 Transaksi mutakhir untuk ditampilkan di Home (khusus jurnal aktif)
  List<TransactionItem> get recentTransactions {
    final sorted = List<TransactionItem>.from(activeJournalTransactions)
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return sorted.take(5).toList();
  }

  /// Transaksi terfilter untuk halaman Journal
  List<TransactionItem> get filteredTransactions {
    final effectiveJournal = _selectedJournalFilter ?? _activeJournalId;
    return _transactions.where((t) {
      if (effectiveJournal != null && effectiveJournal.isNotEmpty) {
        if (t.journalId != effectiveJournal) return false;
      }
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
      if (_selectedPeriodFilter != JournalPeriodFilter.allTime) {
        final now = DateTime.now();
        final txCal = effectiveWallClockDateTime(t);
        final txTime = DateTime(txCal.year, txCal.month, txCal.day);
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
      final txCal = effectiveWallClockDateTime(tx);
      final dayKey = DateTime(txCal.year, txCal.month, txCal.day);
      map.putIfAbsent(dayKey, () => []).add(tx);
    }
    return map;
  }

  /// Subtotal harian yang dikelompokkan secara independen per mata uang (jurnal aktif)
  Map<String, ({int income, int expense})> getDailySubtotalsByCurrency(DateTime date) {
    final dayKey = DateTime(date.year, date.month, date.day);
    final items = activeJournalTransactions.where((t) {
      final tCal = effectiveWallClockDateTime(t);
      final tDay = DateTime(tCal.year, tCal.month, tCal.day);
      return tDay == dayKey && !t.isNote && t.type != TransactionType.note;
    });

    final map = <String, ({int income, int expense})>{};
    for (final item in items) {
      final cur = getWalletCurrency(item.walletId);
      final current = map[cur] ?? (income: 0, expense: 0);
      final amt = item.effectiveWalletAmount;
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
  /// Jika tidak ditentukan dan multi-mata uang ada, mengembalikan subtotal mata uang utama jurnal (activeJournalCurrency).
  ({double income, double expense}) getDailySubtotal(DateTime date, [String? targetCurrency]) {
    final byCur = getDailySubtotalsByCurrency(date);
    if (byCur.isEmpty) return (income: 0.0, expense: 0.0);
    final cur = targetCurrency != null
        ? CurrencyFormatter.extractCurrencyCode(targetCurrency)
        : (byCur.length == 1 ? byCur.keys.first : activeJournalCurrency);
    final val = byCur[cur];
    return (income: (val?.income ?? 0).toDouble(), expense: (val?.expense ?? 0).toDouble());
  }

  /// Peta komposisi pengeluaran per kategori yang dikelompokkan secara terpisah per mata uang (jurnal aktif)
  Map<String, Map<String, int>> get categoryExpensesByCurrency {
    final now = DateTime.now();
    final result = <String, Map<String, int>>{};
    for (final tx in activeJournalTransactions) {
      if (tx.isNote || tx.type != TransactionType.expense) continue;
      final txCal = effectiveWallClockDateTime(tx);
      if (txCal.year == now.year && txCal.month == now.month) {
        final cur = getWalletCurrency(tx.walletId);
        final catMap = result.putIfAbsent(cur, () => <String, int>{});
        catMap[tx.categoryId] = (catMap[tx.categoryId] ?? 0) + tx.effectiveWalletAmount;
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
        : (all.length == 1 ? all.keys.first : activeJournalCurrency);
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

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_isHeadlessMemoryOnlyHarness) {
      _themeMode = mode;
      notifyListeners();
      return;
    }

    await _initPreferences();
    await _prefs.setThemeMode(mode);
    if (_isDisposed) return;
    _themeMode = mode;
    notifyListeners();
  }

  Future<void> setDateFormat(String format) async {
    if (_isHeadlessMemoryOnlyHarness) {
      _dateFormat = format;
      notifyListeners();
      return;
    }

    await _initPreferences();
    await _prefs.setDateFormat(format);
    if (_isDisposed) return;
    _dateFormat = format;
    notifyListeners();
  }

  /// Mengatur preferensi mata uang bawaan untuk pembuatan dompet baru.
  /// Perubahan preferensi ini TIDAK mengubah mata uang, nominal, atau saldo dompet dan transaksi yang sudah ada.
  Future<void> setCurrency(String currency) async {
    if (_isHeadlessMemoryOnlyHarness) {
      _currency = currency;
      notifyListeners();
      return;
    }

    await _initPreferences();
    await _prefs.setCurrency(currency);
    if (_isDisposed) return;
    _currency = currency;
    notifyListeners();
  }

  Future<void> setLanguage(String lang) async {
    if (_isHeadlessMemoryOnlyHarness) {
      _language = lang;
      notifyListeners();
      return;
    }

    await _initPreferences();
    await _prefs.setLanguage(lang);
    if (_isDisposed) return;
    _language = lang;
    notifyListeners();
    if (_reminders.any((r) => r.isEnabled)) {
      try {
        await _syncScheduledReminders();
      } catch (e) {
        SecuritySanitizer.logDebugOnly('RinariState: notification sync after setLanguage failed: ${e.runtimeType}');
      }
    }
  }

  Future<void> updateProfile({
    required String name,
    required String avatar,
    String? photoPath,
  }) async {
    final nextName = name.trim().isEmpty ? 'Pengguna RINARI' : name.trim();
    if (_isHeadlessMemoryOnlyHarness) {
      _userName = nextName;
      _userAvatar = avatar;
      _userPhotoPath = photoPath;
      notifyListeners();
      return;
    }

    await _initPreferences();
    await _prefs.saveProfilePreferences(
      name: nextName,
      avatar: avatar,
      photoPath: photoPath,
    );
    if (_isDisposed) return;
    _userName = nextName;
    _userAvatar = avatar;
    _userPhotoPath = photoPath;
    notifyListeners();
  }

  Future<void> setCustomPhoto(String path) async {
    if (_isHeadlessMemoryOnlyHarness) {
      _userPhotoPath = path;
      notifyListeners();
      return;
    }

    await _initPreferences();
    await _prefs.setUserPhotoPath(path);
    if (_isDisposed) return;
    _userPhotoPath = path;
    notifyListeners();
  }

  Future<void> removeCustomPhoto() async {
    final oldPath = _userPhotoPath;
    if (_isHeadlessMemoryOnlyHarness) {
      _userPhotoPath = null;
      notifyListeners();
      return;
    }

    await _initPreferences();
    await _prefs.setUserPhotoPath(null);
    if (oldPath != null) {
      try {
        final f = File(oldPath);
        if (f.existsSync()) {
          await f.delete();
        }
      } catch (_) {}
    }
    if (_isDisposed) return;
    _userPhotoPath = null;
    notifyListeners();
  }

  /// Mengalokasikan slot integer ID unik yang stabil untuk reminder baru.
  Future<int> allocateSlotId() async {
    return _prefs.allocateReminderSlot(currentReminders: _reminders);
  }

  /// Memeriksa dan memigrasikan reminder lama tanpa slotId ke skema stable integer ID.
  /// Idempoten: jika seluruh reminder sudah memiliki slotId stabil, tidak ada operasi yang dijalankan.
  /// Sebelum mengganti ID reminder lama, jadwal lama dibatalkan menggunakan algoritma lama (hash)
  /// agar tidak meninggalkan orphaned alarms di Android AlarmManager.
  Future<void> _migrateRemindersIfNeeded() async {
    bool needsMigration = false;
    for (final r in _reminders) {
      if (r.id != 'rem_default' && (r.slotId == null || r.slotId! <= 0)) {
        needsMigration = true;
        break;
      }
    }

    if (!needsMigration) return;

    final updatedList = <ReminderItem>[];
    final usedSlots = _reminders
        .map((r) => r.slotId)
        .whereType<int>()
        .where((s) => s > 0)
        .toSet();

    int nextSlot = _prefs.getNextSlotCandidate();

    for (final rem in _reminders) {
      if (rem.id == 'rem_default') {
        updatedList.add(rem.slotId == 0 ? rem : rem.copyWith(slotId: 0));
      } else if (rem.slotId == null || rem.slotId! <= 0) {
        // 1. Batalkan jadwal lama menggunakan algoritma ID lama (hash)
        await _notificationService.cancelLegacyReminder(rem.id);

        // 2. Alokasikan slot integer positif baru yang unik
        while (usedSlots.contains(nextSlot)) {
          nextSlot++;
        }
        usedSlots.add(nextSlot);
        final migratedItem = rem.copyWith(slotId: nextSlot);
        updatedList.add(migratedItem);
        nextSlot++;
      } else {
        updatedList.add(rem);
      }
    }

    final saved = await _prefs.saveReminders(updatedList);
    if (saved) {
      await _prefs.setNextReminderSlotId(nextSlot);
      _reminders = updatedList;
      notifyListeners();
    } else {
      SecuritySanitizer.logDebugOnly('RinariState: warning: gagal menyimpan hasil migrasi reminder');
    }
  }

  @visibleForTesting
  Future<void> migrateRemindersIfNeeded() => _migrateRemindersIfNeeded();

  Future<void> addReminder(ReminderItem reminder) async {
    final ReminderItem itemToAdd;
    if (reminder.slotId == null || (reminder.id != 'rem_default' && reminder.slotId! <= 0)) {
      final slot = await allocateSlotId();
      itemToAdd = reminder.copyWith(slotId: slot);
    } else {
      itemToAdd = reminder;
    }
    _reminders = [..._reminders, itemToAdd];
    notifyListeners();
    await _prefs.saveReminders(_reminders);
    if (itemToAdd.isEnabled) {
      await _notificationService.scheduleReminder(itemToAdd);
    }
  }

  Future<void> updateReminder(ReminderItem reminder) async {
    final index = _reminders.indexWhere((r) => r.id == reminder.id);
    if (index != -1) {
      final updatedList = List<ReminderItem>.from(_reminders);
      updatedList[index] = reminder;
      _reminders = updatedList;
      notifyListeners();
      await _prefs.saveReminders(_reminders);
      await _notificationService.cancelReminder(reminder.id, slotId: reminder.slotId);
      if (reminder.isEnabled) {
        await _notificationService.scheduleReminder(reminder);
      }
    }
  }

  Future<void> toggleReminder(String reminderId, bool isEnabled) async {
    final index = _reminders.indexWhere((r) => r.id == reminderId);
    if (index != -1) {
      final updated = _reminders[index].copyWith(isEnabled: isEnabled);
      final updatedList = List<ReminderItem>.from(_reminders);
      updatedList[index] = updated;
      _reminders = updatedList;
      notifyListeners();
      await _prefs.saveReminders(_reminders);
      if (isEnabled) {
        await _notificationService.scheduleReminder(updated);
      } else {
        await _notificationService.cancelReminder(reminderId, slotId: updated.slotId);
      }
    }
  }

  Future<void> deleteReminder(String reminderId) async {
    final target = _reminders.where((r) => r.id == reminderId).firstOrNull;
    _reminders = _reminders.where((r) => r.id != reminderId).toList();
    notifyListeners();
    await _notificationService.cancelReminder(reminderId, slotId: target?.slotId);
    await _prefs.saveReminders(_reminders);
  }

  Future<void> updateReminderSettings({
    required bool isEnabled,
    required TimeOfDay time,
    required Map<String, bool> days,
    String? title,
    String? body,
    ReminderSoundType soundType = ReminderSoundType.custom,
  }) async {
    final isEn = currentLocale.languageCode == 'en';
    final defTitle =
        title ?? (isEn ? 'RINARI Money Journal' : 'Jurnal Keuangan RINARI');
    final defBody = body ??
        (isEn
            ? 'Any expenses or income not logged today? Take a moment to reflect.'
            : 'Ada pengeluaran atau pemasukan yang belum dicatat hari ini? Yuk luangkan waktu sejenak.');

    final ReminderItem target;
    if (_reminders.isEmpty) {
      target = ReminderItem(
        id: 'rem_default',
        slotId: 0,
        title: defTitle,
        body: defBody,
        time: time,
        days: days,
        isEnabled: isEnabled,
        soundType: soundType,
      );
      _reminders = [target];
    } else {
      target = _reminders.first.copyWith(
        title: title ?? _reminders.first.title,
        body: body ?? _reminders.first.body,
        time: time,
        days: days,
        isEnabled: isEnabled,
        soundType: soundType,
      );
      _reminders = [target, ..._reminders.skip(1)];
    }
    notifyListeners();

    await _prefs.saveReminders(_reminders);
    await _notificationService.cancelReminder(target.id, slotId: target.slotId);
    if (isEnabled) {
      await _notificationService.scheduleReminder(target);
    } else {
      if (_reminders.every((r) => !r.isEnabled)) {
        await _notificationService.cancelAllReminders();
      }
    }
  }

  Future<void> _syncScheduledReminders({
    String? customTitle,
    String? customBody,
  }) async {
    final enabledReminders = _reminders.where((r) => r.isEnabled).toList();
    if (enabledReminders.isEmpty) {
      await _notificationService.cancelAllReminders();
      return;
    }

    final isEn = currentLocale.languageCode == 'en';
    final defaultTitle =
        isEn ? 'RINARI Money Journal' : 'Jurnal Keuangan RINARI';
    final defaultBody = isEn
        ? 'Any expenses or income not logged today? Take a moment to reflect.'
        : 'Ada pengeluaran atau pemasukan yang belum dicatat hari ini? Yuk luangkan waktu sejenak.';

    for (final rem in enabledReminders) {
      String effectiveTitle = rem.title;
      String effectiveBody = rem.body;

      if (customTitle != null && rem.id == 'rem_default') {
        effectiveTitle = customTitle;
      } else if (rem.title == 'Jurnal Keuangan RINARI' ||
          rem.title == 'RINARI Money Journal') {
        effectiveTitle = defaultTitle;
      }

      if (customBody != null && rem.id == 'rem_default') {
        effectiveBody = customBody;
      } else if (rem.body.contains('belum dicatat hari ini') ||
          rem.body.contains('Any expenses or income not logged')) {
        effectiveBody = defaultBody;
      }

      final toSchedule = rem.copyWith(
        title: effectiveTitle,
        body: effectiveBody,
      );
      await _notificationService.scheduleReminder(toSchedule);
    }
  }

  void _validateTransactionJournalOwnership(
    TransactionItem item, {
    bool forNewTransaction = true,
  }) {
    final isFinancial = !item.isNote && item.type != TransactionType.note;

    if (_repos != null && item.journalId.trim().isEmpty) {
      throw ArgumentError(
        'TX_JOURNAL_REQUIRED: Transaksi wajib memiliki journal_id yang valid.',
      );
    }

    if (_repos != null && _journals.isNotEmpty) {
      final jMatches = _journals.where((j) => j.id == item.journalId);
      if (jMatches.isEmpty) {
        throw ArgumentError(
          'TX_JOURNAL_NOT_FOUND: Jurnal ${item.journalId} tidak ditemukan.',
        );
      }
      if (forNewTransaction && jMatches.first.isArchived) {
        throw StateError(
          'TX_JOURNAL_ARCHIVED: Jurnal ${item.journalId} telah diarsipkan dan tidak dapat menerima transaksi baru.',
        );
      }
    }

    if (isFinancial) {
      if (item.walletId.trim().isEmpty) {
        throw ArgumentError(
          'TX_WALLET_REQUIRED: Transaksi finansial wajib memiliki wallet_id yang valid.',
        );
      }
      if (item.categoryId.trim().isEmpty) {
        throw ArgumentError(
          'TX_CATEGORY_REQUIRED: Transaksi finansial wajib memiliki category_id yang valid.',
        );
      }
    }

    if (item.walletId.isNotEmpty) {
      final wMatches = _wallets.where((w) => w.id == item.walletId);
      if (_repos != null && isFinancial && wMatches.isEmpty) {
        throw ArgumentError(
          'TX_WALLET_NOT_FOUND: Dompet ${item.walletId} tidak ditemukan.',
        );
      }
      if (wMatches.isNotEmpty) {
        final w = wMatches.first;
        if (w.journalId.isNotEmpty && item.journalId.isNotEmpty && w.journalId != item.journalId) {
          throw ArgumentError(
            'TX_WALLET_JOURNAL_MISMATCH: Dompet ${w.id} (jurnal: ${w.journalId}) tidak cocok dengan jurnal transaksi (${item.journalId}).',
          );
        }
        if (forNewTransaction && w.isArchived) {
          throw StateError(
            'TX_WALLET_ARCHIVED: Dompet ${w.id} sudah diarsipkan dan tidak dapat digunakan untuk transaksi baru.',
          );
        }
      }
    }

    if (item.categoryId.isNotEmpty) {
      final cMatches = _categories.where((c) => c.id == item.categoryId);
      if (_repos != null && isFinancial && cMatches.isEmpty) {
        throw ArgumentError(
          'TX_CATEGORY_NOT_FOUND: Kategori ${item.categoryId} tidak ditemukan.',
        );
      }
      if (cMatches.isNotEmpty) {
        final c = cMatches.first;
        if (c.journalId.isNotEmpty && item.journalId.isNotEmpty && c.journalId != item.journalId) {
          throw ArgumentError(
            'TX_CATEGORY_JOURNAL_MISMATCH: Kategori ${c.id} (jurnal: ${c.journalId}) tidak cocok dengan jurnal transaksi (${item.journalId}).',
          );
        }
        if (isFinancial && c.type != item.type) {
          throw ArgumentError(
            'TX_CATEGORY_TYPE_MISMATCH: Tipe kategori ${c.id} (${c.type}) tidak sesuai dengan tipe transaksi (${item.type}).',
          );
        }
      }
    }
  }

  Future<void> _validateTransactionDatabaseReferences(
    TransactionItem item, {
    bool forNewTransaction = true,
  }) async {
    if (_repos == null) return;
    final isFinancial = !item.isNote && item.type != TransactionType.note;

    final journal = await _repos!.journals.getJournalById(item.journalId);
    if (journal == null) {
      throw ArgumentError(
        'TX_JOURNAL_NOT_FOUND: Jurnal ${item.journalId} tidak tersedia di database.',
      );
    }
    if (forNewTransaction && journal.isArchived) {
      throw StateError(
        'TX_JOURNAL_ARCHIVED: Jurnal ${item.journalId} telah diarsipkan di database.',
      );
    }

    if (isFinancial || item.walletId.trim().isNotEmpty) {
      final wallet = await _repos!.wallets.getWalletById(item.walletId);
      if (wallet == null) {
        throw ArgumentError(
          'TX_WALLET_NOT_FOUND: Dompet ${item.walletId} tidak tersedia di database.',
        );
      }
      if (wallet.journalId != item.journalId) {
        throw ArgumentError(
          'TX_WALLET_JOURNAL_MISMATCH: Dompet ${wallet.id} (jurnal: ${wallet.journalId}) tidak sesuai dengan jurnal ${item.journalId}.',
        );
      }
      if (forNewTransaction && wallet.isArchived) {
        throw StateError(
          'TX_WALLET_ARCHIVED: Dompet ${wallet.id} berstatus arsip di database.',
        );
      }
    }

    if (isFinancial || item.categoryId.trim().isNotEmpty) {
      final category = await _repos!.categories.getCategoryById(item.categoryId);
      if (category == null) {
        throw ArgumentError(
          'TX_CATEGORY_NOT_FOUND: Kategori ${item.categoryId} tidak tersedia di database.',
        );
      }
      if (category.journalId != item.journalId) {
        throw ArgumentError(
          'TX_CATEGORY_JOURNAL_MISMATCH: Kategori ${category.id} (jurnal: ${category.journalId}) tidak sesuai dengan jurnal ${item.journalId}.',
        );
      }
      if (isFinancial && category.type != item.type) {
        throw ArgumentError(
          'TX_CATEGORY_TYPE_MISMATCH: Tipe kategori ${category.id} (${category.type}) tidak cocok dengan transaksi (${item.type}).',
        );
      }
    }
  }

  void _validateTransactionAmount(TransactionItem item) {
    if (item.isNote || item.type == TransactionType.note || item.amount == 0) {
      return;
    }
    if (item.amount != item.amount.roundToDouble()) {
      throw ArgumentError(
        'FRACTIONAL_AMOUNT_NOT_SUPPORTED: Nominal pecahan (${item.amount}) tidak didukung pada skema penyimpanan whole-unit integer RINARI.',
      );
    }
  }

  String _resolveWalletCurrency(TransactionItem item) {
    if (item.walletId.isNotEmpty) {
      final wMatches = _wallets.where((w) => w.id == item.walletId);
      if (wMatches.isNotEmpty) {
        return wMatches.first.currency.toUpperCase();
      }
    }
    return 'IDR';
  }

  ({
    String originalCurrencyCode,
    String convertedCurrencyCode,
    int convertedAmount,
    int exchangeRateScaled,
  }) _resolveTransactionCurrencyMetadata(
    TransactionItem item,
    String walletCurrency,
  ) {
    final bool isNoteFlag = item.isNote || item.type == TransactionType.note;
    final String convCur = walletCurrency.toUpperCase();
    final String origCur =
        (item.originalCurrencyCode ?? convCur).toUpperCase();

    if (isNoteFlag) {
      return (
        originalCurrencyCode: origCur,
        convertedCurrencyCode: origCur,
        convertedAmount: 0,
        exchangeRateScaled: 100000000,
      );
    }

    if (item.convertedCurrencyCode != null &&
        item.convertedCurrencyCode!.toUpperCase() != convCur) {
      throw ArgumentError(
        'TX_WALLET_CURRENCY_MISMATCH: convertedCurrencyCode transaksi (${item.convertedCurrencyCode!.toUpperCase()}) tidak cocok dengan mata uang dompet ($convCur).',
      );
    }

    final int amt = item.amount.round();
    if (origCur == convCur) {
      return (
        originalCurrencyCode: origCur,
        convertedCurrencyCode: convCur,
        convertedAmount: amt,
        exchangeRateScaled: 100000000,
      );
    }

    final int? convAmt = item.convertedAmount;
    final int? rateScaled = item.exchangeRateScaled;
    if (convAmt == null || convAmt <= 0 || rateScaled == null || rateScaled <= 0) {
      throw ArgumentError(
        'FX_METADATA_REQUIRED: Transaksi lintas mata uang ($origCur -> $convCur) wajib menyertakan convertedAmount dan exchangeRateScaled yang valid.',
      );
    }
    return (
      originalCurrencyCode: origCur,
      convertedCurrencyCode: convCur,
      convertedAmount: convAmt,
      exchangeRateScaled: rateScaled,
    );
  }

  /// Tambah satu transaksi baru (persisten ke SQLite jika repository aktif)
  Future<void> addTransaction(TransactionItem item) async {
    _assertPersistenceReadyForMutation('addTransaction');
    _validateTransactionJournalOwnership(item, forNewTransaction: true);
    _validateTransactionAmount(item);

    final walletCurrency = _resolveWalletCurrency(item);
    final meta = _resolveTransactionCurrencyMetadata(item, walletCurrency);
    final storedItem = item.copyWith(
      originalCurrencyCode: meta.originalCurrencyCode,
      convertedCurrencyCode: meta.convertedCurrencyCode,
      convertedAmount: meta.convertedAmount,
      exchangeRateScaled: meta.exchangeRateScaled,
    );

    if (_repos != null) {
      await _validateTransactionDatabaseReferences(storedItem, forNewTransaction: true);
      await _repos!.transactions.createTransaction(
        storedItem,
        originalCurrencyCode: meta.originalCurrencyCode,
        convertedCurrencyCode: meta.convertedCurrencyCode,
        convertedAmount: meta.convertedAmount,
        exchangeRateScaled: meta.exchangeRateScaled,
      );
    }

    _transactions.insert(0, storedItem);
    _applyWalletImpact(storedItem, isAddition: true);
    notifyListeners();
  }

  /// Tambah batch transaksi dari multi-item Quick Capture secara atomik
  Future<void> addTransactions(List<TransactionItem> items) async {
    _assertPersistenceReadyForMutation('addTransactions');
    if (items.isEmpty) return;
    final preparedItems = <TransactionItem>[];
    for (final item in items) {
      _validateTransactionJournalOwnership(item, forNewTransaction: true);
      _validateTransactionAmount(item);
      final walletCurrency = _resolveWalletCurrency(item);
      final meta = _resolveTransactionCurrencyMetadata(item, walletCurrency);
      preparedItems.add(
        item.copyWith(
          originalCurrencyCode: meta.originalCurrencyCode,
          convertedCurrencyCode: meta.convertedCurrencyCode,
          convertedAmount: meta.convertedAmount,
          exchangeRateScaled: meta.exchangeRateScaled,
        ),
      );
    }

    if (_repos != null) {
      await _repos!.db.transaction(() async {
        for (final storedItem in preparedItems) {
          await _validateTransactionDatabaseReferences(storedItem, forNewTransaction: true);
          await _repos!.transactions.createTransaction(
            storedItem,
            originalCurrencyCode: storedItem.originalCurrencyCode,
            convertedCurrencyCode: storedItem.convertedCurrencyCode,
            convertedAmount: storedItem.convertedAmount,
            exchangeRateScaled: storedItem.exchangeRateScaled,
          );
        }
      });
    }

    for (final storedItem in preparedItems) {
      _transactions.insert(0, storedItem);
      _applyWalletImpact(storedItem, isAddition: true);
    }
    notifyListeners();
  }

  /// Update / Edit transaksi (persisten ke SQLite jika repository aktif)
  Future<void> updateTransaction(TransactionItem updated) async {
    _assertPersistenceReadyForMutation('updateTransaction');
    _validateTransactionJournalOwnership(updated, forNewTransaction: false);
    _validateTransactionAmount(updated);
    final index = _transactions.indexWhere((t) => t.id == updated.id);
    if (index != -1) {
      final old = _transactions[index];

      if (old.walletId.isNotEmpty &&
          updated.walletId.isNotEmpty &&
          old.walletId != updated.walletId) {
        final oldCurrency = getWalletCurrency(old.walletId).toUpperCase();
        final newCurrency = getWalletCurrency(updated.walletId).toUpperCase();
        if (oldCurrency != newCurrency) {
          throw ArgumentError(
            'TX_WALLET_CURRENCY_MISMATCH: Transaksi tidak dapat dipindahkan antar dompet dengan mata uang berbeda ($oldCurrency -> $newCurrency).',
          );
        }
      }

      final targetWalletCurrency = _resolveWalletCurrency(updated);
      final bool isNoteFlag = updated.isNote || updated.type == TransactionType.note;
      final String resolvedOrigCurrency = (updated.originalCurrencyCode ??
              old.originalCurrencyCode ??
              targetWalletCurrency)
          .toUpperCase();
      final String resolvedConvCurrency = isNoteFlag
          ? resolvedOrigCurrency
          : targetWalletCurrency;

      final int resolvedConvAmt;
      final int resolvedRateScaled;
      if (isNoteFlag) {
        resolvedConvAmt = 0;
        resolvedRateScaled = 100000000;
      } else if (resolvedOrigCurrency == resolvedConvCurrency) {
        resolvedConvAmt = updated.amount.round();
        resolvedRateScaled = 100000000;
      } else {
        final bool amountChanged = updated.amount.round() != old.amount.round();
        final bool hasExplicitNewConv = updated.convertedAmount != null &&
            updated.convertedAmount != old.convertedAmount;
        if (amountChanged && !hasExplicitNewConv) {
          throw ArgumentError(
            'CROSS_CURRENCY_AMOUNT_EDIT_REQUIRES_CONVERTED_AMOUNT: Mengubah nominal transaksi lintas mata uang ($resolvedOrigCurrency -> $resolvedConvCurrency) memerlukan convertedAmount yang eksplisit.',
          );
        }
        final int? candidateConv = updated.convertedAmount ?? old.convertedAmount;
        final int? candidateRate = updated.exchangeRateScaled ?? old.exchangeRateScaled;
        if (candidateConv == null || candidateConv <= 0 || candidateRate == null || candidateRate <= 0) {
          throw ArgumentError(
            'FX_METADATA_REQUIRED: Transaksi lintas mata uang ($resolvedOrigCurrency -> $resolvedConvCurrency) wajib mempertahankan convertedAmount dan exchangeRateScaled yang valid.',
          );
        }
        resolvedConvAmt = candidateConv;
        resolvedRateScaled = candidateRate;
      }

      final storedUpdated = updated.copyWith(
        originalCurrencyCode: resolvedOrigCurrency,
        convertedCurrencyCode: resolvedConvCurrency,
        convertedAmount: resolvedConvAmt,
        exchangeRateScaled: resolvedRateScaled,
      );

      if (_repos != null) {
        await _validateTransactionDatabaseReferences(storedUpdated, forNewTransaction: false);
        await _repos!.transactions.updateTransaction(
          storedUpdated,
          originalCurrencyCode: resolvedOrigCurrency,
          convertedCurrencyCode: resolvedConvCurrency,
          convertedAmount: resolvedConvAmt,
          exchangeRateScaled: resolvedRateScaled,
        );
      }
      _applyWalletImpact(old, isAddition: false);
      _transactions[index] = storedUpdated;
      _applyWalletImpact(storedUpdated, isAddition: true);
      notifyListeners();
    }
  }

  /// Hapus transaksi secara soft-delete (persisten ke SQLite jika repository aktif)
  Future<void> deleteTransaction(String id) async {
    _assertPersistenceReadyForMutation('deleteTransaction');
    final index = _transactions.indexWhere((t) => t.id == id);
    if (index != -1) {
      if (_repos != null) {
        await _repos!.transactions.softDeleteTransaction(id);
      }
      final item = _transactions[index];
      _applyWalletImpact(item, isAddition: false);
      _transactions.removeAt(index);
      notifyListeners();
    }
  }

  void _applyWalletImpact(TransactionItem item, {required bool isAddition}) {
    if (item.isNote || item.amount == 0) return;
    if (item.amount != item.amount.roundToDouble()) {
      throw ArgumentError(
        'FRACTIONAL_AMOUNT_NOT_SUPPORTED: Nominal pecahan (${item.amount}) tidak didukung pada skema penyimpanan whole-unit integer RINARI.',
      );
    }

    final wIndex = _wallets.indexWhere((w) => w.id == item.walletId);
    if (wIndex != -1) {
      final current = _wallets[wIndex];
      final currentBalInt = current.balance.round();
      final itemAmtInt = item.effectiveWalletAmount;
      int newBalInt = currentBalInt;
      if (item.type == TransactionType.expense) {
        newBalInt = isAddition ? (currentBalInt - itemAmtInt) : (currentBalInt + itemAmtInt);
      } else if (item.type == TransactionType.income) {
        newBalInt = isAddition ? (currentBalInt + itemAmtInt) : (currentBalInt - itemAmtInt);
      }
      _wallets[wIndex] = current.copyWith(balance: newBalInt.toDouble());
    }
  }

  Future<void> addWallet(Wallet wallet) async {
    _assertPersistenceReadyForMutation('addWallet');
    if (wallet.balance != wallet.balance.roundToDouble()) {
      throw ArgumentError(
        'FRACTIONAL_BALANCE_NOT_SUPPORTED: Saldo dompet pecahan (${wallet.balance}) tidak didukung pada skema penyimpanan whole-unit integer RINARI.',
      );
    }

    final assignedJournalId = wallet.journalId.isNotEmpty
        ? wallet.journalId
        : (_activeJournalId ?? 'journal_default');
    final scopedWallet = wallet.copyWith(journalId: assignedJournalId);

    if (_repos != null) {
      await _repos!.wallets.createWallet(scopedWallet);
    }

    _wallets.add(scopedWallet);

    if (!scopedWallet.isArchived) {
      final currentDefault = defaultWallet;
      if (currentDefault == null) {
        _defaultWalletId = scopedWallet.id;
      }
    }
    notifyListeners();
  }

  Future<void> archiveWallet(String id) async {
    _assertPersistenceReadyForMutation('archiveWallet');
    final idx = _wallets.indexWhere((w) => w.id == id);
    if (idx == -1) return;

    final target = _wallets[idx];
    if (target.isArchived || _archivingWalletIds.contains(id)) {
      return;
    }

    _archivingWalletIds.add(id);
    try {
      if (_repos != null) {
        await _repos!.wallets.archiveWallet(id);
      }

      final latestIdx = _wallets.indexWhere((w) => w.id == id);
      if (latestIdx != -1) {
        _wallets[latestIdx] = _wallets[latestIdx].copyWith(isArchived: true);
      }
      if (_defaultWalletId == id) {
        final remainingActive = activeWallets;
        _defaultWalletId = remainingActive.isNotEmpty ? remainingActive.first.id : null;
      }
      notifyListeners();
    } finally {
      _archivingWalletIds.remove(id);
    }
  }

  void setActiveJournal(String id) {
    if (_journals.any((j) => j.id == id && j.isArchived)) {
      return;
    }
    if (_activeJournalId != id) {
      _activeJournalId = id;
      // Re-evaluate default wallet for the new active journal
      final journalActive = _wallets.where((w) => !w.isArchived && w.journalId == id);
      _defaultWalletId = journalActive.isNotEmpty ? journalActive.first.id : null;
      _selectedWalletFilter = null;
      _selectedCategoryFilter = null;
      _selectedJournalFilter = null;
      notifyListeners();
    }
  }

  void setDefaultWallet(String id) {
    _defaultWalletId = id;
    notifyListeners();
  }

  List<CategoryItem> _buildDefaultCategoriesForJournal(String journalId) {
    return RinariDatabase.canonicalDefaultCategories.map((cat) {
      final catId = journalId == 'journal_default' ? cat.$1 : 'cat_${journalId}_${cat.$1}';
      return CategoryItem(
        id: catId,
        journalId: journalId,
        name: cat.$2,
        icon: IconCodec.decode(cat.$4),
        type: CategoryMapper.mapTypeToDomain(cat.$3),
      );
    }).toList();
  }

  Future<void> addJournal(JournalContext journal) => createJournal(journal);

  Future<void> createJournal(JournalContext journal, {bool activate = true}) async {
    _assertPersistenceReadyForMutation('createJournal');
    List<CategoryItem> seededCategories = const [];
    if (_repos != null) {
      await _repos!.journals.createJournal(journal);
      seededCategories = await _repos!.categories.getCategoriesByJournal(journal.id);
    } else {
      seededCategories = _buildDefaultCategoriesForJournal(journal.id);
    }
    if (!_journals.any((j) => j.id == journal.id)) {
      _journals.add(journal);
    }
    for (final cat in seededCategories) {
      if (!_categories.any((c) => c.id == cat.id)) {
        _categories.add(cat);
      }
    }
    if (activate) {
      setActiveJournal(journal.id);
    } else {
      notifyListeners();
    }
  }

  Future<void> addCategory(CategoryItem category) => createCategory(category);

  Future<void> createCategory(CategoryItem category) async {
    _assertPersistenceReadyForMutation('createCategory');
    final assignedJournalId = category.journalId.isNotEmpty
        ? category.journalId
        : (_activeJournalId ?? 'journal_default');
    final scopedCategory = category.copyWith(journalId: assignedJournalId);

    if (_repos != null) {
      await _repos!.categories.createCategory(scopedCategory);
    }

    if (!_categories.any((c) => c.id == scopedCategory.id)) {
      _categories.add(scopedCategory);
    }
    notifyListeners();
  }

  Future<void> renameJournal(String id, String newName, {String? description}) async {
    _assertPersistenceReadyForMutation('renameJournal');
    final idx = _journals.indexWhere((j) => j.id == id);
    if (idx == -1 || _mutatingJournalIds.contains(id)) return;

    final trimmedName = newName.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('JOURNAL_NAME_EMPTY: Nama jurnal tidak boleh kosong.');
    }
    final trimmedDesc = description?.trim();

    final current = _journals[idx];
    final updated = current.copyWith(
      name: trimmedName,
      description: trimmedDesc ?? current.description,
    );

    _mutatingJournalIds.add(id);
    try {
      if (_repos != null) {
        await _repos!.journals.updateJournal(updated);
      }
      final latestIdx = _journals.indexWhere((j) => j.id == id);
      if (latestIdx != -1) {
        _journals[latestIdx] = updated;
      }
      notifyListeners();
    } finally {
      _mutatingJournalIds.remove(id);
    }
  }

  Future<void> archiveJournal(String id) async {
    _assertPersistenceReadyForMutation('archiveJournal');
    final idx = _journals.indexWhere((j) => j.id == id);
    if (idx == -1) return;

    final target = _journals[idx];
    if (target.isDefault) {
      throw StateError('JOURNAL_ARCHIVE_FORBIDDEN: Jurnal default utama tidak boleh diarsipkan.');
    }
    if (target.isArchived || _mutatingJournalIds.contains(id)) return;

    _mutatingJournalIds.add(id);
    try {
      final archivedAt = DateTime.now().toUtc();
      if (_repos != null) {
        await _repos!.journals.archiveJournal(id);
      }

      final latestIdx = _journals.indexWhere((j) => j.id == id);
      if (latestIdx != -1) {
        _journals[latestIdx] = _journals[latestIdx].copyWith(
          isArchived: true,
          archivedAt: archivedAt,
        );
      }

      if (_activeJournalId == id) {
        final remaining = _journals.where((j) => !j.isArchived).toList();
        final defaultRemaining = remaining.where((j) => j.isDefault);
        final nextId = defaultRemaining.isNotEmpty
            ? defaultRemaining.first.id
            : (remaining.isNotEmpty ? remaining.first.id : null);
        if (nextId != null) {
          setActiveJournal(nextId);
        } else {
          _activeJournalId = null;
          _defaultWalletId = null;
          _selectedWalletFilter = null;
          _selectedCategoryFilter = null;
          _selectedJournalFilter = null;
          notifyListeners();
        }
      } else {
        notifyListeners();
      }
    } finally {
      _mutatingJournalIds.remove(id);
    }
  }

  /// Mengaktifkan kembali jurnal yang sebelumnya diarsipkan
  Future<void> unarchiveJournal(String id) async {
    _assertPersistenceReadyForMutation('unarchiveJournal');
    final idx = _journals.indexWhere((j) => j.id == id);
    if (idx == -1) return;

    final target = _journals[idx];
    if (!target.isArchived || _mutatingJournalIds.contains(id)) return;

    _mutatingJournalIds.add(id);
    try {
      List<CategoryItem> restoredCategories = const [];
      if (_repos != null) {
        await _repos!.journals.unarchiveJournal(id);
        restoredCategories = await _repos!.categories.getCategoriesByJournal(id);
      } else if (_categories.where((c) => c.journalId == id).isEmpty) {
        restoredCategories = _buildDefaultCategoriesForJournal(id);
      }

      final latestIdx = _journals.indexWhere((j) => j.id == id);
      if (latestIdx != -1) {
        final current = _journals[latestIdx];
        _journals[latestIdx] = JournalContext(
          id: current.id,
          name: current.name,
          description: current.description,
          icon: current.icon,
          isDefault: current.isDefault,
          isArchived: false,
          archivedAt: null,
        );
      }
      for (final cat in restoredCategories) {
        if (!_categories.any((c) => c.id == cat.id)) {
          _categories.add(cat);
        }
      }
      notifyListeners();
    } finally {
      _mutatingJournalIds.remove(id);
    }
  }

  /// Menyelesaikan rekonsiliasi dompet ambigu dengan mengalokasikan saldo awal
  /// secara sadar dan transaksional tanpa merusak data historis
  Future<void> reconcileWallet({
    required String walletId,
    required Map<String, int> initialBalanceByJournal,
  }) async {
    _assertPersistenceReadyForMutation('reconcileWallet');
    if (_repos != null) {
      await _repos!.wallets.reconcileWallet(
        walletId: walletId,
        initialBalanceByJournal: initialBalanceByJournal,
      );
      // Sinkronisasi data state pasca-rekonsiliasi (hanya muat transaksi aktif)
      final loadedWallets = await _repos!.wallets.getAllWallets(includeArchived: true);
      final loadedTransactions = await _repos!.transactions.getTransactions(includeDeleted: false);
      _wallets = List<Wallet>.from(loadedWallets);
      _transactions = List<TransactionItem>.from(loadedTransactions);
      notifyListeners();
    } else {
      // In-memory fallback untuk test harness tanpa database
      final idx = _wallets.indexWhere((w) => w.id == walletId);
      if (idx == -1) {
        throw ArgumentError('WALLET_NOT_FOUND: Dompet dengan ID "$walletId" tidak ditemukan.');
      }
      final target = _wallets[idx];
      if (target.reconciliationStatus == 'RESOLVED') {
        throw StateError(
          'WALLET_ALREADY_RESOLVED: Dompet "${target.name}" ($walletId) telah selesai direkonsiliasi dan tidak dapat direkonsiliasi ulang.',
        );
      }

      for (final entry in initialBalanceByJournal.entries) {
        if (entry.value < 0) {
          throw ArgumentError(
            'INVALID_ALLOCATION_AMOUNT: Alokasi untuk jurnal "${entry.key}" bernilai negatif (${entry.value}). Alokasi saldo awal wajib berupa bilangan bulat non-negatif (>= 0).',
          );
        }
      }

      final allocatedTotal = initialBalanceByJournal.values.fold<int>(0, (sum, val) => sum + val);
      if (allocatedTotal != target.balance.round()) {
        throw ArgumentError(
          'RECONCILIATION_BALANCE_MISMATCH: Total alokasi ($allocatedTotal) wajib sama persis dengan saldo awal historis (${target.balance.round()}).',
        );
      }

      final baseJournalAlloc = initialBalanceByJournal[target.journalId] ?? 0;
      _wallets[idx] = target.copyWith(
        balance: baseJournalAlloc.toDouble(),
        reconciliationStatus: 'RESOLVED',
      );

      final txJournalIds = _transactions.where((t) => t.walletId == walletId).map((t) => t.journalId).toSet();
      final allInvolvedJournals = <String>{...initialBalanceByJournal.keys, ...txJournalIds};

      for (final jId in allInvolvedJournals) {
        if (jId == target.journalId) continue;
        final companionId = '${walletId}_$jId';
        final alloc = initialBalanceByJournal[jId] ?? 0;
        _wallets.add(Wallet(
          id: companionId,
          journalId: jId,
          name: '${target.name} (${getJournalName(jId)})',
          type: target.type,
          balance: alloc.toDouble(),
          currency: target.currency,
          reconciliationStatus: 'RESOLVED',
        ));

        for (int i = 0; i < _transactions.length; i++) {
          if (_transactions[i].walletId == walletId && _transactions[i].journalId == jId) {
            _transactions[i] = _transactions[i].copyWith(walletId: companionId);
          }
        }
      }
      notifyListeners();
    }
  }

  /// Ekspor seluruh data transaksi dalam format CSV standar (RFC 4180)
  /// Default hanya mengekspor transaksi milik jurnal aktif per aturan produk Step 3.5.6.3
  String exportTransactionsAsCsv({bool activeJournalOnly = true, String? locale}) {
    final isEn = (locale != null && locale.toLowerCase().startsWith('en')) ||
        currentLocale.languageCode == 'en';
    final buffer = StringBuffer();
    if (isEn) {
      buffer.writeln('ID,Date,Time,Type,Description,Category,Amount,Wallet,Journal,ReflectiveNote,Currency');
    } else {
      buffer.writeln('ID,Tanggal,Waktu,Tipe,Deskripsi,Kategori,Nominal,Dompet,Jurnal,CatatanReflektif,MataUang');
    }

    final exportList = activeJournalOnly ? activeJournalTransactions : _transactions;
    for (final tx in exportList) {
      final categoryCell = SecuritySanitizer.sanitizeCsvCell(getCategoryName(tx.categoryId));
      final walletCell = SecuritySanitizer.sanitizeCsvCell(getWalletName(tx.walletId));
      final journalCell = SecuritySanitizer.sanitizeCsvCell(getJournalName(tx.journalId));
      final txCal = effectiveWallClockDateTime(tx);
      final dateStr = DateFormat('yyyy-MM-dd').format(txCal);
      final timeStr = DateFormat('HH:mm:ss').format(txCal);
      final typeStr = tx.isNote
          ? (isEn ? 'Note' : 'Catatan')
          : (tx.type == TransactionType.expense
              ? (isEn ? 'Expense' : 'Pengeluaran')
              : (isEn ? 'Income' : 'Pemasukan'));
      final descCell = SecuritySanitizer.sanitizeCsvCell(tx.description);
      final noteFlag = tx.isNote ? (isEn ? 'Yes' : 'Ya') : (isEn ? 'No' : 'Tidak');
      final currency = tx.isNote ? '' : getWalletCurrency(tx.walletId);
      final nominalStr = tx.isNote
          ? '0'
          : (currency == 'IDR' || currency == 'JPY'
              ? tx.amount.round().toString()
              : (tx.amount == tx.amount.roundToDouble()
                  ? tx.amount.round().toString()
                  : tx.amount.toStringAsFixed(2)));

      buffer.writeln('${tx.id},$dateStr,$timeStr,$typeStr,$descCell,$categoryCell,$nominalStr,$walletCell,$journalCell,$noteFlag,$currency');
    }
    return buffer.toString();
  }

  StartupRecoveryResult? get lastStartupRecoveryResult => _lastStartupRecoveryResult;

  Future<File?> _resolvePreOpenDatabaseFile() async {
    if (_databaseFileProvider != null) {
      return _databaseFileProvider();
    }
    if (_repos == null &&
        _databaseExecutor == null &&
        _databaseExecutorFactory == null) {
      try {
        return await BackupRestoreService.defaultProductionDatabaseFile();
      } on MissingPluginException {
        return null;
      }
    }
    return null;
  }

  /// Membuat file cadangan SQLite terenkripsi dan terverifikasi checksum.
  Future<BackupCreationResult> createEncryptedBackup({
    required File outputFile,
    required String passphrase,
    Directory? workingRootDir,
    int? kdfIterations,
  }) async {
    _assertPersistenceReadyForMutation('createEncryptedBackup');
    if (_repos == null) {
      throw const BackupRestoreException(
        BackupErrorCode.inMemoryDatabaseUnsupported,
        'Cadangan terenkripsi memerlukan penyimpanan SQLite persisten yang aktif.',
      );
    }
    BackupRestoreService.validatePassphrase(passphrase);
    return _backupService.createEncryptedBackup(
      db: _repos!.db,
      outputFile: outputFile,
      passphrase: passphrase,
      workingRootDir: workingRootDir,
      kdfIterations: kdfIterations,
    );
  }

  /// Mendekripsi, memverifikasi integritas/checksum/skema cadangan di file staging terisolasi
  /// tanpa memodifikasi basis data aktif.
  Future<BackupInspectionResult> inspectEncryptedBackup({
    required File backupFile,
    required String passphrase,
    Directory? workingRootDir,
  }) {
    BackupRestoreService.validatePassphrase(passphrase);
    return _backupService.inspectBackupFile(
      backupFile: backupFile,
      passphrase: passphrase,
      workingRootDir: workingRootDir,
    );
  }

  /// Memulihkan seluruh basis data SQLite dari hasil inspeksi tervalidasi dengan
  /// persetujuan eksplisit [userConfirmedOverwrite] dan rollback atomik bila gagal.
  Future<void> restoreFromVerifiedBackup({
    required BackupInspectionResult inspection,
    required bool userConfirmedOverwrite,
    Future<void> Function()? onBeforeSwapCommit,
    Future<void> Function()? onAfterSwapBeforeVerify,
    RestoreCrashPoint? simulateCrashAt,
    Future<void> Function(RestoreCrashPoint point)? beforeSimulatedCrash,
  }) async {
    if (!userConfirmedOverwrite) {
      throw const BackupRestoreException(
        BackupErrorCode.restoreConfirmationRequired,
        'Persetujuan eksplisit pengguna wajib diberikan sebelum menimpa data aktif.',
      );
    }
    _assertPersistenceReadyForMutation('restoreFromVerifiedBackup');
    if (_isRestoring || _isResetting || _isDisposed) {
      throw StateError('Operasi pemulihan atau reset data sedang berjalan.');
    }
    if (_repos == null) {
      throw const BackupRestoreException(
        BackupErrorCode.inMemoryDatabaseUnsupported,
        'Pemulihan cadangan memerlukan penyimpanan SQLite persisten yang aktif.',
      );
    }

    _isRestoring = true;
    try {
      final activeDbFile = await _backupService.resolveActiveDatabaseFile(_repos!.db);
      if (activeDbFile == null) {
        throw const BackupRestoreException(
          BackupErrorCode.inMemoryDatabaseUnsupported,
          'Pemulihan file cadangan tidak didukung untuk basis data in-memory.',
        );
      }

      // Verify staging integrity BEFORE touching WAL or closing active database connection
      await _backupService.verifyStagingIntegrity(inspection);

      // Flush WAL before closing active connection cleanly
      try {
        await _repos!.db.customSelect('PRAGMA wal_checkpoint(TRUNCATE);').get();
      } catch (_) {}

      final oldRepos = _repos!;
      _repos = null;
      await oldRepos.dispose();
      if (!oldRepos.ownsDatabase) {
        await oldRepos.db.close();
      }

      Future<RinariRepositories> openRepositoriesForActiveFile() async {
        final executorFactory = _databaseExecutorFactory;
        final QueryExecutor? nextExecutor = executorFactory != null
            ? executorFactory()
            : (_databaseExecutor != null ? NativeDatabase(activeDbFile) : null);
        final opened = await RinariRepositories.createAsync(executor: nextExecutor);
        try {
          await opened.validateSchema();
          final integrityRows = await opened.db.customSelect('PRAGMA integrity_check;').get();
          final integrityValues = integrityRows.map((r) => r.data.values.first?.toString() ?? '').toList();
          if (integrityValues.length != 1 || integrityValues.first.toLowerCase() != 'ok') {
            throw StateError('PRAGMA integrity_check gagal pasca-restore: ${integrityValues.join("; ")}');
          }
          final fkRows = await opened.db.customSelect('PRAGMA foreign_key_check;').get();
          if (fkRows.isNotEmpty) {
            throw StateError('PRAGMA foreign_key_check gagal pasca-restore: ${fkRows.length} pelanggaran.');
          }
          return opened;
        } catch (_) {
          await opened.dispose();
          if (!opened.ownsDatabase) {
            await opened.db.close();
          }
          rethrow;
        }
      }

      Future<void> hydrateOpenedRepositories(RinariRepositories opened) async {
        await opened.db.backfillMissingDefaultCategories();
        late final List<Wallet> loadedWallets;
        late final List<JournalContext> loadedJournals;
        late final List<CategoryItem> loadedCategories;
        late final List<TransactionItem> loadedTransactions;
        late final JournalContext? defaultJournal;

        await opened.db.transaction(() async {
          loadedWallets = await opened.wallets.getAllWallets(includeArchived: true);
          loadedJournals = await opened.journals.getAllJournals(includeArchived: true);
          loadedCategories = await opened.categories.getAllCategories();
          loadedTransactions = await opened.transactions.getTransactions(includeDeleted: false);
          defaultJournal = await opened.journals.getDefaultJournal();
        });

        final activeLoadedJournals = loadedJournals.where((j) => !j.isArchived).toList();
        String? resolvedJournalId;
        if (activeLoadedJournals.isNotEmpty) {
          if (defaultJournal != null && !defaultJournal!.isArchived) {
            resolvedJournalId = defaultJournal!.id;
          } else {
            resolvedJournalId = activeLoadedJournals.first.id;
          }
        }

        String? resolvedWalletId;
        if (loadedWallets.isNotEmpty) {
          final journalWallets = resolvedJournalId != null
              ? loadedWallets.where((w) => !w.isArchived && w.journalId == resolvedJournalId).toList()
              : loadedWallets.where((w) => !w.isArchived).toList();
          if (journalWallets.isNotEmpty) {
            resolvedWalletId = journalWallets.first.id;
          }
        }

        _repos = opened;
        _wallets = List<Wallet>.from(loadedWallets);
        _journals = List<JournalContext>.from(loadedJournals);
        _categories = List<CategoryItem>.from(loadedCategories);
        _transactions = List<TransactionItem>.from(loadedTransactions);
        _activeJournalId = resolvedJournalId;
        _defaultWalletId = resolvedWalletId;
        _searchQuery = '';
        _selectedTypeFilter = null;
        _selectedCategoryFilter = null;
        _selectedWalletFilter = null;
        _selectedJournalFilter = null;
        _selectedPeriodFilter = JournalPeriodFilter.allTime;
        _customDateRange = null;
        _status = StateStatus.ready;
        _initializationError = null;
        if (!_isDisposed) notifyListeners();
      }

      await _backupService.performVerifiedAtomicFileSwap(
        activeDbFile: activeDbFile,
        inspection: inspection,
        beforeSwapCommit: onBeforeSwapCommit,
        afterSwapBeforeVerify: onAfterSwapBeforeVerify,
        simulateCrashAt: simulateCrashAt,
        beforeSimulatedCrash: beforeSimulatedCrash,
        reopenAndValidate: () async {
          final opened = await openRepositoriesForActiveFile();
          await hydrateOpenedRepositories(opened);
        },
        closeFailedAttempt: () async {
          final current = _repos;
          _repos = null;
          if (current != null) {
            await current.dispose();
            if (!current.ownsDatabase) {
              await current.db.close();
            }
          }
        },
        reopenAfterRollback: () async {
          final rolledBack = await openRepositoriesForActiveFile();
          await hydrateOpenedRepositories(rolledBack);
        },
      );
    } on SimulatedRestoreCrashError {
      rethrow;
    } catch (e) {
      if (_repos == null && !_isDisposed) {
        _clearFinancialCollectionsOnPersistenceFailure();
        _status = StateStatus.error;
        _initializationError = e;
        notifyListeners();
      }
      rethrow;
    } finally {
      _isRestoring = false;
    }
  }

  /// Hapus seluruh data finansial secara atomik (SQLite + cache RAM + profil & pengingat)
  /// dan pulihkan kondisi bersih awal aplikasi tanpa menghapus preferensi non-finansial pengguna.
  Future<void> resetAllData({
    Future<void> Function()? onBeforeDbResetCommit,
  }) async {
    _assertPersistenceReadyForMutation('resetAllData');
    if (_isResetting || _isDisposed) return;
    _isResetting = true;

    const defaultReminders = [
      ReminderItem(
        id: 'rem_default',
        title: 'Jurnal Keuangan RINARI',
        body:
            'Ada pengeluaran atau pemasukan yang belum dicatat hari ini? Yuk luangkan waktu sejenak.',
        time: TimeOfDay(hour: 20, minute: 0),
        days: {
          'Sen': true,
          'Sel': true,
          'Rab': true,
          'Kam': true,
          'Jum': true,
          'Sab': true,
          'Min': true,
        },
        isEnabled: true,
        soundType: ReminderSoundType.custom,
      ),
    ];

    try {
      if (_repos != null) {
        // 1. Bersihkan seluruh tabel SQLite dalam satu transaksi atomik dan semai ulang
        // jurnal default 'Personal' + 14 kategori bawaan tanpa memutasi RAM sebelum sukses.
        await _repos!.db.resetAllFinancialData(beforeReseedHook: onBeforeDbResetCommit);

        late final List<Wallet> loadedWallets;
        late final List<JournalContext> loadedJournals;
        late final List<CategoryItem> loadedCategories;
        late final List<TransactionItem> loadedTransactions;
        late final JournalContext? defaultJournal;

        await _repos!.db.transaction(() async {
          loadedWallets = await _repos!.wallets.getAllWallets(includeArchived: true);
          loadedJournals = await _repos!.journals.getAllJournals(includeArchived: true);
          loadedCategories = await _repos!.categories.getAllCategories();
          loadedTransactions = await _repos!.transactions.getTransactions(includeDeleted: false);
          defaultJournal = await _repos!.journals.getDefaultJournal();
        });

        // 2. Bersihkan kunci profil & pengingat di SharedPreferences sambil mempertahankan
        // preferensi non-finansial (bahasa, mode tampilan, format tanggal, mata uang default, serta kunci eksternal).
        await _initPreferences();
        if (_prefs.isInitialized) {
          await _prefs.clearFinancialAndProfileData(
            preserveNonFinancialPreferences: true,
          );
          await _prefs.saveReminders(defaultReminders);
        }

        if (_isDisposed) return;

        // 3. Hapus file foto profil pribadi hanya setelah DB & preferensi berhasil dibersihkan.
        final oldPhotoPath = _userPhotoPath;
        if (oldPhotoPath != null) {
          try {
            final f = File(oldPhotoPath);
            if (f.existsSync()) {
              f.deleteSync();
            }
          } catch (_) {}
        }

        // 4. Publikasikan state bersih secara sinkron & atomik ke RAM.
        _wallets = List<Wallet>.from(loadedWallets);
        _journals = List<JournalContext>.from(loadedJournals);
        _categories = List<CategoryItem>.from(loadedCategories);
        _transactions = List<TransactionItem>.from(loadedTransactions);
        _activeJournalId = (defaultJournal != null && !defaultJournal!.isArchived)
            ? defaultJournal!.id
            : (_journals.where((j) => !j.isArchived).isNotEmpty
                ? _journals.firstWhere((j) => !j.isArchived).id
                : null);
        _defaultWalletId = null;

        _searchQuery = '';
        _selectedTypeFilter = null;
        _selectedCategoryFilter = null;
        _selectedWalletFilter = null;
        _selectedJournalFilter = null;
        _selectedPeriodFilter = JournalPeriodFilter.allTime;
        _customDateRange = null;

        _userName = 'Pengguna RINARI';
        _userAvatar = 'rinari_monogram';
        _userPhotoPath = null;
        _reminders = defaultReminders;

        try {
          await _notificationService.cancelAllReminders();
          await _syncScheduledReminders();
        } catch (_) {}

        notifyListeners();
      } else {
        // Legacy in-memory mock harness (tanpa repository SQLite) untuk uji kompatibilitas mundur
        _transactions.clear();
        _initializeMockData();
        if (_prefs.isInitialized) {
          await _prefs.clearAll();
          await _prefs.saveReminders(defaultReminders);
        }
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
        _reminders = defaultReminders;
        try {
          await _notificationService.cancelAllReminders();
          await _syncScheduledReminders();
        } catch (_) {}
        notifyListeners();
      }
    } finally {
      _isResetting = false;
    }
  }

  // ================= MOCK DATA INITIALIZER =================

  void _initializeMockData() {
    _journals = List.from(JournalContext.defaultJournals);
    _categories = List.from(CategoryItem.defaultCategories);
    _activeJournalId = 'journal_default';
    _defaultWalletId = 'wallet_cash';

    _wallets = [
      const Wallet(id: 'wallet_cash', name: 'Kas Tunai', type: WalletType.cash, balance: 450000, journalId: 'journal_default'),
      const Wallet(id: 'wallet_bca', name: 'Bank BCA', type: WalletType.bank, balance: 8250000, journalId: 'journal_default'),
      const Wallet(id: 'wallet_gopay', name: 'GoPay', type: WalletType.ewallet, balance: 285000, journalId: 'journal_default'),
      const Wallet(id: 'wallet_savings', name: 'Dana Darurat', type: WalletType.savings, balance: 15000000, journalId: 'journal_default'),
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
        journalId: 'journal_default',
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
        journalId: 'journal_default',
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
        journalId: 'journal_default',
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
        journalId: 'journal_default',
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
        journalId: 'journal_default',
        timestamp: yesterday.add(const Duration(hours: 10, minutes: 20)),
      ),
      TransactionItem(
        id: 'tx_5',
        description: 'Pembayaran DP Proyek Desain UI Mobile',
        amount: 3500000,
        type: TransactionType.income,
        categoryId: 'freelance',
        walletId: 'wallet_bca',
        journalId: 'journal_default',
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
        journalId: 'journal_default',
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
        journalId: 'journal_default',
        timestamp: twoDaysAgo.add(const Duration(hours: 20, minutes: 0)),
      ),
    ];
  }
}
