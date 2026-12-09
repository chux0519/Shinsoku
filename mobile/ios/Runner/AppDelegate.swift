import AVFoundation
import Flutter
import OSLog
import Security
import UIKit

// iPhone Duo division regions (the fold), bridged to Dart as
// `net.potafree.shinsoku/division_regions` (mobile/lib/platform/division_regions.dart).
// Ported from Shinphony. The API exists from iOS 27.1 and the iOS 27 SDK
// (Swift 6.4); older SDKs and OS versions report no regions.
#if compiler(>=6.4)
@available(iOS 27.1, *)
private final class DivisionRegionObserver: UIView {
  var onChange: (([CGRect]) -> Void)?
  private var previous: [CGRect] = []
  override class var requiresConstraintBasedLayout: Bool { true }

  override func updateConstraints() {
    let frames = reservedRegions(kind: .division)
      .filter { $0.isActive && !$0.frame.isNull && !$0.frame.isEmpty }
      .map(\.frame)
      .filter { [$0.minX, $0.minY, $0.width, $0.height].allSatisfy(\.isFinite) }
    if frames != previous {
      previous = frames
      onChange?(frames)
    }
    super.updateConstraints()
  }
}
#endif

/// Self-contained: call `register(with:)` once with the FlutterViewController
/// (from the app or the scene delegate, wherever channels are registered) and
/// `attach()` when the scene becomes active.
final class DivisionRegionStream: NSObject, FlutterStreamHandler {
  static let channelName = "net.potafree.shinsoku/division_regions"
  private weak var controller: FlutterViewController?
  private var channel: FlutterEventChannel?
  private var sink: FlutterEventSink?
  private weak var observer: UIView?
  private var frames: [CGRect] = []

  func register(with controller: FlutterViewController) {
    self.controller = controller
    channel?.setStreamHandler(nil)
    let channel = FlutterEventChannel(name: Self.channelName, binaryMessenger: controller.binaryMessenger)
    channel.setStreamHandler(self)
    self.channel = channel
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    sink = events
    emit()
    attach()
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    sink = nil
    observer?.removeFromSuperview()
    observer = nil
    frames = []
    return nil
  }

  func attach() {
    #if compiler(>=6.4)
    guard sink != nil, #available(iOS 27.1, *), let host = controller?.view else { return }
    if observer?.superview === host { return }
    observer?.removeFromSuperview()
    if !frames.isEmpty {
      frames = []
      emit()
    }
    let view = DivisionRegionObserver(frame: .zero)
    view.backgroundColor = .clear
    view.isUserInteractionEnabled = false
    view.isAccessibilityElement = false
    view.accessibilityElementsHidden = true
    view.translatesAutoresizingMaskIntoConstraints = false
    view.onChange = { [weak self] frames in
      guard let self else { return }
      self.frames = Array(frames.prefix(8))
      self.emit()
    }
    host.addSubview(view)
    NSLayoutConstraint.activate([
      view.leadingAnchor.constraint(equalTo: host.leadingAnchor),
      view.trailingAnchor.constraint(equalTo: host.trailingAnchor),
      view.topAnchor.constraint(equalTo: host.topAnchor),
      view.bottomAnchor.constraint(equalTo: host.bottomAnchor),
    ])
    observer = view
    view.setNeedsUpdateConstraints()
    #endif
  }

  private func emit() {
    sink?(frames.map { ["left": $0.minX, "top": $0.minY, "width": $0.width, "height": $0.height] })
  }
}

/// App lifecycle with UIScene adoption (required by the iOS 27 SDK; Flutter's `FlutterSceneDelegate` owns the
/// window, see `SceneDelegate.swift`). There is no root view controller at launch any more: everything that
/// needs the Flutter engine is set up in `didInitializeImplicitFlutterEngine` → `registerChannels(_:)`.
@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  /// Retained here: Flutter keeps scene delegates weakly.
  private var deepLinks: DeepLinkRouter?
  private var divisionRegions: DivisionRegionHook?

  /// Shared with the keyboard extension (both targets carry this App Group).
  static let appGroup = ProfileGroup.appGroup
  private static let log = Logger(subsystem: "net.potafree.shinsoku.app", category: "latest")

  /// Hands the latest text to the keyboard through the App Group and puts it on the clipboard for the
  /// user's own pasting. The keyboard never reads the clipboard (iOS paste privacy redacts it there).
  /// Logs never contain the text, only its length.
  static func publishLatestText(_ text: String) {
    guard let shared = ProfileGroup.defaults else {
      log.error("publish: UserDefaults(suiteName: \(appGroup, privacy: .public)) is nil")
      return
    }
    let id = UUID().uuidString
    shared.set(text, forKey: "latestText")
    shared.set(id, forKey: "latestId")
    shared.set(Date(), forKey: "latestAt")
    let synced = shared.synchronize()
    let readBack = shared.string(forKey: "latestId") == id
    log.notice("""
      publish: suite=\(appGroup, privacy: .public) keys=latestText,latestId,latestAt \
      length=\(text.count) synchronize=\(synced) readBack=\(readBack)
      """)
    UIPasteboard.general.setItems([["public.utf8-plain-text": text]], options: [.localOnly: true])
  }

#if DEBUG
  /// Scene-test hooks (Debug builds only): `-ShinsokuSceneResetLatest YES` clears the shared latest text,
  /// `-ShinsokuSceneSeedLatest <text>` publishes <text> through the same path as the method channel.
  /// profile-01 P3 scene: `-ShinsokuSceneResetSelection YES` removes `activeProfile.v1`, so Dart's launch sync
  /// writes the default selection (source `default`). Field rules have no hook: Dart owns them and mirrors its
  /// copy to `fieldRules.v1` on every launch, so the scene sets them in Settings › Profiles › Field rules.
  /// Read straight from the process arguments, before the Flutter engine starts.
  private static func applySceneLaunchArguments() {
    let arguments = ProcessInfo.processInfo.arguments
    func value(after flag: String) -> String? {
      guard let index = arguments.firstIndex(of: flag), arguments.indices.contains(index + 1) else {
        return nil
      }
      return arguments[index + 1]
    }
    let reset = value(after: "-ShinsokuSceneResetLatest")
    let seed = value(after: "-ShinsokuSceneSeedLatest")
    log.notice("""
      scene args: count=\(arguments.count) reset=\(reset ?? "nil", privacy: .public) \
      seedLength=\(seed?.count ?? -1)
      """)
    if reset == "YES", let shared = ProfileGroup.defaults {
      for key in ["latestText", "latestId", "latestAt", "lastInsertedId"] {
        shared.removeObject(forKey: key)
      }
      log.notice("scene reset: synchronize=\(shared.synchronize())")
    }
    if let seed, !seed.isEmpty {
      publishLatestText(seed)
    }
    applySceneProfileArguments(
      resetSelection: value(after: "-ShinsokuSceneResetSelection") == "YES"
    )
    if value(after: "-ShinsokuSceneResetProfiles") == "YES" {
      resetStoredProfiles()
    }
    applySceneKeyboardArguments(
      fake: value(after: "-ShinsokuSceneKeyboardFake"),
      recordInKeyboard: value(after: "-ShinsokuSceneRecordInKeyboard")
    )
    applyScenePolishArguments(
      fakePolish: value(after: "-ShinsokuSceneKeyboardFakePolish"),
      model: value(after: "-ShinsokuScenePolishModel")
    )
    applySceneKeyboardScript(value(after: "-ShinsokuSceneKeyboardFakeScript"))
    applySceneChineseOutput(value(after: "-ShinsokuSceneChineseOutput"))
    applySceneProviderSettings(value(after: "-ShinsokuSceneProviderSettings"))
  }

  /// provider-import-01 scene hook: `-ShinsokuSceneProviderSettings snapshot|restore|clear`. `snapshot` copies every
  /// `provider_settings.*` and `provider_configs*` item of the shared keychain group (keys included, never logged) to
  /// `scene.snapshot.<account>` plus a marker; `restore` deletes every such item, puts the
  /// copies back with their attributes and removes the copies and the marker. A scene that changes provider
  /// settings through the UI (ProviderLinkSceneTests) leaves the dev app exactly as it found it. `clear` deletes
  /// every such item and every `scene.snapshot.*` copy and the marker: the dev app's no-key state
  /// (keychain items survive an uninstall; the simulator's keychain is shared with other projects). Runs before the
  /// Flutter engine reads the settings.
  private static func applySceneProviderSettings(_ action: String?) {
    guard let action, ["snapshot", "restore", "clear"].contains(action) else { return }
    guard let group = KeychainGroupChannel.groups()?["shared"] else {
      log.error("scene provider settings: no shared keychain group in this build")
      return
    }
    let service = "flutter_secure_storage_service"
    // provider-configs-01: the configuration list (`provider_configs`, `provider_configs.active`) is part of the state.
    let prefixes = ["provider_settings.", "provider_configs"]
    let copyPrefix = "scene.snapshot."
    let marker = "scene.snapshot.taken"
    func base(_ account: String) -> [CFString: Any] {
      [kSecClass: kSecClassGenericPassword, kSecAttrService: service, kSecAttrAccount: account,
       kSecAttrAccessGroup: group]
    }
    /// account → (data, accessibility) of the items whose account starts with `start`.
    func items(startingWith start: String) -> [String: (Data, Any?)] {
      let query: [CFString: Any] = [
        kSecClass: kSecClassGenericPassword, kSecAttrService: service, kSecAttrAccessGroup: group,
        kSecMatchLimit: kSecMatchLimitAll, kSecReturnAttributes: true, kSecReturnData: true,
      ]
      var result: CFTypeRef?
      guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
            let rows = result as? [[CFString: Any]] else { return [:] }
      var out: [String: (Data, Any?)] = [:]
      for row in rows {
        guard let account = row[kSecAttrAccount] as? String, account.hasPrefix(start),
              let data = row[kSecValueData] as? Data else { continue }
        out[account] = (data, row[kSecAttrAccessible])
      }
      return out
    }
    /// Every item a scene may change: provider settings and the configuration list.
    func managedItems() -> [String: (Data, Any?)] {
      prefixes.reduce(into: [:]) { out, start in out.merge(items(startingWith: start)) { a, _ in a } }
    }
    func put(_ account: String, _ data: Data, _ accessible: Any?) -> OSStatus {
      SecItemDelete(base(account) as CFDictionary)
      var add = base(account)
      add[kSecValueData] = data
      add[kSecAttrAccessible] = accessible ?? kSecAttrAccessibleWhenUnlocked
      return SecItemAdd(add as CFDictionary, nil)
    }
    let markerData = Data("1".utf8)
    if action == "clear" {
      var deleted = 0
      var failed = 0
      for account in Array(managedItems().keys) + Array(items(startingWith: copyPrefix).keys) {
        if SecItemDelete(base(account) as CFDictionary) == errSecSuccess { deleted += 1 } else { failed += 1 }
      }
      log.notice("scene provider settings clear: deleted=\(deleted) failed=\(failed)")
      return
    }
    if action == "snapshot" {
      for account in items(startingWith: copyPrefix).keys { SecItemDelete(base(account) as CFDictionary) }
      var failed = 0
      let current = managedItems()
      for (account, (data, accessible)) in current where put(copyPrefix + account, data, accessible) != errSecSuccess {
        failed += 1
      }
      let status = put(marker, markerData, nil)
      log.notice("scene provider settings snapshot: items=\(current.count) failed=\(failed) marker=\(status)")
      return
    }
    guard !items(startingWith: marker).isEmpty else {
      log.error("scene provider settings restore: no snapshot, nothing changed")
      return
    }
    for account in managedItems().keys { SecItemDelete(base(account) as CFDictionary) }
    var restored = 0
    var failed = 0
    for (account, (data, accessible)) in items(startingWith: copyPrefix) where account != marker {
      let original = String(account.dropFirst(copyPrefix.count))
      // A copy that could not be put back stays, with the marker, for the next restore.
      if put(original, data, accessible) == errSecSuccess {
        restored += 1
        SecItemDelete(base(account) as CFDictionary)
      } else {
        failed += 1
      }
    }
    if failed == 0 { SecItemDelete(base(marker) as CFDictionary) }
    log.notice("scene provider settings restore: items=\(restored) failed=\(failed)")
  }

  /// zh-hant-01 Z5 scene hook: `-ShinsokuSceneKeyboardFakeScript zh|reset` sets / removes the App Group string
  /// `scene.keyboardFakeScript`; with `zh` the Debug keyboard's fake recognizer "hears" the Simplified words of
  /// `mobile/test/fixtures/zh_hant/scene.json` and its fake polish returns the text unchanged.
  private static func applySceneKeyboardScript(_ script: String?) {
    guard let script, let shared = ProfileGroup.defaults else { return }
    if script == "reset" {
      shared.removeObject(forKey: "scene.keyboardFakeScript")
    } else {
      shared.set(script, forKey: "scene.keyboardFakeScript")
    }
    log.notice("scene fake script: \(script, privacy: .public) synchronize=\(shared.synchronize())")
  }

  /// zh-hant-01 Z5 scene hook: `-ShinsokuSceneChineseOutput tw|hk|hans|reset` writes the Chinese output setting
  /// `provider_settings.chineseOutput` into the shared keychain group as Settings › Chinese output + Save would
  /// (reset = removed = As recognized). Dart reads it at launch; the keyboard at each Record. Never touches a key.
  private static func applySceneChineseOutput(_ value: String?) {
    guard let value else { return }
    guard let group = KeychainGroupChannel.groups()?["shared"] else {
      log.error("scene chinese output: no shared keychain group in this build")
      return
    }
    let item: [CFString: Any] = [
      kSecClass: kSecClassGenericPassword,
      kSecAttrService: "flutter_secure_storage_service",
      kSecAttrAccount: "provider_settings.chineseOutput",
      kSecAttrAccessGroup: group,
    ]
    if value == "reset" {
      log.notice("scene chinese output reset: status=\(SecItemDelete(item as CFDictionary))")
      return
    }
    let data = Data(value.utf8)
    var status = SecItemUpdate(item as CFDictionary, [kSecValueData: data] as CFDictionary)
    if status == errSecItemNotFound {
      var add = item
      add[kSecValueData] = data
      add[kSecAttrAccessible] = kSecAttrAccessibleWhenUnlocked
      status = SecItemAdd(add as CFDictionary, nil)
    }
    log.notice("scene chinese output: \(value, privacy: .public) status=\(status)")
  }

  /// kb-inline-01 K7s scene hooks: `-ShinsokuSceneKeyboardFake on|off` sets / removes the App Group bool
  /// `scene.keyboardFake`; the Debug keyboard then records with a fake microphone and a scripted backend
  /// (`KeyboardSceneFake`, compiled only with SHINSOKU_SCENE_HOOKS). `-ShinsokuSceneRecordInKeyboard YES|NO|reset`
  /// writes the kill switch `kb.recordInKeyboard` (reset = removed = on), as Settings › Keyboard would.
  private static func applySceneKeyboardArguments(fake: String?, recordInKeyboard: String?) {
    guard fake != nil || recordInKeyboard != nil else { return }
    guard let shared = ProfileGroup.defaults else {
      log.error("scene keyboard args: App Group unavailable")
      return
    }
    switch fake {
    case "on": shared.set(true, forKey: "scene.keyboardFake")
    case "off": shared.removeObject(forKey: "scene.keyboardFake")
    default: break
    }
    switch recordInKeyboard {
    case "YES": shared.set(true, forKey: recordInKeyboardKey)
    case "NO": shared.set(false, forKey: recordInKeyboardKey)
    case "reset": shared.removeObject(forKey: recordInKeyboardKey)
    default: break
    }
    let synced = shared.synchronize()
    log.notice(
      "scene keyboard: fake=\(fake ?? "-", privacy: .public) recordInKeyboard=\(recordInKeyboard ?? "-", privacy: .public) synchronize=\(synced)"
    )
  }

  /// polish-01 P4 scene hooks: `-ShinsokuSceneKeyboardFakePolish model_unavailable|reset` sets / removes the App
  /// Group string `scene.keyboardFakePolish` (the Debug keyboard's fake polish then fails as a retired model);
  /// `-ShinsokuScenePolishModel <id>|reset` writes the post-processing model `provider_settings.polishModel` into the
  /// shared keychain group (pinned, M14) as Settings would, or removes it together with the keyboard's flag
  /// `provider_settings.polishModelUnavailable`. Never touches a key.
  private static func applyScenePolishArguments(fakePolish: String?, model: String?) {
    if let fakePolish, let shared = ProfileGroup.defaults {
      if fakePolish == "reset" {
        shared.removeObject(forKey: "scene.keyboardFakePolish")
      } else {
        shared.set(fakePolish, forKey: "scene.keyboardFakePolish")
      }
      log.notice("scene fake polish: \(fakePolish, privacy: .public) synchronize=\(shared.synchronize())")
    }
    guard let model else { return }
    guard let group = KeychainGroupChannel.groups()?["shared"] else {
      log.error("scene polish model: no shared keychain group in this build")
      return
    }
    func item(_ account: String) -> [CFString: Any] {
      [
        kSecClass: kSecClassGenericPassword,
        kSecAttrService: "flutter_secure_storage_service",
        kSecAttrAccount: account,
        kSecAttrAccessGroup: group,
      ]
    }
    if model == "reset" {
      let a = SecItemDelete(item("provider_settings.polishModel") as CFDictionary)
      let b = SecItemDelete(item("provider_settings.polishModelUnavailable") as CFDictionary)
      log.notice("scene polish model reset: status=\(a) flag=\(b)")
      return
    }
    let data = Data(model.utf8)
    var status = SecItemUpdate(item("provider_settings.polishModel") as CFDictionary,
                               [kSecValueData: data] as CFDictionary)
    if status == errSecItemNotFound {
      var add = item("provider_settings.polishModel")
      add[kSecValueData] = data
      add[kSecAttrAccessible] = kSecAttrAccessibleWhenUnlocked
      status = SecItemAdd(add as CFDictionary, nil)
    }
    log.notice("scene polish model: \(model, privacy: .public) status=\(status)")
  }

  /// release-01 R3 scene hook: `-ShinsokuSceneResetProfiles YES` deletes Dart's stored profile list
  /// (flutter_secure_storage: generic password, service `flutter_secure_storage_service`, account
  /// `voice_profiles.v1`) before the engine starts, so `VoiceProfileStore.load` creates the built-ins in the
  /// launch language again and publishes them for the keyboard. The region-defaults marker stays, so provider
  /// settings are untouched.
  private static func resetStoredProfiles() {
    let query: [CFString: Any] = [
      kSecClass: kSecClassGenericPassword,
      kSecAttrService: "flutter_secure_storage_service",
      kSecAttrAccount: "voice_profiles.v1",
    ]
    let status = SecItemDelete(query as CFDictionary)
    log.notice("scene reset profiles: status=\(status)")
  }

  private static func applySceneProfileArguments(resetSelection: Bool) {
    guard resetSelection else { return }
    guard let shared = ProfileGroup.defaults else {
      log.error("scene profile args: App Group unavailable")
      return
    }
    shared.removeObject(forKey: ProfileGroup.activeKey)
    log.notice("scene reset selection: synchronize=\(shared.synchronize())")
  }
#endif

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
#if DEBUG
    Self.applySceneLaunchArguments()
#endif
    // i18n-01 I4: the per-profile App Shortcuts list the profiles last published into the App Group.
    ShinsokuShortcutParameters.refresh()
    // pricing-01: Shinsoku Pro. The transaction listener starts at launch so no update is missed, and the
    // App Group mirror `pro.v1` is reconciled for the keyboard and the intents (E1–E4).
    ProStore.shared.start()
    // kb-inline-01 K5b: the keyboard's KB1 gate reads whether the app may use the mic (`kb.micDenied`). Written at
    // launch and whenever the app becomes active (a permission prompt or a change in Settings ends that way).
    MicPermissionMirror.write()
    NotificationCenter.default.addObserver(
      forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main
    ) { _ in MicPermissionMirror.write() }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    registerChannels(engineBridge.pluginRegistry)
  }

  /// App Group key of "Record inside the keyboard" (`KeyboardRecordSettings.recordInKeyboardKey` in the keyboard).
  static let recordInKeyboardKey = "kb.recordInKeyboard"

  /// The one place where Shinsoku's own platform channels are registered: keyboard bridge, profiles
  /// (profile-01), store (pricing-01), deep links, division regions (U4). Add new channels here.
  private func registerChannels(_ registry: FlutterPluginRegistry) {
    guard let registrar = registry.registrar(forPlugin: "ShinsokuHost") else {
      Self.log.error("registerChannels: no registrar")
      return
    }
    let messenger = registrar.messenger()

    let keyboardBridge = FlutterMethodChannel(
      name: "net.potafree.shinsoku/keyboard_bridge",
      binaryMessenger: messenger
    )
    keyboardBridge.setMethodCallHandler { call, result in
      switch call.method {
      case "publishLatestText":
        guard
          let arguments = call.arguments as? [String: Any],
          let text = arguments["text"] as? String,
          !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else {
          result(FlutterError(
            code: "invalid-arguments",
            message: "Missing latest text.",
            details: nil
          ))
          return
        }
        AppDelegate.publishLatestText(text)
        result(nil)
      case "recordInKeyboard":
        // kb-inline-01 K5a kill switch; the keyboard reads the same App Group key (KeyboardRecordSettings).
        result(ProfileGroup.defaults?.object(forKey: AppDelegate.recordInKeyboardKey) as? Bool)
      case "setRecordInKeyboard":
        guard let value = (call.arguments as? [String: Any])?["value"] as? Bool, let shared = ProfileGroup.defaults
        else {
          result(FlutterError(code: "invalid-arguments", message: "Missing value or App Group.", details: nil))
          return
        }
        shared.set(value, forKey: AppDelegate.recordInKeyboardKey)
        Self.log.notice("recordInKeyboard=\(value, privacy: .public)")
        result(nil)
#if DEBUG
      case "sceneLiveFixture":
        // live-01 T3 scene hook (Debug builds only): `-ShinsokuSceneLiveFixture <name>` makes recordings
        // replay a T1 streaming fixture instead of the microphone/provider. Release builds don't have this
        // case (FlutterMethodNotImplemented), and Dart also checks kDebugMode.
        let arguments = ProcessInfo.processInfo.arguments
        if let index = arguments.firstIndex(of: "-ShinsokuSceneLiveFixture"), arguments.indices.contains(index + 1) {
          result(arguments[index + 1])
        } else {
          result(nil)
        }
      case "sceneProFixture":
        // pricing-01 scene hook (Debug builds only): `-ShinsokuSceneProFixture owned|locked` swaps Dart's store
        // for a fake; `ProStore` writes the mirror from the same argument, so the keyboard and intents follow.
        result(ProStore.shared.fixture)
#endif
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    ProfileGroupChannel.register(messenger: messenger)
    // kb-inline-01 K4: the keyboard's recovery journals (Record screen's "Recovered" card).
    RecoveryJournalChannel.register(messenger: messenger)
    OnDeviceSpeechChannel.register(messenger: messenger)
    ProStore.shared.register(messenger: messenger)
    KeychainGroupChannel.register(messenger: messenger)

    let router = DeepLinkRouter(messenger: messenger)
    registrar.addSceneDelegate(router)
    deepLinks = router

    let regions = DivisionRegionHook(registrar: registrar)
    registrar.addSceneDelegate(regions)
    divisionRegions = regions
  }
}

/// Connects U4's `DivisionRegionStream` under scenes. `register(with:)` needs the FlutterViewController, which
/// may not be attached yet when the implicit engine initializes: register as soon as it is (now, or when
/// Flutter replays the scene connection, at the latest when the scene becomes active), and `attach()` on
/// every `sceneDidBecomeActive` (was `applicationDidBecomeActive` before the scene migration).
final class DivisionRegionHook: NSObject, FlutterSceneLifeCycleDelegate {
  private let stream = DivisionRegionStream()
  private weak var registrar: FlutterPluginRegistrar?
  private var registered = false

  init(registrar: FlutterPluginRegistrar) {
    self.registrar = registrar
    super.init()
    registerIfPossible(nil)
  }

  func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions?
  ) -> Bool {
    registerIfPossible(scene)
    return false
  }

  func sceneDidBecomeActive(_ scene: UIScene) {
    registerIfPossible(scene)
    stream.attach()
  }

  private func registerIfPossible(_ scene: UIScene?) {
    guard !registered else { return }
    let fromRegistrar = registrar?.viewController as? FlutterViewController
    let fromScene = (scene as? UIWindowScene)?.windows.first?.rootViewController as? FlutterViewController
    guard let controller = fromRegistrar ?? fromScene else { return }
    stream.register(with: controller)
    registered = true
  }
}

/// App links (`<scheme>://`, scheme per flavor: `ProfileGroup.urlScheme`) → Dart over `net.potafree.shinsoku/deep_link`,
/// same protocol as before the scene migration: Dart calls `consumeInitialURL` for the launch link and `scheme`
/// for the expected scheme; the host also invokes `openURL` (after
/// 0.4 s on a cold launch; immediately plus one retry after 0.4 s while running, until Dart consumed it).
/// Returning true keeps Flutter's own deep-link routing out of these links, as before.
final class DeepLinkRouter: NSObject, FlutterSceneLifeCycleDelegate {
  private static let scheme = ProfileGroup.urlScheme
  private let channel: FlutterMethodChannel
  private var pendingDeepLink: String?

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "net.potafree.shinsoku/deep_link", binaryMessenger: messenger)
    super.init()
    channel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "consumeInitialURL":
        result(self?.pendingDeepLink)
        self?.pendingDeepLink = nil
      case "scheme":
        result(Self.scheme.isEmpty ? nil : Self.scheme)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// Cold launch: Flutter replays the connection options to scene delegates added during engine setup.
  func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions?
  ) -> Bool {
    guard let url = Self.shinsokuURL(in: connectionOptions?.urlContexts ?? []) else {
      return false
    }
    let link = url.absoluteString
    pendingDeepLink = link
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
      self?.channel.invokeMethod("openURL", arguments: link)
    }
    return true
  }

  /// Link opened while the app runs or is suspended.
  func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) -> Bool {
    guard let url = Self.shinsokuURL(in: URLContexts) else {
      return false
    }
    let link = url.absoluteString
    pendingDeepLink = link
    channel.invokeMethod("openURL", arguments: link)
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
      guard let self, self.pendingDeepLink == link else {
        return
      }
      self.channel.invokeMethod("openURL", arguments: link)
    }
    return true
  }

  private static func shinsokuURL(in contexts: Set<UIOpenURLContext>) -> URL? {
    contexts.first { !scheme.isEmpty && $0.url.scheme == scheme }?.url
  }
}

/// profile-01 P1: the profile list (ids and names only) and the active selection, mirrored by Dart
/// (`mobile/lib/services/active_profile.dart`) into the App Group so the keyboard and App Intents agree.
/// Keys: `profiles.v1` (JSON array of `{id, name}`), `activeProfile.v1` (JSON object
/// `{profileId, source, at}`). Both are re-serialized here with only those fields, so prompt text or keys
/// can never land in the group even if Dart sent them. Values are JSON strings.
enum ProfileGroupChannel {
  static let channelName = "net.potafree.shinsoku/profiles"
  private static let log = Logger(subsystem: "net.potafree.shinsoku.app", category: "profiles")

  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: channelName, binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      guard let shared = ProfileGroup.defaults else {
        result(FlutterError(code: "no-app-group", message: "App Group unavailable.", details: nil))
        return
      }
      let arguments = call.arguments as? [String: Any]
      switch call.method {
      case "publishProfiles":
        guard let list = ProfileGroup.sanitizedProfiles(arguments?["profiles"] as? String) else {
          result(FlutterError(code: "invalid-arguments", message: "Bad profile list.", details: nil))
          return
        }
        let changed = shared.string(forKey: ProfileGroup.profilesKey) != list
        shared.set(list, forKey: ProfileGroup.profilesKey)
        log.notice("publishProfiles: bytes=\(list.utf8.count) changed=\(changed)")
        // i18n-01 I4: a renamed, added or deleted profile updates the ready-made shortcuts.
        if changed { ShinsokuShortcutParameters.refresh() }
        result(nil)
      case "setActive":
        guard let selection = ProfileGroup.sanitizedSelection(arguments?["selection"] as? String) else {
          result(FlutterError(code: "invalid-arguments", message: "Bad selection.", details: nil))
          return
        }
        shared.set(selection, forKey: ProfileGroup.activeKey)
        log.notice("setActive: bytes=\(selection.utf8.count)")
        result(nil)
      case "readActive":
        result(shared.string(forKey: ProfileGroup.activeKey))
      case "setFieldRules":
        guard let rules = ProfileGroup.sanitizedFieldRules(arguments?["rules"] as? String) else {
          result(FlutterError(code: "invalid-arguments", message: "Bad field rules.", details: nil))
          return
        }
        shared.set(rules, forKey: ProfileGroup.fieldRulesKey)
        log.notice("setFieldRules: bytes=\(rules.utf8.count)")
        result(nil)
      case "systemMajorVersion":
        result(Int(UIDevice.current.systemVersion.split(separator: ".").first ?? "") ?? 0)
      case "openShortcuts":
        guard let url = URL(string: "shortcuts://") else {
          result(false)
          return
        }
        UIApplication.shared.open(url, options: [:]) { opened in result(opened) }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}

/// kb-inline-01 K2: the full keychain access-group names for Dart (`shared_keychain.dart`), from Info.plist
/// (`$(AppIdentifierPrefix)` expanded at build time). `shared` is listed by the app and the keyboard; `legacy` is
/// the app's own group, where items without a group were written before K2 (`<team>.<bundle id>`); per flavor,
/// shared = legacy + `.shared` (mobile/ios/Flavor.xcconfig). Returns nil when a name was not expanded or the two
/// disagree, so Dart leaves every item where it is.
enum KeychainGroupChannel {
  static let channelName = "net.potafree.shinsoku/keychain"

  static func groups(_ info: [String: Any]? = Bundle.main.infoDictionary) -> [String: String]? {
    guard
      let shared = info?["ShinsokuKeychainGroup"] as? String,
      let legacy = info?["ShinsokuKeychainLegacyGroup"] as? String,
      isTeamPrefixed(legacy), shared == legacy + ".shared"
    else { return nil }
    return ["shared": shared, "legacy": legacy]
  }

  /// `<10-character team id>.<bundle id>` with the team prefix expanded (both flavors: Flavor.xcconfig).
  static func isTeamPrefixed(_ group: String) -> Bool {
    group.range(of: #"^[A-Z0-9]{10}\.[A-Za-z0-9][A-Za-z0-9.-]*$"#, options: .regularExpression) != nil
  }

  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: channelName, binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "groups":
        #if DEBUG
          // K2 upgrade check on one dev install: launched with `-ShinsokuKeychainPreK2` the app behaves as before
          // K2 (no groups → Dart reads and writes ungrouped); the next normal launch migrates.
          if ProcessInfo.processInfo.arguments.contains("-ShinsokuKeychainPreK2") {
            result(nil)
            return
          }
        #endif
        result(groups())
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}

/// kb-inline-01 K5b: mirrors the app's microphone permission into the App Group for the keyboard's KB1 gate
/// (`KeyboardRecordSettings.micDeniedKey`): denied → true (the Record key shows "Open Shinsoku · to allow the mic"),
/// granted → false, not asked yet → removed (unknown counts as allowed; the page then reports `NotAllowedError`).
enum MicPermissionMirror {
  static let key = "kb.micDenied"
  private static let log = Logger(subsystem: "net.potafree.shinsoku.app", category: "keyboard")

  enum Permission { case granted, denied, undetermined }

  /// The App Group value for a permission; nil = remove the key.
  static func value(_ permission: Permission) -> Bool? {
    switch permission {
    case .granted: return false
    case .denied: return true
    case .undetermined: return nil
    }
  }

  static var current: Permission {
    if #available(iOS 17.0, *) {
      switch AVAudioApplication.shared.recordPermission {
      case .granted: return .granted
      case .denied: return .denied
      default: return .undetermined
      }
    }
    switch AVAudioSession.sharedInstance().recordPermission {
    case .granted: return .granted
    case .denied: return .denied
    default: return .undetermined
    }
  }

  static func write(_ permission: Permission = current, to shared: UserDefaults? = ProfileGroup.defaults) {
    guard let shared else { return }
    if let denied = value(permission) {
      guard shared.object(forKey: key) as? Bool != denied else { return }
      shared.set(denied, forKey: key)
    } else {
      guard shared.object(forKey: key) != nil else { return }
      shared.removeObject(forKey: key)
    }
    log.notice("micDenied=\(value(permission).map(String.init) ?? "unknown", privacy: .public)")
  }
}
