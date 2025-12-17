import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';
import 'screens/persone_screen.dart';
import 'screens/medicinali_screen.dart';
import 'screens/malattia_screen.dart';
import 'screens/login_screen.dart';
import 'screens/impostazioni_screen.dart';
import 'screens/home_screen.dart';
import 'screens/reminders_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Inizializza Firebase
  // NOTA: Devi eseguire 'flutterfire configure' prima di avviare l'app
  // Vedi FIREBASE_SETUP.md per le istruzioni
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    print('Errore inizializzazione Firebase: $e');
    print('Assicurati di aver eseguito "flutterfire configure"');
  }
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FamiliaApp',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('it', 'IT'),
      ],
      locale: const Locale('it', 'IT'),
      theme: ThemeData(
        primarySwatch: Colors.orange,
        primaryColor: const Color(0xFF6B3410),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6B3410),
          secondary: const Color(0xFFFF8C42),
        ),
        scaffoldBackgroundColor: const Color(0xFFFFF8F0),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF6B3410),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
      ),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          // Mostra loading durante il controllo autenticazione
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(),
              ),
            );
          }
          
          // Se l'utente è loggato, mostra la schermata principale
          if (snapshot.hasData) {
            return const MainScreen();
          }
          
          // Altrimenti mostra la schermata di login
          return const LoginScreen();
        },
      ),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  _MainScreenState createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    HomeScreen(),
    PersoneScreen(),
    MedicinaliScreen(),
    MalattiaScreen(),
    ImpostazioniScreen(),
  ];

  final List<String> _titles = [
    'Home',
    'Persone',
    'Medicinali',
    'Malattia',
    'Impostazioni',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_currentIndex]),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const RemindersScreen()),
              );
            },
            tooltip: 'Reminder',
          ),
        ],
      ),
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        selectedItemColor: const Color(0xFF6B3410),
        unselectedItemColor: const Color(0xFF90A4AE),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people),
            label: 'Persone',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.medication),
            label: 'Medicinali',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.healing),
            label: 'Malattia',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Impostazioni',
          ),
        ],
      ),
    );
  }
}
