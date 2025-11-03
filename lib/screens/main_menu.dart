import 'package:flutter/material.dart';
import 'profile_screen.dart';
import 'ia_screen.dart';
import 'simulation_screen.dart';
import 'stats_screen.dart';
import 'settings_screen.dart';

class MainMenu extends StatefulWidget {
  const MainMenu({super.key});

  @override
  State<MainMenu> createState() => _MainMenuState();
}

class _MainMenuState extends State<MainMenu> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    ProfileScreen(),
    IAScreen(),
    SimulationScreen(),
    StatsScreen(),
    SettingsScreen(),
  ];

  final List<BottomNavigationBarItem> _items = const [
    BottomNavigationBarItem(icon: Icon(Icons.person), label: "Perfil"),
    BottomNavigationBarItem(icon: Icon(Icons.psychology), label: "IA"),
    BottomNavigationBarItem(icon: Icon(Icons.smartphone), label: "Simulación"),
    BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: "Progreso"),
    BottomNavigationBarItem(icon: Icon(Icons.settings), label: "Ajustes"),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        items: _items,
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        type: BottomNavigationBarType.fixed,
        backgroundColor: const Color(0xFF1A1528),
        selectedItemColor: Colors.purpleAccent,
        unselectedItemColor: Colors.white54,
        showUnselectedLabels: true,
      ),
    );
  }
}
