import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:heatcheck/pages/edit_roster_page.dart';
import 'package:heatcheck/pages/game_history_page.dart';
import 'package:heatcheck/pages/heatcheck_page.dart';
import 'package:heatcheck/widgets/navigation_bar.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  runApp(const HeatcheckApp());
}

class HeatcheckApp extends StatelessWidget {
  const HeatcheckApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HeatCheck',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Roboto',
        scaffoldBackgroundColor: const Color(0xFF090A0F),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF6A00),
          brightness: Brightness.dark,
          primary: const Color(0xFFFF6A00),
          secondary: const Color(0xFFFFD166),
          surface: const Color(0xFF141722),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF090A0F),
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFF141722),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
          ),
        ),
      ),
      home: const MainNavigationPage(),
    );
  }
}

class MainNavigationPage extends StatefulWidget {
  const MainNavigationPage({super.key});

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  int _selectedIndex = 1;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: const [
          EditRosterPage(),
          HeatcheckPage(),
          GameHistoryPage(),
        ],
      ),
      bottomNavigationBar: HeatcheckNavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
      ),
    );
  }
}