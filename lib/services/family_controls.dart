// 📁 lib/services/family_controls.dart
// ---------------------------------------------------------
// Sistema unificado de comunicación Flutter ↔ iOS
// Canal: "quitok/family_controls"
// ---------------------------------------------------------

import 'package:flutter/services.dart';

/// Clase de control para las funciones nativas de Family Controls.
/// Se comunica con el plugin iOS (Swift) usando un MethodChannel.
class FamilyControls {
  // 🔗 Canal único y coherente con el plugin iOS
  static const MethodChannel _channel = MethodChannel('quitok/family_controls');

  /// Solicita permiso al sistema (Family Controls / Screen Time).
  /// En iOS mostrará un diálogo del sistema cuando se implemente.
  static Future<String?> requestPermission() async {
    try {
      final result = await _channel.invokeMethod<String>('requestPermission');
      return result ?? "No response";
    } on PlatformException catch (e) {
      return "Error al pedir permisos: ${e.message}";
    }
  }

  /// Comprueba si el usuario ya ha concedido permisos.
  /// Devuelve true si está autorizado, false si no o si ocurre un error.
  static Future<bool> isAuthorized() async {
    try {
      final result = await _channel.invokeMethod<bool>('isAuthorized');
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  /// (Opcional futuro)
  /// Obtiene información de uso de una app concreta (por ejemplo TikTok)
  /// usando su bundleId en iOS.
  static Future<String?> getAppUsage(String bundleId) async {
    try {
      final result = await _channel.invokeMethod<String>(
        'getAppUsage',
        {'bundleId': bundleId},
      );
      return result ?? "Sin datos";
    } on PlatformException catch (e) {
      return "Error al obtener uso: ${e.message}";
    }
  }
}
