import Flutter
import Foundation
import OSLog

/// kb-inline-01 K4: the keyboard's recovery journals (KB3), for the Record screen's "Recovered" card. Reads the App
/// Group store with the same `RecoveryJournal.swift` the keyboard writes with (one implementation of liveness,
/// header repair and cleanup, covered by `ShinsokuKeyboard/RecoveryChecks`). Dart can't reach the App Group
/// container itself, so this channel hands it what it needs:
/// - `list` → newest first, journals no live keyboard owns:
///   `[{id, startedAt (epoch ms), seconds, provider, profileId?, partial? (inserted|latest), paths: [WAV paths]}]`.
/// - `remove` `{id}` → deletes that journal (after Insert, or Discard).
/// Logs carry counts only, never paths' contents.
enum RecoveryJournalChannel {
  static let channelName = "net.potafree.shinsoku/recovery"
  private static let log = Logger(subsystem: "net.potafree.shinsoku.app", category: "recovery")

  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: channelName, binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      guard let store = RecoveryJournal.Store.standard() else {
        result(FlutterError(code: "no-app-group", message: "App Group unavailable.", details: nil))
        return
      }
      switch call.method {
      case "list":
        // Repairs headers and lists files: off the main thread.
        DispatchQueue.global(qos: .userInitiated).async {
          let entries = store.recoverable()
          let out: [[String: Any]] = entries.compactMap { e in
            let paths = store.audioURLs(e).map(\.path)
            guard !paths.isEmpty else { return nil }
            var item: [String: Any] = [
              "id": e.id,
              "startedAt": Int(e.startedAt * 1000),
              "seconds": store.audioSeconds(e),
              "provider": e.provider,
              "paths": paths,
            ]
            if let profileId = e.profileId { item["profileId"] = profileId }
            if let partial = e.partial { item["partial"] = partial }
            return item
          }
          log.notice("list: \(out.count) recovered")
          DispatchQueue.main.async { result(out) }
        }
      case "remove":
        guard let id = (call.arguments as? [String: Any])?["id"] as? String,
            RecoveryJournal.Store.validId(id) else {
          result(FlutterError(code: "invalid-arguments", message: "Missing journal id.", details: nil))
          return
        }
        store.remove(id: id)
        log.notice("remove: done")
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
