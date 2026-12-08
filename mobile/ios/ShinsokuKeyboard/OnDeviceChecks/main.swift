import Foundation

// kb-inline-01 K8 host checks (not part of any Xcode target): the locale rule (same cases as the Dart test
// mobile/test/services/on_device_speech_test.dart), installed-locale matching, the keyboard's availability rule,
// the route table of the K5b ↔ K8 contract, and — when this Mac has the model — a real recognition of a 16 kHz
// PCM16 clip through `OnDeviceRecognizer` / `OnDeviceDictationBackend` (the same path as the keyboard).
// Run: mobile/ios/ShinsokuKeyboard/OnDeviceChecks/run.sh [clip.pcm locale expected-words]

var failures = 0
func check(_ condition: Bool, _ name: String, line: Int = #line) {
    if !condition {
        failures += 1
        print("FAIL \(name) (line \(line))")
    }
}

// MARK: Locale rule (decision 4)

func preferred(_ provider: String, soniox: [String] = [], bailian: String = "", device: [String]) -> String {
    OnDeviceSpeech.preferredLocaleId(provider: provider, sonioxHints: soniox, bailianHint: bailian,
                                     deviceLanguages: device)
}
check(preferred("soniox", soniox: ["ja", "en"], device: ["de-DE"]) == "ja", "soniox hint")
check(preferred("bailian", bailian: "zh", device: ["de-DE"]) == "zh", "bailian hint")
check(preferred("bailian", device: ["de_de"]) == "de-DE", "device fallback")
check(preferred("ondevice", soniox: [" "], bailian: "ko", device: ["en-US"]) == "ko", "ondevice: soniox blank → bailian")
check(preferred("ondevice", device: []) == "en-US", "nothing → en-US")
check(OnDeviceSpeech.normalize("zh_hant_tw") == "zh-Hant-TW", "normalize script")
check(OnDeviceSpeech.normalize("EN-us") == "en-US", "normalize case")

// MARK: Installed-locale matching

let installed = ["en-US", "zh-CN", "zh-TW", "ja-JP"]
check(OnDeviceSpeech.match("en-US", installed: installed) == "en-US", "exact")
check(OnDeviceSpeech.match("en", installed: installed) == "en-US", "language only")
check(OnDeviceSpeech.match("en-GB", installed: installed) == "en-US", "other region, same language")
check(OnDeviceSpeech.match("zh-Hant", installed: installed) == "zh-TW", "zh-Hant → zh-TW")
check(OnDeviceSpeech.match("zh-HK", installed: installed) == "zh-TW", "zh-HK → Traditional")
check(OnDeviceSpeech.match("zh-Hans-CN", installed: installed) == "zh-CN", "zh-Hans-CN → zh-CN")
check(OnDeviceSpeech.match("zh-Hant", installed: ["zh-CN"]) == nil, "never Simplified for Traditional")
check(OnDeviceSpeech.match("ko", installed: installed) == nil, "not installed")
check(OnDeviceSpeech.match("ja", installed: []) == nil, "empty list")

// MARK: Availability (keyboard)

let enough = OnDeviceSpeech.startMinimum
check(OnDeviceSpeech.status(localeId: "en", osSupported: false, installed: installed, freeMemory: enough) == .needsIOS26,
      "old OS first")
check(OnDeviceSpeech.status(localeId: "ko", osSupported: true, installed: installed, freeMemory: enough)
      == .localeNotInstalled, "locale")
check(OnDeviceSpeech.status(localeId: "en", osSupported: true, installed: installed, freeMemory: enough - 1)
      == .lowMemory, "memory below the 60 MB gate")
check(OnDeviceSpeech.status(localeId: "en", osSupported: true, installed: installed, freeMemory: enough) == .available,
      "available")
check(OnDeviceSpeech.startMinimum == 60 << 20, "decision 3: 60 MB")

let suite = "k8-checks-\(getpid())"
let defaults = UserDefaults(suiteName: suite)!
defaults.set(["en-US"], forKey: OnDeviceSpeech.localesKey)
let appGroup = AppGroupOnDeviceAvailability(defaults: defaults, freeMemory: { enough }, osSupported: true)
check(appGroup.onDeviceStatus(locale: Locale(identifier: "en")) == .available, "App Group list read")
check(appGroup.onDeviceStatus(locale: Locale(identifier: "ja")) == .localeNotInstalled, "App Group list miss")
defaults.removePersistentDomain(forName: suite)

// MARK: Routes (contract)

func config(_ provider: String, key: Bool = true, mode: String = KeyboardProviderConfig.realtime) -> KeyboardProviderConfig {
    var c = KeyboardProviderConfig()
    c.speechProvider = provider
    c.bailianAsrMode = mode
    c.bailianApiKey = KeychainKeys.ProviderKey(value: key ? "example-key" : "")
    c.sonioxApiKey = KeychainKeys.ProviderKey(value: key ? "example-key" : "")
    return c
}
typealias Row = (provider: String, key: Bool, mode: String, offline: Bool, status: OnDeviceStatus, route: BackendRoute?)
let rt = KeyboardProviderConfig.realtime
let table: [Row] = [
    ("soniox", true, rt, false, .available, .cloud),
    ("soniox", false, rt, false, .available, nil), // no key, online: app path (never on-device unasked)
    ("bailian", true, "qwen", false, .available, nil), // batch mode: app path
    ("soniox", true, rt, true, .available, .onDeviceOffline), // decision 2
    ("bailian", false, rt, true, .available, .onDeviceOffline),
    ("soniox", true, rt, true, .localeNotInstalled, nil), // offline, can't: app / journal path
    ("soniox", true, rt, true, .lowMemory, nil),
    ("ondevice", false, rt, false, .available, .onDevice(chosen: true)),
    ("ondevice", false, rt, true, .available, .onDevice(chosen: true)),
    ("ondevice", true, rt, false, .needsIOS26, nil),
    ("ondevice", true, rt, false, .localeNotInstalled, nil),
    ("ondevice", true, rt, false, .lowMemory, nil),
]
for r in table {
    let got = KeyboardBackendFactory.route(config: config(r.provider, key: r.key, mode: r.mode), offline: r.offline,
                                           onDeviceStatus: r.status)
    check(got == r.route, "route \(r)")
}
check(BackendRoute.onDeviceOffline.polishes(config("soniox")) == false, "offline never polishes")
check(BackendRoute.onDevice(chosen: true).polishes(config("ondevice")) == true, "chosen + Bailian key polishes")
check(BackendRoute.onDevice(chosen: true).polishes(config("ondevice", key: false)) == false, "no key, no polish")
check(BackendRoute.onDeviceOffline.providerName(config("soniox")) == "ondevice", "journal names on-device")
check(BackendRoute.cloud.providerName(config("soniox")) == "soniox", "journal names cloud")
check(OnDeviceSpeech.tidy("准备好 ，开始 。") == "准备好，开始。", "zh space before full-width punctuation")

struct FixedAvailability: KeyboardOnDeviceAvailability {
    let status: OnDeviceStatus
    func onDeviceStatus(locale: Locale) -> OnDeviceStatus { status }
}
let made = KeyboardBackendFactory.make(config: config("ondevice"), offline: false,
                                       onDevice: FixedAvailability(status: .available))
check(made?.route == .onDevice(chosen: true), "make: on-device route")
check(made.map { $0.backend is OnDeviceDictationBackend } == true, "make: on-device backend")
check(KeyboardBackendFactory.make(config: config("soniox"), offline: false,
                                  onDevice: FixedAvailability(status: .needsIOS26))?.route == .cloud, "make: cloud")
check(KeyboardBackendFactory.make(config: config("ondevice"), offline: false,
                                  onDevice: FixedAvailability(status: .lowMemory)) == nil, "make: nil")

// zh-hant-01: the Chinese output setting picks the on-device locale (shared fixture with Dart).
let zhLocaleFixture = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
    .appendingPathComponent("../../../test/fixtures/zh_hant/ondevice_locale.json")
if let data = try? Data(contentsOf: zhLocaleFixture),
   let cases = (try? JSONSerialization.jsonObject(with: data) as? [String: Any])?["cases"] as? [[String]] {
    for c in cases {
        check(OnDeviceSpeech.chineseOutputLocale(c[0], c[1]) == c[2], "chineseOutputLocale \(c)")
    }
    var tw = config("ondevice")
    tw.chineseOutput = "tw"
    tw.bailianLanguageHint = "zh"
    check(KeyboardBackendFactory.onDeviceLocale(tw, deviceLanguages: ["en-US"]).identifier == "zh-TW",
          "Taiwan output records with zh-TW")
} else {
    check(false, "ondevice_locale.json readable")
}

print(failures == 0 ? "rules: all passed" : "rules: \(failures) failed")

// MARK: Real recognition on this Mac (optional)

let args = CommandLine.arguments
if args.count >= 4 {
    let pcm = (try? Data(contentsOf: URL(fileURLWithPath: args[1]))) ?? Data()
    let locale = args[2]
    // CJK: characters (CER-like); otherwise words.
    let cjk = locale.hasPrefix("zh") || locale.hasPrefix("ja")
    let expected = cjk ? args[3].map(String.init) : args[3].lowercased().split(separator: " ").map(String.init)
    let status = await OnDeviceRecognizer.status(localeId: locale)
    if status != .installed {
        print("SKIP real recognition: \(locale) is \(status.rawValue) on this Mac")
    } else {
        let backend = OnDeviceDictationBackend(localeId: locale, polisher: nil)
        final class Box: @unchecked Sendable {
            var committed = ""
            var pending = ""
            var events: [String] = []
            var firstPartial: Date?
        }
        let box = Box()
        let start = Date()
        backend.startRecognition { event in
            switch event {
            case .partial(let w):
                box.pending = w
                if box.firstPartial == nil, !w.isEmpty { box.firstPartial = Date() }
                box.events.append("partial")
            case .final(let w):
                box.committed += w
                box.pending = ""
                box.events.append("final")
            case .done:
                box.events.append("done")
            case .dropped:
                box.events.append("dropped")
            case .rejected:
                box.events.append("rejected")
            }
        }
        // Real time: 85 ms chunks like WebAudioRecorder (2720 bytes at 16 kHz PCM16).
        let chunk = 2720
        var offset = 0
        while offset < pcm.count {
            backend.sendAudio(pcm.subdata(in: offset ..< min(offset + chunk, pcm.count)))
            offset += chunk
            try? await Task.sleep(nanoseconds: 85_000_000)
        }
        let stop = Date()
        backend.finishRecognition()
        for _ in 0 ..< 200 where box.events.last != "done" && box.events.last != "dropped" {
            try? await Task.sleep(nanoseconds: 100_000_000)
        }
        let text = (box.committed + box.pending).lowercased()
        let words = cjk ? text.map(String.init)
            : text.components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty }
        let hits = expected.filter(words.contains).count
        print("real: locale=\(locale) text=\"\(box.committed + box.pending)\"")
        print("real: events partial=\(box.events.filter { $0 == "partial" }.count) "
              + "final=\(box.events.filter { $0 == "final" }.count) end=\(box.events.last ?? "-") "
              + "firstPartial=\(box.firstPartial.map { Int($0.timeIntervalSince(start) * 1000) } ?? -1)ms "
              + "finalAfterStop=\(Int(Date().timeIntervalSince(stop) * 1000))ms")
        check(box.events.last == "done", "real: ends with done")
        check(box.events.contains("partial"), "real: streams partials")
        check(hits * 10 >= expected.count * 8, "real: ≥ 80 % of the expected words (\(hits)/\(expected.count))")
        // Cancel: no events after cancel.
        let cancelled = OnDeviceDictationBackend(localeId: locale, polisher: nil)
        let after = Box()
        cancelled.startRecognition { _ in after.events.append("event") }
        cancelled.sendAudio(pcm.prefix(32_000))
        cancelled.cancelRecognition()
        try? await Task.sleep(nanoseconds: 1_500_000_000)
        check(after.events.isEmpty, "real: nothing after cancel")
    }
}

print(failures == 0 ? "OnDeviceChecks: all passed" : "OnDeviceChecks: \(failures) failed")
exit(failures == 0 ? 0 : 1)
