import Foundation

// Host-side checks for the in-keyboard dictation (kb-inline-01 K1; not part of any Xcode target):
// KeyboardDictationSession (group KB of docs/design/state_invariants.md), KeyboardRecordGate, the kill switch
// default and PCMResampler. Seeded model test (seeds 1 / 7 / 42, or SHINSOKU_MODEL_SEEDS=<n,...>) + named
// regressions. Run:
//   mobile/ios/ShinsokuKeyboard/SessionChecks/run.sh

typealias S = KeyboardDictationSession
typealias E = KeyboardDictationSession.Event
typealias F = KeyboardDictationSession.Effect

var failures = 0
func check(_ condition: Bool, _ name: String, line: Int = #line) {
    if !condition {
        failures += 1
        print("FAIL \(name) (line \(line))")
    }
}

let ok = KeyboardRecordConditions.allClear
func cond(_ edit: (inout KeyboardRecordConditions) -> Void) -> KeyboardRecordConditions {
    var c = ok
    edit(&c)
    return c
}

/// Runs events; returns every effect, in order.
func run(_ events: [E], on s: inout S) -> [F] { events.flatMap { s.handle($0) } }
func run(_ events: [E]) -> (S, [F]) {
    var s = S()
    let fx = run(events, on: &s)
    return (s, fx)
}
func deliveries(_ fx: [F]) -> [F] {
    fx.filter {
        switch $0 {
        case .insert, .keepAsLatest, .nothingHeard: return true
        default: return false
        }
    }
}
func opensApp(_ fx: [F]) -> Bool { fx.contains { if case .openApp = $0 { return true } else { return false } } }

// MARK: Gate (KB1 conditions)

check(KeyboardRecordGate.canRecordHere(ok), "all clear → in keyboard")
check(KeyboardRecordGate.fallbackReason(cond { $0.killSwitchOn = false }) == .killSwitchOff, "kill switch off")
check(KeyboardRecordGate.fallbackReason(cond { $0.fullAccess = false }) == .noFullAccess, "no full access")
check(KeyboardRecordGate.fallbackReason(cond { $0.keyPresent = false }) == .noKey, "no key")
check(KeyboardRecordGate.fallbackReason(cond { $0.freeMemoryBytes = KeyboardMemory.startMinimum - 1 }) == .lowMemory,
      "below start minimum")
check(KeyboardRecordGate.fallbackReason(cond { $0.micDenied = true }) == .micDenied, "mic denied")
let allBad = KeyboardRecordConditions(killSwitchOn: false, fullAccess: false, keyPresent: false, freeMemoryBytes: 0,
                                      micDenied: true)
check(KeyboardRecordGate.fallbackReason(allBad) == .killSwitchOff, "kill switch is reported first")
check(!NoProviderKeys().hasKey(provider: "soniox"), "stub key reader: no key until K2")

// Kill switch default (App Group bool, default true when absent).
let suite = "example-shinsoku-checks-\(UUID().uuidString)"
if let d = UserDefaults(suiteName: suite) {
    check(KeyboardRecordSettings.recordInKeyboard(d), "kill switch absent → on")
    d.set(false, forKey: KeyboardRecordSettings.recordInKeyboardKey)
    check(!KeyboardRecordSettings.recordInKeyboard(d), "kill switch stored off")
    d.set(true, forKey: KeyboardRecordSettings.recordInKeyboardKey)
    check(KeyboardRecordSettings.recordInKeyboard(d), "kill switch stored on")
    d.set("yes", forKey: KeyboardRecordSettings.recordInKeyboardKey)
    check(KeyboardRecordSettings.recordInKeyboard(d), "kill switch malformed → on")
    check(!KeyboardRecordSettings.micDenied(d), "mic denied absent → unknown (allowed)")
    d.removePersistentDomain(forName: suite)
}
check(KeyboardRecordSettings.recordInKeyboard(nil), "no App Group → kill switch on (Full Access gate decides)")

// MARK: Named regressions

do { // KB1: kill switch off → app path only.
    let (s, fx) = run([.tapRecord(cond { $0.killSwitchOn = false }, polish: true)])
    check(fx == [.openApp(.killSwitchOff)] && s.phase == .idle && !s.micOn, "R1 kill switch off → app, no mic")
}
do { // KB1: NotAllowedError while starting → stop + app.
    let (s, fx) = run([.tapRecord(ok, polish: true), .micDenied])
    check(fx == [.openJournal, .startMic, .startRecognition, .stopMic("mic_denied"), .cancelRecognition,
                 .openApp(.micDenied), .closeJournal(keep: false)]
          && s.phase == .idle, "R2 mic denied while starting → app, empty journal deleted")
}
do { // KB1: no audio before the start timeout → app.
    let (_, fx) = run([.tapRecord(ok, polish: true), .startTimeout])
    check(fx.suffix(2) == [.openApp(.startTimeout), .closeJournal(keep: false)], "R3 start timeout → app")
}
do { // KB1: never both — a failure after audio never opens the app.
    let (_, fx) = run([.tapRecord(ok, polish: true), .chunk, .startTimeout, .micDenied, .lowMemory, .drop])
    check(!opensApp(fx), "R4 failure after audio keeps the in-keyboard path")
}
do { // KB2 + KB4: dismissed while recording → mic off, then kept, not inserted.
    let (s, fx) = run([.tapRecord(ok, polish: true), .chunk, .final("hello "), .dismiss, .recognitionDone,
                       .polishOk("Hello.")])
    check(fx.contains(.stopMic("dismiss")), "R5 dismiss stops the mic")
    check(deliveries(fx) == [.keepAsLatest("Hello.", .polished)] && s.phase == .idle, "R5 dismissed → kept, not inserted")
}
do { // KB4: dismissed while polishing → not inserted.
    let (_, fx) = run([.tapRecord(ok, polish: true), .chunk, .final("a"), .tapStop, .recognitionDone, .dismiss,
                       .polishOk("A.")])
    check(deliveries(fx) == [.keepAsLatest("A.", .polished)], "R6 dismiss while polishing")
}
do { // KB4: polishing fails → raw text with a status.
    let (_, fx) = run([.tapRecord(ok, polish: true), .chunk, .final("raw words"), .tapStop, .recognitionDone,
                       .polishFail])
    check(deliveries(fx) == [.insert("raw words", .polishFailed)], "R7 polish fail → raw")
}
do { // KB4: insert once even when the polisher answers twice.
    let (_, fx) = run([.tapRecord(ok, polish: true), .chunk, .final("x"), .tapStop, .recognitionDone,
                       .polishOk("X."), .polishOk("X!"), .polishFail])
    check(deliveries(fx) == [.insert("X.", .polished)], "R8 one insert per dictation")
}
do { // KB5: drop keeps committed + pending.
    let (_, fx) = run([.tapRecord(ok, polish: true), .chunk, .final("one "), .partial("two"), .drop])
    check(fx.contains(.stopMic("drop")), "R9 drop stops the mic")
    check(deliveries(fx) == [.insert("one two", .interrupted)], "R9 drop → committed + pending")
}
do { // KB5: drop after stop, while the provider finishes.
    let (_, fx) = run([.tapRecord(ok, polish: true), .chunk, .partial("only pending"), .tapStop, .drop])
    check(deliveries(fx) == [.insert("only pending", .interrupted)], "R10 drop while finishing keeps pending")
}
do { // KB2: a chunk after the session ended stops the page again.
    let (_, fx) = run([.tapRecord(ok, polish: false), .chunk, .tapStop, .recognitionDone, .chunk])
    check(fx.last == .stopMic("stray_chunk"), "R11 stray chunk → stop mic")
}
do { // KB2: the page's dead-man (no ping) ends recording.
    let (s, fx) = run([.tapRecord(ok, polish: false), .chunk, .final("hi"), .noPing])
    check(s.phase == .finishing && !s.micOn && fx.contains(.finishRecognition), "R12 no ping → finishing")
}
do { // KB2: native dead-man (no audio).
    let (s, _) = run([.tapRecord(ok, polish: false), .chunk, .noAudio])
    check(s.phase == .finishing && !s.micOn, "R13 no audio → finishing")
}
do { // Cancel while starting: neither app nor insert.
    let (s, fx) = run([.tapRecord(ok, polish: true), .tapStop])
    check(!opensApp(fx) && deliveries(fx).isEmpty && s.phase == .idle && !s.micOn, "R14 cancel while starting")
}
do { // No polishing profile → raw text inserted directly.
    let (_, fx) = run([.tapRecord(ok, polish: false), .chunk, .final("plain"), .tapStop, .recognitionDone])
    check(deliveries(fx) == [.insert("plain", .raw)] && !fx.contains(.polish("plain")), "R15 no polish → raw")
}
do { // Nothing heard → nothing inserted, no polish call.
    let (_, fx) = run([.tapRecord(ok, polish: true), .chunk, .tapStop, .recognitionDone])
    check(deliveries(fx) == [.nothingHeard], "R16 nothing heard")
}
do { // Kill mid-recording: fresh state, mic off, nothing inserted later.
    var s = S()
    var fx = run([.tapRecord(ok, polish: true), .chunk, .final("lost?"), .kill], on: &s)
    fx += run([.relaunch, .recognitionDone, .polishOk("late")], on: &s)
    check(s.phase == .idle && !s.micOn && deliveries(fx).isEmpty, "R17 kill → nothing inserted afterwards")
}
do { // Low memory while starting → app; while recording → finish with what was heard.
    let (_, a) = run([.tapRecord(ok, polish: true), .lowMemory])
    check(a.contains(.openApp(.lowMemory)), "R18 low memory while starting → app")
    let (_, b) = run([.tapRecord(ok, polish: false), .chunk, .final("kept"), .lowMemory, .recognitionDone])
    check(deliveries(b) == [.insert("kept", .raw)], "R18 low memory while recording keeps words")
}
do { // Provider fails before any audio → app (nothing to keep).
    let (_, fx) = run([.tapRecord(ok, polish: true), .drop])
    check(fx.contains(.openApp(.providerFailed)), "R19 provider fails while starting → app")
}
do { // A second dictation after a dismissed one inserts again (dismiss is per dictation).
    let (_, fx) = run([.tapRecord(ok, polish: false), .chunk, .final("a"), .dismiss, .recognitionDone,
                       .tapRecord(ok, polish: false), .chunk, .final("b"), .tapStop, .recognitionDone])
    check(deliveries(fx) == [.keepAsLatest("a", .raw), .insert("b", .raw)], "R20 dismiss is per dictation")
}

do { // KB3 (coordinator 2026-12-05): tap Stop flushes; the last chunk reaches the provider before finishing.
    var s = S()
    var fx = run([.tapRecord(ok, polish: false), .chunk, .final("first "), .tapStop], on: &s)
    check(fx.last == .flushMic("user") && !fx.contains(.finishRecognition) && s.flushing && !s.micOn,
          "R21 tap stop → flush, provider not finished yet")
    fx = run([.chunk], on: &s)
    check(fx.isEmpty && s.phase == .finishing, "R21 last chunk while flushing is kept, not a stray")
    fx = run([.micStopped], on: &s)
    check(fx == [.finishRecognition] && !s.flushing, "R21 page done → finish recognition")
    fx = run([.final("last"), .recognitionDone], on: &s)
    check(deliveries(fx) == [.insert("first last", .raw)], "R21 last words kept")
    fx = run([.chunk], on: &s)
    check(fx == [.stopMic("stray_chunk")], "R21 chunk after the dictation is a stray")
}
do { // Dismiss while flushing: hard stop now, then finish (kept, not inserted).
    let (s, fx) = run([.tapRecord(ok, polish: false), .chunk, .final("x"), .tapStop, .dismiss])
    check(Array(fx.suffix(2)) == [.stopMic("dismiss"), .finishRecognition] && !s.flushing, "R22 dismiss while flushing")
}
do { // Failures and the kill switch path keep the hard stop.
    let (_, a) = run([.tapRecord(ok, polish: false), .chunk, .noAudio])
    let (_, b) = run([.tapRecord(ok, polish: false), .chunk, .dismiss])
    let (_, c) = run([.tapRecord(ok, polish: false), .chunk, .drop])
    let (_, d) = run([.tapRecord(ok, polish: false), .micDenied])
    check(!(a + b + c + d).contains { if case .flushMic = $0 { return true } else { return false } },
          "R23 only tap Stop flushes")
}
do { // A recorder that never reports the flush still ends: its 0.5 s cap posts micStopped; dead-man too.
    let (_, fx) = run([.tapRecord(ok, polish: false), .chunk, .tapStop, .noPing])
    check(fx.last == .finishRecognition, "R24 page stopped while flushing → finish")
}

// KB3 recovery journal (K4).
do { // Opened before the mic, so the first chunk has somewhere to go.
    let (s, fx) = run([.tapRecord(ok, polish: true)])
    check(fx.first == .openJournal && s.journalOpen, "R25 journal opens before the mic")
    let (_, off) = run([.tapRecord(cond { $0.killSwitchOn = false }, polish: true)])
    check(!off.contains(.openJournal), "R25 app path opens no journal")
}
do { // Inserted → deleted, after the insert.
    let (s, fx) = run([.tapRecord(ok, polish: false), .chunk, .final("hi"), .tapStop, .micStopped, .recognitionDone])
    check(fx.suffix(2) == [.insert("hi", .raw), .closeJournal(keep: false)] && !s.journalOpen,
          "R26 inserted → journal deleted after the insert")
}
do { // Kept as the latest (dismissed) → deleted after the keep.
    let (_, fx) = run([.tapRecord(ok, polish: true), .chunk, .final("a"), .dismiss, .recognitionDone, .polishOk("A.")])
    check(fx.suffix(2) == [.keepAsLatest("A.", .polished), .closeJournal(keep: false)], "R27 kept as latest → deleted")
}
do { // Drop → the text goes in, the audio stays for the app; also when nothing was recognized yet.
    let (_, a) = run([.tapRecord(ok, polish: true), .chunk, .final("one "), .drop])
    check(a.suffix(2) == [.insert("one ", .interrupted), .closeJournal(keep: true)], "R28 drop keeps the journal")
    let (_, b) = run([.tapRecord(ok, polish: true), .chunk, .chunk, .drop])
    check(b.suffix(2) == [.nothingHeard, .closeJournal(keep: true)], "R28 drop before any words keeps the audio")
    let (_, c) = run([.tapRecord(ok, polish: false), .chunk, .tapStop, .drop])
    check(c.last == .closeJournal(keep: true), "R28 drop while finishing keeps the journal")
}
do { // Kill mid-recording: no close at all (the journal stays on disk for the app).
    var s = S()
    let fx = run([.tapRecord(ok, polish: true), .chunk, .final("x"), .kill, .relaunch], on: &s)
    check(!fx.contains { if case .closeJournal = $0 { return true } else { return false } } && !s.journalOpen,
          "R29 kill leaves the journal")
}
do { // Polishing fails → raw text inserted → deleted (the words are in the field).
    let (_, fx) = run([.tapRecord(ok, polish: true), .chunk, .final("raw"), .tapStop, .micStopped,
                       .recognitionDone, .polishFail])
    check(fx.suffix(2) == [.insert("raw", .polishFailed), .closeJournal(keep: false)], "R30 polish fail → deleted")
}

// MARK: K5a — Cancel and As spoken (coordinator, 2026-12-06)

/// Effects without K4's journal effects; the journal close is asserted on its own.
func noJournal(_ fx: [F]) -> [F] {
    fx.filter {
        switch $0 {
        case .openJournal, .closeJournal: return false
        default: return true
        }
    }
}
let deleted = F.closeJournal(keep: false)

do { // Cancel while starting: hard stop, nothing kept, no app; the empty journal is deleted.
    let (s, fx) = run([.tapRecord(ok, polish: true), .tapCancel])
    check(noJournal(fx).suffix(2) == [.stopMic("cancelled"), .cancelRecognition] && s.phase == .idle && !s.micOn
          && fx.last == deleted && !opensApp(fx), "R31 cancel while starting")
}
do { // Cancel while recording: hard stop (not a flush), words kept as latest, never inserted; journal deleted after.
    let (s, fx) = run([.tapRecord(ok, polish: true), .chunk, .final("hello "), .partial("wor"), .tapCancel])
    check(Array(fx.suffix(4)) == [.stopMic("cancelled"), .cancelRecognition, .keepAsLatest("hello wor", .cancelled),
                                  deleted] && s.phase == .idle && !s.micOn, "R32 cancel while recording keeps the words")
    let (_, silent) = run([.tapRecord(ok, polish: true), .chunk, .tapCancel])
    check(silent.suffix(2) == [.nothingHeard, deleted], "R32 cancel with no words → nothing heard, journal deleted")
}
do { // Cancel while finishing (flushing and after the flush): the page stops now; kept, not inserted.
    let (_, a) = run([.tapRecord(ok, polish: false), .chunk, .final("a "), .tapStop, .tapCancel])
    check(Array(a.suffix(4)) == [.stopMic("cancelled"), .cancelRecognition, .keepAsLatest("a ", .cancelled), deleted],
          "R33 cancel while flushing")
    var s = S()
    let b = run([.tapRecord(ok, polish: false), .chunk, .final("a "), .tapStop, .micStopped, .tapCancel], on: &s)
    check(Array(b.suffix(3)) == [.cancelRecognition, .keepAsLatest("a ", .cancelled), deleted],
          "R33 cancel after the flush")
    check(run([.final("late "), .recognitionDone], on: &s).isEmpty, "R33 late provider words after cancel ignored")
}
do { // Cancel while polishing: the spoken words are kept; a late polish answer does nothing.
    var s = S()
    let fx = run([.tapRecord(ok, polish: true), .chunk, .final("raw "), .tapStop, .micStopped, .recognitionDone,
                  .tapCancel], on: &s)
    check(fx.suffix(2) == [.keepAsLatest("raw ", .cancelled), deleted], "R34 cancel while polishing keeps the spoken words")
    check(run([.polishOk("Late.")], on: &s).isEmpty, "R34 late polish after cancel ignored")
}
do { // As spoken: deliver the raw words now; the late polish answer is ignored (KB4 once).
    var s = S()
    let fx = run([.tapRecord(ok, polish: true), .chunk, .final("um so "), .tapStop, .micStopped, .recognitionDone,
                  .tapAsSpoken], on: &s)
    check(fx.suffix(2) == [.insert("um so ", .raw), deleted] && s.phase == .idle, "R35 as spoken inserts the spoken words")
    check(run([.polishOk("So."), .polishFail], on: &s).isEmpty, "R35 late polish after as spoken ignored")
    let (r, other) = run([.tapRecord(ok, polish: true), .chunk, .final("x "), .tapAsSpoken])
    check(deliveries(other).isEmpty && r.phase == .recording, "R35 as spoken only while polishing")
}
do { // As spoken after a dismiss while polishing: kept, not inserted (KB4 wins).
    let (_, fx) = run([.tapRecord(ok, polish: true), .chunk, .final("x "), .tapStop, .micStopped, .recognitionDone,
                       .dismiss, .tapAsSpoken])
    check(fx.suffix(2) == [.keepAsLatest("x ", .raw), deleted], "R36 as spoken after dismiss is kept")
}

// MARK: Seeded model test

/// SplitMix64: same sequence on every machine.
struct Rng {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
    mutating func int(_ n: Int) -> Int { Int(next() % UInt64(n)) }
    mutating func chance(_ percent: Int) -> Bool { int(100) < percent }
}

let words = ["hello ", "world ", "你好", "テスト ", "a ", ""]
func randomEvent(_ r: inout Rng) -> E {
    switch r.int(25) {
    case 0, 1:
        let c = KeyboardRecordConditions(killSwitchOn: r.chance(85), fullAccess: r.chance(90), keyPresent: r.chance(85),
                                         freeMemoryBytes: r.chance(90) ? KeyboardMemory.startMinimum + 1 : 1 << 20,
                                         micDenied: r.chance(10))
        return .tapRecord(c, polish: r.chance(70))
    case 2: return .tapStop
    case 3, 4, 5: return .chunk
    case 6, 7: return .partial(words[r.int(words.count)] + words[r.int(words.count)])
    case 8, 9: return .final(words[r.int(words.count)])
    case 10: return .recognitionDone
    case 11: return .polishOk(r.chance(90) ? "Polished \(r.int(100))." : "")
    case 12: return .polishFail
    case 13: return .drop
    case 14: return .noAudio
    case 15: return .noPing
    case 16: return .startTimeout
    case 17: return .micDenied
    case 18: return .lowMemory
    case 19: return .dismiss
    case 20: return r.chance(50) ? .kill : .relaunch
    case 21: return .micStopped
    case 22: return .tapCancel
    case 23: return .tapAsSpoken
    default: return .tapRecord(ok, polish: r.chance(50))
    }
}

/// Reference bookkeeping per dictation, kept outside the machine.
struct Model {
    var micLive = false          // what the page would be doing given the effects so far
    var heardAudio = false       // a chunk arrived while recording in this dictation
    var deliveredCount = 0
    var openedApp = false
    var dismissed = false
    var finals = ""              // concatenation of finals accepted in this dictation
    var lastPending = ""
    var sentToPolish: String?
    var polishAnswered: String?
    var journalOpen = false      // KB3: what the effects so far did to this dictation's journal
    var cancelled = false        // Cancel tapped while the dictation ran (K5a)
}

func modelRun(seed: UInt64, steps: Int) -> String? {
    var r = Rng(state: seed)
    var s = S()
    var m = Model()
    var trace: [E] = []
    func fail(_ why: String) -> String {
        "seed \(seed) step \(trace.count): \(why)\n  trace: \(trace.suffix(14).map { "\($0)" }.joined(separator: " → "))"
    }
    for _ in 0..<steps {
        let ev = randomEvent(&r)
        let before = s
        trace.append(ev)
        let fx = s.handle(ev)

        // Bookkeeping that depends on the phase the event arrived in.
        let newDictation = before.phase == .idle && { if case .tapRecord = ev { return true } else { return false } }()
        if newDictation { m = Model() }
        if ev == .kill || ev == .relaunch { m.micLive = false; m = Model() } // the journal stays on disk
        // KB3: a chunk the controller forwards (live) has a journal to land in first.
        let live = before.phase == .starting || before.phase == .recording || before.flushing
        if ev == .chunk && live && !m.journalOpen { return fail("KB3 chunk forwarded without an open journal") }
        if ev == .noPing && (before.phase == .starting || before.phase == .recording) { m.micLive = false }
        if ev == .dismiss && before.phase != .idle { m.dismissed = true }
        if ev == .tapCancel && before.phase != .idle { m.cancelled = true }
        if ev == .chunk && before.phase == .starting { m.heardAudio = true }
        if before.phase == .recording || before.phase == .finishing {
            if case .final(let w) = ev { m.finals += w; m.lastPending = "" }
            if case .partial(let w) = ev { m.lastPending = w }
        }
        if before.phase == .polishing, case .polishOk(let t) = ev, m.polishAnswered == nil { m.polishAnswered = t }
        for f in fx {
            switch f {
            case .startMic: m.micLive = true
            case .stopMic, .flushMic: m.micLive = false // flush: commanded off, page done within 0.5 s (KB2: 3 s)
            case .finishRecognition:
                if s.flushing { return fail("KB3 finishRecognition while the page still flushes") }
            case .openApp: m.openedApp = true
            case .polish(let t): m.sentToPolish = t
            case .insert, .keepAsLatest, .nothingHeard: m.deliveredCount += 1
            case .openJournal:
                if m.journalOpen { return fail("KB3 a second journal opened") }
                if fx.firstIndex(of: .openJournal)! > (fx.firstIndex(of: .startMic) ?? fx.count) {
                    return fail("KB3 journal opened after the mic")
                }
                m.journalOpen = true
            case .closeJournal(let keep):
                if !m.journalOpen { return fail("KB3 closed a journal that was not open") }
                m.journalOpen = false
                // Delete only once delivered (insert / keep as latest / nothing heard), or when no audio was taken.
                let delivered = fx.contains {
                    switch $0 {
                    case .insert(_, let st), .keepAsLatest(_, let st): return st != .interrupted
                    case .nothingHeard: return ev != .drop
                    default: return false
                    }
                }
                let interrupted = fx.contains {
                    switch $0 {
                    case .insert(_, .interrupted), .keepAsLatest(_, .interrupted): return true
                    case .nothingHeard: return ev == .drop
                    default: return false
                    }
                }
                if !keep && !delivered && m.heardAudio { return fail("KB3 journal deleted before delivery") }
                if keep && !interrupted { return fail("KB3 journal kept without a reason") }
                if interrupted && !keep { return fail("KB3 interrupted dictation lost its audio") }
            default: break
            }
        }
        // KB3: delivery effects come before the close (the text is placed before the audio is deleted).
        if let close = fx.firstIndex(where: { if case .closeJournal = $0 { return true } else { return false } }),
           let deliveredAt = fx.firstIndex(where: {
               switch $0 { case .insert, .keepAsLatest, .nothingHeard: return true; default: return false }
           }), deliveredAt > close {
            return fail("KB3 journal closed before the delivery")
        }
        if m.journalOpen != (s.phase != .idle) || s.journalOpen != m.journalOpen {
            return fail("KB3 journal open=\(m.journalOpen)/\(s.journalOpen) in \(s.phase)")
        }

        // KB1: an accepted tap yields exactly one path; the app path exactly when the gate says so.
        if newDictation, case .tapRecord(let c, _) = ev {
            let starts = fx.contains(.startMic), opens = opensApp(fx)
            if starts == opens { return fail("KB1 tap gave \(starts ? "both paths" : "no path")") }
            if opens != (KeyboardRecordGate.fallbackReason(c) != nil) { return fail("KB1 gate mismatch") }
        }
        // KB1: the app opens only before audio was heard (never both).
        if opensApp(fx) && (m.heardAudio || !(before.phase == .idle || before.phase == .starting)) {
            return fail("KB1 app opened after recording began")
        }
        // KB2: the mic is live exactly while starting or recording, and agrees with the machine.
        let shouldBeLive = s.phase == .starting || s.phase == .recording
        if m.micLive != shouldBeLive || s.micOn != shouldBeLive {
            return fail("KB2 mic live=\(m.micLive) commanded=\(s.micOn) in \(s.phase)")
        }
        // KB4: one delivery per dictation; never an insert once dismissed; the right text.
        if m.deliveredCount > 1 { return fail("KB4 delivered twice") }
        for f in fx {
            switch f {
            case .insert(let text, let status), .keepAsLatest(let text, let status):
                if case .insert = f, m.dismissed || m.cancelled { return fail("KB4 inserted after dismiss/cancel") }
                if case .keepAsLatest = f, !m.dismissed && !m.cancelled {
                    return fail("KB4 kept although still in the field")
                }
                if (status == .cancelled) != m.cancelled { return fail("cancel status without a cancel (or vice versa)") }
                let raw = m.finals + m.lastPending
                switch status {
                case .polished:
                    if text != m.polishAnswered { return fail("KB4 polished text differs") }
                case .polishFailed:
                    if text != m.sentToPolish { return fail("KB4 raw fallback differs from what was polished") }
                case .cancelled:
                    // Cancel keeps exactly what was shown (or what went to polishing), never polished text.
                    if text != (m.sentToPolish ?? (m.finals + m.lastPending)) { return fail("cancel kept other text") }
                case .raw where m.sentToPolish != nil:
                    // As spoken while polishing: exactly the words sent to polishing, not the polish answer.
                    if text != m.sentToPolish { return fail("as spoken ≠ the spoken words") }
                case .raw, .interrupted:
                    // L2/KB5: committed + pending, nothing lost, nothing doubled.
                    if text != raw { return fail("KB5 delivered \(text.debugDescription) ≠ \(raw.debugDescription)") }
                }
            case .nothingHeard:
                if !(m.finals + m.lastPending).isEmpty && m.sentToPolish == nil {
                    return fail("KB5 words shown but nothing delivered")
                }
            default: break
            }
        }
        // KB5: committed only grows within a dictation.
        if !newDictation && s.generation == before.generation && s.phase != .idle && !s.committed.hasPrefix(before.committed) {
            return fail("KB5 committed shrank")
        }
        if s.phase != .idle && s.committed != m.finals { return fail("KB5 committed ≠ accepted finals") }
    }
    return nil
}

let seeds: [UInt64] = ProcessInfo.processInfo.environment["SHINSOKU_MODEL_SEEDS"]
    .map { $0.split(separator: ",").compactMap { UInt64($0.trimmingCharacters(in: .whitespaces)) } } ?? [1, 7, 42]
for seed in seeds {
    if let why = modelRun(seed: seed, steps: 20_000) {
        failures += 1
        print("FAIL model \(why)")
    }
}

// MARK: KB7 — Undo / swap only remove what the keyboard inserted (K5a)

/// A host field as `UITextDocumentProxy` shows it: characters with their author (0 = the person, n > 0 = the
/// keyboard's n-th insert), a caret, a selection, a document id, and how much context the host reports.
struct FakeHost {
    var chars: [(c: Character, owner: Int)] = []
    var caret = 0
    var selection = 0
    var doc = "doc-1"
    /// nil = full context; 0 = the host reports nothing (secure field); n = only the last n characters.
    var contextLimit: Int?
    var now = Date(timeIntervalSince1970: 1_000_000)
    var nextOwner = 1

    func snapshot() -> KeyboardHostSnapshot {
        var before = String(chars[..<caret].map(\.c))
        if let limit = contextLimit { before = String(before.suffix(limit)) }
        let end = min(chars.count, caret + selection)
        let selected = String(chars[caret..<end].map(\.c))
        let after = String(chars[end...].map(\.c))
        return KeyboardHostSnapshot(contextBefore: contextLimit == 0 ? nil : before,
                                    contextAfter: contextLimit == 0 ? nil : after,
                                    selectedText: selected.isEmpty ? nil : selected, documentId: doc, now: now)
    }
    mutating func type(_ text: String, owner: Int) {
        chars.removeSubrange(caret..<min(chars.count, caret + selection))
        selection = 0
        for c in text { chars.insert((c, owner), at: caret); caret += 1 }
    }
    mutating func deleteBackward() {
        if selection > 0 { chars.removeSubrange(caret..<caret + selection); selection = 0; return }
        guard caret > 0 else { return }
        chars.remove(at: caret - 1)
        caret -= 1
    }
}

/// Applies the keyboard's edits; returns why they broke KB7, or nil. `placement` = owner id of the record's text.
func applyKeyboard(_ edits: [KeyboardHostEdit], _ h: inout FakeHost, placement: inout Int) -> String? {
    for edit in edits {
        switch edit {
        case .deleteBackward(let n):
            if h.selection > 0 { return "KB7 deleted with a selection" }
            if n > h.caret { return "KB7 deleted past the start" }
            let gone = h.chars[(h.caret - n)..<h.caret]
            if gone.contains(where: { $0.owner != placement }) { return "KB7 deleted text the keyboard did not insert" }
            if h.chars.filter({ $0.owner == placement }).count != n { return "KB7 deleted only part of the insert" }
            for _ in 0..<n { h.deleteBackward() }
        case .insert(let text):
            placement = h.nextOwner
            h.nextOwner += 1
            h.type(text, owner: placement)
        }
    }
    return nil
}

func ins(_ polished: String?, _ spoken: String, _ suffix: KeyboardCommitSuffix = .space, doc: String? = "doc-1",
         at: Date = Date(timeIntervalSince1970: 1_000_000)) -> KeyboardInsertion {
    KeyboardInsertion(polished: polished, spoken: spoken, suffix: suffix, documentId: doc, at: at, inField: false)
}

do { // Named regressions.
    var h = FakeHost()
    h.type("Hi ", owner: 0)
    var p = 0
    var (r, e) = KeyboardInsertRules.insert(ins("Hello.", "hello um"), h.snapshot())
    check(e == [.insert("Hello. ")] && applyKeyboard(e, &h, placement: &p) == nil, "U1 insert polished + suffix")
    guard let (r2, e2) = KeyboardInsertRules.swap(r, h.snapshot()) else { fatalError("U2 swap refused") }
    check(e2 == [.deleteBackward(7), .insert("hello um ")] && applyKeyboard(e2, &h, placement: &p) == nil,
          "U2 What I said replaces exactly the inserted text")
    r = r2
    guard let (r3, e3) = KeyboardInsertRules.undo(r, h.snapshot()) else { fatalError("U3 undo refused") }
    check(applyKeyboard(e3, &h, placement: &p) == nil && String(h.chars.map(\.c)) == "Hi ", "U3 undo restores the field")
    check(KeyboardInsertRules.undo(r3, h.snapshot()) == nil, "U3 no second undo")
    guard let (r4, e4) = KeyboardInsertRules.reinsert(r3, h.snapshot()) else { fatalError("U4 reinsert refused") }
    check(e4 == [.insert("hello um ")] && r4.inField, "U4 Insert after Undo puts the same variant back")
    _ = applyKeyboard(e4, &h, placement: &p)
    r = r4

    var typed = h
    typed.type("x", owner: 0)
    check(!KeyboardInsertRules.canTakeBack(r, typed.snapshot()), "U5 typing after the insert → no undo")
    var moved = h
    moved.caret = 1
    check(!KeyboardInsertRules.canTakeBack(r, moved.snapshot()), "U6 caret moved → no undo")
    var selected = h
    selected.caret -= 2
    selected.selection = 2
    check(!KeyboardInsertRules.canTakeBack(r, selected.snapshot()), "U7 selection → no undo")
    var selSnap = h.snapshot()   // a host whose before/after context still match but reports a selection
    selSnap.selectedText = "um"
    check(!KeyboardInsertRules.canTakeBack(r, selSnap) && KeyboardInsertRules.canTakeBack(r, h.snapshot()),
          "U7 selected text alone → no undo")
    var short = h
    short.contextLimit = 4
    check(!KeyboardInsertRules.canTakeBack(r, short.snapshot()), "U8 host reports less context → no undo")
    var secure = h
    secure.contextLimit = 0
    check(!KeyboardInsertRules.canTakeBack(r, secure.snapshot()), "U9 no context → no undo")
    var other = h
    other.doc = "doc-2"
    check(!KeyboardInsertRules.canTakeBack(r, other.snapshot()), "U10 another field → no undo")
    var later = h
    later.now += KeyboardInsertRules.lifetime
    check(!KeyboardInsertRules.canTakeBack(r, later.snapshot()), "U11 10 min later → no undo")
    check(KeyboardInsertRules.canTakeBack(r, h.snapshot()), "U12 untouched field → undo offered")

    // Found by the KB7 model (seeds 1, 7): the same dictation inserted twice, caret moved back behind the first
    // copy: the context before still ends with the text, but it is not the copy this record placed.
    var dup = FakeHost()
    var dp = 0
    let (d1, de1) = KeyboardInsertRules.insert(ins(nil, "ab"), dup.snapshot())
    _ = applyKeyboard(de1, &dup, placement: &dp)
    _ = d1
    let (d2, de2) = KeyboardInsertRules.insert(ins(nil, "ab"), dup.snapshot())
    _ = applyKeyboard(de2, &dup, placement: &dp)
    dup.caret = 3
    check(!KeyboardInsertRules.canTakeBack(d2, dup.snapshot()), "U17 earlier identical copy → no undo")

    // Same text typed by the person earlier: only the trailing copy (ours) goes.
    var twice = FakeHost()
    twice.type("ok ", owner: 0)
    var tp = 0
    let (rt, et) = KeyboardInsertRules.insert(ins(nil, "ok"), twice.snapshot())
    _ = applyKeyboard(et, &twice, placement: &tp)
    if let (_, eu) = KeyboardInsertRules.undo(rt, twice.snapshot()) {
        check(applyKeyboard(eu, &twice, placement: &tp) == nil && String(twice.chars.map(\.c)) == "ok ",
              "U13 duplicate text: only ours removed")
    } else { check(false, "U13 undo refused") }

    // Emoji / CJK / combining marks: one deleteBackward per Character.
    var wide = FakeHost()
    var wp = 0
    let (rw, ew) = KeyboardInsertRules.insert(ins("你好😀", "ni hao", .newline), wide.snapshot())
    _ = applyKeyboard(ew, &wide, placement: &wp)
    let undoWide = KeyboardInsertRules.undo(rw, wide.snapshot())
    check(undoWide?.1 == [.deleteBackward(4)], "U14 grapheme count (你好😀 + newline = 4)")
    let noSwap = ins(nil, "same")
    check(!noSwap.canSwap && KeyboardInsertRules.swap(noSwap, FakeHost().snapshot()) == nil, "U15 not polished → no swap")
    check(!ins("same", "same").canSwap, "U15 polish equal to spoken → no swap")
    // Coordinator 2026-12-06: a newline suffix is not added on auto insert when the return key is Send.
    check(KeyboardInsertRules.autoInsertSuffix(.newline, returnKeyIsSend: true) == .none, "U19 send key → no newline")
    check(KeyboardInsertRules.autoInsertSuffix(.newline, returnKeyIsSend: false) == .newline, "U19 other keys keep it")
    check(KeyboardInsertRules.autoInsertSuffix(.space, returnKeyIsSend: true) == .space, "U19 space suffix unaffected")
    let chat = KeyboardInsertion(polished: "On my way.", spoken: "on my way",
                                 suffix: KeyboardInsertRules.autoInsertSuffix(.newline, returnKeyIsSend: true),
                                 documentId: "doc-1", at: Date(timeIntervalSince1970: 1_000_000), inField: false)
    check(KeyboardInsertRules.insert(chat, FakeHost().snapshot()).1 == [.insert("On my way.")],
          "U19 chat profile in a send-on-return field inserts no newline")
    let profiles = #"[{"id":"dictation","intent":"x","commitSuffix":"space","autoCommit":true},"# +
        #"{"id":"review","intent":"y","commitSuffix":"none","autoCommit":false},{"id":"old","intent":"z"}]"#
    check(KeyboardPolishProfile.resolve(id: "review", json: profiles)?.autoCommit == false, "U18 review profile: no auto commit")
    check(KeyboardPolishProfile.resolve(id: "dictation", json: profiles)?.autoCommit == true, "U18 auto commit on")
    check(KeyboardPolishProfile.resolve(id: "old", json: profiles)?.autoCommit == true, "U18 absent → auto commit (Dart default)")
    var review = ins("A.", "a")
    review.toggleInReview()
    check(review.text == "a" && !review.inField, "U16 review toggles the shown variant before insert")
}

func kb7Run(seed: UInt64, steps: Int) -> String? {
    var r = Rng(state: seed)
    var h = FakeHost()
    var record: KeyboardInsertion?
    var placement = 0
    let spoken = ["ab ", "你好", "😀 ok", "cafe\u{301}", "ab"]
    let polished: [String?] = [nil, "Ab.", "你好。", "😀 OK!", "ab"]
    let userText = ["x", "y", "z!", "x y"]
    var trace: [String] = []
    for step in 0..<steps {
        let ev = r.int(16)
        trace.append("\(ev)")
        func fail(_ why: String) -> String { "seed \(seed) step \(step): \(why)\n  events: \(trace.suffix(16).joined(separator: " "))" }
        switch ev {
        case 0: // a dictation finishes and is inserted
            let i = r.int(spoken.count)
            let suffix: KeyboardCommitSuffix = [.space, .newline, .none][r.int(3)]
            let new = KeyboardInsertion(polished: polished[i], spoken: spoken[i], suffix: suffix, documentId: h.doc,
                                        at: h.now, inField: false)
            let (next, edits) = KeyboardInsertRules.insert(new, h.snapshot())
            if let why = applyKeyboard(edits, &h, placement: &placement) { return fail(why) }
            record = next
        case 1: h.type(userText[r.int(userText.count)], owner: 0)
        case 2: h.deleteBackward()
        case 3: h.caret = r.int(h.chars.count + 1); h.selection = 0
        case 4: h.selection = r.int(max(1, h.chars.count - h.caret + 1))
        case 5: h.selection = 0
        case 6: // focus another field, or back
            h.doc = h.doc == "doc-1" ? "doc-2" : "doc-1"
        case 7: h.contextLimit = [nil, nil, 0, 3, 8][r.int(5)]
        case 8: h.now += Double(r.int(400))
        case 9, 10: // Undo
            guard let rec = record else { continue }
            let snap = h.snapshot()
            if let (next, edits) = KeyboardInsertRules.undo(rec, snap) {
                if (snap.contextBefore?.count ?? -1) < rec.inserted.count { return fail("KB7 undo with short context") }
                if snap.documentId != rec.documentId { return fail("KB7 undo in another field") }
                if let why = applyKeyboard(edits, &h, placement: &placement) { return fail(why) }
                record = next
            }
        case 11, 12: // What I said / Back to
            guard let rec = record else { continue }
            if let (next, edits) = KeyboardInsertRules.swap(rec, h.snapshot()) {
                if let why = applyKeyboard(edits, &h, placement: &placement) { return fail(why) }
                if next.variant == rec.variant { return fail("swap did not toggle") }
                record = next
            }
        case 14, 15: // K5b Redo with another profile / polish Retry: the answer arrives now
            guard let rec = record else { continue }
            let answer = ["Chat: ab", "你好！", "OK.", rec.inserted, ""][r.int(5)]
            let snap = h.snapshot()
            if let (next, edits) = KeyboardInsertRules.redo(rec, polished: answer, snap) {
                if !KeyboardInsertRules.canTakeBack(rec, snap) { return fail("KB7 redo without take-back") }
                if let why = applyKeyboard(edits, &h, placement: &placement) { return fail(why) }
                if next.spoken != rec.spoken { return fail("redo changed the spoken words") }
                let before = String(h.chars[..<h.caret].map(\.c))
                if !before.hasSuffix(next.inserted) { return fail("redo text not at the caret") }
                record = next
            }
        default: // Insert key after Undo
            guard let rec = record, let (next, edits) = KeyboardInsertRules.reinsert(rec, h.snapshot()) else { continue }
            if let why = applyKeyboard(edits, &h, placement: &placement) { return fail(why) }
            record = next
        }
        // Undo is offered whenever the untouched insert sits at the caret (not only "never wrong", also useful).
        if let rec = record, rec.inField, h.selection == 0, h.contextLimit == nil, h.doc == rec.documentId,
           h.now.timeIntervalSince(rec.insertedAt) < KeyboardInsertRules.lifetime,
           h.snapshot().contextAfter == rec.contextAfter,
           h.caret >= rec.inserted.count,
           h.chars[(h.caret - rec.inserted.count)..<h.caret].allSatisfy({ $0.owner == placement }),
           h.chars.filter({ $0.owner == placement }).count == rec.inserted.count,
           !KeyboardInsertRules.canTakeBack(rec, h.snapshot()) {
            return fail("KB7 undo not offered for an untouched insert at the caret")
        }
    }
    return nil
}
for seed in seeds {
    if let why = kb7Run(seed: seed, steps: 20_000) {
        failures += 1
        print("FAIL KB7 model \(why)")
    }
}

// MARK: K5b — Redo (#57), continue = append, Record path (KB1 visible), tray, failures (#58)

do {
    var h = FakeHost()
    h.type("Hi ", owner: 0)
    var p = 0
    let r0 = ins(nil, "um meet thursday")
    let (r1, e1) = KeyboardInsertRules.insert(r0, h.snapshot())
    _ = applyKeyboard(e1, &h, placement: &p)
    guard let (r2, e2) = KeyboardInsertRules.redo(r1, polished: "Meet Thursday.", h.snapshot()) else {
        fatalError("U20 redo refused")
    }
    check(e2 == [.deleteBackward(r1.inserted.count), .insert("Meet Thursday. ")]
          && applyKeyboard(e2, &h, placement: &p) == nil && String(h.chars.map(\.c)) == "Hi Meet Thursday. ",
          "U20 redo replaces exactly the inserted text (polish Retry after a failed polish)")
    check(r2.canSwap && r2.spoken == r1.spoken && r2.inField, "U21 redo keeps the spoken words; What I said works")
    var typed = h
    typed.type("x", owner: 0)
    check(KeyboardInsertRules.redo(r2, polished: "Other.", typed.snapshot()) == nil,
          "U22 typed while the redo was polishing → not replaced")
    var undone = r2
    if let (u, eu) = KeyboardInsertRules.undo(r2, h.snapshot()) {
        undone = u
        _ = applyKeyboard(eu, &h, placement: &p)
    }
    check(KeyboardInsertRules.redo(undone, polished: "Other.", h.snapshot()) == nil, "U23 redo after Undo → refused")
    var moved = h
    moved.caret = 0
    check(KeyboardInsertRules.redo(r2, polished: "Other.", moved.snapshot()) == nil, "U24 caret moved → no redo")
    // Continue speaking = Record again: the second dictation is inserted after the first, which stays (append).
    var a = FakeHost()
    var pa = 0
    let (f1, fe1) = KeyboardInsertRules.insert(ins("One.", "one"), a.snapshot())
    _ = applyKeyboard(fe1, &a, placement: &pa)
    let (_, fe2) = KeyboardInsertRules.insert(ins("Two.", "two"), a.snapshot())
    check(fe2 == [.insert("Two. ")] && applyKeyboard(fe2, &a, placement: &pa) == nil
          && String(a.chars.map(\.c)) == "One. Two. ", "U25 continue speaking appends, the first text stays")
    check(!KeyboardInsertRules.canTakeBack(f1, a.snapshot()), "U25 the first dictation can no longer be taken back")
}

// Record path (KB1 visible): the key shows exactly the path the tap takes.
do {
    typealias P = KeyboardRecordPath
    let none = KeyboardRecordConditions(killSwitchOn: true, fullAccess: true, keyPresent: false,
                                        freeMemoryBytes: KeyboardMemory.startMinimum, micDenied: false)
    check(P.decide(ok, streams: true, offline: false, route: .cloud) == .here(.normal), "P1 online with a key → here")
    check(P.decide(none, streams: true, offline: false, route: nil) == .app(.gate(.noKey)), "P2 no key → Open Shinsoku · to add a key")
    check(P.decide(cond { $0.fullAccess = false }, streams: true, offline: false, route: nil) == .app(.gate(.noFullAccess)),
          "P3 no Full Access")
    check(P.decide(cond { $0.killSwitchOn = false }, streams: true, offline: false, route: .cloud) == .app(.gate(.killSwitchOff)),
          "P4 kill switch off → app, even with a backend")
    check(P.decide(cond { $0.freeMemoryBytes = 0 }, streams: true, offline: false, route: .cloud) == .app(.gate(.lowMemory)),
          "P5 low memory")
    check(P.decide(cond { $0.micDenied = true }, streams: true, offline: false, route: .cloud) == .app(.gate(.micDenied)),
          "P6 mic denied (kb.micDenied)")
    check(P.decide(ok, streams: false, offline: false, route: nil) == .app(.recordsInApp), "P7 batch provider → app")
    check(P.decide(ok, streams: true, offline: true, route: .onDeviceOffline) == .here(.onDeviceOffline),
          "P8 offline + on-device → here, on this iPhone")
    check(P.decide(ok, streams: true, offline: true, route: nil) == .here(.offlineSaves),
          "P9 offline, no on-device → here, saved for later (decision 8)")
    check(P.decide(none, streams: true, offline: true, route: nil) == .app(.gate(.noKey)),
          "P10 offline without a key → app (nothing could transcribe it later)")
    check(P.decide(none, streams: true, offline: false, route: .onDevice, onDeviceProvider: true) == .here(.normal),
          "P11 on-device provider needs no key")
    check(P.decide(none, streams: true, offline: false, route: nil, onDeviceProvider: true) == .app(.recordsInApp),
          "P12 on-device provider unavailable here → app")
    // The session's gate, given what the view controller hands it, takes the same path (seeded).
    var r = Rng(state: 99)
    for _ in 0..<5000 {
        let c = KeyboardRecordConditions(killSwitchOn: r.chance(85), fullAccess: r.chance(85), keyPresent: r.chance(70),
                                         freeMemoryBytes: r.chance(90) ? KeyboardMemory.startMinimum : 0,
                                         micDenied: r.chance(10))
        let route: P.Route? = [nil, .cloud, .onDevice, .onDeviceOffline][r.int(4)]
        let offline = r.chance(30)
        let onDeviceProvider = r.chance(15)
        let path = P.decide(c, streams: r.chance(85), offline: offline, route: route, onDeviceProvider: onDeviceProvider)
        let hasBackend = route != nil || path == .here(.offlineSaves)
        var handed = P.gateConditions(c, route: route, onDeviceProvider: onDeviceProvider)
        if path.recordsHere, hasBackend { handed.keyPresent = true } else {
            handed = path.fallbackConditions(handed)
            if !hasBackend, KeyboardRecordGate.canRecordHere(handed) { handed.keyPresent = false }
        }
        var s = S()
        let fx = s.handle(.tapRecord(handed, polish: false))
        if path.recordsHere != (s.phase == .starting) || path.recordsHere == opensApp(fx) {
            check(false, "P13 key shows \(path), tap took \(s.phase) (KB1)")
            break
        }
        // (`providerFailed` = a key and streaming but no backend: the factory never does that; the tap logs no_key.)
        if case .app(.gate(let reason)) = path, reason != .providerFailed, fx != [.openApp(reason)] {
            check(false, "P13 logged reason \(fx) ≠ shown \(reason)")
            break
        }
    }
}

// Tray layout (#56 C).
do {
    typealias T = KeyboardTrayLayout
    check(T.columns(width: 386) == 2 && T.columns(width: 450) == 2, "T1 phones and Duo outer: 2 columns")
    check(T.columns(width: 653) == 3 && T.columns(width: 734) == 3, "T2 Duo unfolded / landscape: 3 columns")
    check(T.rows(height: 168, note: false) == 3, "T3 portrait key rows: 3 rows")
    check(T.rows(height: 118, note: false) == 2, "T4 landscape: 2 rows")
    check(T.rows(height: 168, note: true) >= 2, "T5 the note keeps at least 2 rows")
    check(T.cells(["a", "b", "c"], capacity: 6) == [.profile("a"), .profile("b"), .profile("c")], "T6 all fit")
    check(T.cells(["a", "b", "c", "d", "e", "f", "g"], capacity: 6).last == .allProfiles
          && T.cells(["a", "b", "c", "d", "e", "f", "g"], capacity: 6).count == 6, "T7 overflow → All profiles last")
}

// Failures (#58).
do {
    typealias PF = KeyboardProviderFailure
    check(PF.classify("Soniox error 401: Invalid API key") == .keyRejected, "F1 401 → key not accepted")
    check(PF.classify("HTTP 403") == .keyRejected, "F1 403")
    check(PF.classify("Arrearage: account balance") == .quota && PF.classify("HTTP 429") == .quota, "F2 quota / rate limit")
    check(PF.classify("Network error (NSURLErrorDomain -1009).") == .connection, "F3 anything else → connection")
    typealias H = KeyboardHeldDictation
    let lost = H(failure: .connection, text: "so um", journalId: "j").actions
    check(lost.primary == .insert && lost.secondary == .retry && lost.chip == .dismiss, "F4 connection lost: Insert · Retry, Dismiss chip")
    let key = H(failure: .keyRejected, text: "", journalId: "j").actions
    check(key.primary == .openApp && key.secondary == .dismiss && key.chip == nil, "F5 key rejected: Open app · Dismiss")
    let saved = H(failure: .offline, text: "", journalId: "j").actions
    check(saved.primary == .retry && saved.secondary == .dismiss, "F6 offline saved: Retry · Dismiss")
    check(H(failure: .offline, text: "", journalId: nil).actions.primary == .openApp, "F7 no journal → nothing to retry")
    // The session side of an offline recording: the backend reports the end as a drop with no words, so nothing is
    // inserted and the journal is kept for Retry / the app (KB3).
    let (s, fx) = run([.tapRecord(ok, polish: true), .chunk, .chunk, .tapStop, .micStopped, .drop])
    check(fx.suffix(2) == [.nothingHeard, .closeJournal(keep: true)] && s.phase == .idle,
          "R37 offline (no recognizer): nothing inserted, journal kept")
    let (_, fx2) = run([.tapRecord(ok, polish: true), .chunk, .final("so um "), .drop])
    check(fx2.suffix(2) == [.insert("so um ", .interrupted), .closeJournal(keep: true)],
          "R38 drop with words: delivered as interrupted (the keyboard holds it), journal kept")
}

// MARK: Resampler

do {
    var r48 = PCMResampler(inputRate: 48_000)
    let ramp = (0..<4096).map { Int16($0 % 300) }
    let out = r48.process(ramp)
    check(out.count == 1365, "48k: 4096 in → 1365 out (\(out.count))")
    check(out[0] == 1 && out[1] == 4, "48k: mean of 3 samples")
    let constant = [Int16](repeating: -1234, count: 4096)
    var rc = PCMResampler(inputRate: 44_100)
    check(rc.process(constant).allSatisfy { $0 == -1234 }, "44.1k: DC level kept")

    // Chunking doesn't change the result (state carries across chunks).
    let long = (0..<20_000).map { Int16(truncatingIfNeeded: ($0 * 7919) % 65_536) }
    for rate in [44_100.0, 48_000.0, 16_000.0, 8_000.0] {
        var whole = PCMResampler(inputRate: rate)
        let a = whole.process(long)
        var parts = PCMResampler(inputRate: rate)
        var b: [Int16] = []
        var k = 0
        for size in [1, 4096, 7, 333, 4096, 4096, 10_000] where k < long.count {
            let end = min(long.count, k + size)
            b += parts.process(Array(long[k..<end]))
            k = end
        }
        check(a == b, "\(Int(rate)): chunked == whole")
        let expected = Int(Double(long.count) * 16_000 / rate)
        check(abs(a.count - expected) <= 1, "\(Int(rate)): length \(a.count) ≈ \(expected)")
    }
    // Data path: little-endian bytes.
    var rd = PCMResampler(inputRate: 16_000)
    let bytes = PCMResampler.encode([1, -2, 300])
    check(rd.process(bytes) == bytes, "16k data passthrough")
    check(bytes == Data([1, 0, 0xFE, 0xFF, 0x2C, 0x01]), "little-endian encoding")
}

// MARK: K5a crash fix — documentIdentifier can be nil (iOS 27.2, Safari, Full Access just turned off)

/// Fake proxies: the getter UIKit declares (`documentIdentifier`, imported as non-optional UUID) returning nil, an id,
/// or missing. A direct Swift read of the nil one traps in `UUID._unconditionallyBridgeFromObjectiveC` (the crash);
/// `KeyboardDocumentId.read` must not.
final class NilDocumentProxy: NSObject { @objc var documentIdentifier: NSUUID? { nil } }
final class DocumentProxy: NSObject {
    let id = NSUUID()
    @objc var documentIdentifier: NSUUID? { id }
}
final class NoDocumentProxy: NSObject {}

do {
    check(KeyboardDocumentId.read(NilDocumentProxy()) == nil, "D1 nil documentIdentifier reads as unknown (no trap)")
    let known = DocumentProxy()
    check(KeyboardDocumentId.read(known) == known.id.uuidString, "D2 documentIdentifier read as its uuidString")
    check(KeyboardDocumentId.read(NoDocumentProxy()) == nil, "D3 a proxy without the getter reads as unknown")
    // D4: no Undo / swap / Redo in an unknown document, even when the text matches (KB7).
    let at = Date(timeIntervalSince1970: 2_000_000)
    let unknown = KeyboardInsertion(polished: "Hello there.", spoken: "hello there", suffix: .space, documentId: nil,
                                    at: at, inField: false)
    let snap = KeyboardHostSnapshot(contextBefore: "", contextAfter: "", selectedText: nil, documentId: nil, now: at)
    let (placed, _) = KeyboardInsertRules.insert(unknown, snap)
    let after = KeyboardHostSnapshot(contextBefore: placed.inserted, contextAfter: "", selectedText: nil,
                                     documentId: nil, now: at)
    check(!KeyboardInsertRules.canTakeBack(placed, after), "D4 unknown document: no take-back")
    check(KeyboardInsertRules.undo(placed, after) == nil, "D4 unknown document: no undo")
    check(KeyboardInsertRules.redo(placed, polished: "Hi.", after) == nil, "D4 unknown document: no redo")
    // D5: the same insert in a known document still allows it (the guard is only about unknown ids).
    let knownRecord = KeyboardInsertion(polished: "Hello there.", spoken: "hello there", suffix: .space,
                                        documentId: "doc-1", at: at, inField: false)
    let knownSnap = KeyboardHostSnapshot(contextBefore: "", contextAfter: "", selectedText: nil, documentId: "doc-1",
                                         now: at)
    let (knownPlaced, _) = KeyboardInsertRules.insert(knownRecord, knownSnap)
    let knownAfter = KeyboardHostSnapshot(contextBefore: knownPlaced.inserted, contextAfter: "", selectedText: nil,
                                          documentId: "doc-1", now: at)
    check(KeyboardInsertRules.canTakeBack(knownPlaced, knownAfter), "D5 known document: take-back allowed")
}

do { // polish-01: the polish failure stays with the record; only a plain failure offers Retry.
    check(KeyboardPolishFailure.other.retryable, "PF1 a timeout/5xx failure may be retried")
    check(![KeyboardPolishFailure.modelUnavailable, .notInKeyboard, .endpointNotFound].contains { $0.retryable },
          "PF1 a removed model, a local server or a wrong base URL never offer Retry")
    var h = FakeHost()
    var p = 0
    var failed = ins(nil, "um hello")
    failed.polishFailure = .modelUnavailable
    let (placed, e) = KeyboardInsertRules.insert(failed, h.snapshot())
    _ = applyKeyboard(e, &h, placement: &p)
    check(placed.polishFailure == .modelUnavailable, "PF2 the kind survives the insert")
    guard let (undone, ue) = KeyboardInsertRules.undo(placed, h.snapshot()) else { fatalError("PF2 undo refused") }
    _ = applyKeyboard(ue, &h, placement: &p)
    guard let (back, _) = KeyboardInsertRules.reinsert(undone, h.snapshot()) else { fatalError("PF2 reinsert refused") }
    check(undone.polishFailure == .modelUnavailable && back.polishFailure == .modelUnavailable,
          "PF2 the kind survives Undo and Insert again")
    var h2 = FakeHost()
    var p2 = 0
    var retry = ins(nil, "um hello")
    retry.polishFailure = .other
    let (placed2, e2) = KeyboardInsertRules.insert(retry, h2.snapshot())
    _ = applyKeyboard(e2, &h2, placement: &p2)
    let redone = KeyboardInsertRules.redo(placed2, polished: "Hello.", h2.snapshot())
    check(redone != nil && redone?.0.polishFailure == nil, "PF3 a successful Retry clears the failure")
}

do { // duo-110 (#110, App Review 4.4.1): our globe shows whenever the system draws no switch key of its own.
    let iPhone17 = CGSize(width: 402, height: 874), proMax = CGSize(width: 440, height: 956)
    let se = CGSize(width: 375, height: 667), duoOuter = CGSize(width: 466, height: 678)
    let duoInner = CGSize(width: 951, height: 669), iPad = CGSize(width: 1024, height: 1366)
    for (screen, name) in [(iPhone17, "iPhone 17"), (proMax, "Pro Max")] {
        check(!KeyboardGlobeRule.showsGlobe(needsInputModeSwitchKey: false, screen: screen),
              "G1 \(name) portrait: the system row has the globe, ours hidden")
        let landscape = CGSize(width: screen.height, height: screen.width)
        check(!KeyboardGlobeRule.showsGlobe(needsInputModeSwitchKey: false, screen: landscape),
              "G1 \(name) landscape: ours hidden")
    }
    for (screen, name) in [(duoOuter, "Duo outer"), (duoInner, "Duo unfolded"),
                           (CGSize(width: 669, height: 951), "Duo unfolded portrait")] {
        check(KeyboardGlobeRule.showsGlobe(needsInputModeSwitchKey: false, screen: screen),
              "G2 \(name): iOS says no key needed but draws none — ours shown")
    }
    for (screen, name) in [(iPhone17, "iPhone 17"), (se, "iPhone SE"), (duoOuter, "Duo"), (iPad, "iPad")] {
        check(KeyboardGlobeRule.showsGlobe(needsInputModeSwitchKey: true, screen: screen),
              "G3 \(name): iOS asks for the key — always shown")
    }
    check(KeyboardGlobeRule.showsGlobe(needsInputModeSwitchKey: false, screen: .zero),
          "G4 unknown screen: shown (a missing globe is a 4.4.1 rejection)")
}

if failures == 0 {
    print("SessionChecks OK (seeds \(seeds.map(String.init).joined(separator: "/")))")
} else {
    print("SessionChecks: \(failures) failure(s)")
    exit(1)
}
