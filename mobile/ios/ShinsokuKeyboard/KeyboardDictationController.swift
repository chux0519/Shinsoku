import Foundation
import OSLog
import UIKit

// `KeyboardDictationBackend` / `KeyboardRecognitionEvent`: KeyboardDictationBackend.swift (Foundation only,
// so the host-run ClientChecks compile K3's backend against it).

/// kb-inline-01 K1: runs one in-keyboard dictation — feeds `KeyboardDictationSession` with taps, recorder,
/// provider and lifecycle events, and performs the effects it returns. Not wired into the UI yet (K5): the view
/// controller will own one, call `recordTapped` / `stopTapped` / `dismissed` / `memoryWarning`, and implement the
/// callbacks (`openApp` = today's `openDictationApp`).
@MainActor
final class KeyboardDictationController {
    /// Open the app instead (KB1); `reason` is logged, never shown as an error by itself.
    var openApp: ((KeyboardFallbackReason) -> Void)?
    var insert: ((String, KeyboardDictationSession.TextStatus) -> Void)?
    var keepAsLatest: ((String, KeyboardDictationSession.TextStatus) -> Void)?
    var nothingHeard: (() -> Void)?
    /// Phase or preview changed (K5 redraws).
    var onChange: ((KeyboardDictationSession) -> Void)?

    private(set) var session = KeyboardDictationSession()
    /// K5b: why the last dictation's provider ended early (connection, key rejected, quota, offline); nil when it
    /// did not. Reset at each Record tap. The UI reads it when an interrupted dictation is delivered (#58).
    private(set) var lastFailure: KeyboardProviderFailure?
    /// polish-01: the error of the last failed polish (the UI says "model unavailable" / "not in the keyboard"
    /// instead of the plain polishing-failed status). Reset at each Record tap.
    private(set) var lastPolishError: Error?
    /// K5b: the journal the last dictation left for the app (KB3); Retry re-sends it. Reset at each Record tap.
    private(set) var keptJournalId: String?
    /// The journal of the dictation being delivered (still open during the insert / nothing-heard callback, which
    /// run before `closeJournal`), else the one kept last.
    var deliveryJournalId: String? { journal?.id ?? keptJournalId }
    /// The App Group journal store (Retry reads the kept recording from it).
    var store: RecoveryJournal.Store? { journalStore }
    private let recorder: KeyboardAudioCapture
    private let backend: KeyboardDictationBackend?
    private weak var host: UIView?
    /// KB3: this dictation's recovery journal (App Group); nil when it could not be opened (the dictation goes on,
    /// logged as `journal: unavailable`).
    private var journal: RecoveryJournal.Recorder?
    /// Written into the journal entry at the tap (names only, never a key; KB6).
    private var journalProvider = ""
    private var journalProfileId: String?
    /// KB3: what an interrupted delivery did with its partial text, for the kept journal (`inserted` / `latest`).
    private var journalPartial: String?
    /// The App Group store; tests and builds without the group get nil (no journal, dictation unaffected).
    private let journalStore: RecoveryJournal.Store?
    private static let log = Logger(subsystem: "net.potafree.shinsoku.keyboard", category: "dictation")

    init(host: UIView, backend: KeyboardDictationBackend?,
         journalStore: RecoveryJournal.Store? = RecoveryJournal.Store.standard()) {
        self.host = host
        self.backend = backend
        self.journalStore = journalStore
        #if SHINSOKU_SCENE_HOOKS
        recorder = KeyboardSceneRecorder()
        #else
        recorder = WebAudioRecorder()
        #endif
        recorder.onEvent = { [weak self] in self?.recorderEvent($0) }
        recorder.onAudio = { [weak self] data in self?.audio(data) }
    }

    /// Reads the gate inputs at the tap (no key values; KB6).
    static func conditions(fullAccess: Bool, provider: String, keys: KeyboardKeyPresence,
                           appGroup: UserDefaults?) -> KeyboardRecordConditions {
        KeyboardRecordConditions(killSwitchOn: KeyboardRecordSettings.recordInKeyboard(appGroup),
                                 fullAccess: fullAccess,
                                 keyPresent: fullAccess && keys.hasKey(provider: provider),
                                 freeMemoryBytes: KeyboardMemory.available,
                                 micDenied: KeyboardRecordSettings.micDenied(appGroup))
    }

    /// `provider` / `profileId` go into the recovery journal so the app can say what it was (KB3).
    func recordTapped(_ conditions: KeyboardRecordConditions, polish: Bool, provider: String = "",
                      profileId: String? = nil) {
        journalProvider = provider
        journalProfileId = profileId
        lastFailure = nil
        lastPolishError = nil
        keptJournalId = nil
        KeyboardMemory.mark("tap_record")
        let reason = KeyboardRecordGate.fallbackReason(conditions)
        Self.log.notice("""
            in-keyboard: \(reason == nil, privacy: .public) reason=\(reason?.rawValue ?? "-", privacy: .public) \
            setting=\(conditions.killSwitchOn, privacy: .public) fullAccess=\(conditions.fullAccess, privacy: .public) \
            key=\(conditions.keyPresent, privacy: .public) free=\(conditions.freeMemoryBytes >> 20, privacy: .public)MB
            """)
        // Without a backend nothing could be recognized: same as a missing key.
        var c = conditions
        if backend == nil { c.keyPresent = false }
        send(.tapRecord(c, polish: polish))
    }

    func stopTapped() { send(.tapStop) }
    /// K5a: Cancel (starting … polishing): hard stop, nothing inserted, heard words kept as latest.
    func cancelTapped() { send(.tapCancel) }
    /// K5a: "As spoken" while polishing: insert the spoken words now.
    func asSpokenTapped() { send(.tapAsSpoken) }
    /// Keyboard hidden or host switched (viewWillDisappear / textDidChange to another document).
    func dismissed() { send(.dismiss) }
    func memoryWarning() { send(.lowMemory) }

    // MARK: Private

    private func send(_ event: KeyboardDictationSession.Event) {
        let before = session.phase
        let effects = session.handle(event)
        if session.phase != before { KeyboardMemory.mark("phase_\(session.phase.rawValue)") }
        effects.forEach(run)
        onChange?(session)
    }

    private func run(_ effect: KeyboardDictationSession.Effect) {
        switch effect {
        case .startMic:
            guard let host else {
                // No view to hold the web view: fail the start after this effect list (KB1 → app path).
                DispatchQueue.main.async { [weak self] in self?.send(.startTimeout) }
                return
            }
            recorder.start(in: host)
        case .stopMic(let reason):
            recorder.stopNow(reason: reason)
        case .flushMic(let reason):
            // The page posts its last chunk, then `.stopped` (≤ 0.5 s) → `micStopped` → finishRecognition.
            recorder.stop(reason: reason)
        case .startRecognition:
            let generation = session.generation
            backend?.startRecognition { [weak self] event in
                Task { @MainActor in self?.recognition(event, generation: generation) }
            }
        case .finishRecognition:
            backend?.finishRecognition()
        case .cancelRecognition:
            backend?.cancelRecognition()
        case .openApp(let reason):
            openApp?(reason)
        case .polish(let text):
            let generation = session.generation
            KeyboardMemory.mark("polish_start")
            backend?.polish(text) { [weak self] result in
                Task { @MainActor in
                    guard let self, self.session.generation == generation else { return }
                    switch result {
                    case .success(let polished): self.send(.polishOk(polished))
                    case .failure(let error):
                        self.lastPolishError = error
                        self.send(.polishFail)
                    }
                }
            }
        case .insert(let text, let status):
            KeyboardMemory.mark("insert")
            // K5b: an interrupted dictation is held in the pane, not inserted; it is the latest text until a pick.
            if status == .interrupted { journalPartial = "latest" }
            insert?(text, status)
        case .keepAsLatest(let text, let status):
            KeyboardMemory.mark("keep_latest")
            if status == .interrupted { journalPartial = "latest" }
            keepAsLatest?(text, status)
        case .nothingHeard:
            nothingHeard?()
        case .openJournal:
            openJournal()
        case .closeJournal(let keep):
            // Runs after insert / keepAsLatest in the same effect list (KB3: delete only once delivered).
            if keep { keptJournalId = journal?.id }
            journal?.release(delete: !keep, partial: keep ? journalPartial : nil)
            journal = nil
            journalPartial = nil
        }
    }

    private func openJournal() {
        journal?.release(delete: true) // never two at once (the session closes before it opens)
        journal = nil
        journalPartial = nil
        guard let store = journalStore else { return }
        store.prune() // store cap: oldest finished journals first
        do {
            journal = try RecoveryJournal.Recorder(store: store, provider: journalProvider,
                                                   profileId: journalProfileId)
        } catch {
            Self.log.error("journal: unavailable")
        }
    }

    private func recognition(_ event: KeyboardRecognitionEvent, generation: Int) {
        guard session.generation == generation else { return } // a previous dictation's stream
        switch event {
        case .partial(let words): send(.partial(words))
        case .final(let words): send(.final(words))
        case .done: send(.recognitionDone)
        case .dropped:
            if lastFailure == nil { lastFailure = .connection }
            send(.drop)
        case .rejected(let failure):
            lastFailure = failure
            send(.drop)
        }
    }

    private func audio(_ pcm16k: Data) {
        let live = session.phase == .starting || session.phase == .recording || session.flushing
        guard live else { return send(.chunk) } // a stray: the session stops the page again (KB2)
        if session.phase == .starting { KeyboardMemory.mark("capture_audio") }
        journal?.append(pcm16: pcm16k) // KB3: on disk before the provider sees it
        send(.chunk)
        backend?.sendAudio(pcm16k)
        if session.phase == .recording, Self.freeMemory < KeyboardMemory.keepMinimum { send(.lowMemory) }
    }

    /// Free memory while recording; a scene fake (Debug only) is not limited by the simulator's reading.
    private static var freeMemory: UInt64 {
        #if SHINSOKU_SCENE_HOOKS
        if KeyboardSceneFake.active { return .max }
        #endif
        return KeyboardMemory.available
    }

    private func recorderEvent(_ event: WebAudioRecorder.Event) {
        switch event {
        case .started:
            KeyboardMemory.mark("capture_started")
        case .failed(let failure):
            send(failure.isMicDenied ? .micDenied : .startTimeout)
        case .stopped(let reason, _):
            switch reason {
            case "no_audio": send(.noAudio)
            case "deadman", "web_process_ended", "page": send(.noPing)
            default: send(.micStopped) // our own stop: ends a flush; ignored otherwise
            }
        }
    }
}

/// The microphone side of a dictation: `WebAudioRecorder` (the hidden web page), or the scene fake in Debug builds.
@MainActor
protocol KeyboardAudioCapture: AnyObject {
    var onEvent: ((WebAudioRecorder.Event) -> Void)? { get set }
    var onAudio: ((Data) -> Void)? { get set }
    func start(in host: UIView)
    func stop(reason: String)
    func stopNow(reason: String)
}

extension WebAudioRecorder: KeyboardAudioCapture {}

/// K5b, decision 8: offline with a cloud provider and no on-device recognition. Records into the journal only (KB3:
/// the controller writes every chunk there first) and recognizes nothing; when the recording ends it reports
/// `rejected(.offline)`, so the session ends it as interrupted and keeps the journal for Retry once online.
final class KeyboardOfflineJournalBackend: KeyboardDictationBackend {
    private var onEvent: ((KeyboardRecognitionEvent) -> Void)?

    func startRecognition(onEvent: @escaping (KeyboardRecognitionEvent) -> Void) { self.onEvent = onEvent }
    func sendAudio(_ pcm16k: Data) {}
    func finishRecognition() {
        let callback = onEvent
        onEvent = nil
        callback?(.rejected(.offline))
    }
    func cancelRecognition() { onEvent = nil }
    func polish(_ text: String, completion: @escaping (Result<String, Error>) -> Void) {
        completion(.failure(CancellationError()))
    }
}

/// K5b (#58 Retry): re-sends a kept journal's recording to the provider — a new recognition of the same audio,
/// nothing new recorded — then polishes when asked. Runs on the main actor; the audio is read segment by segment
/// and sent in 85 ms chunks, 4× faster than real time (the realtime APIs take audio faster than it was spoken;
/// tier B checks the pace). `cancel()` drops the result. One replay per instance.
@MainActor
final class KeyboardJournalReplay {
    enum Outcome: Equatable {
        /// `text` = what goes in (polished, or the words when polishing is off / failed); `spoken` = the words.
        case done(text: String, spoken: String, status: KeyboardDictationSession.TextStatus)
        case nothingHeard
        case failed(KeyboardProviderFailure)
    }

    static let chunkBytes = 2720 // 85 ms of 16 kHz PCM16
    static let pace: TimeInterval = 0.085 / 4

    private let backend: KeyboardDictationBackend
    private var segments: [URL] = []
    private var file: FileHandle?
    private var timer: Timer?
    private var committed = ""
    private var pending = ""
    private var finished = false
    private var completion: ((Outcome) -> Void)?
    private var polish = false

    init(backend: KeyboardDictationBackend) { self.backend = backend }

    /// The journal's WAV segments, in order; nil when the journal or its audio is gone.
    static func audio(_ store: RecoveryJournal.Store, id: String) -> [URL]? {
        guard let entry = store.entry(id) else { return nil }
        let urls = store.audioURLs(entry)
        return urls.isEmpty ? nil : urls
    }

    /// Reads the segments lazily, one chunk per tick (a 30 min journal is ~57 MB: never all in the keyboard's memory).
    func start(audio: [URL], polish: Bool, completion: @escaping (Outcome) -> Void) {
        segments = audio.reversed()
        self.polish = polish
        self.completion = completion
        KeyboardMemory.mark("retry_start")
        backend.startRecognition { [weak self] event in
            Task { @MainActor in self?.recognition(event) }
        }
        timer = Timer.scheduledTimer(withTimeInterval: Self.pace, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
    }

    func cancel() {
        timer?.invalidate()
        timer = nil
        try? file?.close()
        file = nil
        guard completion != nil else { return }
        completion = nil
        backend.cancelRecognition()
    }

    private func tick() {
        guard let chunk = nextChunk() else {
            timer?.invalidate()
            timer = nil
            backend.finishRecognition()
            return
        }
        backend.sendAudio(chunk)
    }

    private func nextChunk() -> Data? {
        while true {
            if file == nil {
                guard let url = segments.popLast(), let handle = try? FileHandle(forReadingFrom: url) else {
                    if segments.isEmpty { return nil } else { continue }
                }
                handle.seek(toFileOffset: 44) // WAV header (RecoveryJournal.WavWriter)
                file = handle
            }
            if let data = file?.readData(ofLength: Self.chunkBytes), !data.isEmpty { return data }
            try? file?.close()
            file = nil
        }
    }

    private func recognition(_ event: KeyboardRecognitionEvent) {
        guard completion != nil, !finished else { return }
        switch event {
        case .partial(let words): pending = words
        case .final(let words):
            committed += words
            pending = ""
        case .done:
            finished = true
            let text = (committed + pending).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { return end(.nothingHeard) }
            guard polish else { return end(.done(text: text, spoken: text, status: .raw)) }
            backend.polish(text) { [weak self] result in
                Task { @MainActor in
                    switch result {
                    case .success(let polished) where !polished.isEmpty:
                        self?.end(.done(text: polished, spoken: text, status: .polished))
                    default:
                        self?.end(.done(text: text, spoken: text, status: .polishFailed))
                    }
                }
            }
        case .dropped: stop(.connection)
        case .rejected(let failure): stop(failure)
        }
    }

    private func stop(_ failure: KeyboardProviderFailure) {
        finished = true
        timer?.invalidate()
        timer = nil
        try? file?.close()
        file = nil
        end(.failed(failure))
    }

    private func end(_ outcome: Outcome) {
        let callback = completion
        completion = nil
        KeyboardMemory.mark("retry_end")
        callback?(outcome)
    }
}

#if SHINSOKU_SCENE_HOOKS
// K7s: tier-B scene fake. Compiled only with SHINSOKU_SCENE_HOOKS, which ShinsokuKeyboard/Version.xcconfig sets for
// the Debug configuration only (review_lint R10 keeps it out of Release). The Debug app turns it on with the launch
// argument `-ShinsokuSceneKeyboardFake on` (App Group bool `scene.keyboardFake`). While on, a Record tap inside the
// keyboard uses a fake microphone (silence, no web page, no permission) and a scripted backend (fixed words, fixed
// polish), and the gate's key / memory inputs count as present: a simulator has neither a provider key nor a
// meaningful extension memory reading. Kill switch, Full Access and mic-denied stay real.
@MainActor
enum KeyboardSceneFake {
    static let defaultsKey = "scene.keyboardFake"
    /// The words the fake "hears" (one partial, then final) and what its polish returns. Same strings in
    /// KeyboardSceneTests/InlineDictationSceneTests.swift.
    nonisolated static let partial = "Scene words"
    nonisolated static let spoken = "Scene words from the keyboard"
    nonisolated static let polished = "Scene text, polished."
    /// polish-01 P4: App Group string `scene.keyboardFakePolish`; `model_unavailable` makes the fake polish fail as a
    /// retired model would (`retiredModel`), through the real flag write. Absent = polish succeeds.
    static let polishModeKey = "scene.keyboardFakePolish"
    nonisolated static let modelUnavailable = "model_unavailable"
    nonisolated static let retiredModel = "example-retired-model"

    /// zh-hant-01 Z5: App Group string `scene.keyboardFakeScript`; `zh` makes the fake "hear" `zhEvents` (Simplified,
    /// one every 0.8 s; the last final arrives at Stop) and its polish return the text unchanged, so what is inserted
    /// is the Chinese output conversion alone. Same events as `mobile/test/fixtures/zh_hant/scene.json` (a Dart test
    /// checks this file against it).
    static let scriptKey = "scene.keyboardFakeScript"
    nonisolated static let zhScript = "zh"
    nonisolated static let zhEvents: [KeyboardRecognitionEvent] = [
        .partial("这个软件"), .partial("这个软件可以剪"), .final("这个软件可以剪视频。"),
        .partial("我昨天去剪了头发，感觉"), .final("我昨天去剪了头发，感觉很好。"),
    ]

    /// Read at each keyboard appearance (`refresh`), so a relaunched app can switch it between scenes.
    private(set) static var active = false
    private(set) static var polishMode = ""
    private(set) static var script = ""

    static func refresh(_ defaults: UserDefaults? = ProfileGroup.defaults) {
        active = defaults?.bool(forKey: defaultsKey) ?? false
        polishMode = defaults?.string(forKey: polishModeKey) ?? ""
        script = defaults?.string(forKey: scriptKey) ?? ""
    }
}

/// The real recorder, or silence on a timer while the scene fake is on (decided at each start).
@MainActor
final class KeyboardSceneRecorder: KeyboardAudioCapture {
    var onEvent: ((WebAudioRecorder.Event) -> Void)?
    var onAudio: ((Data) -> Void)?
    private let real = WebAudioRecorder()
    private var fakeTimer: Timer?
    private var fakeRunning = false
    private var fakeChunks = 0
    private static let log = Logger(subsystem: "net.potafree.shinsoku.keyboard", category: "scene")

    init() {
        real.onEvent = { [weak self] in self?.onEvent?($0) }
        real.onAudio = { [weak self] in self?.onAudio?($0) }
    }

    func start(in host: UIView) {
        guard KeyboardSceneFake.active else { return real.start(in: host) }
        guard !fakeRunning else { return }
        Self.log.notice("scene fake recorder: start")
        fakeRunning = true
        fakeChunks = 0
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
            guard let self, self.fakeRunning else { return }
            self.onEvent?(.started(sampleRate: 16_000))
            self.fakeTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
                Task { @MainActor in self?.fakeChunk() }
            }
        }
    }

    func stop(reason: String) {
        guard fakeRunning else { return real.stop(reason: reason) }
        // Like the page: the last chunk, then `.stopped` a moment later.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in self?.finishFake(reason) }
    }

    func stopNow(reason: String) {
        guard fakeRunning else { return real.stopNow(reason: reason) }
        finishFake(reason)
    }

    private func fakeChunk() {
        guard fakeRunning else { return }
        fakeChunks += 1
        onAudio?(Data(count: 3_200)) // 100 ms of 16 kHz PCM16 silence
    }

    private func finishFake(_ reason: String) {
        guard fakeRunning else { return }
        fakeRunning = false
        fakeTimer?.invalidate()
        fakeTimer = nil
        Self.log.notice("scene fake recorder: stopped reason=\(reason, privacy: .public)")
        onEvent?(.stopped(reason: reason, seconds: Double(fakeChunks) / 10))
    }
}

/// Scripted recognition + polish: a partial after 0.5 s, the final words after 1 s, `.done` once the audio ends;
/// polish returns `KeyboardSceneFake.polished` after 0.3 s. No network, no key. With the `zh` script
/// (`KeyboardSceneFake.zhEvents`): one event every 0.8 s from 0.5 s, except the last final, which arrives at Stop
/// (like a provider's last sentence); polish returns its input.
final class KeyboardSceneFakeBackend: KeyboardDictationBackend {
    private var onEvent: ((KeyboardRecognitionEvent) -> Void)?
    private var finalSent = false
    private let zh: Bool
    private var zhNext = 0

    init(script: String) { zh = script == KeyboardSceneFake.zhScript }

    func startRecognition(onEvent: @escaping (KeyboardRecognitionEvent) -> Void) {
        self.onEvent = onEvent
        if zh {
            for i in 0..<(KeyboardSceneFake.zhEvents.count - 1) {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5 + 0.8 * Double(i)) { [weak self] in
                    self?.sendZh(upTo: i + 1, partials: true)
                }
            }
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.onEvent?(.partial(KeyboardSceneFake.partial))
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in self?.sendFinal() }
    }

    func sendAudio(_ pcm16k: Data) {}

    func finishRecognition() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
            guard let self else { return }
            if self.zh {
                self.sendZh(upTo: KeyboardSceneFake.zhEvents.count, partials: false)
            } else {
                self.sendFinal()
            }
            let callback = self.onEvent
            self.onEvent = nil
            callback?(.done)
        }
    }

    /// Sends the `zh` events before `end` not sent yet; at Stop (`partials` false) only the finals.
    private func sendZh(upTo end: Int, partials: Bool) {
        guard let onEvent else { return }
        while zhNext < end {
            let event = KeyboardSceneFake.zhEvents[zhNext]
            zhNext += 1
            if case .partial = event, !partials { continue }
            onEvent(event)
        }
    }

    func cancelRecognition() { onEvent = nil }

    func polish(_ text: String, completion: @escaping (Result<String, Error>) -> Void) {
        let zh = self.zh
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            if zh { return completion(.success(text)) }
            let mode = MainActor.assumeIsolated { KeyboardSceneFake.polishMode }
            guard mode == KeyboardSceneFake.modelUnavailable else {
                return completion(.success(KeyboardSceneFake.polished))
            }
            // polish-01 P4: what ProviderDictationBackend does on a model-unavailable answer (real flag write).
            let model = KeyboardSceneFake.retiredModel
            let written = KeychainKeys.writeModelUnavailable(model)
            Logger(subsystem: "net.potafree.shinsoku.keyboard", category: "scene")
                .notice("scene fake polish: model unavailable, flag written=\(written)")
            completion(.failure(ProviderWire.ProviderError(message: "Scene: model unavailable.",
                                                           kind: .modelUnavailable, model: model)))
        }
    }

    private func sendFinal() {
        guard !finalSent, let onEvent else { return }
        finalSent = true
        onEvent(.final(KeyboardSceneFake.spoken))
    }
}
#endif
