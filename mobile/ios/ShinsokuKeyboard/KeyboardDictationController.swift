import Foundation
import OSLog
import UIKit

/// Recognition + polishing as the keyboard needs them (K3 implements this with the Swift Soniox / Bailian /
/// polish clients). Callbacks may arrive on any thread; the controller hops to the main actor.
protocol KeyboardDictationBackend: AnyObject {
    /// Opens the provider stream for 16 kHz mono PCM16. `onEvent` reports words, the end, or a drop.
    func startRecognition(onEvent: @escaping (KeyboardRecognitionEvent) -> Void)
    func sendAudio(_ pcm16k: Data)
    /// No more audio: the provider sends its last finals, then `.done`.
    func finishRecognition()
    func cancelRecognition()
    func polish(_ text: String, completion: @escaping (Result<String, Error>) -> Void)
}

enum KeyboardRecognitionEvent: Equatable {
    case partial(String)
    case final(String)
    case done
    /// Network / provider error (never carries a key or the request).
    case dropped
}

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
    private let recorder = WebAudioRecorder()
    private let backend: KeyboardDictationBackend?
    private weak var host: UIView?
    private static let log = Logger(subsystem: "net.potafree.shinsoku.keyboard", category: "dictation")

    init(host: UIView, backend: KeyboardDictationBackend?) {
        self.host = host
        self.backend = backend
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

    func recordTapped(_ conditions: KeyboardRecordConditions, polish: Bool) {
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
                    case .failure: self.send(.polishFail)
                    }
                }
            }
        case .insert(let text, let status):
            KeyboardMemory.mark("insert")
            insert?(text, status)
        case .keepAsLatest(let text, let status):
            KeyboardMemory.mark("keep_latest")
            keepAsLatest?(text, status)
        case .nothingHeard:
            nothingHeard?()
        }
    }

    private func recognition(_ event: KeyboardRecognitionEvent, generation: Int) {
        guard session.generation == generation else { return } // a previous dictation's stream
        switch event {
        case .partial(let words): send(.partial(words))
        case .final(let words): send(.final(words))
        case .done: send(.recognitionDone)
        case .dropped: send(.drop)
        }
    }

    private func audio(_ pcm16k: Data) {
        let live = session.phase == .starting || session.phase == .recording || session.flushing
        guard live else { return send(.chunk) } // a stray: the session stops the page again (KB2)
        if session.phase == .starting { KeyboardMemory.mark("capture_audio") }
        send(.chunk)
        backend?.sendAudio(pcm16k)
        if session.phase == .recording, KeyboardMemory.available < KeyboardMemory.keepMinimum { send(.lowMemory) }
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
