import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import '../services/session_manager.dart';
import '../services/notification_service.dart';
import 'confirm_continue_screen.dart';
import 'conscious_wait_screen.dart';
import 'passes_confirmation_screen.dart';

class SimulationScreen extends StatefulWidget {
  const SimulationScreen({super.key});

  @override
  State<SimulationScreen> createState() => _SimulationScreenState();
}

class _SimulationScreenState extends State<SimulationScreen> {
  final SessionManager sm = SessionManager();
  StreamSubscription<SessionTick>? _sub;

  double _spm = 3;
  bool _singlePhase = true;
  PhasePreset _preset = PhasePreset.p1;

  bool _notifsEnabled = true;

  SessionTick _last = const SessionTick(
    stage: SimStage.idle,
    progress: 0,
    remaining: Duration.zero,
    running: false,
  );

  @override
  void initState() {
    super.initState();
    sm.init();
    _syncNotifState();
    _sub = sm.tickStream.listen((t) => setState(() => _last = t));

    sm.onBreakAchieved = (mins) {
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('¡Pausa conseguida! 🎉'),
          content: Text(
              'Has mantenido ${mins} min sin TikTok. +1 punto a tu racha.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK')),
          ],
        ),
      );
    };

    sm.onPassStarted = (left) {
      if (!mounted || sm.isSinglePhaseMode) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Pase iniciado: 10 min. Te quedan $left hoy.')),
      );
    };
    sm.onPassEnded = (left) {
      if (!mounted || sm.isSinglePhaseMode) return;
      Navigator.of(context).push(
        MaterialPageRoute(
            builder: (_) => PassesConfirmationScreen(remaining: left)),
      );
    };

    sm.onStageEnd = (stage) async {
      if (stage == SimStage.block60 && mounted && !sm.isSinglePhaseMode) {
        sm.preventAutoAdvanceOnce();
        final wantsContinue = await Navigator.of(context).push<bool>(
              MaterialPageRoute(builder: (_) => const ConfirmContinueScreen()),
            ) ??
            false;

        if (wantsContinue) {
          if (!sm.canUsePass) {
            await showDialog(
              context: context,
              builder: (_) => AlertDialog(
                title: const Text('Sin pases disponibles'),
                content: const Text(
                    'Hoy ya has usado todos tus pases. Probemos una pausa.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('OK'))
                ],
              ),
            );
            sm.continueToCoolPhase();
            return;
          }
          final ok = await Navigator.of(context).push<bool>(
                MaterialPageRoute(
                    builder: (_) => const ConsciousWaitScreen(seconds: 10)),
              ) ??
              false;
          if (ok) {
            sm.startPass();
          } else {
            sm.continueToCoolPhase();
          }
        } else {
          sm.continueToCoolPhase();
        }
      }
    };
  }

  Future<void> _syncNotifState() async {
    final ok = await NotificationService.I.areNotificationsEnabled();
    if (!mounted) return;
    setState(() => _notifsEnabled = ok);
  }

  @override
  void dispose() {
    _sub?.cancel();
    sm.dispose();
    super.dispose();
  }

  void _applyScale(double spm) {
    setState(() => _spm = spm);
    sm.setSecondsPerMinute(spm.round());
  }

  Future<void> _start() async {
    // Asegúrate de que hay permiso del sistema
    final ok = await NotificationService.I.ensurePermission();
    if (!ok) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(Platform.isAndroid
              ? 'Activa las notificaciones en Ajustes del sistema.'
              : 'Activa las notificaciones en Ajustes > Quitok > Notificaciones.'),
          action: Platform.isAndroid
              ? SnackBarAction(
                  label: 'Abrir',
                  onPressed: () =>
                      NotificationService.I.openAndroidNotificationSettings(),
                )
              : null,
        ),
      );
    }
    await _syncNotifState();

    // Limpia y arranca
    await NotificationService.I.cancelAll();
    sm.setSecondsPerMinute(_spm.round());
    if (_singlePhase) {
      sm.startSinglePhase(_preset);
    } else {
      sm.startSimulation();
    }
  }

  void _stop() => sm.stopSimulation();

  void _pauseResume() {
    if (_last.running) {
      sm.pause();
    } else {
      sm.resume();
    }
  }

  void _next() => sm.nextPhase();
  void _prev() => sm.previousPhase();

  String _remainingText(Duration d) {
    final s = d.inSeconds;
    final m = s ~/ 60;
    final rs = s % 60;
    if (m > 0) return '${m}m ${rs}s';
    return '${rs}s';
  }

  String _stageTitle(SimStage s) {
    switch (s) {
      case SimStage.m20:
        return 'Fase 1 — 20 min';
      case SimStage.m15:
        return 'Fase 2 — 15 min';
      case SimStage.m10:
        return 'Fase 3 — 10 min';
      case SimStage.m05:
        return 'Fase 4 — 5 min';
      case SimStage.block60:
        return 'Bloqueo consciente — 60s';
      case SimStage.cool:
        return 'Pausa (reto)';
      case SimStage.finished:
        return 'Secuencia terminada';
      default:
        return 'Listo para simular';
    }
  }

  String _stageBody(SimStage s) {
    switch (s) {
      case SimStage.m20:
        return 'Al terminar: bloqueo 60s. Reto: 30 min sin volver.';
      case SimStage.m15:
        return 'Al terminar: bloqueo 60s. Reto: 40 min sin volver.';
      case SimStage.m10:
        return 'Al terminar: bloqueo 60s. Reto: 50 min sin volver.';
      case SimStage.m05:
        return 'Al terminar: bloqueo 60s. Reto: 60 min sin volver.';
      case SimStage.block60:
        return _singlePhase
            ? 'Espera 60s. Luego empieza el reto de pausa automática.'
            : 'Respira y decide si quieres seguir con un pase o probar la pausa.';
      case SimStage.cool:
        return 'Mantén la pausa. Si logras el tiempo del reto, sumas puntos.';
      case SimStage.finished:
        return '¡Bien hecho! Puedes reiniciar cuando quieras.';
      default:
        return 'Pulsa Iniciar para empezar.';
    }
  }

  Color _stageColor(SimStage s) {
    switch (s) {
      case SimStage.m20:
        return Colors.tealAccent.withOpacity(0.25);
      case SimStage.m15:
        return Colors.blueAccent.withOpacity(0.25);
      case SimStage.m10:
        return Colors.purpleAccent.withOpacity(0.25);
      case SimStage.m05:
        return Colors.orangeAccent.withOpacity(0.25);
      case SimStage.block60:
        return Colors.redAccent.withOpacity(0.25);
      case SimStage.cool:
        return Colors.greenAccent.withOpacity(0.25);
      case SimStage.finished:
        return Colors.grey.withOpacity(0.2);
      default:
        return Colors.white10;
    }
  }

  @override
  Widget build(BuildContext context) {
    final stage = _last.stage;
    final progress = _last.progress;
    final remaining = _last.remaining;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Simulación Quitok'),
        actions: [
          // Estado de permiso
          IconButton(
            tooltip: _notifsEnabled
                ? 'Notificaciones activas'
                : 'Activar notificaciones',
            icon: Icon(
              _notifsEnabled
                  ? Icons.notifications_active_outlined
                  : Icons.notifications_off_outlined,
            ),
            onPressed: () async {
              final ok = await NotificationService.I.ensurePermission();
              if (Platform.isAndroid && !ok) {
                await NotificationService.I.openAndroidNotificationSettings();
              }
              await _syncNotifState();
            },
          ),
          // Cancelar programadas
          IconButton(
            tooltip: 'Cancelar notificaciones programadas',
            icon: const Icon(Icons.event_busy),
            onPressed: () => NotificationService.I.cancelAll(),
          ),
        ],
      ),
      body: SafeArea(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.deepPurple.shade900, _stageColor(stage)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: ConstrainedBox(
                  constraints:
                      BoxConstraints(minHeight: constraints.maxHeight - 40),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Selector de fase y modo
                      Card(
                        color: Colors.white10,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            children: [
                              const Text(
                                'Selecciona la fase a simular',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                alignment: WrapAlignment.center,
                                children: [
                                  ChoiceChip(
                                    label: const Text('Fase 1 (20 → 30)'),
                                    selected: _preset == PhasePreset.p1,
                                    onSelected: (_) => setState(
                                        () => _preset = PhasePreset.p1),
                                  ),
                                  ChoiceChip(
                                    label: const Text('Fase 2 (15 → 40)'),
                                    selected: _preset == PhasePreset.p2,
                                    onSelected: (_) => setState(
                                        () => _preset = PhasePreset.p2),
                                  ),
                                  ChoiceChip(
                                    label: const Text('Fase 3 (10 → 50)'),
                                    selected: _preset == PhasePreset.p3,
                                    onSelected: (_) => setState(
                                        () => _preset = PhasePreset.p3),
                                  ),
                                  ChoiceChip(
                                    label: const Text('Fase 4 (5 → 60)'),
                                    selected: _preset == PhasePreset.p4,
                                    onSelected: (_) => setState(
                                        () => _preset = PhasePreset.p4),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              SwitchListTile(
                                title: const Text(
                                    'Solo esta fase (uso → 60s → pausa)',
                                    style: TextStyle(color: Colors.white)),
                                value: _singlePhase,
                                onChanged: (v) =>
                                    setState(() => _singlePhase = v),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Títulos
                      Text(
                        _stageTitle(stage),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w700),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 18),

                      // Progreso
                      Center(
                        child: SizedBox(
                          width: 220,
                          height: 220,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              CircularProgressIndicator(
                                value: progress.clamp(0, 1),
                                strokeWidth: 10,
                                backgroundColor: Colors.white12,
                              ),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _remainingText(remaining),
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 28,
                                        fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(_last.running ? 'En curso' : 'Pausado',
                                      style: const TextStyle(
                                          color: Colors.white70)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),
                      Text(_stageBody(stage),
                          style: const TextStyle(color: Colors.white70),
                          textAlign: TextAlign.center),
                      const SizedBox(height: 24),

                      // Controles
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        alignment: WrapAlignment.center,
                        children: [
                          ElevatedButton.icon(
                              onPressed: _start,
                              icon: const Icon(Icons.play_arrow),
                              label: const Text('Iniciar')),
                          ElevatedButton.icon(
                            onPressed: _pauseResume,
                            icon: Icon(
                                _last.running ? Icons.pause : Icons.play_arrow),
                            label: Text(_last.running ? 'Pausar' : 'Reanudar'),
                          ),
                          ElevatedButton.icon(
                            onPressed: _stop,
                            style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.black54),
                            icon: const Icon(Icons.stop),
                            label: const Text('Detener'),
                          ),
                          IconButton(
                              onPressed: _prev,
                              color: Colors.white70,
                              icon: const Icon(Icons.skip_previous),
                              tooltip: 'Fase anterior'),
                          IconButton(
                              onPressed: _next,
                              color: Colors.white70,
                              icon: const Icon(Icons.skip_next),
                              tooltip: 'Siguiente fase'),
                        ],
                      ),

                      const SizedBox(height: 18),

                      // Escala
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Escala (segundos por minuto simulado)',
                            style: TextStyle(color: Colors.white70),
                            textAlign: TextAlign.center,
                          ),
                          Slider(
                            min: 1,
                            max: 10,
                            divisions: 9,
                            value: _spm,
                            label: '${_spm.round()} s/min',
                            onChanged: (v) => _applyScale(v),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
