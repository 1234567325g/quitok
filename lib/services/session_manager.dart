// lib/services/session_manager.dart
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'notification_service.dart';

/// Etapas de simulación/uso
enum SimStage { idle, m20, m15, m10, m05, block60, cool, finished }

/// Fase predefinida (para modo 1-fase)
enum PhasePreset { p1, p2, p3, p4 } // 20/15/10/5 con pausa 30/40/50/60

/// Evento para la UI
class SessionTick {
  final SimStage stage;
  final double progress; // 0..1
  final Duration remaining;
  final bool running;

  const SessionTick({
    required this.stage,
    required this.progress,
    required this.remaining,
    required this.running,
  });
}

/// Gestor de sesión y fases:
/// - Modo “completo” (20→15→10→5→60s→pausa dinámica).
/// - Modo “1-fase”: elige F1..F4 y ejecuta: uso → 60s → pausa (30/40/50/60).
/// - Notificación al inicio de cada fase (entrada a TikTok).
/// - Recompensa tras la pausa (notificación + puntos).
/// - Pases (solo en modo completo, no en 1-fase).
class SessionManager {
  SessionManager({int secondsPerMinute = 3})
      : _secondsPerMinute = secondsPerMinute;

  // --------- Persistencia ---------
  static const _boxName = 'userData';
  static const _kSimRunning = 'sim_running';
  static const _kSimStage = 'sim_stage';
  static const _kSecondsPerMinute = 'sim_spm';

  // Pases por día (modo completo)
  static const _kPassesDate = 'passes_date';
  static const _kPassesRemaining = 'passes_remaining';
  static const int passesPerDay = 7;
  static const int passMinutes = 10;

  // Puntos
  static const _kPoints = 'points';

  Box<dynamic>? _box;

  // --------- Escala de simulación ---------
  int _secondsPerMinute;
  int get secondsPerMinute => _secondsPerMinute;

  // --------- Estado de simulación ---------
  // Orden de etapas activo para la ejecución actual (completo o 1-fase)
  late List<SimStage> _phaseOrder;
  final List<SimStage> _fullOrder = const [
    SimStage.m20,
    SimStage.m15,
    SimStage.m10,
    SimStage.m05,
    SimStage.block60,
    SimStage.cool,
  ];

  SimStage _currentStage = SimStage.idle;
  SimStage get currentStage => _currentStage;

  bool _running = false;
  bool get isRunning => _running;

  bool _paused = false;

  // Modo 1-fase
  bool _singlePhaseMode = false;
  bool get isSinglePhaseMode => _singlePhaseMode;

  // Timers y tiempos
  DateTime? _stageStart;
  DateTime? _stageEnd;
  Timer? _tickTimer;
  Timer? _stageTimer;
  Timer? _activePassTimer;

  // Stream de progreso
  final _ticks = StreamController<SessionTick>.broadcast();
  Stream<SessionTick> get tickStream => _ticks.stream;

  // Callbacks
  void Function(SimStage stage)? onStageStart;
  void Function(SimStage stage)? onStageEnd;
  void Function()? onSequenceFinished;
  void Function(int remainingPasses)? onPassStarted;
  void Function(int remainingPasses)? onPassEnded;
  void Function(int minutesRewarded)? onBreakAchieved;

  // Auto avance controlado (para modo completo y bloque)
  bool _preventNextAutoAdvance = false;
  void preventAutoAdvanceOnce() => _preventNextAutoAdvance = true;

  // Recompensa post-bloqueo
  SimStage? _lastUsagePhase; // m20/m15/m10/m05
  int _requiredBreakMinutes = 30;
  static const int _rewardNotifId = 8801;

  Future<void> init() async {
    if (!Hive.isBoxOpen(_boxName)) {
      try {
        await Hive.openBox(_boxName);
      } catch (_) {}
    }
    _box = Hive.box(_boxName);

    // Escala previa si existía
    final spm = _box?.get(_kSecondsPerMinute);
    if (spm is int && spm > 0) _secondsPerMinute = spm;

    _ensurePassesForToday();
    _phaseOrder = List.of(_fullOrder);
  }

  void dispose() {
    _cancelTimers();
    _ticks.close();
  }

  // --------- Utilidades tiempo ---------
  Duration _simMinutes(int minutes) =>
      Duration(seconds: minutes * _secondsPerMinute);

  Duration get d20 => _simMinutes(20);
  Duration get d15 => _simMinutes(15);
  Duration get d10 => _simMinutes(10);
  Duration get d05 => _simMinutes(5);
  Duration get dBlock => _simMinutes(1);
  Duration get dCool => _simMinutes(_requiredBreakMinutes);

  Duration _durationFor(SimStage s) {
    switch (s) {
      case SimStage.m20:
        return d20;
      case SimStage.m15:
        return d15;
      case SimStage.m10:
        return d10;
      case SimStage.m05:
        return d05;
      case SimStage.block60:
        return dBlock;
      case SimStage.cool:
        return dCool; // dinámico 30/40/50/60
      default:
        return const Duration(seconds: 0);
    }
  }

  // --------- API pública ---------
  void setSecondsPerMinute(int spm) {
    if (spm < 1) spm = 1;
    _secondsPerMinute = spm;
    _box?.put(_kSecondsPerMinute, spm);
  }

  /// MODO COMPLETO: 20→15→10→5→60s→pausa dinámica
  void startSimulation() {
    _singlePhaseMode = false;
    _phaseOrder = List.of(_fullOrder);
    _paused = false;
    _running = true;
    _box?.put(_kSimRunning, true);
    _goToStage(SimStage.m20);
  }

  /// MODO 1-FASE: F1..F4 (uso → 60s → pausa de 30/40/50/60)
  void startSinglePhase(PhasePreset preset) {
    _singlePhaseMode = true;

    final usage = _usageStageForPreset(preset);
    _requiredBreakMinutes = _breakForPreset(preset);
    _lastUsagePhase = usage; // para coherencia

    _phaseOrder = [usage, SimStage.block60, SimStage.cool];

    _paused = false;
    _running = true;
    _box?.put(_kSimRunning, true);
    _goToStage(usage);
  }

  void stopSimulation() {
    _running = false;
    _paused = false;
    _singlePhaseMode = false;
    _phaseOrder = List.of(_fullOrder);
    _cancelTimers();
    _cancelRewardNotification();
    _setStage(SimStage.idle);
    _box?.put(_kSimRunning, false);
  }

  void pause() {
    if (!_running || _paused) return;
    _paused = true;
    _cancelTimers(keepStage: true);
  }

  void resume() {
    if (!_running || !_paused) return;
    _paused = false;
    if (_stageEnd == null) return;
    final now = DateTime.now();
    final remaining =
        _stageEnd!.isAfter(now) ? _stageEnd!.difference(now) : Duration.zero;
    _startTimers(remaining);
  }

  void nextPhase() {
    if (_currentStage == SimStage.idle) return;
    final idx = _phaseOrder.indexOf(_currentStage);
    if (idx < 0) return;
    if (idx == _phaseOrder.length - 1) {
      _finishSequence();
    } else {
      _goToStage(_phaseOrder[idx + 1]);
    }
  }

  void previousPhase() {
    final idx = _phaseOrder.indexOf(_currentStage);
    if (idx <= 0) return;
    _goToStage(_phaseOrder[idx - 1]);
  }

  void resetPhases() {
    stopSimulation();
    _setStage(SimStage.idle);
  }

  /// Desde la UI (modo completo tras interceptar fin de bloque)
  void continueToCoolPhase() {
    _goToStage(SimStage.cool);
  }

  // --------- Interno ---------
  void _goToStage(SimStage stage) {
    // Registrar última fase de uso (para dinámica de pausa)
    if (stage == SimStage.m20 ||
        stage == SimStage.m15 ||
        stage == SimStage.m10 ||
        stage == SimStage.m05) {
      _lastUsagePhase = stage;
    }

    // Si entramos en bloque, decide el descanso requerido (modo completo)
    if (stage == SimStage.block60 && !_singlePhaseMode) {
      _requiredBreakMinutes = switch (_lastUsagePhase) {
        SimStage.m15 => 40,
        SimStage.m10 => 50,
        SimStage.m05 => 60,
        _ => 30,
      };
    }

    _setStage(stage);
    _notifyPhaseStart(stage); // noti “entrar a TikTok”, etc.
    final dur = _durationFor(stage);
    _startTimers(dur);
    onStageStart?.call(stage);
  }

  void _startTimers(Duration dur) {
    _cancelTimers();

    _stageStart = DateTime.now();
    _stageEnd = _stageStart!.add(dur);

    _stageTimer = Timer(dur, () {
      onStageEnd?.call(_currentStage);

      // En modo completo podemos interceptar el bloque (pases). En 1-fase no.
      if (!_singlePhaseMode && _preventNextAutoAdvance) {
        _preventNextAutoAdvance = false;
        return;
      }

      _advanceOrFinish();
    });

    _tickTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      final now = DateTime.now();
      final total = _stageEnd!.difference(_stageStart!);
      final left =
          _stageEnd!.isAfter(now) ? _stageEnd!.difference(now) : Duration.zero;
      final progress = total.inMilliseconds == 0
          ? 1.0
          : (1 - left.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);
      _ticks.add(SessionTick(
        stage: _currentStage,
        progress: progress.toDouble(),
        remaining: left,
        running: _running && !_paused,
      ));
    });
  }

  void _advanceOrFinish() {
    // Si acabamos la fase cool, se ha logrado la pausa → recompensa
    if (_currentStage == SimStage.cool) {
      _deliverBreakReward();
      _finishSequence();
      return;
    }

    final idx = _phaseOrder.indexOf(_currentStage);
    if (idx == -1 || idx == _phaseOrder.length - 1) {
      _finishSequence();
    } else {
      final next = _phaseOrder[idx + 1];
      _goToStage(next);
    }
  }

  void _finishSequence() {
    _cancelTimers();
    _setStage(SimStage.finished);
    _running = false;
    onSequenceFinished?.call();
  }

  void _cancelTimers({bool keepStage = false}) {
    _tickTimer?.cancel();
    _tickTimer = null;
    _stageTimer?.cancel();
    _stageTimer = null;
    _activePassTimer?.cancel();
    _activePassTimer = null;

    if (!keepStage) {
      _stageStart = null;
      _stageEnd = null;
    }
  }

  void _setStage(SimStage s) {
    _currentStage = s;
    _box?.put(_kSimStage, describeEnum(s));
    _ticks.add(SessionTick(
      stage: _currentStage,
      progress: 0,
      remaining: _durationFor(s),
      running: _running && !_paused,
    ));
  }

  // --------- Notificaciones por fase ---------
  void _notifyPhaseStart(SimStage s) {
    // “Entraste a TikTok” / inicio de etapa
    switch (s) {
      case SimStage.m20:
        NotificationService.I.showNow(
          id: 8101,
          title: 'Has entrado a TikTok',
          body:
              'Empieza tu sesión. Si llegas a 20 min, probamos 60s de respiración 💜',
        );
        break;
      case SimStage.m15:
        NotificationService.I.showNow(
          id: 8102,
          title: 'Seguimos en TikTok',
          body: 'Nueva etapa: +15 min. Al terminar, bloqueo consciente 60s.',
        );
        break;
      case SimStage.m10:
        NotificationService.I.showNow(
          id: 8103,
          title: 'Aumenta el reto',
          body: 'Etapa de 10 min. Te ayudará parar 60s para recuperar el foco.',
        );
        break;
      case SimStage.m05:
        NotificationService.I.showNow(
          id: 8104,
          title: 'Últimos 5 min',
          body: 'Al terminar: bloqueo 60s y reto de pausa más largo.',
        );
        break;
      case SimStage.block60:
        NotificationService.I.showNow(
          id: 8105,
          title: 'Bloqueo consciente (60s)',
          body: 'Respira, cierra los ojos y elige con calma.',
        );
        break;
      case SimStage.cool:
        _scheduleRewardNotification();
        break;
      default:
        break;
    }
  }

  void _scheduleRewardNotification() {
    _cancelRewardNotification();
    NotificationService.I.scheduleIn(
      id: _rewardNotifId,
      delay: _simMinutes(_requiredBreakMinutes),
      title: '¡Lo lograste! 💜',
      body:
          'Has estado ${_requiredBreakMinutes} min sin TikTok tras el bloqueo. Suma puntos a tu racha.',
    );
  }

  void _cancelRewardNotification() {
    NotificationService.I.cancel(_rewardNotifId);
  }

  void _deliverBreakReward() {
    _cancelRewardNotification();
    // Suma 1 punto (puedes cambiar la lógica de puntaje aquí)
    final current = (_box?.get(_kPoints, defaultValue: 0) as int?) ?? 0;
    _box?.put(_kPoints, current + 1);
    onBreakAchieved?.call(_requiredBreakMinutes);
  }

  // --------- PASES (solo modo completo) ---------
  void _ensurePassesForToday() {
    final today = _fmtDate(DateTime.now());
    final savedDate =
        _box?.get(_kPassesDate, defaultValue: '') as String? ?? '';
    if (savedDate != today) {
      _box?.put(_kPassesDate, today);
      _box?.put(_kPassesRemaining, passesPerDay);
    }
  }

  String _fmtDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  int get passesRemaining =>
      (_box?.get(_kPassesRemaining, defaultValue: passesPerDay) as int?) ??
      passesPerDay;

  bool get canUsePass => !_singlePhaseMode && passesRemaining > 0;

  /// Inicia un pase de 10 “min” (simulados) — sólo en modo completo.
  void startPass() {
    if (!canUsePass) return;
    _ensurePassesForToday();
    final left = passesRemaining - 1;
    _box?.put(_kPassesRemaining, left);
    onPassStarted?.call(left);

    // Cancela cualquier recompensa de pausa (reingresó)
    _cancelRewardNotification();

    _activePassTimer?.cancel();
    _activePassTimer = Timer(_simMinutes(passMinutes), () {
      onPassEnded?.call(passesRemaining);
      NotificationService.I.showNow(
        id: 8901,
        title: 'Pase finalizado',
        body:
            'Tu pase de 10 min ha terminado. Te quedan $passesRemaining pases hoy.',
      );
    });
  }

  // --------- Helpers preset ---------
  SimStage _usageStageForPreset(PhasePreset p) {
    switch (p) {
      case PhasePreset.p1:
        return SimStage.m20;
      case PhasePreset.p2:
        return SimStage.m15;
      case PhasePreset.p3:
        return SimStage.m10;
      case PhasePreset.p4:
        return SimStage.m05;
    }
  }

  int _breakForPreset(PhasePreset p) {
    switch (p) {
      case PhasePreset.p1:
        return 30;
      case PhasePreset.p2:
        return 40;
      case PhasePreset.p3:
        return 50;
      case PhasePreset.p4:
        return 60;
    }
  }
}
