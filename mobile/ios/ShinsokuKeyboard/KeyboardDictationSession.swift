import Foundation

/// kb-inline-01 K1: the in-keyboard dictation as a pure state machine (no UIKit, no timers, no I/O). The
/// controller feeds it events (taps, recorder, provider, lifecycle) and runs the effects it returns; the seeded
/// model test (`SessionChecks/`) drives it with random event sequences and checks group KB of
/// docs/design/state_invariants.md after every step.
///
/// Phases: idle → starting (mic requested, no audio yet) → recording → finishing (mic off, waiting for the
/// provider's last words) → polishing → idle. Any start failure before audio → open the app (KB1). The mic is
/// commanded on exactly while starting or recording (KB2). A dictation delivers once: insert when the keyboard is
/// still where it was, otherwise keep it as the latest dictation (KB4). Committed words only grow; a drop ends
/// the dictation with committed + pending (KB5).
struct KeyboardDictationSession {
    enum Phase: String, Equatable {
        case idle, starting, recording, finishing, polishing
    }

    enum Event: Equatable {
        /// Record tapped while idle; `conditions` are read at the tap, `polish` = the profile polishes.
        case tapRecord(KeyboardRecordConditions, polish: Bool)
        case tapStop
        /// ≈ 85 ms of PCM from the web view.
        case chunk
        /// Provider interim words (replace the pending text).
        case partial(String)
        /// Provider final words (appended to the committed text).
        case final(String)
        /// The provider closed the stream after `finishRecognition` (K3 sends it after the last final).
        case recognitionDone
        case polishOk(String)
        case polishFail
        /// Network / provider error.
        case drop
        /// Native dead-man: no audio from the page for 3 s.
        case noAudio
        /// The page stopped itself (no native ping for 3 s) or its web content process ended.
        case noPing
        case startTimeout
        case micDenied
        case lowMemory
        /// Keyboard hidden or host switched.
        case dismiss
        /// The extension process ended (the page and every timer die with it).
        case kill
        /// A new keyboard instance came up.
        case relaunch
        /// The recorder finished a flushing stop (the page posted its last chunk, or the 0.5 s cap passed).
        case micStopped
        /// K5a: Cancel while starting, recording, finishing or polishing. Hard stop, insert nothing; words heard so
        /// far become the latest dictation (`keepAsLatest`, status `cancelled`) so nothing is lost (KB3/KB4).
        case tapCancel
        /// K5a: "As spoken" while polishing: deliver the spoken words now; a late polish answer is ignored.
        case tapAsSpoken
    }

    /// How the delivered text came about (K5 shows a status for everything but `.polished` / `.raw`).
    enum TextStatus: String, Equatable {
        case polished
        /// No polishing asked for this profile.
        case raw
        /// Polishing failed: the spoken words, with a status saying so (KB4).
        case polishFailed = "polish_failed"
        /// Recognition dropped: committed + pending (KB5).
        case interrupted
        /// The person cancelled: committed + pending (or the text sent to polishing), kept, never inserted.
        case cancelled
    }

    enum Effect: Equatable {
        /// Load the hidden web view and ask for the mic.
        case startMic
        /// Stop the page's tracks and tear the web view down now (idempotent).
        case stopMic(String)
        /// Tap Stop: stop the tracks but let the page post its last chunk first (≤ 0.5 s, KB3; KB2 allows 3 s);
        /// `micStopped` follows. Chunks until then still go to the provider.
        case flushMic(String)
        case startRecognition
        /// No more audio: ask the provider for its last words.
        case finishRecognition
        case cancelRecognition
        /// Today's `openDictationApp` path.
        case openApp(KeyboardFallbackReason)
        case polish(String)
        /// Insert into the field this dictation was made for, once.
        case insert(String, TextStatus)
        /// The field is gone: keep it as the latest dictation (Insert key, app), insert nothing here.
        case keepAsLatest(String, TextStatus)
        case nothingHeard
        /// KB3: open this dictation's recovery journal (before the mic: every chunk goes there first).
        case openJournal
        /// KB3: the dictation ended. `keep` false = delete it (its text was inserted / kept as the latest, or no
        /// audio was ever accepted); true = leave it for the app's "Recovered" card (a drop: the provider may
        /// not have heard everything). After `kill` no effect runs: the journal stays for the app.
        case closeJournal(keep: Bool)
    }

    private(set) var phase: Phase = .idle
    /// Provider words that will not change (L1: only grows during one dictation).
    private(set) var committed = ""
    /// Provider interim words; may change.
    private(set) var pending = ""
    /// The keyboard was dismissed or the host changed since this dictation started (KB4).
    private(set) var dismissed = false
    /// What the state machine has commanded for the page's tracks (KB2: true exactly while starting/recording).
    private(set) var micOn = false
    /// Bumped on every Record tap that starts or falls back; lets checks tell dictations apart.
    private(set) var generation = 0
    private var polishWanted = false
    /// After `flushMic`, until `micStopped`: the last chunks may still arrive and `finishRecognition` waits.
    private(set) var flushing = false
    /// The raw text sent to polishing (the fallback when polishing fails). Kept after the delivery so the UI can
    /// offer "What I said" for a polished insert (K5a, #54).
    private(set) var rawText = ""
    /// KB3: this dictation's journal is open (from the accepted tap until the dictation ends).
    private(set) var journalOpen = false

    /// What the live preview shows.
    var preview: String { committed + pending }

    @discardableResult
    mutating func handle(_ event: Event) -> [Effect] {
        if event == .kill || event == .relaunch {
            // The process (and with it the page, its tracks and every request) is gone or new; start clean.
            self = KeyboardDictationSession(generation: generation)
            return []
        }
        switch phase {
        case .idle: return idle(event)
        case .starting: return starting(event)
        case .recording: return recording(event)
        case .finishing: return finishing(event)
        case .polishing: return polishing(event)
        }
    }

    private init(generation: Int) { self.generation = generation }
    init() {}

    // MARK: Phases

    private mutating func idle(_ event: Event) -> [Effect] {
        switch event {
        case .tapRecord(let conditions, let polish):
            generation += 1
            if let reason = KeyboardRecordGate.fallbackReason(conditions) { return [.openApp(reason)] }
            phase = .starting
            committed = ""
            pending = ""
            rawText = ""
            dismissed = false
            polishWanted = polish
            micOn = true
            journalOpen = true
            return [.openJournal, .startMic, .startRecognition]
        case .chunk:
            return [.stopMic("stray_chunk")] // a page that outlived its session (KB2)
        default:
            return []
        }
    }

    private mutating func starting(_ event: Event) -> [Effect] {
        switch event {
        case .chunk:
            phase = .recording
            return []
        case .tapStop, .tapCancel:
            return end([.stopMic("cancelled"), .cancelRecognition])
        case .dismiss:
            // Nowhere to open the app from; nothing was heard.
            return end([.stopMic("dismiss"), .cancelRecognition])
        case .startTimeout, .noAudio, .noPing:
            return fallBack(.startTimeout)
        case .micDenied:
            return fallBack(.micDenied)
        case .lowMemory:
            return fallBack(.lowMemory)
        case .drop:
            return fallBack(.providerFailed)
        default:
            return []
        }
    }

    private mutating func recording(_ event: Event) -> [Effect] {
        switch event {
        case .partial(let words):
            pending = words
            return []
        case .final(let words):
            commit(words)
            return []
        case .tapStop:
            // Flushing stop: the last words are not lost (KB3); the provider finishes once the page is done.
            micOn = false
            flushing = true
            phase = .finishing
            return [.flushMic("user")]
        case .noAudio:
            return stopRecording("no_audio")
        case .noPing:
            return stopRecording("page_stopped")
        case .lowMemory:
            return stopRecording("low_memory")
        case .dismiss:
            dismissed = true
            return stopRecording("dismiss")
        case .drop:
            micOn = false
            return [.stopMic("drop")] + deliver(preview, .interrupted)
        case .tapCancel:
            micOn = false
            return [.stopMic("cancelled"), .cancelRecognition] + keep(preview, .cancelled)
        default:
            return []
        }
    }

    private mutating func finishing(_ event: Event) -> [Effect] {
        switch event {
        case .partial(let words):
            pending = words
            return []
        case .final(let words):
            commit(words)
            return []
        case .recognitionDone:
            flushing = false // the provider ended on its own; the page's flush ends by itself
            let text = preview
            guard polishWanted, !text.isEmpty else { return deliver(text, .raw) }
            rawText = text
            phase = .polishing
            return [.polish(text)]
        case .drop:
            return deliver(preview, .interrupted)
        case .dismiss:
            dismissed = true
            guard flushing else { return [] }
            flushing = false
            return [.stopMic("dismiss"), .finishRecognition]
        case .micStopped, .noPing, .noAudio, .lowMemory:
            guard flushing else { return [] }
            flushing = false
            return [.finishRecognition]
        case .chunk:
            return flushing ? [] : [.stopMic("stray_chunk")]
        case .tapCancel:
            let stop: [Effect] = flushing ? [.stopMic("cancelled")] : []
            return stop + [.cancelRecognition] + keep(preview, .cancelled)
        default:
            return []
        }
    }

    private mutating func polishing(_ event: Event) -> [Effect] {
        switch event {
        case .polishOk(let text):
            return deliver(text.isEmpty ? rawText : text, text.isEmpty ? .polishFailed : .polished)
        case .polishFail, .drop:
            return deliver(rawText, .polishFailed)
        case .tapAsSpoken:
            return deliver(rawText, .raw)
        case .tapCancel:
            return keep(rawText, .cancelled)
        case .dismiss:
            dismissed = true
            return []
        case .chunk:
            return [.stopMic("stray_chunk")]
        default:
            return []
        }
    }

    // MARK: Helpers

    private mutating func commit(_ words: String) {
        committed += words
        pending = ""
    }

    private mutating func stopRecording(_ reason: String) -> [Effect] {
        micOn = false
        phase = .finishing
        return [.stopMic(reason), .finishRecognition]
    }

    private mutating func fallBack(_ reason: KeyboardFallbackReason) -> [Effect] {
        end([.stopMic(reason.rawValue), .cancelRecognition, .openApp(reason)])
    }

    /// Back to idle; closes the journal after `effects` (so an insert / keep-as-latest runs before the delete).
    private mutating func end(_ effects: [Effect], keepJournal: Bool = false) -> [Effect] {
        phase = .idle
        micOn = false
        flushing = false
        guard journalOpen else { return effects }
        journalOpen = false
        return effects + [.closeJournal(keep: keepJournal)]
    }

    /// Cancel: the one delivery is `keepAsLatest` (never an insert), or `nothingHeard` when no words came.
    private mutating func keep(_ text: String, _ status: TextStatus) -> [Effect] {
        end([text.isEmpty ? .nothingHeard : .keepAsLatest(text, status)])
    }

    /// The one delivery of this dictation (KB4); back to idle.
    private mutating func deliver(_ text: String, _ status: TextStatus) -> [Effect] {
        let effect: Effect
        if text.isEmpty {
            effect = .nothingHeard
        } else if dismissed {
            effect = .keepAsLatest(text, status)
        } else {
            effect = .insert(text, status)
        }
        // KB3: an interrupted dictation keeps its audio (the provider may have missed the tail).
        return end([effect], keepJournal: status == .interrupted)
    }
}
