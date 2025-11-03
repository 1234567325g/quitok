import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Box<dynamic> box;

  @override
  void initState() {
    super.initState();
    box = Hive.box('userData');
  }

  @override
  Widget build(BuildContext context) {
    final name = box.get('name', defaultValue: 'Usuario');
    final age = box.get('age', defaultValue: 0);
    final hours = box.get('hoursPerWeek', defaultValue: 0);

    return Scaffold(
      backgroundColor: const Color(0xFF1A1528),
      appBar: AppBar(
        title: const Text("Perfil"),
        backgroundColor: Colors.purpleAccent,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("👋 Hola, $name",
                style: const TextStyle(color: Colors.white, fontSize: 22)),
            const SizedBox(height: 12),
            Text("Edad: $age años",
                style: const TextStyle(color: Colors.white70)),
            Text("Uso semanal estimado: $hours h",
                style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 40),
            const Text(
              "Aquí podrás ver tus progresos, tus pausas y estadísticas personalizadas.",
              style: TextStyle(color: Colors.white54),
            ),
          ],
        ),
      ),
    );
  }
}
