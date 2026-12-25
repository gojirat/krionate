import AppTrackingTransparency
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "AppTrackingChannel") {
      let channel = FlutterMethodChannel(
        name: "vaultkey/att",
        binaryMessenger: registrar.messenger()
      )
      channel.setMethodCallHandler { call, result in
        guard call.method == "requestTrackingAuthorization" else {
          result(FlutterMethodNotImplemented)
          return
        }
        if #available(iOS 14, *) {
          let current = ATTrackingManager.trackingAuthorizationStatus
          if current != .notDetermined {
            result(Int(current.rawValue))
            return
          }
          // iOS 15+ requires the app to be active before showing the ATT prompt.
          DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            ATTrackingManager.requestTrackingAuthorization { status in
              DispatchQueue.main.async {
                result(Int(status.rawValue))
              }
            }
          }
        } else {
          result(3)
        }
      }
    }
  }
}
