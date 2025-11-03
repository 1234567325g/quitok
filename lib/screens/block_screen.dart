import 'dart:async';
import 'package:flutter/material.dart';

/// Pantalla de **bloqueo consciente**.
/// - Por defecto 60s con cuenta atrás.
/// - Bloquea el botón "atrás" hasta que termina.
/// - Al acabar, muestra botón "Continuar".
class BlockScreen extends StatefulWidget {
  const BlockScreen({super.key, this.seconds = 60});

  /// Segundos de bloqueo (por defecto 60).
  final int seconds;

  @override
  State<BlockScreen> createState() => _BlockScreenState();
}

class _BlockScreenState extends State<BlockScreen> {
  late int _remaining;
  Timer? _timer;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _remaining = widget.seconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() {
        _remaining--;
        if (_remaining <= 0) {
          _finished = true;
          _timer?.cancel();
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _format(int s) {
    final m = s ~/ 60;
    final rs = s % 60;
    if (m > 0) return '${m}m ${rs}s';
    return '${rs}s';
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      // Bloquea "atrás" hasta que termine.
      onWillPop: () async => _finished,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Bloqueo consciente'),
          automaticallyImplyLeading:
              _finished, // Solo muestra atrás cuando termina.
        ),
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
                      '60 segundos conscientes',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 18),
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 220,
                          height: 220,
                          child: CircularProgressIndicator(
                            value: 1 - (_remaining / widget.seconds),
                            strokeWidth: 10,
                            backgroundColor: Colors.white12,
                            valueColor:
                                const AlwaysStoppedAnimation(Colors.white),
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _format(_remaining),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Cierra los ojos y respira 10 veces 💜',
                              style: TextStyle(color: Colors.white70),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    AnimatedOpacity(
                      duration: const Duration(milliseconds: 250),
                      opacity: _finished ? 1 : 0.25,
                      child: ElevatedButton.icon(
                        onPressed: _finished
                            ? () {
                                if (Navigator.of(context).canPop()) {
                                  Navigator.of(context).pop(true);
                                } else {
                                  // Si no hay stack, simplemente no hacemos nada especial.
                                }
                              }
                            : null,
                        icon: const Icon(Icons.check),
                        label: const Text('Continuar'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Este minuto te ayuda a recuperar el control y elegir con calma.',
                      style: TextStyle(color: Colors.white60),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
