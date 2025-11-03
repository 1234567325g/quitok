import UIKit
import Flutter

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {

    // 🔹 Registra los plugins de Flutter
    GeneratedPluginRegistrant.register(with: self)

    // 🔹 Crea el canal entre Flutter y Swift
    let controller = window?.rootViewController as! FlutterViewController
    let channel = FlutterMethodChannel(
      name: "quitok/family_controls",  // nombre del canal (igual en Flutter)
      binaryMessenger: controller.binaryMessenger
    )

    // 🔹 Escucha las llamadas desde Flutter
    channel.setMethodCallHandler { call, result in
      switch call.method {

      // Esta es una función de prueba (luego aquí irá el permiso real)
      case "requestPermission":
        result("Permission requested (simulado)")

      // Si el método no existe, devuelve error
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    // 🔹 Devuelve true para continuar el arranque normal
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
