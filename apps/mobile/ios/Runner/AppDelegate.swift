import Flutter
import UIKit
import Darwin

private class PrivacyDocumentPicker: NSObject, UIDocumentPickerDelegate {
  private var result: FlutterResult?
  private var temporaryFile: URL?
  private let directory = FileManager.default.temporaryDirectory
    .appendingPathComponent("DailyMotionPrivacyExport", isDirectory: true)

  override init() {
    super.init()
    try? FileManager.default.removeItem(at: directory)
  }

  func save(_ data: Data, result reply: @escaping FlutterResult) {
    guard result == nil, !data.isEmpty,
          let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive }),
          var presenter = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController else {
      reply(FlutterError(code: "export_unavailable", message: "Export unavailable", details: nil))
      return
    }
    while let presented = presenter.presentedViewController { presenter = presented }
    do {
      try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
      var url = directory.appendingPathComponent("Daily Motion Training.json")
      temporaryFile = url
      try data.write(to: url, options: [.atomic, .completeFileProtection])
      var values = URLResourceValues()
      values.isExcludedFromBackup = true
      try url.setResourceValues(values)
      let picker = UIDocumentPickerViewController(forExporting: [url], asCopy: true)
      picker.delegate = self
      result = reply
      presenter.present(picker, animated: true)
    } catch {
      cleanup()
      reply(FlutterError(code: "export_write_failed", message: "Export could not be saved", details: nil))
    }
  }

  private func cleanup() {
    if let url = temporaryFile { try? FileManager.default.removeItem(at: url) }
    temporaryFile = nil
  }

  private func finish(_ saved: Bool) {
    let reply = result
    result = nil
    cleanup()
    reply?(saved)
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    finish(!urls.isEmpty)
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    finish(false)
  }
}

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let privacyDocuments = PrivacyDocumentPicker()
  private let processContinuity = "process:" + UUID().uuidString
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "DailyMotionDevice") else { return }
    FlutterMethodChannel(name: "daily_motion/privacy_export", binaryMessenger: registrar.messenger())
      .setMethodCallHandler { [weak self] call, result in
        guard call.method == "save" else { result(FlutterMethodNotImplemented); return }
        guard let self = self, let bytes = call.arguments as? FlutterStandardTypedData else {
          result(FlutterError(code: "export_unavailable", message: "Export unavailable", details: nil))
          return
        }
        self.privacyDocuments.save(bytes.data, result: result)
      }
    FlutterMethodChannel(name: "daily_motion/device", binaryMessenger: registrar.messenger())
      .setMethodCallHandler { [weak self] call, result in
        guard let self = self else { return }
        switch call.method {
        case "clock":
          var timebase = mach_timebase_info_data_t()
          mach_timebase_info(&timebase)
          let microseconds = Double(mach_continuous_time()) * Double(timebase.numer) / Double(timebase.denom) / 1000
          result(["wall_ms": Int64(Date().timeIntervalSince1970 * 1000),
                  "elapsed_us": Int64(microseconds), "continuity_id": self.processContinuity])
        case "excludeBackup":
          do {
            guard let args = call.arguments as? [String: Any], let path = args["path"] as? String else {
              throw CocoaError(.fileWriteInvalidFileName)
            }
            let support = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                                      appropriateFor: nil, create: true).resolvingSymlinksInPath()
            var directory = URL(fileURLWithPath: path, isDirectory: true).standardizedFileURL.resolvingSymlinksInPath()
            guard directory.path == support.path || directory.path.hasPrefix(support.path + "/") else {
              throw CocoaError(.fileWriteNoPermission)
            }
            if FileManager.default.fileExists(atPath: directory.path),
               try directory.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true {
              result(true)
              return
            }
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true,
                attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try directory.setResourceValues(values)
            result(try directory.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
          } catch {
            result(FlutterError(code: "private_storage_unavailable", message: "Private storage unavailable", details: nil))
          }
        case "device":
          var system = utsname()
          uname(&system)
          let capacity = MemoryLayout.size(ofValue: system.machine)
          let model = withUnsafePointer(to: &system.machine) {
            $0.withMemoryRebound(to: CChar.self, capacity: capacity) { String(cString: $0) }
          }
          #if targetEnvironment(simulator)
          let physical = false
          #else
          let physical = true
          #endif
          result(["platform": "ios", "model": model,
                  "application_id": Bundle.main.bundleIdentifier ?? "",
                  "os": UIDevice.current.systemVersion, "physical": physical, "source": "ios-native"])
        default: result(FlutterMethodNotImplemented)
        }
      }
  }
}
