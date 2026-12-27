import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'core/state/rinari_state.dart';
import 'core/theme/rinari_theme.dart';
import 'core/utils/security_sanitizer.dart';
import 'features/shell/main_navigation_shell.dart';
import 'l10n/app_localizations.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kReleaseMode) {
    debugPrint = (String? message, {int? wrapWidth}) {};
  }
  await initializeDateFormatting('id_ID', null);
  await initializeDateFormatting('en_US', null);

  // Set preferensi orientasi & status bar warna
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  final state = RinariState(autoInitialize: true);
  runApp(RinariApp(state: state));
}

class RinariApp extends StatefulWidget {
  final RinariState? state;
  const RinariApp({super.key, this.state});

  @override
  State<RinariApp> createState() => _RinariAppState();
}

class _RinariAppState extends State<RinariApp> {
  late RinariState _state;
  late bool _ownsState;
  late ThemeMode _currentThemeMode;
  late Locale _currentLocale;

  @override
  void initState() {
    super.initState();
    if (widget.state != null) {
      _state = widget.state!;
      _ownsState = false;
    } else {
      _state = RinariState();
      _ownsState = true;
    }
    _currentThemeMode = _state.themeMode;
    _currentLocale = _state.currentLocale;
    _state.addListener(_onStateChange);
  }

  void _onStateChange() {
    if (_state.themeMode != _currentThemeMode || _state.currentLocale != _currentLocale) {
      setState(() {
        _currentThemeMode = _state.themeMode;
        _currentLocale = _state.currentLocale;
      });
    }
  }

  @override
  void didUpdateWidget(covariant RinariApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state != oldWidget.state) {
      _state.removeListener(_onStateChange);
      if (_ownsState) {
        _state.dispose();
      }
      if (widget.state != null) {
        _state = widget.state!;
        _ownsState = false;
      } else {
        _state = RinariState();
        _ownsState = true;
      }
      _currentThemeMode = _state.themeMode;
      _currentLocale = _state.currentLocale;
      _state.addListener(_onStateChange);
    }
  }

  @override
  void dispose() {
    _state.removeListener(_onStateChange);
    if (_ownsState) {
      _state.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RINARI — Your Everyday Money Journal',
      debugShowCheckedModeBanner: false,
      theme: RinariTheme.lightTheme,
      darkTheme: RinariTheme.darkTheme,
      themeMode: _currentThemeMode,
      locale: _currentLocale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ListenableBuilder(
        listenable: _state,
        builder: (context, _) {
          if (_state.isLoading) {
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(),
              ),
            );
          }
          if (_state.hasError) {
            return DatabaseInitErrorScreen(state: _state);
          }
          return MainNavigationShell(state: _state);
        },
      ),
    );
  }
}

class DatabaseInitErrorScreen extends StatelessWidget {
  final RinariState state;

  const DatabaseInitErrorScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final isEn = state.currentLocale.languageCode == 'en';
    final String rawError;
    if (state.errorMessage != null) {
      rawError = state.errorMessage!;
    } else if (state.initializationError != null) {
      rawError = SecuritySanitizer.sanitizeUiError(state.initializationError!);
    } else {
      rawError = isEn ? 'Unknown database error' : 'Kesalahan basis data tidak diketahui';
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.storage_rounded,
                    size: 52,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isEn
                        ? 'Failed to Open Local Database'
                        : 'Gagal Membuka Basis Data Lokal',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    isEn
                        ? 'RINARI could not open or verify your local SQLite storage. Your database was not deleted or overwritten, and mock financial data will not be shown.'
                        : 'RINARI tidak dapat membuka atau memverifikasi penyimpanan SQLite lokal Anda. Basis data Anda tidak dihapus atau ditimpa, dan data keuangan contoh tidak ditampilkan.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.errorContainer.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.error.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isEn ? 'Error Detail:' : 'Detail Kesalahan:',
                          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        const SizedBox(height: 6),
                        SelectableText(
                          rawError,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: state.isLoading ? null : () => state.initialize(),
                    icon: const Icon(Icons.refresh),
                    label: Text(isEn ? 'Retry Initialization' : 'Coba Muat Ulang'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
