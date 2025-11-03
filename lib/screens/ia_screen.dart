import 'package:flutter/material.dart';

class IAScreen extends StatelessWidget {
  const IAScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1528),
      body: const Center(
        child: Text(
          "🤖 IA Asistente (en desarrollo)",
          style: TextStyle(color: Colors.white, fontSize: 24),
        ),
      ),
    );
  }
}
