import Foundation

/// kb-inline-01 K3: wire shapes of the recognition and polish providers, and the transcript trackers — a Swift
/// port of `mobile/lib/services/transcription_service.dart` and `live_transcript.dart`. Pure functions only
/// (no sockets), so `ClientChecks` runs them on the Mac against the shared fixtures in
/// `mobile/test/fixtures/providers/` and `mobile/test/fixtures/streaming/`, the same files Dart tests.
/// Keep both sides in step. Nothing here logs; keys only go into headers.
enum ProviderWire {
    /// Default of `KeyboardProviderConfig.sonioxRealtimeUrl`.
    static let sonioxRealtimeURL = URL(string: "wss://stt-rt.soniox.com/transcribe-websocket")!
    static let sampleRate = 16000
    static let numChannels = 1
    static let userAgent = "Shinsoku-Mobile/1.0"

    // MARK: Soniox

    /// Handshake headers of a Soniox realtime session: the key goes here, never in the config frame (Soniox
    /// deprecated `api_key`; a relay can then connect upstream at once).
    static func sonioxHeaders(_ c: KeyboardProviderConfig) -> [String: String] {
        ["Authorization": "Bearer \(c.sonioxApiKey.value)"]
    }

    /// First frame of a Soniox realtime session (`SonioxLiveSession.start`, PCM streaming).
    static func sonioxConfig(_ c: KeyboardProviderConfig, sampleRate: Int = sampleRate) -> [String: Any] {
        var frame: [String: Any] = [
            "model": c.sonioxModel,
            "audio_format": "pcm_s16le",
            "sample_rate": sampleRate,
            "num_channels": numChannels,
            "enable_endpoint_detection": true,
            "max_endpoint_delay_ms": 900,
            "client_reference_id": "shinsoku-mobile-live-recording",
        ]
        if !c.sonioxLanguageHints.isEmpty { frame["language_hints"] = c.sonioxLanguageHints }
        return frame
    }

    /// Soniox ends the audio with an empty text frame.
    static let sonioxFinishFrame = ""

    // MARK: Bailian (Fun-ASR realtime)

    static func bailianHeaders(_ c: KeyboardProviderConfig) -> [String: String] {
        ["Authorization": "Bearer \(c.bailianApiKey.value)", "user-agent": userAgent]
    }

    /// `bailianRunTaskParameters`: `language_hints` takes one value; none = auto-detect.
    static func bailianRunTask(_ c: KeyboardProviderConfig, taskId: String, sampleRate: Int = sampleRate)
        -> [String: Any]
    {
        var parameters: [String: Any] = ["format": "pcm", "sample_rate": sampleRate]
        let hint = c.bailianLanguageHint.trimmingCharacters(in: .whitespacesAndNewlines)
        if !hint.isEmpty { parameters["language_hints"] = [hint] }
        return [
            "header": ["action": "run-task", "task_id": taskId, "streaming": "duplex"],
            "payload": [
                "task_group": "audio", "task": "asr", "function": "recognition",
                "model": c.bailianRealtimeModel, "parameters": parameters, "input": [String: Any](),
            ] as [String: Any],
        ]
    }

    static func bailianFinishTask(taskId: String) -> [String: Any] {
        [
            "header": ["action": "finish-task", "task_id": taskId, "streaming": "duplex"],
            "payload": ["input": [String: Any]()],
        ]
    }

    /// Same shape as Dart's (`DateTime.now().microsecondsSinceEpoch.toRadixString(16)`).
    static func newTaskId(now: Date = Date()) -> String {
        String(Int64(now.timeIntervalSince1970 * 1_000_000), radix: 16)
    }

    enum BailianEvent {
        case started
        case sentence([String: Any])
        case finished
        case failed(String)
        case other
    }

    static func bailianEvent(_ message: [String: Any]) -> BailianEvent {
        let header = message["header"] as? [String: Any] ?? [:]
        switch header["event"] as? String {
        case "task-failed":
            return .failed((header["error_message"] as? String) ?? "Bailian task failed.")
        case "task-started":
            return .started
        case "result-generated":
            let output = (message["payload"] as? [String: Any])?["output"] as? [String: Any]
            guard let sentence = output?["sentence"] as? [String: Any] else { return .other }
            return .sentence(sentence)
        case "task-finished":
            return .finished
        default:
            return .other
        }
    }

    // MARK: Polish (OpenAI-compatible /chat/completions, polish-01: any provider, see `PolishWire`)

    struct HTTPRequest {
        let url: URL
        let headers: [String: String]
        let body: [String: Any]
    }

    /// `polishRequestBody` + `PolishTarget.endpoint/headers`. Nil when the base URL is invalid.
    static func polishRequest(_ c: KeyboardProviderConfig, intent: String, transcript: String,
                              drop: Set<String> = []) -> HTTPRequest?
    {
        guard let url = URL(string: c.effectivePolishBase + "/chat/completions"), url.host != nil else { return nil }
        var headers = ["Content-Type": "application/json"]
        let key = c.effectivePolishKey
        if key.isPresent { headers["Authorization"] = "Bearer \(key.trimmedValue)" }
        let model = c.effectivePolishModel
        let quirks = PolishWire.preset(c.effectivePolishPreset).quirks
        var body: [String: Any] = [
            "model": model,
            "messages": [
                ["role": "system", "content": PolishWire.chineseOutputLine(c.chineseOutput)
                    .map { "\(intent)\n\($0)\nReturn only the final text." } ?? "\(intent)\nReturn only the final text."],
                ["role": "user", "content": transcript],
            ],
        ]
        if quirks.enableThinkingFalse, !drop.contains("enable_thinking") { body["enable_thinking"] = false }
        if quirks.temperatureZero, !PolishWire.isReasoningModel(model), !drop.contains("temperature") {
            body["temperature"] = 0
        }
        return HTTPRequest(url: url, headers: headers, body: body)
    }

    enum FailureKind: String, Equatable {
        case modelUnavailable = "model_unavailable"
        case keyRejected = "key_rejected"
        /// A 404 that does not name the model (wrong base URL): plain "not polished", no flag.
        case endpointNotFound = "endpoint_not_found"
        case unavailableInKeyboard = "unavailable_in_keyboard"
        case other
    }

    struct ProviderError: Error, Equatable, CustomStringConvertible {
        let message: String
        var kind: FailureKind = .other
        /// The model a `.modelUnavailable` failure is about.
        var model: String = ""
        var description: String { message }
    }

    /// The parsed body of a polish answer (nil when it is not JSON).
    static func decodeAny(_ body: Data) -> Any? { try? JSONSerialization.jsonObject(with: body) }

    /// `polishErrorMessage`: `{error:{message}}`, `{error:"…"}`, top-level `{code,message}`, else `HTTP <status>`.
    static func polishErrorMessage(status: Int, decoded: Any?) -> String {
        if let map = decoded as? [String: Any] {
            if let message = (map["error"] as? [String: Any])?["message"] as? String { return message }
            if let error = map["error"] as? String, !error.isEmpty { return error }
            if let message = map["message"] as? String { return message }
        }
        return "HTTP \(status)"
    }

    /// `parsePolishError`: a 404 is model-unavailable only by code or a message naming the model.
    static func parsePolishError(status: Int, decoded: Any?, model: String) -> ProviderError {
        let message = polishErrorMessage(status: status, decoded: decoded)
        let map = decoded as? [String: Any]
        let code: String = {
            if let error = map?["error"] as? [String: Any] {
                return [error["code"], error["type"]].compactMap { $0.map { "\($0)" } }.joined(separator: " ")
            }
            return map?["code"].map { "\($0)" } ?? ""
        }().lowercased()
        let lower = message.lowercased()
        let trimmedModel = model.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let namesModel = lower.contains("model") || (!trimmedModel.isEmpty && lower.contains(trimmedModel))
        let kind: FailureKind
        if status == 401 || status == 403 {
            kind = .keyRejected
        } else if code.contains("model_not_found") || code.contains("resource_not_found")
            || ([400, 404, 422].contains(status) && namesModel)
        {
            kind = .modelUnavailable
        } else if status == 404 {
            kind = .endpointNotFound
        } else {
            kind = .other
        }
        return ProviderError(message: message, kind: kind, model: model)
    }

    /// `rejectedOptionalField`: the optional field a 400/422 names (one we sent), else nil.
    static func rejectedOptionalField(status: Int, decoded: Any?, body: [String: Any]) -> String? {
        guard status == 400 || status == 422 else { return nil }
        let message = polishErrorMessage(status: status, decoded: decoded).lowercased()
        return PolishWire.optionalFields.first { body[$0] != nil && message.contains($0) }
    }

    /// One polish answer: 2xx → the text (an empty answer keeps the transcript); a non-JSON 2xx body is an error.
    static func parsePolishResponse(status: Int, body: Data, transcript: String, model: String = "")
        -> Result<String, ProviderError>
    {
        let decoded = decodeAny(body)
        guard (200..<300).contains(status) else {
            return .failure(parsePolishError(status: status, decoded: decoded, model: model))
        }
        guard let map = decoded as? [String: Any] else {
            return .failure(ProviderError(message: "Polish response is not JSON (HTTP \(status))."))
        }
        let content = (((map["choices"] as? [Any])?.first as? [String: Any])?["message"]
            as? [String: Any])?["content"] as? String
        let trimmed = content?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return .success(trimmed.isEmpty ? transcript : trimmed)
    }

    // MARK: JSON

    static func encode(_ object: Any) -> String {
        guard
            let data = try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]),
            let text = String(data: data, encoding: .utf8)
        else { return "{}" }
        return text
    }

    static func decodeObject(_ text: String) -> [String: Any]? {
        guard let data = text.data(using: .utf8) else { return nil }
        return (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
    }
}

/// Bailian `result-generated` sentences → committed / pending (`BailianSentenceTracker` in Dart). Final
/// sentences are committed in `sentence_id` order while every lower known id is final, so committed only grows
/// (L1); a committed sentence is never rewritten.
final class BailianSentenceTracker {
    private var texts: [Int: String] = [:]
    private var ended: Set<Int> = []
    private var committedIds: Set<Int> = []
    private(set) var committed = ""

    var pending: String {
        texts.keys.filter { !committedIds.contains($0) }.sorted().map { texts[$0]! }.joined()
    }

    var finalText: String { committed + pending }

    /// Applies one `payload.output.sentence`. Returns true when committed or pending changed.
    @discardableResult
    func apply(_ sentence: [String: Any]) -> Bool {
        // JSON numbers arrive as NSNumber; Dart only accepts ints for the id.
        guard let id = Self.int(sentence["sentence_id"]), let text = sentence["text"] as? String else { return false }
        if committedIds.contains(id) { return false }
        let before = committed + "\u{0}" + pending
        if !text.isEmpty { texts[id] = text }
        let isEnded: Bool
        if let flag = sentence["sentence_end"], Self.isBool(flag) {
            isEnded = (flag as? Bool) ?? false
        } else {
            isEnded = Self.isNumber(sentence["end_time"])
        }
        if isEnded, texts[id] != nil { ended.insert(id) }
        advance()
        return before != committed + "\u{0}" + pending
    }

    private func advance() {
        for id in texts.keys.filter({ !committedIds.contains($0) }).sorted() {
            guard ended.contains(id) else { break }
            committed += texts[id]!
            committedIds.insert(id)
        }
    }

    static func isBool(_ value: Any?) -> Bool {
        guard let number = value as? NSNumber else { return false }
        return CFGetTypeID(number) == CFBooleanGetTypeID()
    }

    static func isNumber(_ value: Any?) -> Bool {
        guard let number = value as? NSNumber else { return false }
        return CFGetTypeID(number) != CFBooleanGetTypeID()
    }

    static func int(_ value: Any?) -> Int? {
        guard isNumber(value), let number = value as? NSNumber else { return nil }
        let double = number.doubleValue
        return double == double.rounded() ? number.intValue : nil
    }
}

/// Soniox realtime tokens → committed / pending (`SonioxTokenTracker` in Dart). Finals are appended once,
/// non-finals replace pending, `<fin>` / `<end>` are dropped, and a final starting before the last committed
/// final's end (a repeated message) is skipped (L2).
final class SonioxTokenTracker {
    private(set) var committed = ""
    private(set) var pending = ""
    private var lastFinalEndMs: Double?

    var finalText: String { committed + pending }

    @discardableResult
    func apply(_ tokens: [Any]) -> Bool {
        let before = committed + "\u{0}" + pending
        var nextPending = ""
        for case let token as [String: Any] in tokens {
            guard let text = token["text"] as? String, !text.isEmpty, text != "<fin>", text != "<end>" else {
                continue
            }
            if (token["is_final"] as? NSNumber).map({ BailianSentenceTracker.isBool($0) && $0.boolValue }) == true {
                let start = BailianSentenceTracker.isNumber(token["start_ms"]) ? (token["start_ms"] as? NSNumber)?.doubleValue : nil
                if let last = lastFinalEndMs, let start, start < last { continue }
                committed += text
                if BailianSentenceTracker.isNumber(token["end_ms"]), let end = token["end_ms"] as? NSNumber {
                    lastFinalEndMs = end.doubleValue
                }
            } else {
                nextPending += text
            }
        }
        pending = nextPending
        return before != committed + "\u{0}" + pending
    }
}
