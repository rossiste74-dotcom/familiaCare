import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';
import 'data/app_store.dart';
import 'data/services/database_service.dart';
import 'features/auth/login_screen.dart';
import 'features/shell/app_shell.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('it', null);

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Errore inizializzazione Firebase: $e');
  }

  final themeController = ThemeController();
  await themeController.load();

  runApp(MyApp(themeController: themeController));
}

class MyApp extends StatelessWidget {
  final Widget? homeOverride;
  final AppStore? store;
  final ThemeController? themeController;

  const MyApp({
    super.key,
    this.homeOverride,
    this.store,
    this.themeController,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        if (themeController != null)
          ChangeNotifierProvider<ThemeController>.value(value: themeController!)
        else
          ChangeNotifierProvider<ThemeController>(create: (_) => ThemeController()..load()),
        if (store != null)
          ChangeNotifierProvider<AppStore>.value(value: store!)
        else
          ChangeNotifierProvider<AppStore>(create: (_) => AppStore()),
      ],
      child: Consumer<ThemeController>(
        builder: (context, theme, _) {
          return MaterialApp(
            title: 'FamiliaCare',
            debugShowCheckedModeBanner: false,
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('it', 'IT')],
            locale: const Locale('it', 'IT'),
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: theme.mode,
            home: homeOverride ?? const _AuthGate(),
          );
        },
      ),
    );
  }
}

class _AuthGate extends StatefulWidget {
  const _AuthGate();

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  String? _lastUid;

  @override
  Widget build(BuildContext context) {
    if (Firebase.apps.isEmpty) {
      return const AppShell();
    }

    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        final user = snapshot.data;
        if (user?.uid != _lastUid) {
          _lastUid = user?.uid;
          DatabaseService.reset();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            final store = context.read<AppStore>();
            if (user == null) {
              store.clear();
            } else {
              store.load();
            }
          });
        }

        return user != null ? const AppShell() : const LoginScreen();
      },
    );
  }
}
