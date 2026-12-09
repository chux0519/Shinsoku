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
    var sonioxModel = "stt-rt-v6"
    /// provider-import-01: `ProviderSettings.sonioxRealtimeUrl` (a relay may mirror the official route).
    var sonioxRealtimeUrl = ProviderWire.sonioxRealtimeURL.absoluteString
    var sonioxLanguageHints: [String] = []
    var bailianLanguageHint = ""
    /// polish-01: post-processing provider (`ProviderSettings.polish*`). Empty = not set yet: the pre-polish-01
    /// Bailian values (same migration rule as Dart's `effectivePolish*`).
    var polishPreset = ""
    var polishApiBase = ""
    var polishApiKey = KeychainKeys.ProviderKey.missing
    var polishModel = ""
    /// zh-hant-01: Chinese output (`ProviderSettings.chineseOutput`): "" As recognized (absent = 1.1.0 behaviour),
    /// `hans`, `tw`, `hk`. Converted by `ZhScriptBackend` / `PolishClient` with `ZhScriptConverter`.
    var chineseOutput = ""

    var usesSoniox: Bool { speechProvider == "soniox" }

    /// The active provider's key is there (KB1: otherwise the app path).
    var activeKeyPresent: Bool { usesSoniox ? sonioxApiKey.isPresent : bailianApiKey.isPresent }

    /// Only streaming recognition runs in the keyboard; Bailian's batch Qwen-ASR mode takes the app path.
    var streamsInKeyboard: Bool { usesSoniox || bailianAsrMode == KeyboardProviderConfig.realtime }

    var effectivePolishPreset: String {
        polishPreset.isEmpty ? PolishWire.legacyPreset(bailianApiBase) : PolishWire.preset(polishPreset).id
    }
    var effectivePolishBase: String { PolishWire.normalizeBase(polishApiBase.isEmpty ? bailianApiBase : polishApiBase) }
    var effectivePolishModel: String {
        (polishModel.isEmpty ? bailianTextModel : polishModel).trimmingCharacters(in: .whitespacesAndNewlines)
    }
    /// Own key, else the recognition key with a Bailian preset ("same as recognition"), else missing.
    var effectivePolishKey: KeychainKeys.ProviderKey {
        if polishApiKey.isPresent { return KeychainKeys.ProviderKey(value: polishApiKey.trimmedValue) }
        return PolishWire.preset(effectivePolishPreset).usesBailianKey
            ? KeychainKeys.ProviderKey(value: bailianApiKey.trimmedValue) : .missing
    }
    var polishOnLocalNetwork: Bool { PolishWire.baseIssues(effectivePolishBase).contains(.localNetwork) }

    /// `ProviderSettings.polishConfigured`: the switch, a model, and a key (or a LAN server, which the keyboard
    /// then reports as unavailable here instead of skipping polishing silently).
    var polishes: Bool {
        textTransformEnabled && !effectivePolishModel.isEmpty && (effectivePolishKey.isPresent || polishOnLocalNetwork)
    }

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
        c.sonioxRealtimeUrl = string("sonioxRealtimeUrl", c.sonioxRealtimeUrl)
        c.sonioxLanguageHints = decodeHints(read("sonioxLanguageHints"))
        c.bailianLanguageHint = string("bailianLanguageHint", c.bailianLanguageHint)
        c.polishPreset = string("polishPreset", "")
        c.polishApiBase = string("polishApiBase", "")
        c.polishApiKey = KeychainKeys.ProviderKey(value: read("polishApiKey") ?? "")
        c.polishModel = string("polishModel", "")
        c.chineseOutput = string("chineseOutput", "")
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

/// polish-01: presets, base URL rules and quirks for post-processing; a port of `mobile/lib/services/
/// polish_provider.dart` checked against the same fixtures (`providers/polish.json`, `polish_rules.json`).
enum PolishWire {
    struct Quirks {
        var enableThinkingFalse = false
        var temperatureZero = true
    }

    struct Preset {
        let id: String
        let quirks: Quirks
        var usesBailianKey = false
    }

    static let bailianCN = "bailian_cn"
    static let bailianIntl = "bailian_intl"
    static let custom = "custom"
    static let optionalFields = ["enable_thinking", "temperature"]

    /// Ids and quirks as in `polishPresets` (labels and default models live in the app only).
    static let presets: [Preset] = [
        Preset(id: bailianCN, quirks: Quirks(enableThinkingFalse: true), usesBailianKey: true),
        Preset(id: bailianIntl, quirks: Quirks(enableThinkingFalse: true), usesBailianKey: true),
        Preset(id: "deepseek", quirks: Quirks(temperatureZero: false)),
        Preset(id: "moonshot_cn", quirks: Quirks()),
        Preset(id: "moonshot_intl", quirks: Quirks()),
        Preset(id: "siliconflow", quirks: Quirks()),
        Preset(id: "openrouter", quirks: Quirks()),
        Preset(id: "openai", quirks: Quirks()),
        Preset(id: "groq", quirks: Quirks()),
        Preset(id: custom, quirks: Quirks()),
    ]

    /// Unknown ids are Custom.
    static func preset(_ id: String) -> Preset { presets.first { $0.id == id } ?? presets.last! }

    static func legacyPreset(_ bailianApiBase: String) -> String {
        bailianApiBase.contains("dashscope-intl") ? bailianIntl : bailianCN
    }

    static func normalizeBase(_ raw: String) -> String {
        var base = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        func dropSlashes() { while base.hasSuffix("/") { base.removeLast() } }
        dropSlashes()
        for suffix in ["/chat/completions", "/models"] where base.lowercased().hasSuffix(suffix) {
            base.removeLast(suffix.count)
            dropSlashes()
        }
        return base
    }

    enum BaseIssue: String { case invalid, insecure, noVersion = "no_version", localNetwork = "local_network" }

    static func isLocalNetworkHost(_ host: String) -> Bool {
        let h = host.lowercased()
        if h == "localhost" || h.hasSuffix(".local") || h == "::1" { return true }
        if h.hasPrefix("fc") || h.hasPrefix("fd") { return h.contains(":") }
        let parts = h.split(separator: ".", omittingEmptySubsequences: false).map { Int($0) }
        guard parts.count == 4, parts.allSatisfy({ ($0 ?? -1) >= 0 && ($0 ?? 256) <= 255 }) else { return false }
        let a = parts[0]!, b = parts[1]!
        return a == 10 || a == 127 || (a == 172 && (16...31).contains(b)) || (a == 192 && b == 168)
            || (a == 169 && b == 254)
    }

    static func baseIssues(_ base: String) -> Set<BaseIssue> {
        guard let url = URLComponents(string: normalizeBase(base)), let scheme = url.scheme?.lowercased(),
            scheme == "https" || scheme == "http", let host = url.host, !host.isEmpty
        else { return [.invalid] }
        var issues: Set<BaseIssue> = []
        let local = isLocalNetworkHost(host.trimmingCharacters(in: CharacterSet(charactersIn: "[]")))
        if local { issues.insert(.localNetwork) }
        if scheme == "http", !local { issues.insert(.insecure) }
        if url.path.range(of: #"/v\d+[a-z0-9]*(/|$)"#, options: .regularExpression) == nil { issues.insert(.noVersion) }
        return issues
    }

    /// zh-hant-01: the polish system prompt line for a Chinese output value (`zhPromptLine` in Dart, shared fixture
    /// `zh_hant/prompt_lines.json`); nil for As recognized and unknown values.
    static func chineseOutputLine(_ value: String) -> String? {
        switch value {
        case "tw": return "Write Chinese in Traditional Chinese as used in Taiwan (台灣繁體中文與台灣用語), for example 軟體, 影片, 資訊, 網路, 列印, 檔案. Leave other languages as they are."
        case "hk": return "Write Chinese in Traditional Chinese as used in Hong Kong (香港繁體中文). Leave other languages as they are."
        case "hans": return "Write Chinese in Simplified Chinese (简体中文). Leave other languages as they are."
        default: return nil
        }
    }

    static func isReasoningModel(_ model: String) -> Bool {
        let id = String(model.lowercased().split(separator: "/", omittingEmptySubsequences: false).last ?? "")
        return id.range(of: #"^(o\d|gpt-5)"#, options: .regularExpression) != nil || id.contains("reasoner")
            || id.contains("thinking") || id.range(of: #"(^|[-_])r1([-_:]|$)"#, options: .regularExpression) != nil
    }
}
