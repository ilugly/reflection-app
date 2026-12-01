import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let messenger = engineBridge.applicationRegistrar.messenger()
    registerStorage("draft", file: DraftFile(name: "draft.v1"), messenger: messenger)
    registerStorage("practice_plan", file: DraftFile(name: "program.v1"), messenger: messenger)
    registerStorage("emotions", file: DraftFile(name: "emotions.v1"), messenger: messenger)
    registerStorage("self_care", file: DraftFile(name: "self_care.v1"), messenger: messenger)
    registerStorage("preferences", file: DraftFile(name: "preferences.v1"), messenger: messenger)
    registerReminders(messenger)
  }

  private func registerReminders(_ messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "dev.local.reflection_app/practice_reminders", binaryMessenger: messenger)
    let center = UNUserNotificationCenter.current()
    let identifier = "practice_reminder"
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "permission":
        center.requestAuthorization(options: [.alert, .sound]) { allowed, _ in
          result(allowed)
        }
      case "sync":
        guard let data = call.arguments as? [String: Any] else {
          center.removePendingNotificationRequests(withIdentifiers: [identifier])
          center.removeDeliveredNotifications(withIdentifiers: [identifier])
          result(nil)
          return
        }
        let date = (data["date"] as? String)?.split(separator: "-").compactMap { Int($0) }
        guard let date = date, date.count == 3, let minutes = data["minutes"] as? Int else {
          result(FlutterError(code: "reminder_io", message: "Некорректная дата напоминания.", details: nil))
          return
        }
        let components = DateComponents(calendar: Calendar(identifier: .gregorian),
                                        year: date[0], month: date[1], day: date[2],
                                        hour: minutes / 60, minute: minutes % 60)
        let content = UNMutableNotificationContent()
        content.body = "У вас есть напоминание."
        content.sound = .default
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        center.add(request) { error in
          if error != nil {
            result(FlutterError(code: "reminder_io", message: "Не удалось обновить напоминание.", details: nil))
          } else {
            result(nil)
          }
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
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
