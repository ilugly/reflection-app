import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let messenger = engineBridge.applicationRegistrar.messenger()
    let channel = FlutterMethodChannel(
      name: "dev.local.reflection_app/draft",
      binaryMessenger: messenger,
      codec: FlutterStandardMethodCodec.sharedInstance(),
      taskQueue: messenger.makeBackgroundTaskQueue?()
    )
    channel.setMethodCallHandler { call, result in
      do {
        switch call.method {
        case "read":
          result(try DraftFile.read())
        case "write":
          guard let value = call.arguments as? String else {
            throw CocoaError(.fileWriteUnknown)
          }
          try DraftFile.write(value)
          result(nil)
        case "clear":
          try DraftFile.clear()
          result(nil)
        default:
          result(FlutterMethodNotImplemented)
        }
      } catch {
        result(FlutterError(code: "draft_io",
                            message: "Не удалось выполнить операцию с черновиком.",
                            details: nil))
      }
    }
  }
}

private enum DraftFile {
  private static func location() throws -> URL {
    let manager = FileManager.default
    let support = try manager.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                  appropriateFor: nil, create: true)
    var directory = support.appendingPathComponent("Diary", isDirectory: true)
    try manager.createDirectory(at: directory, withIntermediateDirectories: true,
                                attributes: [.protectionKey: FileProtectionType.complete])
    var attributes = URLResourceValues()
    attributes.isExcludedFromBackup = true
    try directory.setResourceValues(attributes)
    return directory.appendingPathComponent("draft.v1")
  }

  static func read() throws -> String? {
    let file = try location()
    do {
      return try String(contentsOf: file, encoding: .utf8)
    } catch CocoaError.fileReadNoSuchFile {
      return nil
    }
  }

  static func write(_ value: String) throws {
    let file = try location()
    try Data(value.utf8).write(to: file, options: [.atomic, .completeFileProtection])
    let handle = try FileHandle(forWritingTo: file)
    defer { try? handle.close() }
    try handle.synchronize()
  }

  static func clear() throws {
    let file = try location()
    do {
      try FileManager.default.removeItem(at: file)
    } catch CocoaError.fileNoSuchFile {
      return
    }
  }
}
