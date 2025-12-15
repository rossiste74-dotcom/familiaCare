import 'package:flutter/material.dart';
import 'screens/persone_screen.dart';
import 'screens/medicinali_screen.dart';
import 'screens/malattia_screen.dart';

void main() {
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
      home: MainScreen(),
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
