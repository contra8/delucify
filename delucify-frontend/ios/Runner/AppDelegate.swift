import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {

  private var pendingSharedPath: String?
  private var pendingSharedFilename: String?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {

    let controller = window?.rootViewController as? FlutterViewController
    if let controller {
      let channel = FlutterMethodChannel(
        name: "delucify/ios_share",
        binaryMessenger: controller.binaryMessenger
      )

      channel.setMethodCallHandler { [weak self] call, result in
        guard let self else {
          result(nil)
          return
        }

        switch call.method {
        case "consumeInitialSharedPath":
          let value = self.pendingSharedPath
          self.pendingSharedPath = nil
          result(value)
        case "consumeInitialSharedFilename":
          let value = self.pendingSharedFilename
          self.pendingSharedFilename = nil
          result(value)
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  override func application(
    _ app: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey: Any] = [:]
  ) -> Bool {
    if url.scheme == "delucify" && url.host == "share" {
      let comps = URLComponents(url: url, resolvingAgainstBaseURL: false)
      let items = comps?.queryItems ?? []
      pendingSharedPath = items.first(where: { $0.name == "path" })?.value
      pendingSharedFilename = items.first(where: { $0.name == "filename" })?.value
      return true
    }

    return super.application(app, open: url, options: options)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
