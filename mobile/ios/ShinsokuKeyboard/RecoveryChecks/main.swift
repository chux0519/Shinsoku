import AVFoundation
import Foundation

// Host-side checks of the keyboard's recovery journal (kb-inline-01 K4, KB3 in docs/design/state_invariants.md;
// not part of any Xcode target). Adapted from Hisoyaka app/ios/RecoveryChecks/main.swift. Seeded kill runs: a
// writer appends audio, flushes now and then, and dies at a random point (sometimes mid-write: bytes after the
// last header patch, an odd byte); another process must find the entry with at least the flushed audio, every
// segment readable by AVAudioFile. Named cases: header patch, live entries not offered, delete on release, kept
// for recovery, 72 h cleanup, stray files, per-journal cap, store cap, metadata without text, ids.
// Run: mobile/ios/ShinsokuKeyboard/RecoveryChecks/run.sh

var failures = 0
func check(_ ok: Bool, _ what: @autoclosure () -> String, line: Int = #line) {
    if !ok {
        failures += 1
        print("FAIL \(what()) (line \(line))")
    }
}

struct Rng {
    var s: UInt64
    mutating func next() -> UInt64 {
        s ^= s << 13; s ^= s >> 7; s ^= s << 17
        return s
    }
    mutating func int(_ n: Int) -> Int { Int(next() % UInt64(n)) }
}

typealias J = RecoveryJournal

func tempStore() -> J.Store {
    J.Store(directory: FileManager.default.temporaryDirectory
        .appendingPathComponent("example-shinsoku-recovery-\(UUID().uuidString)"))
}

func frames(of url: URL) -> Int64 {
    guard let f = try? AVAudioFile(forReading: url) else { return -1 }
    return f.length
}

func files(_ store: J.Store) -> [String] {
    ((try? FileManager.default.contentsOfDirectory(atPath: store.directory.path)) ?? []).sorted()
}

func header(_ url: URL) -> (riff: UInt32, data: UInt32) {
    let d = (try? Data(contentsOf: url)) ?? Data()
    guard d.count >= 44 else { return (0, 0) }
    func le32(_ o: Int) -> UInt32 { d[o..<o + 4].enumerated().reduce(0) { $0 | UInt32($1.element) << (8 * $1.offset) } }
    return (le32(4), le32(40))
}

let loud = Data((0..<1600).flatMap { i -> [UInt8] in
    let v = Int16(i % 2 == 0 ? 8000 : -8000)
    return [UInt8(truncatingIfNeeded: v), UInt8(truncatingIfNeeded: v >> 8)]
})

// MARK: Kill at random points

let seeds = Int(ProcessInfo.processInfo.environment["SHINSOKU_RECOVERY_SEEDS"] ?? "") ?? 200
var killChecked = 0
for seed in 0..<seeds {
    var r = Rng(s: UInt64(seed) &* 0x9E37_79B9_7F4A_7C15 | 1)
    let store = tempStore()
    var clock = 1_000_000.0
    let rate = 1000.0
    let rollover = r.int(2) == 0 ? 3600 : 0.5 // 500-frame segments
    let rec = try! J.Recorder(store: store, provider: "soniox", profileId: "dictation", sampleRate: rate,
                              segmentSeconds: rollover, autoFlush: false, id: "seed\(seed)", owner: "A",
                              now: { clock })
    var flushedFrames: Int64 = 0
    var written: Int64 = 0
    for _ in 0..<(1 + r.int(40)) {
        if r.int(4) < 3 {
            let n = 1 + r.int(300)
            rec.append(pcm16: Data(repeating: UInt8(r.int(256)), count: n * 2 + (r.int(5) == 0 ? 1 : 0)))
            written += Int64(n)
        } else {
            clock += 1
            rec.flush()
            flushedFrames = written
        }
    }
    rec.abandon() // killed: no close, no release
    if r.int(2) == 0, let last = store.entry(rec.id)?.segments.last {
        let h = try! FileHandle(forWritingTo: store.url(last)) // a torn tail after the last header patch
        try! h.seekToEnd()
        try! h.write(contentsOf: Data(repeating: 7, count: 1 + r.int(9)))
        try! h.close()
    }
    check(!store.recoverable(now: clock + 1, token: "B").contains { $0.id == rec.id },
          "seed \(seed): a just-killed entry was offered while its keyboard may live")
    guard let e = store.entries(now: clock + 10).first(where: { $0.id == rec.id }) else {
        check(false, "seed \(seed): entry missing after kill")
        continue
    }
    killChecked += 1
    let urls = store.audioURLs(e)
    let audio = urls.map(frames(of:)).reduce(0, +)
    check(urls.allSatisfy { frames(of: $0) >= 0 }, "seed \(seed): a segment is unreadable")
    check(audio >= flushedFrames, "seed \(seed): audio \(audio) < flushed \(flushedFrames)")
    check(audio <= written + 5, "seed \(seed): audio \(audio) > written \(written)")
    let offered = store.recoverable(now: clock + 10, token: "B").contains { $0.id == rec.id }
    check(offered == (audio >= Int64(J.minimumSeconds * rate)) || e.worthKeeping,
          "seed \(seed): offered=\(offered) with \(audio) frames")
    if rollover < 1 {
        let expect = max(1, Int((Double(written) / (rollover * rate)).rounded(.up)))
        check(e.segments.count <= expect + 1, "seed \(seed): \(e.segments.count) segments for \(written) frames")
    }
    store.remove(e) // the user discards it in the app
    check(files(store).isEmpty, "seed \(seed): files left after remove: \(files(store))")
    try? FileManager.default.removeItem(at: store.directory)
}

// MARK: Named cases

do { // Header patched at every flush: the file says what is on disk, without repair.
    let store = tempStore()
    let rec = try J.Recorder(store: store, provider: "soniox", profileId: nil, autoFlush: false)
    rec.append(pcm16: Data(count: 3200))
    let url = rec.segmentURLs[0]
    check(header(url).data == 0, "header: not patched before the flush")
    rec.flush()
    check(header(url).data == 3200 && header(url).riff == 3236, "header: patched to 3200 bytes \(header(url))")
    check(frames(of: url) == 1600, "header: AVAudioFile reads 1600 frames")
    rec.append(pcm16: Data(count: 1601)) // odd: the stray byte is dropped
    rec.flush()
    check(header(url).data == 4800, "header: odd chunk cut to whole samples \(header(url))")
    rec.release(delete: true)
} catch { check(false, "header: \(error)") }

do { // Own live journal never offered; another live keyboard (touched < 5 s ago) neither.
    let store = tempStore()
    var t = 2_000_000.0
    let rec = try J.Recorder(store: store, provider: "soniox", profileId: nil, autoFlush: false, owner: "kb",
                             now: { t })
    rec.append(pcm16: loud)
    rec.flush()
    check(store.recoverable(now: t).isEmpty, "live: own recording offered")
    rec.abandon() // the keyboard process lives on elsewhere; this process only reads
    check(store.recoverable(now: t + 2, token: "app").isEmpty, "live: a keyboard touched 2 s ago was offered")
    t += 10
    check(store.recoverable(now: t, token: "app").count == 1, "live: a silent keyboard (10 s) was not offered")
} catch { check(false, "live: \(error)") }

do { // Delivered → nothing left (KB3).
    let store = tempStore()
    let rec = try J.Recorder(store: store, provider: "bailian", profileId: "chat", autoFlush: false)
    rec.append(pcm16: loud)
    rec.flush()
    rec.release(delete: true)
    rec.release(delete: false) // idempotent: a late second release changes nothing
    check(files(store).isEmpty, "delivered: files left \(files(store))")
} catch { check(false, "delivered: \(error)") }

do { // Kept (drop): offered at once to any process, stopped, with its audio.
    let store = tempStore()
    let rec = try J.Recorder(store: store, provider: "soniox", profileId: "dictation", autoFlush: false)
    for _ in 0..<10 { rec.append(pcm16: loud) } // 1 s of speech
    rec.release(delete: false)
    let offered = store.recoverable(token: "app")
    check(offered.count == 1 && offered[0].state == "stopped" && offered[0].heardSpeech && offered[0].seconds == 1,
          "kept: \(offered)")
    check(store.audioURLs(offered[0]).map(frames(of:)) == [16000], "kept: audio")
    check(store.recoverable().count == 1, "kept: released journals are offered to their own process too")
} catch { check(false, "kept: \(error)") }

do { // A drop whose partial text was inserted: kept, marked, offered (the app warns before a second insert).
    let store = tempStore()
    let rec = try J.Recorder(store: store, provider: "soniox", profileId: nil, autoFlush: false)
    rec.append(pcm16: loud)
    rec.release(delete: false, partial: "inserted")
    check(store.recoverable(token: "app").first?.partial == "inserted", "partial: mark lost")
    let killed = try J.Recorder(store: store, provider: "soniox", profileId: nil, autoFlush: false, now: { 1 })
    killed.append(pcm16: loud)
    killed.flush()
    killed.abandon()
    check(store.entry(killed.id)?.partial == nil, "partial: a killed journal is marked")
} catch { check(false, "partial: \(error)") }

do { // Silent and short → not offered, deleted on the way.
    let store = tempStore()
    let rec = try J.Recorder(store: store, provider: "soniox", profileId: nil, autoFlush: false)
    rec.append(pcm16: Data(count: 320)) // 10 ms of silence
    rec.release(delete: false)
    check(store.recoverable().isEmpty && files(store).isEmpty, "quiet: offered or left \(files(store))")
} catch { check(false, "quiet: \(error)") }

do { // Cleanup: entries older than 72 h and stray segments older than 1 h go on any listing.
    let store = tempStore()
    var t = 5_000_000.0
    let rec = try J.Recorder(store: store, provider: "soniox", profileId: nil, autoFlush: false, owner: "dead",
                             now: { t })
    rec.append(pcm16: loud)
    rec.flush()
    rec.abandon()
    t += 71 * 3600
    check(store.recoverable(now: t).count == 1, "cleanup: gone before 72 h")
    t += 2 * 3600
    check(store.recoverable(now: t).isEmpty, "cleanup: offered after 72 h")
    let stray = store.url("orphan-0.wav")
    FileManager.default.createFile(atPath: stray.path, contents: Data(count: 100),
                                   attributes: [.modificationDate: Date(timeIntervalSince1970: t - 7200)])
    let fresh = store.url("fresh-0.wav") // a keyboard killed before its first save, just now: not yet stray
    FileManager.default.createFile(atPath: fresh.path, contents: Data(count: 100),
                                   attributes: [.modificationDate: Date(timeIntervalSince1970: t - 60)])
    _ = store.entries(now: t)
    check(files(store) == ["fresh-0.wav"], "cleanup: files left \(files(store))")
} catch { check(false, "cleanup: \(error)") }

do { // Rollover: 5 min segments at 16 kHz → 3 segments for 11 min, all readable, joined length = written.
    let store = tempStore()
    let rec = try J.Recorder(store: store, provider: "soniox", profileId: nil, autoFlush: false)
    let chunk = Data(count: 1360 * 2) // ≈ 85 ms
    var total: Int64 = 0
    while total < 16_000 * 660 {
        rec.append(pcm16: chunk)
        total += 1360
    }
    rec.release(delete: false)
    let e = store.entry(rec.id)!
    let urls = store.audioURLs(e)
    check(urls.count == 3, "rollover: \(urls.count) segments")
    check(urls.map(frames(of:)).reduce(0, +) == total, "rollover: frames \(urls.map(frames(of:))) vs \(total)")
    store.remove(e)
} catch { check(false, "rollover: \(error)") }

do { // Per-journal cap: audio past the cap is not written (the dictation goes on), flagged `capped`.
    let store = tempStore()
    let rec = try J.Recorder(store: store, provider: "soniox", profileId: nil, sampleRate: 1000, segmentSeconds: 2,
                             maxSeconds: 5, autoFlush: false)
    for _ in 0..<20 { rec.append(pcm16: Data(repeating: 1, count: 1000)) } // 10 s
    rec.release(delete: false)
    let e = store.entry(rec.id)!
    check(e.capped && e.seconds == 5, "cap: capped=\(e.capped) seconds=\(e.seconds)")
    check(store.audioURLs(e).map(frames(of:)) == [2000, 2000, 1000], "cap: \(store.audioURLs(e).map(frames(of:)))")
    store.remove(e)
} catch { check(false, "cap: \(error)") }

do { // Store cap: oldest finished journals go first; a live one is never pruned.
    let store = tempStore()
    var t = 6_000_000.0
    var ids: [String] = []
    for _ in 0..<3 {
        let rec = try J.Recorder(store: store, provider: "soniox", profileId: nil, autoFlush: false, now: { t })
        rec.append(pcm16: Data(repeating: 1, count: 100_000))
        rec.release(delete: false)
        ids.append(rec.id)
        t += 1
    }
    let live = try J.Recorder(store: store, provider: "soniox", profileId: nil, autoFlush: false, now: { t })
    live.append(pcm16: Data(repeating: 1, count: 100_000))
    live.flush()
    store.prune(limit: 250_000, now: t)
    let left = Set(store.entries(now: t).map(\.id))
    check(left == [ids[2], live.id], "store cap: left \(left.count), oldest pruned first, live kept")
    check(store.totalBytes() <= 250_000, "store cap: \(store.totalBytes()) bytes")
    store.prune(limit: 0, now: t)
    check(store.entries(now: t).map(\.id) == [live.id], "store cap: the live journal survives any limit")
    live.release(delete: true)
} catch { check(false, "store cap: \(error)") }

do { // KB6: the entry holds names and times only — no text, no key.
    let store = tempStore()
    let rec = try J.Recorder(store: store, provider: "soniox", profileId: "dictation", autoFlush: false)
    rec.append(pcm16: loud)
    rec.flush()
    let json = try JSONSerialization.jsonObject(with: Data(contentsOf: store.url(rec.id + ".json"))) as! [String: Any]
    let allowed: Set<String> = ["id", "startedAt", "updatedAt", "seconds", "sampleRate", "provider", "profileId", "source", "state",
                                "segments", "owner", "heardSpeech", "capped", "partial"]
    check(Set(json.keys).isSubset(of: allowed), "metadata: unexpected keys \(Set(json.keys).subtracting(allowed))")
    check(json["text"] == nil, "metadata: text stored")
    rec.release(delete: true)
} catch { check(false, "metadata: \(error)") }

do { // Ids from the app are checked: no path tricks.
    check(!J.Store.validId("../x") && !J.Store.validId("a/b") && !J.Store.validId("") && !J.Store.validId("a.json"),
          "ids: bad ids accepted")
    check(J.Store.validId(UUID().uuidString), "ids: a UUID refused")
    let store = tempStore()
    try store.prepare()
    let outside = store.directory.deletingLastPathComponent().appendingPathComponent("example-outside.json")
    FileManager.default.createFile(atPath: outside.path, contents: Data("{}".utf8))
    store.remove(id: "../example-outside")
    check(FileManager.default.fileExists(atPath: outside.path), "ids: remove escaped the store")
    try? FileManager.default.removeItem(at: outside)
} catch { check(false, "ids: \(error)") }

do { // No writable folder → the recorder throws (the controller logs `journal: unavailable`, dictation goes on).
    let file = FileManager.default.temporaryDirectory.appendingPathComponent("example-shinsoku-file-\(UUID())")
    FileManager.default.createFile(atPath: file.path, contents: Data())
    let store = J.Store(directory: file.appendingPathComponent("Recovery"))
    let rec = try? J.Recorder(store: store, provider: "soniox", profileId: nil, autoFlush: false)
    check(rec == nil, "unavailable: a recorder started in an unwritable place")
    check(!J.held.contains { _ in rec != nil }, "unavailable: id left held")
    try? FileManager.default.removeItem(at: file)
}

// No App Group in this flavor (Info.plist key missing / unexpanded) → no store: fail closed, never a guessed id.
check(J.appGroup.isEmpty && J.Store.standard() == nil && J.Store.standard(group: "") == nil,
      "app group: a store without the flavor's App Group")

print("recovery checks: \(killChecked) kill seeds, \(failures) failures")
exit(failures == 0 ? 0 : 1)
