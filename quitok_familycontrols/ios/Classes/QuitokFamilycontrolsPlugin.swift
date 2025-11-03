import Flutter
import UIKit
// import FamilyControls // (lo añadiremos más adelante si se usa)

public class QuitokFamilycontrolsPlugin: NSObject, FlutterPlugin {

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "quitok/family_controls", binaryMessenger: registrar.messenger())
    let instance = QuitokFamilycontrolsPlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {

    case "requestPermission":
      print("[Quitok] requestPermission llamado desde Flutter")
      result("requested")

    case "isAuthorized":
      print("[Quitok] isAuthorized llamado desde Flutter")
      result(true)

    case "getAppUsage":
      if let args = call.arguments as? [String: Any],
         let bundleId = args["bundleId"] as? String {
        print("[Quitok] getAppUsage solicitado para \(bundleId)")
        result("Uso simulado: 45 min")
      } else {
        result("Parámetro inválido o ausente.")
      }

    default:
      result(FlutterMethodNotImplemented)
    }
  }
}
