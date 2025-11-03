import 'package:flutter/material.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1528),
      body: const Center(
        child: Text(
          "📊 Progreso y estadísticas",
          style: TextStyle(color: Colors.white, fontSize: 24),
        ),
      ),
    );
  }
}
