// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'RINARI — Your Everyday Money Journal';

  @override
  String get navHome => 'Home';

  @override
  String get navJournal => 'Journal';

  @override
  String get navInsights => 'Insights';

  @override
  String get navProfile => 'Profile';

  @override
  String get noJournal => 'No Journal';

  @override
  String get greetingMorning => 'Good Morning';

  @override
  String get greetingAfternoon => 'Good Afternoon';

  @override
  String get greetingEvening => 'Good Evening';

  @override
  String get greetingNight => 'Good Night';

  @override
  String activeJournalPrefix(String name) {
    return 'Journal: $name';
  }

  @override
  String reconciliationRequiredBadge(int count) {
    return 'Reconciliation ($count)';
  }

  @override
  String reconciliationWarningBanner(int count) {
    return 'There are $count wallets requiring ownership reconciliation. Tap to resolve.';
  }

  @override
  String get quickRecordNewExpense => 'Record New Expense';

  @override
  String get quickRecordHint => 'Type \"Coffee \$4\" or \"Lunch \$15\"...';

  @override
  String get walletsAndAccounts => 'Wallets & Accounts';

  @override
  String get manage => 'Manage';

  @override
  String get recentActivity => 'Recent Activity';

  @override
  String get viewAllJournal => 'View All Journal';

  @override
  String get noTransactionsToday => 'No transactions recorded today.';

  @override
  String get totalActiveBalance => 'TOTAL ACTIVE BALANCE';

  @override
  String get totalActiveBalanceMulti => 'TOTAL ACTIVE BALANCE (MULTI-CURRENCY)';

  @override
  String get showBalance => 'Show';

  @override
  String get hideBalance => 'Hide';

  @override
  String get income => 'Income';

  @override
  String get expense => 'Expense';

  @override
  String get searchHint => 'Search notes, amount, or name...';

  @override
  String get filterAll => 'All';

  @override
  String get filterExpense => 'Expense';

  @override
  String get filterIncome => 'Income';

  @override
  String get filterNote => 'Reflective Note';

  @override
  String get filterReset => 'Reset';

  @override
  String get periodAllTime => 'All Time';

  @override
  String get periodToday => 'Today';

  @override
  String get period7Days => '7 Days';

  @override
  String get periodThisMonth => 'This Month';

  @override
  String get periodCustom => 'Select Date';

  @override
  String get emptyJournalTitle => 'No Transactions';

  @override
  String get emptyJournalFiltered =>
      'No notes found with the selected filters. Try resetting filters.';

  @override
  String get emptyJournalMessage =>
      'No journal entries yet. Start with a short sentence.';

  @override
  String get emptyJournalRecordNow => 'Record Now';

  @override
  String get today => 'Today';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get reflectiveJournalNote => 'Reflective Journal Note';

  @override
  String get quickCaptureTitle => 'Quick Capture';

  @override
  String get confirmNoteTitle => 'Confirm Note';

  @override
  String get manualFormButton => 'Manual Form';

  @override
  String get quickCaptureHint =>
      'Type as quickly as you think...\nExample: \"Bought coffee \$4\", \"Lunch \$15 with \$2 parking\"';

  @override
  String get analyzing => 'Analyzing...';

  @override
  String get processInput => 'Process Input';

  @override
  String get inspirationExamples => 'QUICK INSPIRATION EXAMPLES';

  @override
  String originalText(String text) {
    return 'Original Text: \"$text\"';
  }

  @override
  String get rewriteInput => 'Edit Input';

  @override
  String get saveNote => 'Save Note';

  @override
  String get saveTransaction => 'Save Transaction';

  @override
  String saveMultipleNotes(int count) {
    return 'Save $count Notes';
  }

  @override
  String get ambiguousWarning =>
      'Transaction direction is ambiguous. Choose one:';

  @override
  String get noActiveWalletWarning =>
      'No active wallet yet. Add a wallet in Sources of Funds before recording financial transactions.';

  @override
  String unsupportedFractionWarning(String desc, String part) {
    return 'Transaction \"$desc\" has a fractional amount ($part) not yet supported. Delete or use a whole amount.';
  }

  @override
  String noteSavedSuccess(String desc) {
    return 'Saved: $desc';
  }

  @override
  String multipleNotesSavedSuccess(int count) {
    return '$count notes successfully saved';
  }

  @override
  String get manualEntryTitle => 'Manual Entry';

  @override
  String get noteTypeTab => 'Note';

  @override
  String get descLabel => 'Transaction Description';

  @override
  String get descNoteLabel => 'Reflective Note Content';

  @override
  String get descHint => 'e.g., Coffee, Lunch...';

  @override
  String get descNoteHint => 'Write your thoughts...';

  @override
  String get amountLabel => 'Amount';

  @override
  String get categoryLabel => 'Category';

  @override
  String get walletLabel => 'Source Wallet';

  @override
  String get descEmptyError => 'Description cannot be empty';

  @override
  String get selectActiveWalletError =>
      'Select an active wallet before saving financial transactions';

  @override
  String get invalidAmountError => 'Enter a valid transaction amount';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get close => 'Close';

  @override
  String get transactionDetailTitle => 'Transaction Detail';

  @override
  String get edit => 'Edit';

  @override
  String get deletePermanently => 'Erase Permanently';

  @override
  String get deleteConfirmTitle => 'Delete Note?';

  @override
  String deleteConfirmMessage(String desc) {
    return 'Note \"$desc\" will be permanently deleted and wallet balance will be restored.';
  }

  @override
  String get deleteSuccess => 'Note successfully deleted';

  @override
  String get saveChangesSuccess => 'Changes saved successfully';

  @override
  String get amountMustBePositive =>
      'Transaction amount must be greater than 0';

  @override
  String get timeCreated => 'Recorded Time';

  @override
  String get journalContext => 'Journal Context';

  @override
  String get rawInputTextLabel => 'Original Input Text';

  @override
  String get reflectiveNoteBadge => 'REFLECTIVE NOTE';

  @override
  String get saveChanges => 'Save Changes';

  @override
  String get journalContextTitle => 'Journal Context';

  @override
  String get financialContextSeparation => 'Financial Context Separation';

  @override
  String get journalSubtitle =>
      'Use different journals to separate personal expenses from freelance work or vacation plans.';

  @override
  String get activeBadge => 'ACTIVE';

  @override
  String get createJournal => 'Create New Journal';

  @override
  String get createJournalDialogTitle => 'Create New Context Journal';

  @override
  String get journalNameLabel => 'Journal Name';

  @override
  String get journalNameHint => 'e.g., Coffee Shop, Japan Vacation';

  @override
  String get journalDescLabel => 'Short Description';

  @override
  String get journalDescHint => 'Purpose of this journal context...';

  @override
  String get createJournalSubmit => 'Create Journal';

  @override
  String get renameJournalTitle => 'Rename Journal';

  @override
  String get renameAndDesc => 'Edit Name & Description';

  @override
  String get archiveJournalOption => 'Archive Journal';

  @override
  String get archiveJournalTitle => 'Archive Journal?';

  @override
  String archiveJournalMessage(String name) {
    return 'Journal \"$name\" will be archived and hidden from the active list. All historical transactions and wallets remain safe.';
  }

  @override
  String get cannotArchiveDefaultJournal =>
      'Default journal cannot be archived.';

  @override
  String journalArchivedSuccess(String name) {
    return 'Journal \"$name\" archived successfully';
  }

  @override
  String journalSwitchedSuccess(String name) {
    return 'Active journal switched to \"$name\"';
  }

  @override
  String archivedJournalsSection(int count) {
    return 'Archived Journals ($count)';
  }

  @override
  String get archivedJournalsSubtitle =>
      'Archived journals are hidden from the active list. Historical transactions and wallets remain intact.';

  @override
  String get unarchive => 'Restore';

  @override
  String unarchiveSuccess(String name) {
    return 'Journal \"$name\" restored successfully';
  }

  @override
  String get manageFundsTitle => 'Manage Fund Sources';

  @override
  String get activeJournalPrefixLabel => 'Active Journal: ';

  @override
  String get pendingReconTitle => 'Attention: Wallet Reconciliation';

  @override
  String pendingReconDesc(int count) {
    return '$count wallets require ownership allocation resolution between journals. Resolve now for accurate balances.';
  }

  @override
  String get resolveNow => 'Resolve Now';

  @override
  String get activeWalletsSection => 'Active Wallets in This Journal';

  @override
  String activeWalletsSubtitle(String name) {
    return 'Fund sources immediately available to record transactions in journal $name.';
  }

  @override
  String get addNewWallet => 'Add New Wallet';

  @override
  String get defaultWalletBadge => 'DEFAULT';

  @override
  String get archivedWalletsSection => 'Archived Wallets';

  @override
  String get archivedWalletsSubtitle =>
      'Archived wallets do not appear in new transaction options. Historical transaction data remains safe.';

  @override
  String get noArchivedWallets => 'No archived wallets.';

  @override
  String get archiveWallet => 'Archive Wallet';

  @override
  String get setAsDefaultWallet => 'Set as Default Wallet';

  @override
  String get archiveWalletConfirmTitle => 'Archive Wallet?';

  @override
  String archiveWalletConfirmMessage(String name) {
    return 'Wallet \"$name\" will be hidden from new transaction options. Past transaction history remains intact.';
  }

  @override
  String walletArchivedSuccess(String name) {
    return 'Wallet \"$name\" archived successfully';
  }

  @override
  String walletSetDefaultSuccess(String name) {
    return 'Wallet \"$name\" is now the default wallet';
  }

  @override
  String walletUnarchivedSuccess(String name) {
    return 'Wallet \"$name\" restored';
  }

  @override
  String get cannotArchiveSingleWallet =>
      'Cannot archive the only active wallet.';

  @override
  String get addWalletTitle => 'Add New Wallet';

  @override
  String get walletNameLabel => 'Wallet Name';

  @override
  String get walletNameHint => 'e.g., Pocket Cash, Main Bank, Digital Wallet';

  @override
  String get walletTypeLabel => 'Wallet Type';

  @override
  String get typeCash => 'Cash';

  @override
  String get typeBank => 'Bank Account';

  @override
  String get typeEwallet => 'Digital Wallet (E-Wallet)';

  @override
  String get typeSavings => 'Savings';

  @override
  String get initialBalanceLabel => 'Initial Balance';

  @override
  String get initialBalanceHint => '0 if no initial balance';

  @override
  String get currencyLabel => 'Wallet Currency';

  @override
  String currencyHint(String code) {
    return 'Default currency follows profile settings ($code).';
  }

  @override
  String get walletNameEmptyError => 'Wallet name cannot be empty';

  @override
  String get initialBalanceNegativeError =>
      'Initial balance cannot be negative';

  @override
  String walletAddedSuccess(String name, String journal) {
    return 'Wallet \"$name\" added to journal $journal';
  }

  @override
  String get saveWallet => 'Save Wallet';

  @override
  String get reconcileWalletTitle => 'Wallet Ownership Reconciliation';

  @override
  String get reconcileWalletSubtitle =>
      'This wallet was used prior to multi-journal separation. Determine whether this wallet belongs entirely to one journal or its initial balance is split across journals.';

  @override
  String get modeSingleTitle => 'Single Journal Ownership';

  @override
  String get modeSingleSubtitle =>
      'Entire historical initial balance is allocated to your selected journal.';

  @override
  String get modeSplitTitle => 'Split Initial Balance Across Journals';

  @override
  String get modeSplitSubtitle =>
      'Create companion wallets automatically in other journals by splitting initial balance intentionally.';

  @override
  String get selectOwnerJournal => 'Select Owner Journal';

  @override
  String allocateInitialBalance(String currency) {
    return 'Allocate Initial Balance ($currency)';
  }

  @override
  String historicalTotal(String amount) {
    return 'Historical Total: $amount';
  }

  @override
  String currentTotal(String amount) {
    return 'Current Allocation: $amount';
  }

  @override
  String remainingAllocation(String amount) {
    return 'Difference: $amount';
  }

  @override
  String get allocationNegativeError => 'Allocation amount cannot be negative';

  @override
  String get allocationMismatchError =>
      'Total allocation must match historical initial balance exactly';

  @override
  String get confirmReconciliation => 'Confirm Reconciliation';

  @override
  String reconciliationSuccess(String name) {
    return 'Wallet \"$name\" reconciliation completed successfully';
  }

  @override
  String get insightsTitle => 'Financial Insights & Reflection';

  @override
  String get insightsSubtitle =>
      'Analysis of current month expenses and cash flow.';

  @override
  String get weeklyReflectionTitle => 'Financial Reflection of the Week';

  @override
  String reflectionWithData(String category, String rate) {
    return 'Your largest expense went to \"$category\". You successfully maintained a savings rate of $rate%.';
  }

  @override
  String get reflectionEmpty =>
      'Not enough transactions to form an analysis pattern yet. Keep recording your daily activity!';

  @override
  String get cashFlowMonthly => 'Current Month Cash Flow';

  @override
  String cashFlowMonthlyWithCurrency(String currency) {
    return 'Current Month Cash Flow ($currency)';
  }

  @override
  String get totalIncome => 'Total Income';

  @override
  String get totalExpense => 'Total Expense';

  @override
  String get netCashFlow => 'Net Cash Flow';

  @override
  String get expenseComposition => 'Expense Category Distribution';

  @override
  String expenseCompositionWithCurrency(String currency) {
    return 'Expense Category Distribution ($currency)';
  }

  @override
  String get noExpenseData => 'No expense data for this month.';

  @override
  String get editUserProfile => 'Edit User Profile';

  @override
  String get changePhoto => 'Change Photo';

  @override
  String get chooseGalleryPhoto => 'Choose Photo from Gallery';

  @override
  String get deletePersonalPhoto => 'Delete Personal Photo';

  @override
  String get userNameLabel => 'User Name';

  @override
  String get userNameHint => 'Enter your name';

  @override
  String get rinariAvatarOptions => 'RINARI Illustrative Avatar Options';

  @override
  String get profileUpdatedSuccess => 'Profile updated successfully';

  @override
  String get personalModeOffline => 'Personal Mode • Offline-First';

  @override
  String get editProfileTooltip => 'Edit Profile';

  @override
  String get totalTransactions => 'Total Transactions';

  @override
  String get activeWallets => 'Active Wallets';

  @override
  String get journalContexts => 'Journal Contexts';

  @override
  String get accountPackageTitle => 'RINARI Account Plan';

  @override
  String get freeTierActive => 'FREE TIER ACTIVE';

  @override
  String get freeTierDesc =>
      'All essential logging, multi-wallet, journal reflection, and CSV export features are free and unlimited forever.';

  @override
  String get viewProRoadmap => 'View Future Pro Features Roadmap';

  @override
  String get managementSection => 'MANAGEMENT';

  @override
  String get walletManagement => 'Wallet Management';

  @override
  String walletsSavedSubtitle(int count) {
    return '$count wallets saved';
  }

  @override
  String journalContextSubtitle(int count) {
    return '$count active bookkeeping contexts';
  }

  @override
  String get fullSettings => 'Full Settings';

  @override
  String get fullSettingsSubtitle =>
      'Personalize theme, date, reminders, and data';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get appearanceSection => 'APPEARANCE & PREFERENCES';

  @override
  String get displayMode => 'Display Mode';

  @override
  String get themeSystem => 'System Default';

  @override
  String get themeSystemDesc => 'Theme automatically adapts to device settings';

  @override
  String get themeLight => 'Light Mode';

  @override
  String get themeLightDesc => 'Clean #FAF9F6 background with dark ink';

  @override
  String get themeDark => 'Dark Mode (OLED)';

  @override
  String get themeDarkDesc => 'True black #0D0D0F background friendly for OLED';

  @override
  String get dateFormat => 'Date Format';

  @override
  String get selectDateFormat => 'Select Date Format';

  @override
  String get defaultWalletCurrency => 'Default Currency for New Wallets';

  @override
  String get defaultWalletCurrencyDesc =>
      'Sets default currency automatically for new wallets. Changing this preference will NOT alter currencies, amounts, or balances of existing wallets and transactions.';

  @override
  String get appLanguage => 'App Language';

  @override
  String get reminderSection => 'REMINDERS & HABITS';

  @override
  String get dailyJournalReminder => 'Daily Journal Reminder';

  @override
  String get dailyJournalReminderDesc =>
      'Gentle notification every evening to build a guilt-free logging habit.';

  @override
  String reminderActive(String time) {
    return 'Active at $time';
  }

  @override
  String get reminderInactive => 'Inactive';

  @override
  String get reminderTime => 'Reminder Time';

  @override
  String get activeDays => 'Active Days';

  @override
  String get saveReminder => 'Save Reminder';

  @override
  String get reminderSavedSuccess => 'Reminder settings saved successfully';

  @override
  String get dataAndPrivacySection => 'DATA & PRIVACY';

  @override
  String get exportTransactionsCsv => 'Export Transactions (CSV)';

  @override
  String get exportTransactionsSubtitle =>
      'Download or share all transactions in this journal to CSV';

  @override
  String get exportTransactionsDialogTitle => 'Export Transaction Data';

  @override
  String exportEmptyMessage(String journal) {
    return 'No transaction records in journal \"$journal\" to export to CSV file.';
  }

  @override
  String exportReadyMessage(int count, String journal) {
    return '$count transaction records from journal \"$journal\" ready to export in standard CSV format (RFC 4180).';
  }

  @override
  String get exportColumnsPreview =>
      'Columns: ID, Date, Time, Type, Description, Category, Amount, Wallet, Journal, Note, Currency';

  @override
  String get copyCsv => 'Copy';

  @override
  String get saveOrShareCsv => 'Save / Share CSV';

  @override
  String csvCopiedSuccess(int count, String journal) {
    return 'Success: $count CSV rows from journal \"$journal\" copied to Clipboard!';
  }

  @override
  String csvFileReady(String fileName) {
    return 'File $fileName is ready to save or share.';
  }

  @override
  String csvExportFailed(String error) {
    return 'Failed to export CSV file: $error';
  }

  @override
  String get offlineStorageAndPrivacy => 'Offline Storage & Privacy';

  @override
  String get offlineStorageSubtitle =>
      '100% data stored locally on your device';

  @override
  String get offlineStorageExplanation =>
      'RINARI is built with a pure Offline-First architecture:\n\n• All wallet data, transactions, and reflections are stored only on your device\'s internal memory.\n• No data is transmitted to analytics servers or third parties.\n• You retain full control to export or delete all records at any time.';

  @override
  String get iUnderstand => 'I Understand';

  @override
  String get dangerZoneSection => 'DANGER ZONE';

  @override
  String get resetAllData => 'Erase & Reset All Data';

  @override
  String get resetAllDataSubtitle =>
      'Clear all records, wallets, and reset to initial state';

  @override
  String get resetAllDataConfirmTitle => 'Erase All Data?';

  @override
  String get resetAllDataConfirmMessage =>
      'Warning: All records, transaction history, wallets, and profile will be permanently erased and restored to initial state.\n\nThis action cannot be undone.';

  @override
  String get resetAllDataSuccess =>
      'All local data has been erased and restored to initial state.';

  @override
  String get supportSection => 'SUPPORT & ABOUT';

  @override
  String get helpCenter => 'Help Center & FAQ';

  @override
  String get helpCenterSubtitle => 'User guide and frequently asked questions';

  @override
  String get helpCenterTitle => 'RINARI Help Center';

  @override
  String get sendFeedback => 'Send Feedback';

  @override
  String get sendFeedbackSubtitle =>
      'Share your suggestions or feature ideas with us';

  @override
  String get sendFeedbackDialogTitle => 'Send Feedback';

  @override
  String get sendFeedbackPrompt =>
      'We\'d love to hear your feedback to improve RINARI.';

  @override
  String get sendFeedbackHint =>
      'Write your ideas, feedback, or suggestions...';

  @override
  String get sendFeedbackSuccess =>
      'Thank you! Your feedback is very valuable to us.';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get privacyPolicySubtitle =>
      'Transparency on your personal data protection';

  @override
  String get aboutRinari => 'About RINARI';

  @override
  String get aboutRinariSubtitle => 'Version 1.0.0+1 (Offline-First Edition)';

  @override
  String get aboutRinariDescription =>
      'Everyday personal finance journal based on reflection and natural language. Designed to build calm and mindful financial awareness.';

  @override
  String get proRoadmapTitle => 'Future Roadmap: RINARI Pro';

  @override
  String get proRoadmapDesc =>
      'RINARI is committed to keeping all essential features free and offline forever. In the future, an optional Pro plan will bring advanced AI capabilities:';

  @override
  String get failedPickPhoto =>
      'Failed to pick photo: unsupported format or cancelled.';

  @override
  String get appMotto => 'RINARI — Your Everyday Money Journal';

  @override
  String get appVersionInfo => 'Version 1.0.0+1 (Offline-First Edition)';

  @override
  String get personalizationSection => 'PERSONALIZATION';

  @override
  String get accountAndSecuritySection => 'ACCOUNT & SECURITY';

  @override
  String get profileInfo => 'Profile Information';

  @override
  String customPhotoSubtitle(String name) {
    return '$name (Personal Photo)';
  }

  @override
  String presetAvatarSubtitle(String name, String preset) {
    return '$name ($preset)';
  }

  @override
  String get personalModeStatus => 'Personal Mode Status';

  @override
  String get personalModeStatusSubtitle => 'Active • 100% Offline on Device';

  @override
  String get cloudAccountTitle => 'Cloud Account & Password';

  @override
  String get cloudAccountSubtitle => 'Coming Soon in Future Release (Optional)';

  @override
  String get cloudAccountNotice =>
      'Optional cloud account features will arrive in future releases without altering current offline model.';

  @override
  String get exportJournalCsvTitle => 'Export Journal Data (CSV)';

  @override
  String get exportJournalCsvSubtitle =>
      'Copy entire bookkeeping history in CSV format';

  @override
  String get localStorageInfoTitle => 'Local Storage Information';

  @override
  String get localStorageInfoSubtitle =>
      'Stored locally on your device internal memory';

  @override
  String get deleteAllDataTitle => 'Erase All Data';

  @override
  String get deleteAllDataSubtitle =>
      'Clear all transaction history & reset account';

  @override
  String get helpAndInfoSection => 'HELP & INFORMATION';

  @override
  String get faqQ1 => 'How does Quick Capture work?';

  @override
  String get faqA1 =>
      'Just type expenses or income in natural phrasing, such as \"Coffee 18k\" or \"Lunch 25k and parking 2k\". The system automatically extracts amounts, categories, and descriptions.';

  @override
  String get faqQ2 =>
      'What is the difference between a transaction and a journal note?';

  @override
  String get faqA2 =>
      'A journal note is an emotional reflection on money (\"Need to save more today\") without an amount, whereas a transaction logs a real amount affecting your wallet balance.';

  @override
  String get faqQ3 => 'Is my data secure?';

  @override
  String get faqA3 =>
      'Completely secure. Data is stored 100% on your device\'s internal storage without tracking or backend servers.';

  @override
  String get privacyPolicyTitle => 'RINARI Privacy Policy';

  @override
  String get privacyPolicyContent =>
      'Our Privacy Principles Are Simple:\n\n1. Financial Data is a Personal Right: No transaction data is sold, rented, or analyzed for ad profiling.\n2. Zero Third-Party Tracking: RINARI does not include invasive analytics SDKs.\n3. Full Export & Erase Rights: You retain absolute control to export data to CSV or delete it at any time.';

  @override
  String get sendFeedbackButton => 'Send';

  @override
  String defaultWalletCurrencySubtitle(String currency) {
    return '$currency • Only for new wallets';
  }

  @override
  String reminderSubtitleActive(String time) {
    return 'Active • Daily at $time';
  }

  @override
  String get reminderSubtitleInactive => 'Inactive';

  @override
  String get dayMon => 'Mon';

  @override
  String get dayTue => 'Tue';

  @override
  String get dayWed => 'Wed';

  @override
  String get dayThu => 'Thu';

  @override
  String get dayFri => 'Fri';

  @override
  String get daySat => 'Sat';

  @override
  String get daySun => 'Sun';

  @override
  String get reconConfirmDialogTitle => 'Confirm Wallet Reconciliation';

  @override
  String reconConfirmDialogMessage(String name) {
    return 'You are about to complete reconciliation for wallet \"$name\" with the initial balance allocation:';
  }

  @override
  String get reconConfirmDialogLockNotice =>
      'This action will lock wallet ownership and align all historical transactions. Proceed?';

  @override
  String get reconSelectMethodTitle => 'Select Reconciliation Method';

  @override
  String get reconExcludedLiquidityNotice =>
      'Notice: This wallet\'s balance is temporarily excluded from total liquidity across all journals until reconciliation is complete.';

  @override
  String get statusAmbiguousBadge => 'AMBIGUOUS STATUS';

  @override
  String allocateForJournal(String journal, String currency) {
    return 'Allocation for $journal ($currency)';
  }

  @override
  String journalCreatedSuccess(String name) {
    return 'Journal \"$name\" created successfully';
  }

  @override
  String journalRenamedSuccess(String name) {
    return 'Journal renamed to \"$name\"';
  }

  @override
  String get journalOptionsTooltip => 'Journal Options';

  @override
  String get journalBadgeArchived => 'ARCHIVED';

  @override
  String noWalletsInJournalDesc(String name) {
    return 'Journal \"$name\" has no wallets or accounts yet. Add a wallet (Cash, Bank, E-Wallet, Savings) to start logging finances.';
  }

  @override
  String get walletBadgeNeedsReconciliation => 'Needs Reconciliation';

  @override
  String destinationJournalPrefix(String name) {
    return 'Added to Journal: $name';
  }

  @override
  String archivedItemLabel(String name) {
    return '$name (Archived)';
  }

  @override
  String get avatarPresetMonogram => 'Monogram R';

  @override
  String get avatarPresetLeaf => 'Growing Leaf';

  @override
  String get avatarPresetVault => 'Safe Vault';

  @override
  String get avatarPresetGrowth => 'Growth Trend';

  @override
  String get avatarPresetCompass => 'Direction Compass';

  @override
  String get avatarPresetJournal => 'Journal Book';

  @override
  String get avatarPresetZen => 'Mindful Zen';

  @override
  String get avatarPresetUser => 'Profile Silhouette';

  @override
  String get reminderNotificationTitle => 'RINARI Money Journal';

  @override
  String get reminderNotificationBody =>
      'Any expenses or income not logged today? Take a moment to reflect.';

  @override
  String get reminderPermissionDenied =>
      'Notification permission not granted. Open Settings to enable.';

  @override
  String get reminderPermissionRequired => 'Notification Permission Required';

  @override
  String get reminderPermissionDesc =>
      'Enable notification permission so RINARI can remind you to log your financial journal on time.';

  @override
  String get reminderPermissionSettingsButton => 'Open Settings';

  @override
  String get reminderNoDaysSelected =>
      'Select at least one day to enable reminder';

  @override
  String reminderScheduledStatus(String daysCount, String time) {
    return 'Reminder scheduled for $daysCount days at $time';
  }

  @override
  String get reminderScheduleFailed => 'Failed to schedule reminder';

  @override
  String get addReminder => 'Add Reminder';

  @override
  String get deleteReminder => 'Delete Reminder';

  @override
  String get deleteReminderConfirmTitle => 'Delete Reminder?';

  @override
  String deleteReminderConfirmMessage(String title) {
    return 'Are you sure you want to delete reminder \"$title\"?';
  }

  @override
  String get reminderTitleLabel => 'Reminder Title';

  @override
  String get reminderTitleHint => 'Example: Evening Journal';

  @override
  String get reminderTitleRequired => 'Title cannot be empty';

  @override
  String get reminderBodyLabel => 'Reminder Message';

  @override
  String get reminderBodyHint => 'Example: Have you logged today\'s spending?';

  @override
  String get reminderBodyRequired => 'Message cannot be empty';

  @override
  String get reminderSoundSection => 'Notification Sound';

  @override
  String get reminderSoundCustom => 'RINARI Custom Melody';

  @override
  String get reminderSoundCustomDesc => 'Relaxed and friendly RINARI melody';

  @override
  String get reminderSoundDefault => 'System Default';

  @override
  String get reminderSoundDefaultDesc => 'Standard device notification sound';

  @override
  String get reminderSoundSilent => 'Silent';

  @override
  String get reminderSoundSilentDesc => 'No sound and no vibration';

  @override
  String get reminderListTitle => 'Reminders List';

  @override
  String get reminderListEmpty => 'No scheduled reminders yet';

  @override
  String get reminderListEmptyDesc =>
      'Add a reminder to help you log your finances on time.';

  @override
  String get reminderSaved => 'Reminder saved successfully';

  @override
  String get reminderDeleted => 'Reminder deleted successfully';

  @override
  String reminderSubtitleMultiple(String count) {
    return '$count active reminders';
  }
}
