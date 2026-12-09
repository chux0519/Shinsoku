import Foundation

/// kb-inline-01 K3: Soniox / Bailian realtime sessions and the polish client for the keyboard, and the
/// `KeyboardDictationBackend` (K1) built from them. Port of `_SocketLiveSession`, `SonioxLiveSession`,
/// `BailianRealtimeLiveSession` and `_postProcess` in `mobile/lib/services/transcription_service.dart`; wire
/// shapes live in `ProviderWire.swift`. Foundation only, no extra dependencies (keyboard memory), host-checked by
/// `ClientChecks/run.sh` with a replay socket and a manual clock (no network).
///
/// Threading: `RealtimeSession` and `PolishClient` are not thread-safe; `ProviderDictationBackend` runs them on
/// one serial queue, and `URLSessionProviderSocket` delivers its callbacks on that queue.

// MARK: Transport seams

protocol ProviderSocket: AnyObject {
    /// A text frame from the provider.
    var onText: ((String) -> Void)? { get set }
    /// The connection ended: nil = closed by the server, otherwise the network error. Not called after `close()`.
    var onClose: ((ProviderWire.ProviderError?) -> Void)? { get set }
    func open()
    func send(text: String)
    func send(data: Data)
    func close()
}

typealias ProviderSocketConnector = (_ url: URL, _ headers: [String: String]) -> ProviderSocket

protocol ProviderTimer { func cancel() }

protocol ProviderScheduler {
    func after(_ seconds: TimeInterval, _ work: @escaping () -> Void) -> ProviderTimer
}

protocol PolishTransport {
    /// POSTs `request` as JSON; completes with (status, body) or a network error / timeout.
    func post(_ request: ProviderWire.HTTPRequest, timeout: TimeInterval,
              completion: @escaping (Result<(Int, Data), ProviderWire.ProviderError>) -> Void)
}

// MARK: Realtime session

final class RealtimeSession {
    enum Kind: String { case soniox = "Soniox", bailian = "Bailian" }
    enum Phase: Equatable { case connecting, listening, finishing, finished, failed }

    enum Event {
        /// Committed (only grows, L1) and pending (replaced) text changed.
        case text(committed: String, pending: String)
        case listening
        /// The provider's final result: committed + pending, trimmed (L2).
        case finished(String)
        /// Dropped; `current` keeps committed + pending (KB5).
        case failed(ProviderWire.ProviderError)
    }

    static let bailianStartTimeout: TimeInterval = 20
    /// Audio kept while Bailian has not acknowledged the task (≈ 20 s of 16 kHz PCM16).
    static let maxBufferedBytes = 640_000

    let kind: Kind
    private(set) var phase = Phase.connecting
    private(set) var failure: ProviderWire.ProviderError?
    private(set) var bytesSent = 0
    var onEvent: ((Event) -> Void)?

    private let config: KeyboardProviderConfig
    private let socket: ProviderSocket
    private let scheduler: ProviderScheduler
    private let taskId: String
    private let soniox = SonioxTokenTracker()
    private let bailian = BailianSentenceTracker()
    private var startTimer: ProviderTimer?
    private var finishTimer: ProviderTimer?
    private var buffered: [Data] = []
    private var bufferedBytes = 0
    private var finishRequested = false
    private var closed = false

    var committed: String { kind == .soniox ? soniox.committed : bailian.committed }
    var pending: String { kind == .soniox ? soniox.pending : bailian.pending }
    var finishTimeout: TimeInterval { kind == .soniox ? 90 : 45 }

    init(config: KeyboardProviderConfig, connect: ProviderSocketConnector, scheduler: ProviderScheduler,
         taskId: String = ProviderWire.newTaskId())
    {
        self.config = config
        self.scheduler = scheduler
        self.taskId = taskId
        kind = config.usesSoniox ? .soniox : .bailian
        if kind == .soniox {
            // An invalid stored URL fails at open, like the Bailian one below.
            let url = URL(string: config.sonioxRealtimeUrl) ?? URL(string: "wss://invalid.invalid/")!
            socket = connect(url, ProviderWire.sonioxHeaders(config))
        } else {
            // An invalid stored URL fails at open (the socket reports it), like Dart's connect.
            let url = URL(string: config.bailianRealtimeUrl) ?? URL(string: "wss://invalid.invalid/")!
            socket = connect(url, ProviderWire.bailianHeaders(config))
        }
    }

    /// Called only when a recording starts: the socket opens here, never earlier (Soniox bills every open
    /// stream, so nothing is pre-connected or kept warm).
    func start() {
        socket.onText = { [weak self] in self?.received($0) }
        socket.onClose = { [weak self] error in self?.socketClosed(error) }
        socket.open()
        switch kind {
        case .soniox:
            socket.send(text: ProviderWire.encode(ProviderWire.sonioxConfig(config)))
            // Soniox sends no start acknowledgement; audio may follow the config right away.
            becomeListening()
        case .bailian:
            socket.send(text: ProviderWire.encode(ProviderWire.bailianRunTask(config, taskId: taskId)))
            startTimer = scheduler.after(Self.bailianStartTimeout) { [weak self] in
                self?.fail("Bailian did not start in time.")
            }
        }
    }

    func addPCM(_ chunk: Data) {
        guard !chunk.isEmpty, !finishRequested, phase == .connecting || phase == .listening else { return }
        if phase == .connecting {
            guard bufferedBytes + chunk.count <= Self.maxBufferedBytes else { return }
            buffered.append(chunk)
            bufferedBytes += chunk.count
            return
        }
        socket.send(data: chunk)
        bytesSent += chunk.count
    }

    /// No more audio. The result arrives as `.finished` or `.failed`.
    func finish() {
        guard !finishRequested, phase == .connecting || phase == .listening else { return }
        finishRequested = true
        finishTimer = scheduler.after(finishTimeout) { [weak self] in
            self?.fail("\(self?.kind.rawValue ?? "Provider") did not finish in time.")
        }
        if phase == .listening { sendFinish() }
        // While connecting, `becomeListening` flushes the buffer and then sends the finish frame.
    }

    /// Closes without events (the dictation was cancelled).
    func cancel() {
        onEvent = nil
        shutdown()
    }

    // MARK: Private

    private func becomeListening() {
        guard phase == .connecting else { return }
        startTimer?.cancel()
        startTimer = nil
        phase = .listening
        onEvent?(.listening)
        let chunks = buffered
        buffered = []
        bufferedBytes = 0
        for chunk in chunks {
            socket.send(data: chunk)
            bytesSent += chunk.count
        }
        if finishRequested { sendFinish() }
    }

    private func sendFinish() {
        phase = .finishing
        switch kind {
        case .soniox: socket.send(text: ProviderWire.sonioxFinishFrame)
        case .bailian: socket.send(text: ProviderWire.encode(ProviderWire.bailianFinishTask(taskId: taskId)))
        }
    }

    private func received(_ text: String) {
        guard failure == nil, phase != .finished else { return }
        guard let data = text.data(using: .utf8), let json = try? JSONSerialization.jsonObject(with: data) else {
            fail("\(kind.rawValue) sent a malformed message.")
            return
        }
        guard let message = json as? [String: Any] else { return }
        switch kind {
        case .soniox: sonioxMessage(message)
        case .bailian: bailianMessage(message)
        }
    }

    private func sonioxMessage(_ message: [String: Any]) {
        if let error = message["error_message"] as? String, !error.isEmpty {
            fail(error)
            return
        }
        if let tokens = message["tokens"] as? [Any], soniox.apply(tokens) { emitText() }
        if (message["finished"] as? NSNumber).map({ BailianSentenceTracker.isBool($0) && $0.boolValue }) == true {
            complete()
        }
    }

    private func bailianMessage(_ message: [String: Any]) {
        switch ProviderWire.bailianEvent(message) {
        case .failed(let error): fail(error)
        case .started: becomeListening()
        case .sentence(let sentence): if bailian.apply(sentence) { emitText() }
        case .finished: complete()
        case .other: break
        }
    }

    private func emitText() { onEvent?(.text(committed: committed, pending: pending)) }

    private func complete() {
        guard phase != .finished, failure == nil else { return }
        let text = (committed + pending).trimmingCharacters(in: .whitespacesAndNewlines)
        phase = .finished
        shutdown()
        onEvent?(.finished(text))
    }

    private func socketClosed(_ error: ProviderWire.ProviderError?) {
        guard phase != .finished, failure == nil else { return }
        fail(error?.message ?? "\(kind.rawValue) connection closed before the result.")
    }

    private func fail(_ message: String) {
        guard failure == nil, phase != .finished else { return }
        let error = ProviderWire.ProviderError(message: message)
        failure = error
        phase = .failed
        shutdown()
        onEvent?(.failed(error))
    }

    private func shutdown() {
        startTimer?.cancel()
        finishTimer?.cancel()
        startTimer = nil
        finishTimer = nil
        buffered = []
        bufferedBytes = 0
        guard !closed else { return }
        closed = true
        socket.onText = nil
        socket.onClose = nil
        socket.close()
    }
}

// MARK: Polish

enum PolishClient {
    /// `_postProcessTimeout`.
    static let timeout: TimeInterval = 8

    static let localNetworkMessage = "Polishing with a local-network server is not available in the keyboard."

    /// Polishes `transcript` with the profile prompt (`runPolish` in Dart). Unlike the app (which keeps the
    /// transcript on a timeout and fails the whole result on an HTTP error), the keyboard reports both as a failure
    /// so K1 inserts the raw text with "polishing failed" (KB4). Without polishing configured it returns the
    /// transcript unchanged. polish-01: a LAN server fails without a request (no local-network permission here);
    /// a 400 naming an optional field is retried once without it; a model-unavailable answer is never retried with
    /// another model.
    static func polish(_ transcript: String, intent: String, config: KeyboardProviderConfig,
                       transport: PolishTransport,
                       completion: @escaping (Result<String, ProviderWire.ProviderError>) -> Void)
    {
        guard config.polishes else {
            completion(.success(transcript))
            return
        }
        guard !config.polishOnLocalNetwork else {
            completion(.failure(ProviderWire.ProviderError(message: localNetworkMessage,
                                                           kind: .unavailableInKeyboard)))
            return
        }
        attempt(transcript, intent: intent, config: config, transport: transport, drop: [], completion: completion)
    }

    private static func attempt(_ transcript: String, intent: String, config: KeyboardProviderConfig,
                                transport: PolishTransport, drop: Set<String>,
                                completion: @escaping (Result<String, ProviderWire.ProviderError>) -> Void)
    {
        guard let request = ProviderWire.polishRequest(config, intent: intent, transcript: transcript, drop: drop)
        else {
            completion(.failure(ProviderWire.ProviderError(message: "Invalid polish URL.")))
            return
        }
        transport.post(request, timeout: timeout) { result in
            switch result {
            case .failure(let error):
                completion(.failure(error))
            case .success(let (status, body)):
                if drop.isEmpty, let field = ProviderWire.rejectedOptionalField(
                    status: status, decoded: ProviderWire.decodeAny(body), body: request.body)
                {
                    attempt(transcript, intent: intent, config: config, transport: transport, drop: [field],
                            completion: completion)
                    return
                }
                let parsed = ProviderWire.parsePolishResponse(status: status, body: body, transcript: transcript,
                                                              model: config.effectivePolishModel)
                // zh-hant-01: clauses the model left in the wrong script are converted (guarded pass).
                completion(parsed.map { ZhScriptBackend.guarded($0, chineseOutput: config.chineseOutput) })
            }
        }
    }
}

// MARK: K1 backend

/// `KeyboardDictationBackend` over the realtime session and the polish client. Maps the session's cumulative
/// committed / pending onto K1's events: `.final(delta)` appends the newly committed text (L1 guarantees the old
/// committed is a prefix), `.partial(pending)` replaces the pending text, then `.done` / `.dropped`.
final class ProviderDictationBackend: KeyboardDictationBackend {
    private let config: KeyboardProviderConfig
    private let profile: KeyboardPolishProfile?
    private let connect: ProviderSocketConnector
    private let transport: PolishTransport
    private let scheduler: ProviderScheduler
    private let queue: DispatchQueue
    /// polish-01: records the rejected model for the app's Settings (`KeychainKeys.writeModelUnavailable`).
    private let onModelUnavailable: (String) -> Void
    private var session: RealtimeSession?
    private var sentCommitted = ""
    private var sentPending = ""

    init(config: KeyboardProviderConfig, profile: KeyboardPolishProfile?,
         queue: DispatchQueue = DispatchQueue(label: "net.potafree.shinsoku.keyboard.provider"),
         connect: ProviderSocketConnector? = nil, transport: PolishTransport = URLSessionPolishTransport(),
         scheduler: ProviderScheduler? = nil,
         onModelUnavailable: @escaping (String) -> Void = { KeychainKeys.writeModelUnavailable($0) })
    {
        self.onModelUnavailable = onModelUnavailable
        self.config = config
        self.profile = profile
        self.queue = queue
        self.connect = connect ?? { URLSessionProviderSocket(url: $0, headers: $1, queue: queue) }
        self.transport = transport
        self.scheduler = scheduler ?? DispatchProviderScheduler(queue: queue)
    }

    /// The shared config + the profile the keyboard shows; nil when recording here is not possible (no key,
    /// a batch-only provider mode) so K1 takes the app path (KB1).
    static func shared(profileId: String?) -> ProviderDictationBackend? {
        let config = KeyboardProviderConfig.loadShared()
        guard config.activeKeyPresent, config.streamsInKeyboard else { return nil }
        return ProviderDictationBackend(config: config, profile: KeyboardPolishProfile.loadShared(id: profileId))
    }

    func startRecognition(onEvent: @escaping (KeyboardRecognitionEvent) -> Void) {
        queue.async { [self] in
            session?.cancel()
            sentCommitted = ""
            sentPending = ""
            let session = RealtimeSession(config: config, connect: connect, scheduler: scheduler)
            session.onEvent = { [weak self] event in self?.forward(event, to: onEvent) }
            self.session = session
            session.start()
        }
    }

    func sendAudio(_ pcm16k: Data) { queue.async { [self] in session?.addPCM(pcm16k) } }

    func finishRecognition() { queue.async { [self] in session?.finish() } }

    func cancelRecognition() {
        queue.async { [self] in
            session?.cancel()
            session = nil
        }
    }

    func polish(_ text: String, completion: @escaping (Result<String, Error>) -> Void) {
        guard let profile else {
            completion(.failure(ProviderWire.ProviderError(message: "No profile to polish with.")))
            return
        }
        PolishClient.polish(text, intent: profile.intent, config: config, transport: transport) { [onModelUnavailable] result in
            if case .failure(let error) = result, error.kind == .modelUnavailable { onModelUnavailable(error.model) }
            completion(result.mapError { $0 as Error })
        }
    }

    /// Session → K1 events (also used by the host checks with a synchronous socket).
    func forward(_ event: RealtimeSession.Event, to onEvent: (KeyboardRecognitionEvent) -> Void) {
        switch event {
        case .listening:
            break
        case .text(let committed, let pending):
            if committed.count > sentCommitted.count, committed.hasPrefix(sentCommitted) {
                onEvent(.final(String(committed.dropFirst(sentCommitted.count))))
                sentCommitted = committed
                sentPending = "" // K1 clears pending on a final.
            }
            if pending != sentPending {
                onEvent(.partial(pending))
                sentPending = pending
            }
        case .finished:
            onEvent(.done)
        case .failed(let error):
            // K5b: a refused key / quota says so in the keyboard; anything else is a dropped connection.
            let failure = KeyboardProviderFailure.classify(error.message)
            onEvent(failure == .connection ? .dropped : .rejected(failure))
        }
    }
}

// MARK: Key presence (K1 gate)

/// K1's `KeyboardKeyPresence` from the shared keychain (K2): whether the provider's key is there; never the value.
struct SharedKeychainKeyPresence: KeyboardKeyPresence {
    var group: String? = KeychainKeys.sharedGroup()

    func hasKey(provider: String) -> Bool {
        KeychainKeys.key(provider == "soniox" ? .sonioxApiKey : .bailianApiKey, group: group).isPresent
    }
}

// MARK: Production transports

final class DispatchProviderScheduler: ProviderScheduler {
    private let queue: DispatchQueue
    init(queue: DispatchQueue) { self.queue = queue }

    private struct Timer: ProviderTimer {
        let item: DispatchWorkItem
        func cancel() { item.cancel() }
    }

    func after(_ seconds: TimeInterval, _ work: @escaping () -> Void) -> ProviderTimer {
        let item = DispatchWorkItem(block: work)
        queue.asyncAfter(deadline: .now() + seconds, execute: item)
        return Timer(item: item)
    }
}

/// `URLSessionWebSocketTask`, callbacks on `queue`. Errors are reduced to a code: a URL error description may
/// carry the request URL, and nothing request-shaped should reach a log.
final class URLSessionProviderSocket: NSObject, ProviderSocket, URLSessionWebSocketDelegate {
    var onText: ((String) -> Void)?
    var onClose: ((ProviderWire.ProviderError?) -> Void)?

    private let url: URL
    private let headers: [String: String]
    private let delegateQueue: OperationQueue
    private var session: URLSession?
    private var task: URLSessionWebSocketTask?
    private var ended = false

    init(url: URL, headers: [String: String], queue: DispatchQueue) {
        self.url = url
        self.headers = headers
        delegateQueue = OperationQueue()
        delegateQueue.maxConcurrentOperationCount = 1
        delegateQueue.underlyingQueue = queue
    }

    func open() {
        var request = URLRequest(url: url)
        for (name, value) in headers { request.setValue(value, forHTTPHeaderField: name) }
        let session = URLSession(configuration: .ephemeral, delegate: self, delegateQueue: delegateQueue)
        let task = session.webSocketTask(with: request)
        self.session = session
        self.task = task
        task.resume()
        receive()
    }

    func send(text: String) { send(.string(text)) }
    func send(data: Data) { send(.data(data)) }

    func close() {
        guard !ended else { return }
        ended = true
        onText = nil
        onClose = nil
        task?.cancel(with: .normalClosure, reason: nil)
        session?.invalidateAndCancel()
    }

    private func send(_ message: URLSessionWebSocketTask.Message) {
        task?.send(message) { [weak self] error in
            guard let error else { return }
            self?.delegateQueue.addOperation { self?.end(Self.reduce(error)) }
        }
    }

    private func receive() {
        task?.receive { [weak self] result in
            self?.delegateQueue.addOperation {
                guard let self, !self.ended else { return }
                switch result {
                case .success(.string(let text)):
                    self.onText?(text)
                    self.receive()
                case .success:
                    self.receive()
                case .failure(let error):
                    self.end(Self.reduce(error))
                }
            }
        }
    }

    func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask,
                    didCloseWith closeCode: URLSessionWebSocketTask.CloseCode, reason: Data?)
    {
        end(nil)
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        end(error.map(Self.reduce))
    }

    private func end(_ error: ProviderWire.ProviderError?) {
        guard !ended else { return }
        ended = true
        let callback = onClose
        onText = nil
        onClose = nil
        session?.invalidateAndCancel()
        callback?(error)
    }

    static func reduce(_ error: Error) -> ProviderWire.ProviderError {
        let ns = error as NSError
        return ProviderWire.ProviderError(message: "Network error (\(ns.domain) \(ns.code)).")
    }
}

final class URLSessionPolishTransport: PolishTransport {
    func post(_ request: ProviderWire.HTTPRequest, timeout: TimeInterval,
              completion: @escaping (Result<(Int, Data), ProviderWire.ProviderError>) -> Void)
    {
        var urlRequest = URLRequest(url: request.url, timeoutInterval: timeout)
        urlRequest.httpMethod = "POST"
        for (name, value) in request.headers { urlRequest.setValue(value, forHTTPHeaderField: name) }
        urlRequest.httpBody = try? JSONSerialization.data(withJSONObject: request.body)
        let session = URLSession(configuration: .ephemeral)
        session.dataTask(with: urlRequest) { data, response, error in
            defer { session.finishTasksAndInvalidate() }
            if let error {
                let timedOut = (error as? URLError)?.code == .timedOut
                completion(.failure(timedOut
                    ? ProviderWire.ProviderError(message: "Polishing timed out.")
                    : URLSessionProviderSocket.reduce(error)))
                return
            }
            completion(.success(((response as? HTTPURLResponse)?.statusCode ?? 0, data ?? Data())))
        }.resume()
    }
}
