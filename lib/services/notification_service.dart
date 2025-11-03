import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Servicio centralizado de notificaciones locales para Quitok.
/// Compatible con flutter_local_notifications ^19.x
class NotificationService {
  NotificationService._();
  static final NotificationService I = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool? _darwinGranted; // iOS/macOS: recordamos el último resultado

  /// Inicializa el plugin, zona horaria y permisos (si se piden).
  Future<void> init({bool requestPermissions = false}) async {
    // Zona horaria para programaciones exactas
    if (!kIsWeb) {
      tz.initializeTimeZones();
      if (!Platform.isWindows && !Platform.isLinux) {
        final String name = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(name));
      }
    }

    // Android
    const AndroidInitializationSettings androidInit =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // iOS/macOS (Darwin) — ¡clave para ver banners con la app abierta!
    final DarwinInitializationSettings darwinInit =
        DarwinInitializationSettings(
      requestAlertPermission: requestPermissions,
      requestBadgePermission: requestPermissions,
      requestSoundPermission: requestPermissions,
      // Mostrar por defecto en FOREGROUND:
      defaultPresentAlert: true,
      defaultPresentBadge: true,
      defaultPresentSound: true,
    );

    final InitializationSettings initSettings = InitializationSettings(
      android: androidInit,
      iOS: darwinInit,
      macOS: darwinInit,
    );

    await _plugin.initialize(initSettings);

    if (requestPermissions) {
      await ensurePermission();
    }
  }

  /// Pide permiso si hace falta y devuelve si están activas.
  Future<bool> ensurePermission() async {
    if (Platform.isAndroid) {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final enabled = await androidImpl?.areNotificationsEnabled() ?? true;
      if (!enabled) {
        await androidImpl?.requestNotificationsPermission();
      }
      final enabledAfter = await androidImpl?.areNotificationsEnabled() ?? true;
      return enabledAfter;
    }

    if (Platform.isIOS) {
      final ios = await _plugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
      _darwinGranted = ios ?? _darwinGranted ?? false;
      return _darwinGranted ?? false;
    }

    if (Platform.isMacOS) {
      final mac = await _plugin
          .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
      _darwinGranted = mac ?? _darwinGranted ?? false;
      return _darwinGranted ?? false;
    }

    return true;
  }

  /// Devuelve si hay permiso activo (mejor esfuerzo).
  Future<bool> areNotificationsEnabled() async {
    if (Platform.isAndroid) {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return await androidImpl?.areNotificationsEnabled() ?? true;
    }
    // En iOS/macOS el plugin no expone lectura directa del estado;
    // usamos el último valor conocido o asumimos true si no se sabe.
    return _darwinGranted ?? true;
  }

  /// Stub: en esta versión del plugin no hay API para abrir ajustes Android.
  Future<void> openAndroidNotificationSettings() async {
    // No-op; deja el método para no romper la UI.
    return;
  }

  // ---------- Detalles por defecto ----------
  NotificationDetails _defaultDetails() {
    const android = AndroidNotificationDetails(
      'quitok_channel',
      'Recordatorios Quitok',
      channelDescription: 'Avisos y pausas conscientes de Quitok',
      importance: Importance.high,
      priority: Priority.high,
    );

    // PRESENTACIÓN EN FOREGROUND (iOS/macOS):
    const darwin = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    return const NotificationDetails(
      android: android,
      iOS: darwin,
      macOS: darwin,
    );
  }

  // ---------- API pública ----------
  Future<void> showNow({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    await _plugin.show(id, title, body, _defaultDetails(), payload: payload);
  }

  Future<void> scheduleIn({
    required int id,
    required Duration delay,
    required String title,
    required String body,
    String? payload,
    bool exactWhileIdle = true,
  }) async {
    final when = tz.TZDateTime.now(tz.local).add(delay);
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      when,
      _defaultDetails(),
      // Android: modo requerido
      androidScheduleMode: exactWhileIdle
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexact,
      payload: payload,
    );
  }

  Future<void> scheduleDaily({
    required int id,
    required int hour,
    required int minute,
    required String title,
    required String body,
    bool batteryFriendly = true,
  }) async {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now))
      scheduled = scheduled.add(const Duration(days: 1));
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      scheduled,
      _defaultDetails(),
      androidScheduleMode: batteryFriendly
          ? AndroidScheduleMode.inexact
          : AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> cancel(int id) => _plugin.cancel(id);
  Future<void> cancelAll() => _plugin.cancelAll();

  /// Demo: 3 notificaciones en 5/10/15s (para pruebas rápidas)
  Future<void> scheduleDemoShort() async {
    await scheduleIn(
      id: 5001,
      delay: const Duration(seconds: 5),
      title: 'Prueba Quitok (5s)',
      body: 'Si ves esto, las notificaciones están OK ✅',
    );
    await scheduleIn(
      id: 5002,
      delay: const Duration(seconds: 10),
      title: 'Prueba Quitok (10s)',
      body: 'Programación y canal correctos.',
    );
    await scheduleIn(
      id: 5003,
      delay: const Duration(seconds: 15),
      title: 'Prueba Quitok (15s)',
      body: '¡Todo listo para usar en producción!',
    );
  }
}
