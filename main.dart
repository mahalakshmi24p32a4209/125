import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'providers/app_state.dart';
import 'providers/tts_provider.dart';
import 'services/storage_service.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'screens/shell/main_shell.dart';
import 'screens/settings/settings_screen.dart';
import 'theme/app_theme.dart';

late StorageService _globalStorage;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Portrait-only for optimal mobile UX
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Init storage first
  _globalStorage = StorageService();
  await _globalStorage.init();

  final appState = AppState(_globalStorage);
  await appState.initialize();

  final ttsProvider = TtsProvider();
  // Initialize TTS in background — don't block startup
  ttsProvider.initialize();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AppState>.value(value: appState),
        ChangeNotifierProvider<TtsProvider>.value(value: ttsProvider),
      ],
      child: NihongoQuestApp(storage: _globalStorage),
    ),
  );
}

class NihongoQuestApp extends StatelessWidget {
  final StorageService storage;
  const NihongoQuestApp({super.key, required this.storage});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isDark = state.darkMode;
    final showOnboarding = !storage.isOnboardingDone;

    return MaterialApp(
      title: 'Nihongo Quest',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      initialRoute: showOnboarding ? '/onboarding' : '/main',
      routes: {
        '/onboarding': (_) => const OnboardingScreen(),
        '/main': (_) => const MainShell(),
        '/settings': (_) => const SettingsScreen(),
      },
    );
  }
}
