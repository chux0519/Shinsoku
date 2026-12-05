import Foundation

/// kb-inline-01 K3: wire shapes of the recognition and polish providers, and the transcript trackers — a Swift
/// port of `mobile/lib/services/transcription_service.dart` and `live_transcript.dart`. Pure functions only
/// (no sockets), so `ClientChecks` runs them on the Mac against the shared fixtures in
/// `mobile/test/fixtures/providers/` and `mobile/test/fixtures/streaming/`, the same files Dart tests.
/// Keep both sides in step. Nothing here logs; keys only go into headers / the Soniox config frame.
enum ProviderWire {
    static let sonioxRealtimeURL = URL(string: "wss://stt-rt.soniox.com/transcribe-websocket")!
    static let sampleRate = 16000
    static let numChannels = 1
    static let userAgent = "Shinsoku-Mobile/1.0"

    // MARK: Soniox

    /// First frame of a Soniox realtime session (`SonioxLiveSession.start`, PCM streaming).
    static func sonioxConfig(_ c: KeyboardProviderConfig, sampleRate: Int = sampleRate) -> [String: Any] {
        var frame: [String: Any] = [
            "api_key": c.sonioxApiKey.value,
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

    // MARK: Polish (OpenAI-compatible /chat/completions, Bailian base)

    struct HTTPRequest {
        let url: URL
        let headers: [String: String]
        let body: [String: Any]
    }

    /// `_bailianEndpoint`: one trailing slash of the base is dropped.
    static func bailianEndpoint(_ c: KeyboardProviderConfig, _ path: String) -> URL? {
        var base = c.bailianApiBase
        if base.hasSuffix("/") { base.removeLast() }
        return URL(string: base + path)
    }

    /// `_postProcess` request. Nil when the base URL is invalid.
    static func polishRequest(_ c: KeyboardProviderConfig, intent: String, transcript: String) -> HTTPRequest? {
        guard let url = bailianEndpoint(c, "/chat/completions") else { return nil }
        return HTTPRequest(
            url: url,
            headers: ["Authorization": "Bearer \(c.bailianApiKey.value)", "Content-Type": "application/json"],
            body: [
                "model": c.bailianTextModel,
                "messages": [
                    ["role": "system", "content": "\(intent)\nReturn only the final text."],
                    ["role": "user", "content": transcript],
                ],
                "enable_thinking": false,
                "temperature": 0,
            ])
    }

    struct ProviderError: Error, Equatable, CustomStringConvertible {
        let message: String
        var description: String { message }
    }

    /// `_postProcess` response: non-2xx → the provider's `error.message` or `HTTP <status>`; an empty answer
    /// keeps the transcript. A body that is not a JSON object is an error (Dart's cast throws too).
    static func parsePolishResponse(status: Int, body: Data, transcript: String) -> Result<String, ProviderError> {
        guard let decoded = (try? JSONSerialization.jsonObject(with: body)) as? [String: Any] else {
            return .failure(ProviderError(message: "Polish response is not JSON (HTTP \(status))."))
        }
        guard (200..<300).contains(status) else {
            let message = (decoded["error"] as? [String: Any])?["message"] as? String
            return .failure(ProviderError(message: message ?? "HTTP \(status)"))
        }
        let content = (((decoded["choices"] as? [Any])?.first as? [String: Any])?["message"]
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
