import Foundation

// Host-side checks for the keyboard's provider clients (K3; not part of any Xcode target). The fixtures are the
// ones Dart tests (mobile/test/services/provider_fixtures_test.dart, live_transcript_replay_test.dart), so the
// Swift port and the app agree on request shapes, transcript aggregation (L1/L2, KB5) and polish handling.
// Run: mobile/ios/ShinsokuKeyboard/ClientChecks/run.sh

var failures = 0
func check(_ condition: Bool, _ name: String, line: Int = #line) {
    if !condition {
        failures += 1
        print("FAIL \(name) (line \(line))")
    }
}

let fixtureRoot = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "fixtures")
// zh-hant-01: the polish cases with `chineseOutput` need the conversion data (the app bundle has it as `zh_hant`).
ZhScriptConverter.shared = try? ZhScriptConverter(directory: fixtureRoot.appendingPathComponent("../../assets/zh_hant"))
check(ZhScriptConverter.shared != nil, "zh_hant data loads")

func load(_ path: String) -> [String: Any] {
    guard
        let data = try? Data(contentsOf: fixtureRoot.appendingPathComponent(path)),
        let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
    else {
        print("FAIL cannot read fixture \(path)")
        exit(1)
    }
    return object
}

func cases(_ name: String) -> [[String: Any]] { load("providers/\(name).json")["cases"] as? [[String: Any]] ?? [] }

/// Canonical JSON (sorted keys): booleans and numbers stay distinct, so `true` never equals `1`.
func canon(_ object: Any) -> String { ProviderWire.encode(object) }
func canonText(_ text: String) -> String { ProviderWire.decodeObject(text).map(canon) ?? "<not json: \(text)>" }

func config(_ settings: [String: Any]) -> KeyboardProviderConfig {
    KeyboardProviderConfig.load { settings[$0] as? String }
}

/// Replaces the generated task id with `<task_id>`, as in the fixtures.
func placeholder(_ object: Any, _ taskId: String) -> Any {
    if let map = object as? [String: Any] {
        var out: [String: Any] = [:]
        for (key, value) in map {
            out[key] = key == "task_id" && (value as? String) == taskId ? "<task_id>" : placeholder(value, taskId)
        }
        return out
    }
    if let list = object as? [Any] { return list.map { placeholder($0, taskId) } }
    return object
}

// MARK: Fakes

final class ReplaySocket: ProviderSocket {
    var onText: ((String) -> Void)?
    var onClose: ((ProviderWire.ProviderError?) -> Void)?
    let fixture: [String: Any]
    var url: URL?
    var headers: [String: String] = [:]
    var sentText: [String] = []
    var audioBytes = 0
    var opened = false
    var closed = false
    /// When false, `on_start` waits for `deliverStart()` (Bailian buffering check).
    var autoStart = true

    init(_ fixture: [String: Any]) { self.fixture = fixture }

    func connector() -> ProviderSocketConnector {
        { [unowned self] url, headers in
            self.url = url
            self.headers = headers
            return self
        }
    }

    func list(_ key: String) -> [Any] { fixture[key] as? [Any] ?? [] }
    func emit(_ messages: [Any]) { for m in messages { onText?(canon(m)) } }

    func open() { opened = true }
    func send(data: Data) { audioBytes += data.count }
    func send(text: String) {
        sentText.append(text)
        if sentText.count == 1 {
            if autoStart { emit(list("on_start")) }
        } else if isFinish(text) {
            emit(list("on_finish"))
            if !closed { onClose?(nil) } // the server closes after the result
        }
    }
    func close() { closed = true }

    func deliverStart() { emit(list("on_start")) }

    func replayDuring(_ afterEach: (Int) -> Void = { _ in }) {
        for (i, m) in list("during").enumerated() {
            emit([m])
            afterEach(i)
        }
        if fixture["drop_after_during"] as? Bool == true { onClose?(nil) }
    }

    func isFinish(_ text: String) -> Bool {
        if text.isEmpty { return true }
        return ((ProviderWire.decodeObject(text)?["header"] as? [String: Any])?["action"] as? String) == "finish-task"
    }
}

final class ManualScheduler: ProviderScheduler {
    final class Timer: ProviderTimer {
        let seconds: TimeInterval
        let work: () -> Void
        var cancelled = false
        init(_ seconds: TimeInterval, _ work: @escaping () -> Void) { self.seconds = seconds; self.work = work }
        func cancel() { cancelled = true }
    }
    var timers: [Timer] = []
    func after(_ seconds: TimeInterval, _ work: @escaping () -> Void) -> ProviderTimer {
        let t = Timer(seconds, work)
        timers.append(t)
        return t
    }
    var live: [Timer] { timers.filter { !$0.cancelled } }
    func fire(_ seconds: TimeInterval) {
        for t in timers where !t.cancelled && t.seconds == seconds {
            t.cancelled = true
            t.work()
        }
    }
}

final class FakeTransport: PolishTransport {
    var requests: [ProviderWire.HTTPRequest] = []
    var request: ProviderWire.HTTPRequest? { requests.first }
    var timeout: TimeInterval?
    /// One reply per request; the last one repeats.
    var replies: [Result<(Int, Data), ProviderWire.ProviderError>]
    init(_ reply: Result<(Int, Data), ProviderWire.ProviderError>...) { replies = reply }
    func post(_ request: ProviderWire.HTTPRequest, timeout: TimeInterval,
              completion: @escaping (Result<(Int, Data), ProviderWire.ProviderError>) -> Void)
    {
        requests.append(request)
        self.timeout = timeout
        completion(replies[min(requests.count, replies.count) - 1])
    }
}

/// K1's text model: `.final` appends, `.partial` replaces pending, a final clears pending.
struct K1Text {
    var committed = ""
    var pending = ""
    var events: [KeyboardRecognitionEvent] = []
    mutating func apply(_ e: KeyboardRecognitionEvent) {
        events.append(e)
        switch e {
        case .final(let words): committed += words; pending = ""
        case .partial(let words): pending = words
        default: break
        }
    }
}

// MARK: Request shapes (providers/*.json)

for c in cases("soniox_config") {
    let name = "soniox_config/\(c["name"] as? String ?? "?")"
    let socket = ReplaySocket([:])
    let session = RealtimeSession(config: config(c["settings"] as! [String: Any]), connect: socket.connector(),
                                  scheduler: ManualScheduler())
    session.start()
    check(socket.url?.absoluteString == c["expected_url"] as? String, "\(name) url")
    check(socket.headers == (c["expected_headers"] as? [String: String] ?? [:]), "\(name) headers (key on the handshake)")
    check(canonText(socket.sentText.first ?? "") == canon(c["expected_frame"]!), "\(name) config frame")
    check(session.phase == .listening, "\(name) listening right away")
    session.addPCM(Data(count: 320))
    session.finish()
    check(socket.sentText.last == c["expected_finish_frame"] as? String, "\(name) finish frame")
    check(socket.audioBytes == 320, "\(name) audio sent")
}

let started: [String: Any] = [
    "on_start": [["header": ["task_id": "example-task", "event": "task-started"], "payload": [String: Any]()]],
    "on_finish": [["header": ["task_id": "example-task", "event": "task-finished"], "payload": [String: Any]()]],
]
for c in cases("bailian_run_task") {
    let name = "bailian_run_task/\(c["name"] as? String ?? "?")"
    let socket = ReplaySocket(started)
    let session = RealtimeSession(config: config(c["settings"] as! [String: Any]), connect: socket.connector(),
                                  scheduler: ManualScheduler(), taskId: "example-generated-id")
    session.start()
    check(socket.url?.absoluteString == c["expected_url"] as? String, "\(name) url")
    check(socket.headers == (c["expected_headers"] as? [String: String] ?? [:]), "\(name) headers")
    let run = ProviderWire.decodeObject(socket.sentText.first ?? "") ?? [:]
    check(canon(placeholder(run, "example-generated-id")) == canon(c["expected_run_task"]!), "\(name) run-task")
    session.finish()
    let finish = ProviderWire.decodeObject(socket.sentText.last ?? "") ?? [:]
    check(canon(placeholder(finish, "example-generated-id")) == canon(c["expected_finish_task"]!), "\(name) finish-task")
    check(session.phase == .finished, "\(name) finished")
}

func reply(_ response: [String: Any]) -> Result<(Int, Data), ProviderWire.ProviderError> {
    if let text = response["body_text"] as? String { return .success((response["status"] as! Int, Data(text.utf8))) }
    return .success((response["status"] as! Int, try! JSONSerialization.data(withJSONObject: response["body"]!)))
}

for c in cases("polish") {
    let name = "polish/\(c["name"] as? String ?? "?")"
    let retry = c["retry"] as? [String: Any]
    var replies = [reply(c["response"] as? [String: Any] ?? ["status": 599, "body": [String: Any]()])]
    if let retry { replies.append(reply(retry["response"] as! [String: Any])) }
    let transport = FakeTransport(.failure(.init(message: "unused")))
    transport.replies = replies
    var result: Result<String, ProviderWire.ProviderError>?
    let cfg = config(c["settings"] as! [String: Any])
    check(cfg.polishes, "\(name) polishing configured")
    PolishClient.polish(c["transcript"] as! String, intent: c["intent"] as! String, config: cfg,
                        transport: transport) { result = $0 }
    if let expectedRequest = c["expected_request"] as? [String: Any] {
        check(transport.requests.count == replies.count, "\(name) \(replies.count) request(s)")
        for request in transport.requests {
            check(request.url.absoluteString == expectedRequest["url"] as? String, "\(name) url")
            check(request.headers == (expectedRequest["headers"] as? [String: String]), "\(name) headers")
        }
        check(transport.request.map { canon($0.body) } == canon(expectedRequest["body"]!), "\(name) body")
        if let retry { check(canon(transport.requests.last!.body) == canon(retry["body"]!), "\(name) retry body") }
        check(transport.timeout == 8, "\(name) 8 s timeout")
    } else {
        check(transport.requests.isEmpty, "\(name) no request")
    }
    let expected = c["expected"] as! [String: Any]
    switch result {
    case .success(let text)?: check(text == expected["text"] as? String, "\(name) text \"\(text)\"")
    case .failure(let error)?:
        check(error.message == expected["error"] as? String, "\(name) error \"\(error)\"")
        check(error.kind.rawValue == expected["error_kind"] as? String, "\(name) kind \(error.kind)")
        if error.kind == .modelUnavailable { check(error.model == expected["model"] as? String, "\(name) model") }
    case nil: check(false, "\(name) no result")
    }
}

// MARK: polish-01 rules (providers/polish_rules.json, same file as polish_provider_test.dart)

let rules = load("providers/polish_rules.json")
for pair in rules["normalize"] as! [[String]] {
    check(PolishWire.normalizeBase(pair[0]) == pair[1], "normalize \(pair[0])")
}
for pair in rules["issues"] as! [[Any]] {
    let got = Set(PolishWire.baseIssues(pair[0] as! String).map(\.rawValue))
    check(got == Set(pair[1] as! [String]), "issues \(pair[0]) → \(got)")
}
for pair in rules["local_hosts"] as! [[Any]] {
    check(PolishWire.isLocalNetworkHost(pair[0] as! String) == pair[1] as! Bool, "local host \(pair[0])")
}
for pair in rules["reasoning"] as! [[Any]] {
    check(PolishWire.isReasoningModel(pair[0] as! String) == pair[1] as! Bool, "reasoning \(pair[0])")
}
for m in rules["migration"] as! [[String: Any]] {
    let cfg = config(m["settings"] as! [String: Any])
    let e = m["expected"] as! [String: String]
    let name = "migration/\(m["name"] as! String)"
    check(cfg.effectivePolishPreset == e["preset"], "\(name) preset \(cfg.effectivePolishPreset)")
    check(cfg.effectivePolishBase == e["base"], "\(name) base \(cfg.effectivePolishBase)")
    check(cfg.effectivePolishModel == e["model"], "\(name) model")
    check(cfg.effectivePolishKey.value == e["key"], "\(name) key")
}
do {
    // The model-unavailable flag: written once with the model id, never for other failures.
    var flagged: [String] = []
    let body = try! JSONSerialization.data(withJSONObject: ["error": ["code": "model_not_found", "message": "gone"]])
    let cfg = config(["bailianApiKey": "example-key", "polishModel": "example-retired",
                      "bailianRealtimeUrl": "wss://example-provider.invalid/ws"])
    let backend = ProviderDictationBackend(
        config: cfg, profile: KeyboardPolishProfile(id: "p", intent: "Example.", commitSuffix: .none),
        transport: FakeTransport(.success((404, body))), scheduler: ManualScheduler(),
        onModelUnavailable: { flagged.append($0) })
    var failed: Error?
    backend.polish("example raw") { if case .failure(let e) = $0 { failed = e } }
    check(flagged == ["example-retired"], "404 model → flag written with the id")
    check((failed as? ProviderWire.ProviderError)?.kind == .modelUnavailable, "404 model → kind")
    let other = ProviderDictationBackend(
        config: cfg, profile: KeyboardPolishProfile(id: "p", intent: "Example.", commitSuffix: .none),
        transport: FakeTransport(.success((500, Data("{}".utf8)))), scheduler: ManualScheduler(),
        onModelUnavailable: { flagged.append($0) })
    other.polish("example raw") { _ in }
    let html = ProviderDictationBackend(
        config: cfg, profile: KeyboardPolishProfile(id: "p", intent: "Example.", commitSuffix: .none),
        transport: FakeTransport(.success((404, Data("<html>404</html>".utf8)))), scheduler: ManualScheduler(),
        onModelUnavailable: { flagged.append($0) })
    var htmlError: Error?
    html.polish("example raw") { if case .failure(let e) = $0 { htmlError = e } }
    check((htmlError as? ProviderWire.ProviderError)?.kind == .endpointNotFound, "404 page → endpoint not found")
    check(flagged.count == 1, "other failures (500, 404 page): no flag")
    check(!String(describing: cfg.effectivePolishKey).contains("example-key"), "key never in description")
}

// MARK: Streaming replays (streaming/*.json): L1, L2, KB5, and the K1 event mapping

let streaming = ["bailian_basic", "bailian_out_of_order", "bailian_unended_at_finish", "soniox_basic",
                 "soniox_repeated", "bailian_dropped", "bailian_task_failed", "soniox_dropped", "soniox_error"]
for fixtureName in streaming {
    let fixture = load("streaming/\(fixtureName).json")
    let provider = fixtureName.hasPrefix("soniox") ? "soniox" : "bailian"
    let socket = ReplaySocket(fixture)
    let cfg = config(["speechProvider": provider, "sonioxApiKey": "example-key", "bailianApiKey": "example-key",
                      "bailianRealtimeUrl": "wss://example-provider.invalid/ws"])
    let backend = ProviderDictationBackend(config: cfg, profile: nil, connect: socket.connector(),
                                           transport: FakeTransport(.failure(.init(message: "unused"))),
                                           scheduler: ManualScheduler())
    let session = RealtimeSession(config: cfg, connect: socket.connector(), scheduler: ManualScheduler())
    var k1 = K1Text()
    var committedHistory: [String] = []
    var finished: String?
    var failed: ProviderWire.ProviderError?
    session.onEvent = { event in
        switch event {
        case .text(let committed, _): committedHistory.append(committed)
        case .finished(let text): finished = text
        case .failed(let error): failed = error
        case .listening: break
        }
        backend.forward(event) { k1.apply($0) }
    }
    session.start()
    check(session.phase == .listening, "\(fixtureName) listening")
    session.addPCM(Data(count: 3200))
    socket.replayDuring()
    // L1: committed only grows.
    for (a, b) in zip(committedHistory, committedHistory.dropFirst()) {
        check(b.hasPrefix(a), "\(fixtureName) L1: \"\(b)\" extends \"\(a)\"")
    }
    if let expectedFinal = fixture["expected_final"] as? String {
        check(session.phase == .listening, "\(fixtureName) still listening after during")
        session.finish()
        check(finished == expectedFinal, "\(fixtureName) L2 final \"\(finished ?? "nil")\"")
        check(k1.events.last == .done, "\(fixtureName) K1 done")
        check((k1.committed + k1.pending).trimmingCharacters(in: .whitespaces) == expectedFinal,
              "\(fixtureName) K1 text \"\(k1.committed + k1.pending)\"")
        check(session.phase == .finished && socket.closed, "\(fixtureName) closed after result")
    } else {
        // KB5: the drop keeps committed + pending.
        check(failed != nil && session.phase == .failed, "\(fixtureName) failed")
        check(session.committed == fixture["expected_committed"] as? String, "\(fixtureName) committed kept")
        check(session.pending == fixture["expected_pending"] as? String, "\(fixtureName) pending kept")
        check(k1.events.last == .dropped, "\(fixtureName) K1 dropped")
        check(k1.committed == session.committed && k1.pending == session.pending, "\(fixtureName) K1 text = kept")
        check(socket.closed, "\(fixtureName) socket closed")
        session.finish() // no effect after a failure
        check(socket.sentText.count == 1, "\(fixtureName) nothing sent after the failure")
    }
    check(socket.audioBytes == 3200, "\(fixtureName) audio bytes")
    check(k1.events.filter { $0 == .done || $0 == .dropped }.count == 1, "\(fixtureName) one end event")
}

// K5b: a refused key / quota reaches the keyboard as `rejected`; any other failure stays `dropped`.
do {
    let backend = ProviderDictationBackend(config: KeyboardProviderConfig(), profile: nil)
    var got: [KeyboardRecognitionEvent] = []
    backend.forward(.failed(.init(message: "Soniox error 401: Invalid API key")), to: { got.append($0) })
    backend.forward(.failed(.init(message: "HTTP 429")), to: { got.append($0) })
    backend.forward(.failed(.init(message: "example failure")), to: { got.append($0) })
    check(got == [.rejected(.keyRejected), .rejected(.quota), .dropped], "K5b failure classes \(got)")
}

// MARK: Session edge cases

do { // Bailian: audio before task-started is buffered, then flushed in order; finish waits for the start.
    let socket = ReplaySocket(started)
    socket.autoStart = false
    let scheduler = ManualScheduler()
    let session = RealtimeSession(config: config(["speechProvider": "bailian", "bailianApiKey": "example-key"]),
                                  connect: socket.connector(), scheduler: scheduler)
    session.start()
    session.addPCM(Data(count: 1000))
    session.addPCM(Data(count: 600))
    check(socket.audioBytes == 0 && session.phase == .connecting, "buffered while connecting")
    session.finish()
    check(socket.sentText.count == 1, "finish waits for the start")
    socket.deliverStart()
    check(socket.audioBytes == 1600, "buffer flushed at start")
    check(session.phase == .finished, "finish sent after the flush, result received")
    check(scheduler.live.isEmpty, "no timers left")
}

do { // Bailian start timeout → failed (KB1: K1 falls back to the app before any audio).
    let socket = ReplaySocket(started)
    socket.autoStart = false
    let scheduler = ManualScheduler()
    let session = RealtimeSession(config: config(["speechProvider": "bailian", "bailianApiKey": "example-key"]),
                                  connect: socket.connector(), scheduler: scheduler)
    var failed = false
    session.onEvent = { if case .failed = $0 { failed = true } }
    session.start()
    scheduler.fire(RealtimeSession.bailianStartTimeout)
    check(failed && session.phase == .failed && socket.closed, "start timeout fails and closes")
    socket.deliverStart()
    check(session.phase == .failed, "late start ignored")
}

do { // Finish timeout keeps the words (KB5).
    let fixture = load("streaming/soniox_basic.json")
    var noFinish = fixture
    noFinish["on_finish"] = []
    let socket = ReplaySocket(noFinish)
    let scheduler = ManualScheduler()
    let session = RealtimeSession(config: config(["speechProvider": "soniox", "sonioxApiKey": "example-key"]),
                                  connect: socket.connector(), scheduler: scheduler)
    var failed = false
    session.onEvent = { if case .failed = $0 { failed = true } }
    session.start()
    socket.replayDuring()
    // The replay socket closes after on_finish; keep it open to reach the timeout.
    socket.onClose = nil
    session.finish()
    check(scheduler.live.map(\.seconds) == [90], "Soniox finish timeout 90 s")
    scheduler.fire(90)
    check(failed && session.committed == "This is an example." && session.pending == " Second",
          "finish timeout keeps committed + pending")
}

do { // Malformed JSON fails; non-object JSON is ignored (as in Dart).
    let socket = ReplaySocket([:])
    let session = RealtimeSession(config: config(["speechProvider": "soniox", "sonioxApiKey": "example-key"]),
                                  connect: socket.connector(), scheduler: ManualScheduler())
    session.start()
    socket.onText?("[1, 2]")
    check(session.phase == .listening, "non-object ignored")
    socket.onText?("{not json")
    check(session.phase == .failed, "malformed fails")
}

do { // Cancel closes without events.
    let socket = ReplaySocket([:])
    let session = RealtimeSession(config: config(["speechProvider": "soniox", "sonioxApiKey": "example-key"]),
                                  connect: socket.connector(), scheduler: ManualScheduler())
    var events = 0
    session.onEvent = { _ in events += 1 }
    session.start()
    events = 0
    session.cancel()
    socket.onClose?(nil)
    check(socket.closed && events == 0, "cancel: closed, silent")
}

// MARK: Polish rules

do {
    let transport = FakeTransport(.failure(ProviderWire.ProviderError(message: "Polishing timed out.")))
    var result: Result<String, ProviderWire.ProviderError>?
    let cfg = config(["bailianApiKey": "example-key", "bailianApiBase": "https://example-provider.invalid/v1"])
    PolishClient.polish("example raw", intent: "Example.", config: cfg, transport: transport) { result = $0 }
    if case .failure(let e)? = result { check(e.message == "Polishing timed out.", "timeout → failure (KB4)") }
    else { check(false, "timeout → failure (KB4)") }

    var off = cfg
    off.textTransformEnabled = false
    let unused = FakeTransport(.failure(.init(message: "unused")))
    PolishClient.polish("example raw", intent: "Example.", config: off, transport: unused) { result = $0 }
    check(unused.request == nil, "polishing off: no request")
    if case .success(let text)? = result { check(text == "example raw", "polishing off: transcript") }

    let bad = ProviderWire.parsePolishResponse(status: 200, body: Data("<html>".utf8), transcript: "x")
    if case .failure = bad {} else { check(false, "non-JSON body is an error") }
}

// MARK: Config and profile

do {
    let d = KeyboardProviderConfig.load { _ in nil }
    check(d.speechProvider == "bailian" && d.bailianAsrMode == "realtime" && d.textTransformEnabled,
          "defaults match ProviderSettings.defaults")
    check(d.bailianApiBase == "https://dashscope.aliyuncs.com/compatible-mode/v1" && d.bailianTextModel == "qwen-flash"
          && d.bailianRealtimeUrl == "wss://dashscope.aliyuncs.com/api-ws/v1/inference"
          && d.bailianRealtimeModel == "fun-asr-realtime" && d.sonioxModel == "stt-rt-v6", "default endpoints/models")
    check(!d.activeKeyPresent && !d.polishes, "no keys: not recordable, no polish")
    let c = config(["speechProvider": "soniox", "sonioxApiKey": "example-key", "textTransformEnabled": "false",
                    "sonioxLanguageHints": " ja,,en ,"])
    check(c.activeKeyPresent && c.streamsInKeyboard && !c.polishes, "soniox key, polishing off")
    check(c.sonioxLanguageHints == ["ja", "en"], "hints decoded like decodeHints")
    let q = config(["speechProvider": "bailian", "bailianApiKey": "example-key", "bailianAsrMode": "qwen"])
    check(!q.streamsInKeyboard, "Qwen-ASR batch mode → app path")
    check(!"\(c.sonioxApiKey)".contains("example-key"), "KB6: config key never printed")

    let json = """
        [{"id":"p-1","name":"A","intent":"Prompt one.","commitSuffix":"none","autoCommit":true},
         {"id":"p-2","name":"B","intent":"Prompt two.","commitSuffix":"newline","autoCommit":false},
         {"id":"p-3","name":"C","intent":"Prompt three."}]
        """
    check(KeyboardPolishProfile.resolve(id: "p-2", json: json)
          == KeyboardPolishProfile(id: "p-2", intent: "Prompt two.", commitSuffix: .newline, autoCommit: false),
          "profile by id")
    check(KeyboardPolishProfile.resolve(id: "gone", json: json)?.id == "p-1", "missing id → first (PR3)")
    check(KeyboardPolishProfile.resolve(id: "p-3", json: json)?.commitSuffix == .space, "suffix default space")
    check(KeyboardPolishProfile.resolve(id: nil, json: "nope") == nil, "unreadable list → nil")
    check(KeyboardCommitSuffix.newline.apply("  text ") == "text\n" && KeyboardCommitSuffix.none.apply(" t ") == "t",
          "commit suffix as withCommitSuffix")
}

// MARK: K1 mapping details

do {
    let backend = ProviderDictationBackend(
        config: config(["speechProvider": "soniox", "sonioxApiKey": "example-key"]), profile: nil,
        connect: ReplaySocket([:]).connector(), transport: FakeTransport(.failure(.init(message: "unused"))),
        scheduler: ManualScheduler())
    var k1 = K1Text()
    let steps: [RealtimeSession.Event] = [
        .listening, .text(committed: "", pending: "He"), .text(committed: "Hello", pending: " wo"),
        .text(committed: "Hello", pending: " world"), .text(committed: "Hello world", pending: ""),
        .finished("Hello world"),
    ]
    for s in steps { backend.forward(s) { k1.apply($0) } }
    check(k1.events == [.partial("He"), .final("Hello"), .partial(" wo"), .partial(" world"), .final(" world"), .done],
          "K1 events: \(k1.events)")
    check(k1.committed == "Hello world" && k1.pending == "", "K1 text")

    var noProfile: Result<String, Error>?
    backend.polish("x") { noProfile = $0 }
    if case .failure? = noProfile {} else { check(false, "no profile → polish fails (raw text inserted)") }
}

check(!SharedKeychainKeyPresence(group: nil).hasKey(provider: "soniox"), "no group → no key (app path)")

if failures > 0 {
    print("\(failures) check(s) failed")
    exit(1)
}
print("ClientChecks: all passed")
