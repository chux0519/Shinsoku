import Foundation

/// kb-inline-01 K3: the provider settings and active profile the keyboard records and polishes with, read from
/// the shared keychain group (K2, `KeychainKeys`). Field names and defaults mirror `ProviderSettings` and
/// `VoiceProfile` in Dart (`mobile/lib/services/provider_settings.dart`, `voice_profiles.dart`); the shared
/// fixtures under `mobile/test/fixtures/providers/` use the same names. Foundation only (host-compilable).
struct KeyboardProviderConfig {
    static let realtime = "realtime"

    var speechProvider = "bailian"
    var textTransformEnabled = true
    var bailianAsrMode = KeyboardProviderConfig.realtime
    var bailianApiBase = "https://dashscope.aliyuncs.com/compatible-mode/v1"
    var bailianApiKey = KeychainKeys.ProviderKey.missing
    var bailianTextModel = "qwen-flash"
    var bailianRealtimeUrl = "wss://dashscope.aliyuncs.com/api-ws/v1/inference"
    var bailianRealtimeModel = "fun-asr-realtime"
    var sonioxApiKey = KeychainKeys.ProviderKey.missing
    var sonioxModel = "stt-rt-v4"
    var sonioxLanguageHints: [String] = []
    var bailianLanguageHint = ""

    var usesSoniox: Bool { speechProvider == "soniox" }

    /// The active provider's key is there (KB1: otherwise the app path).
    var activeKeyPresent: Bool { usesSoniox ? sonioxApiKey.isPresent : bailianApiKey.isPresent }

    /// Only streaming recognition runs in the keyboard; Bailian's batch Qwen-ASR mode takes the app path.
    var streamsInKeyboard: Bool { usesSoniox || bailianAsrMode == KeyboardProviderConfig.realtime }

    /// Same rule as `RealTranscriptionService._completeResult`: polishing needs the switch and a Bailian key.
    var polishes: Bool { textTransformEnabled && bailianApiKey.isPresent }

    /// Builds the config from shared items; `read(name)` gets `provider_settings.<name>`. Absent → default.
    static func load(read: (String) -> String?) -> KeyboardProviderConfig {
        var c = KeyboardProviderConfig()
        func string(_ name: String, _ fallback: String) -> String { read(name) ?? fallback }
        c.speechProvider = string("speechProvider", c.speechProvider)
        if let raw = read("textTransformEnabled") { c.textTransformEnabled = raw == "true" }
        c.bailianAsrMode = string("bailianAsrMode", c.bailianAsrMode)
        c.bailianApiBase = string("bailianApiBase", c.bailianApiBase)
        c.bailianApiKey = KeychainKeys.ProviderKey(value: read("bailianApiKey") ?? "")
        c.bailianTextModel = string("bailianTextModel", c.bailianTextModel)
        c.bailianRealtimeUrl = string("bailianRealtimeUrl", c.bailianRealtimeUrl)
        c.bailianRealtimeModel = string("bailianRealtimeModel", c.bailianRealtimeModel)
        c.sonioxApiKey = KeychainKeys.ProviderKey(value: read("sonioxApiKey") ?? "")
        c.sonioxModel = string("sonioxModel", c.sonioxModel)
        c.sonioxLanguageHints = decodeHints(read("sonioxLanguageHints"))
        c.bailianLanguageHint = string("bailianLanguageHint", c.bailianLanguageHint)
        return c
    }

    /// From the shared keychain group (needs Full Access; without it every key reads as missing).
    static func loadShared(group: String? = KeychainKeys.sharedGroup()) -> KeyboardProviderConfig {
        load { KeychainKeys.readString("provider_settings.\($0)", group: group) }
    }

    /// `ProviderSettingsStore.decodeHints`.
    static func decodeHints(_ raw: String?) -> [String] {
        (raw ?? "").split(separator: ",", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }
}

/// `CommitSuffix` (Dart `capture_types.dart`).
enum KeyboardCommitSuffix: String {
    case none, space, newline

    /// `withCommitSuffix`: trimmed text plus the suffix.
    func apply(_ text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        switch self {
        case .none: return trimmed
        case .space: return trimmed + " "
        case .newline: return trimmed + "\n"
        }
    }
}

/// The part of a `VoiceProfile` the keyboard needs to polish and insert.
struct KeyboardPolishProfile: Equatable {
    let id: String
    let intent: String
    let commitSuffix: KeyboardCommitSuffix
    /// `VoiceProfile.autoCommit` (K5a, #55): on = insert on Stop + Undo; off = review, then insert. Absent → true.
    var autoCommit: Bool = true

    static let storageKey = "voice_profiles.v1"

    /// The profile with `id` from the stored list (`VoiceProfile.toJson` entries), else the first one. Nil when
    /// the list is missing or unreadable, or the chosen entry has no prompt (corrupt data: the app path, which
    /// repairs it, is safer than polishing with an empty prompt).
    static func resolve(id: String?, json: String?) -> KeyboardPolishProfile? {
        guard
            let data = json?.data(using: .utf8),
            let list = (try? JSONSerialization.jsonObject(with: data)) as? [Any]
        else { return nil }
        let entries = list.compactMap { $0 as? [String: Any] }
        let entry = entries.first { ($0["id"] as? String) == id && id != nil } ?? entries.first
        guard let entry, let intent = entry["intent"] as? String else { return nil }
        let suffix = (entry["commitSuffix"] as? String).flatMap(KeyboardCommitSuffix.init(rawValue:)) ?? .space
        return KeyboardPolishProfile(id: entry["id"] as? String ?? "", intent: intent, commitSuffix: suffix,
                                     autoCommit: entry["autoCommit"] as? Bool ?? true)
    }

    static func loadShared(id: String?, group: String? = KeychainKeys.sharedGroup()) -> KeyboardPolishProfile? {
        resolve(id: id, json: KeychainKeys.readString(storageKey, group: group))
    }
}
