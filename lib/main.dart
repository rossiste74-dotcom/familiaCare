import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'screens/persone_screen.dart';
import 'screens/medicinali_screen.dart';
import 'screens/malattia_screen.dart';
import 'screens/login_screen.dart';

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
  
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FamiliaApp',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        primaryColor: Color(0xFF1976D2),
        colorScheme: ColorScheme.fromSeed(
          seedColor: Color(0xFF1976D2),
          secondary: Color(0xFFFF4081),
        ),
        scaffoldBackgroundColor: Color(0xFFF5F7FA),
        appBarTheme: AppBarTheme(
          backgroundColor: Color(0xFF1976D2),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
      ),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          // Mostra loading durante il controllo autenticazione
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Scaffold(
              body: Center(
                child: CircularProgressIndicator(),
              ),
            );
          }
          
          // Se l'utente è loggato, mostra la schermata principale
          if (snapshot.hasData) {
            return MainScreen();
          }
          
          // Altrimenti mostra la schermata di login
          return LoginScreen();
        },
      ),
    );
  }
}

class MainScreen extends StatefulWidget {
  @override
  _MainScreenState createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    PersoneScreen(),
    MedicinaliScreen(),
    MalattiaScreen(),
  ];

  final List<String> _titles = [
    'Persone',
    'Medicinali',
    'Malattia',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_currentIndex]),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.logout),
            tooltip: 'Esci',
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
            },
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
        selectedItemColor: Color(0xFF1976D2),
        unselectedItemColor: Color(0xFF90A4AE),
        items: [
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
        ],
      ),
    );
  }
}
