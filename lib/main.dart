import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'core/state/rinari_state.dart';
import 'core/theme/rinari_theme.dart';
import 'features/shell/main_navigation_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);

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
  late final RinariState _state;
  late final bool _ownsState;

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
  }

  @override
  void dispose() {
    if (_ownsState) {
      _state.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _state,
      builder: (context, _) {
        return MaterialApp(
          title: 'RINARI — Your Everyday Money Journal',
          debugShowCheckedModeBanner: false,
          theme: RinariTheme.lightTheme,
          darkTheme: RinariTheme.darkTheme,
          themeMode: _state.themeMode,
          home: _state.isLoading
              ? const Scaffold(
                  body: Center(
                    child: CircularProgressIndicator(),
                  ),
                )
              : MainNavigationShell(state: _state),
        );
      },
    );
  }
}
