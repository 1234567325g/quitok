import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../services/session_manager.dart';

class PassesConfirmationScreen extends StatelessWidget {
  const PassesConfirmationScreen({super.key, this.remaining});

  /// Pases restantes (opcional). Si no se pasa, se intenta leer de Hive.
  final int? remaining;

  int _readRemainingFromHive() {
    const key = 'passes_remaining';
    const boxName = 'userData';
    int fallback = SessionManager.passesPerDay;
    if (!Hive.isBoxOpen(boxName)) return remaining ?? fallback;
    final box = Hive.box(boxName);
    final v = box.get(key, defaultValue: fallback);
    if (v is int) return remaining ?? v;
    return remaining ?? fallback;
    // Nota: si prefieres, puedes mostrar "?" cuando no se sepa el número real.
  }

  @override
  Widget build(BuildContext context) {
    final remainingCount = _readRemainingFromHive();

    return Scaffold(
      appBar: AppBar(title: const Text('Pase finalizado')),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.deepPurple.shade900, Colors.purple.shade300],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Tu pase de 10 minutos ha terminado.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Pases restantes hoy: $remainingCount',
                    style: const TextStyle(color: Colors.white70),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.check),
                    label: const Text('OK'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
