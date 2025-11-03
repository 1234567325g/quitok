import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'chat_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _resetApp(BuildContext context) async {
    // Borra solo la box de la app
    if (!Hive.isBoxOpen('userData')) {
      await Hive.openBox('userData');
    }
    final box = Hive.box('userData');
    await box.clear();

    if (context.mounted) {
      // Lleva al chat para iniciar de cero
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const ChatScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1528),
      appBar: AppBar(
        backgroundColor: Colors.purpleAccent.shade100,
        title: const Text("Ajustes", style: TextStyle(color: Colors.white)),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            ListTile(
              leading: const Icon(Icons.delete_forever, color: Colors.white),
              title: const Text(
                "Reiniciar app (borrar datos)",
                style: TextStyle(color: Colors.white),
              ),
              subtitle: const Text(
                "Borra tu nombre, edad, progreso y cuestionario. Volverás a empezar el chat.",
                style: TextStyle(color: Colors.white70),
              ),
              onTap: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text("¿Reiniciar Quitok?"),
                    content: const Text(
                        "Se borrarán tus datos guardados y volverás a empezar el chat inicial."),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text("Cancelar"),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text("Reiniciar"),
                      ),
                    ],
                  ),
                );
                if (ok == true) {
                  await _resetApp(context);
                }
              },
            ),
            const SizedBox(height: 24),
            const Divider(color: Colors.white12),
            const SizedBox(height: 12),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                "Versión 1.0.0 (Beta)",
                style: TextStyle(color: Colors.white38),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
