import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let messenger = engineBridge.applicationRegistrar.messenger()
    registerStorage("draft", file: DraftFile(name: "draft.v1"), messenger: messenger)
    registerStorage("practice_plan", file: DraftFile(name: "program.v1"), messenger: messenger)
  }

  private func registerStorage(_ name: String, file: DraftFile, messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "dev.local.reflection_app/\(name)",
      binaryMessenger: messenger,
      codec: FlutterStandardMethodCodec.sharedInstance(),
      taskQueue: messenger.makeBackgroundTaskQueue?()
    )
    channel.setMethodCallHandler { call, result in
      do {
        switch call.method {
        case "read":
          result(try file.read())
        case "write":
          guard let value = call.arguments as? String else {
            throw CocoaError(.fileWriteUnknown)
          }
          try file.write(value)
          result(nil)
        case "clear":
          try file.clear()
          result(nil)
        default:
          result(FlutterMethodNotImplemented)
        }
      } catch {
        result(FlutterError(code: "local_storage_io",
                            message: "Не удалось выполнить операцию с хранилищем.",
                            details: nil))
      }
    }
  }
}

private struct DraftFile {
  let name: String

  private func location() throws -> URL {
    let manager = FileManager.default
    let support = try manager.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                  appropriateFor: nil, create: true)
    var directory = support.appendingPathComponent("Diary", isDirectory: true)
    try manager.createDirectory(at: directory, withIntermediateDirectories: true,
                                attributes: [.protectionKey: FileProtectionType.complete])
    var attributes = URLResourceValues()
    attributes.isExcludedFromBackup = true
    try directory.setResourceValues(attributes)
    return directory.appendingPathComponent(name)
  }

  func read() throws -> String? {
    let file = try location()
    do {
      return try String(contentsOf: file, encoding: .utf8)
    } catch CocoaError.fileReadNoSuchFile {
      return nil
    }
  }

  func write(_ value: String) throws {
    let file = try location()
    try Data(value.utf8).write(to: file, options: [.atomic, .completeFileProtection])
    let handle = try FileHandle(forWritingTo: file)
    defer { try? handle.close() }
    try handle.synchronize()
  }

  func clear() throws {
    let file = try location()
    do {
      try FileManager.default.removeItem(at: file)
    } catch CocoaError.fileNoSuchFile {
      return
    }
  }
}
