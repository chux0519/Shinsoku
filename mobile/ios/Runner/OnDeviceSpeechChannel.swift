import Flutter
import Foundation
import Network
import OSLog

/// kb-inline-01 K8: iOS on-device recognition for the app (`mobile/lib/services/on_device_speech.dart`), over the
/// shared `OnDeviceRecognizer` (ShinsokuKeyboard/OnDeviceRecognizer.swift). Channel
/// `net.potafree.shinsoku/ondevice`:
/// - `status` `{locale}` → `{supported: Bool (iOS 26+), status: unavailable|unsupported_locale|not_installed|
///   downloading|installed}`; also refreshes the App Group list the keyboard reads (`OnDeviceSpeech.localesKey`).
/// - `offline` → true when there is no network path (K8 decision 2: offline with a cloud provider → on-device).
/// - `name` `{locale}` → the language's name in the app's language (nil if unknown).
/// - `install` `{locale}` → the status after the download; progress arrives as `progress {locale, fraction}`.
/// - `start` `{session, locale}`, `audio` `{session, pcm}` (16 kHz mono PCM16), `finish` `{session}`,
///   `cancel` `{session}`; results arrive as `event {session, type: partial|final|done|failed, text?, failure?}`.
/// Logs carry states and counts, never words.
enum OnDeviceSpeechChannel {
  static let channelName = "net.potafree.shinsoku/ondevice"
  private static let log = Logger(subsystem: "net.potafree.shinsoku.app", category: "ondevice")
  private static var channel: FlutterMethodChannel?
  /// The running recognition (one at a time) and its session number from Dart.
  private static var current: (session: Int, recognizer: AnyObject)?

  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: channelName, binaryMessenger: messenger)
    self.channel = channel
    channel.setMethodCallHandler { call, result in
      let args = call.arguments as? [String: Any] ?? [:]
      if call.method == "offline" {
        result(network.offline)
        return
      }
      guard #available(iOS 26, *) else {
        if call.method == "status" {
          result(["supported": false, "status": "unavailable"])
        } else if call.method == "name" {
          result(Locale.current.localizedString(forIdentifier: args["locale"] as? String ?? ""))
        } else {
          result(FlutterError(code: "needs-ios-26", message: "On-device recognition needs iOS 26.", details: nil))
        }
        return
      }
      handle(call.method, args, result)
    }
    network.start()
    if #available(iOS 26, *) { Task { await refreshInstalled() } }
  }

  private static let network = NetworkState()

  /// Reachability for the offline route. Unknown (before the first update) counts as online.
  private final class NetworkState: @unchecked Sendable {
    private let monitor = NWPathMonitor()
    private let lock = NSLock()
    private var satisfied: Bool?

    func start() {
      monitor.pathUpdateHandler = { [weak self] path in
        guard let self else { return }
        self.lock.lock()
        self.satisfied = path.status == .satisfied
        self.lock.unlock()
      }
      monitor.start(queue: DispatchQueue(label: "net.potafree.shinsoku.ondevice.network"))
    }

    var offline: Bool {
      lock.lock()
      defer { lock.unlock() }
      return satisfied == false
    }
  }

  @available(iOS 26, *)
  private static func handle(_ method: String, _ args: [String: Any], _ result: @escaping FlutterResult) {
    let locale = args["locale"] as? String ?? ""
    let session = args["session"] as? Int ?? 0
    switch method {
    case "name":
      // The language as the person reads it ("English (US)", "中文（中国大陆）").
      result(Locale.current.localizedString(forIdentifier: locale))
    case "status":
      Task {
        let status = await OnDeviceRecognizer.status(localeId: locale)
        await refreshInstalled()
        log.notice("status: \(status.rawValue, privacy: .public)")
        await MainActor.run { result(["supported": true, "status": status.rawValue]) }
      }
    case "install":
      Task {
        do {
          let status = try await OnDeviceRecognizer.install(localeId: locale) { fraction in
            DispatchQueue.main.async {
              channel?.invokeMethod("progress", arguments: ["locale": locale, "fraction": fraction])
            }
          }
          await refreshInstalled()
          log.notice("install: \(status.rawValue, privacy: .public)")
          await MainActor.run { result(status.rawValue) }
        } catch {
          log.error("install failed")
          await MainActor.run {
            result(FlutterError(code: "install-failed", message: "The language could not be downloaded.", details: nil))
          }
        }
      }
    case "start":
      (current?.recognizer as? OnDeviceRecognizer)?.cancel()
      let recognizer = OnDeviceRecognizer(localeId: locale) { event in
        DispatchQueue.main.async { send(event, session: session) }
      }
      current = (session, recognizer)
      recognizer.start()
      log.notice("start")
      result(nil)
    case "audio":
      if let current, current.session == session, let pcm = args["pcm"] as? FlutterStandardTypedData {
        (current.recognizer as? OnDeviceRecognizer)?.append(pcm.data)
      }
      result(nil)
    case "finish":
      if let current, current.session == session { (current.recognizer as? OnDeviceRecognizer)?.finish() }
      result(nil)
    case "cancel":
      if let current, current.session == session {
        (current.recognizer as? OnDeviceRecognizer)?.cancel()
        self.current = nil
      }
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  @available(iOS 26, *)
  private static func send(_ event: OnDeviceRecognizer.Event, session: Int) {
    var payload: [String: Any] = ["session": session]
    switch event {
    case .partial(let text):
      payload["type"] = "partial"
      payload["text"] = text
    case .final(let text):
      payload["type"] = "final"
      payload["text"] = text
    case .done:
      payload["type"] = "done"
      log.notice("done")
    case .failed(let failure):
      payload["type"] = "failed"
      payload["failure"] = failure.rawValue
      log.notice("failed: \(failure.rawValue, privacy: .public)")
    }
    if case .done = event, current?.session == session { current = nil }
    if case .failed = event, current?.session == session { current = nil }
    channel?.invokeMethod("event", arguments: payload)
  }

  /// The keyboard decides at the tap from this list (it can't wait on AssetInventory there).
  @available(iOS 26, *)
  static func refreshInstalled() async {
    let ids = await OnDeviceRecognizer.installedLocaleIds()
    ProfileGroup.defaults?.set(ids, forKey: OnDeviceSpeech.localesKey)
    log.notice("installed locales: \(ids.count, privacy: .public)")
  }
}
