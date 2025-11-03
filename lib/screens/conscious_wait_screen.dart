import 'dart:async';
import 'package:flutter/material.dart';

class ConsciousWaitScreen extends StatefulWidget {
  const ConsciousWaitScreen({super.key, this.seconds = 10});
  final int seconds;

  @override
  State<ConsciousWaitScreen> createState() => _ConsciousWaitScreenState();
}

class _ConsciousWaitScreenState extends State<ConsciousWaitScreen> {
  late int _remaining;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _remaining = widget.seconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() {
        _remaining--;
        if (_remaining <= 0) {
          _timer?.cancel();
          Navigator.of(context).pop(true);
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _fmt(int s) => s >= 10 ? '$s' : '0$s';

  @override
  Widget build(BuildContext context) {
    final done = _remaining <= 0;
    return WillPopScope(
      onWillPop: () async => done, // no salir hasta terminar
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Espera consciente (10s)'),
          automaticallyImplyLeading: done,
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Respira y siente tu cuerpo',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w700),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  '00:${_fmt(_remaining)}',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 48,
                      fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Si tras 10s decides seguir, usarás 1 pase de 10 min.',
                  style: TextStyle(color: Colors.white70),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
