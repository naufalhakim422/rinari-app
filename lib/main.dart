import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'core/state/rinari_state.dart';
import 'core/theme/rinari_theme.dart';
import 'features/shell/main_navigation_shell.dart';
import 'l10n/app_localizations.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
          return _state.isLoading
              ? const Scaffold(
                  body: Center(
                    child: CircularProgressIndicator(),
                  ),
                )
              : MainNavigationShell(state: _state);
        },
      ),
    );
  }
}
