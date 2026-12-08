import Foundation

/// kb-inline-01 K4: nothing heard is lost (KB3 in docs/design/state_invariants.md). While the keyboard records, every
/// 16 kHz mono PCM16 chunk is appended to a WAV file in the App Group **before** it goes to the provider; the WAV
/// header is patched about every second, so a killed keyboard leaves a readable file. A dictation's journal is
/// deleted once its text was inserted or kept as the latest (KB4), or when the user discards it in the app; any
/// other end (kill, network drop) leaves it for the app, which offers it as "Recovered".
///
/// Adapted from Hisoyaka `packages/hisoyaka_engine/darwin/hisoyaka_engine/Sources/HisoyakaKeyboardIPC/
/// RecoveryJournal.swift`. Differences: **no words are stored** (no text, no keys: only provider name, profile id
/// and timestamps, KB6), a size cap per journal and for the whole store, 72 h age. Foundation only: the keyboard
/// writes, the app (Runner, `RecoveryJournalChannel` in AppDelegate.swift) lists and deletes; the same file joins
/// both targets.
///
/// An entry = `<id>.json` (`Entry`) + WAV segments `<id>-<n>.wav` (16-bit mono PCM, ≤ 5 min each).
enum RecoveryJournal {
    /// This flavor's App Group (Info.plist `ShinsokuAppGroup`, mobile/ios/Flavor.xcconfig); empty = none.
    static var appGroup: String { ProfileGroup.appGroup }
    /// Entries older than this are deleted by any listing (the user did not come back for them).
    static let maxAge: TimeInterval = 72 * 3600
    /// An entry its owner touched this recently belongs to a live keyboard (not offered).
    static let liveWithin: TimeInterval = 5
    /// Audio length reaches the WAV header and the entry at least this often.
    static let flushEvery: TimeInterval = 1
    /// One segment holds at most this much audio (9.6 MB at 16 kHz).
    static let segmentSeconds: Double = 300
    /// One journal stops growing after this much audio (≈ 57.6 MB); the dictation itself goes on.
    static let maxSecondsPerJournal: Double = 30 * 60
    /// Before a new journal opens, the oldest finished ones are deleted until the store is below this.
    static let maxStoreBytes: Int64 = 200 * 1024 * 1024
    /// Stray files (no readable entry) older than this are deleted.
    static let strayAge: TimeInterval = 3600
    /// Speech-level audio: a sample above −38 dBFS.
    static let speechPeak: Int16 = 412
    /// Audio shorter than this with no speech is not worth offering.
    static let minimumSeconds: Double = 0.3

    /// This process's token: entries it owns are recognized as its own.
    static let processToken = UUID().uuidString

    private static let heldLock = NSLock()
    nonisolated(unsafe) private static var heldIds = Set<String>()
    static var held: Set<String> { heldLock.withLock { heldIds } }
    static func hold(_ id: String) { heldLock.withLock { _ = heldIds.insert(id) } }
    static func unhold(_ id: String) { heldLock.withLock { _ = heldIds.remove(id) } }

    // MARK: Entry

    struct Entry: Codable, Equatable {
        var id: String
        /// Epoch seconds.
        var startedAt: Double
        /// Epoch seconds of the owner's last touch (every second while recording).
        var updatedAt: Double
        /// Audio on disk, in seconds (all segments).
        var seconds: Double
        /// 16 000 in the keyboard (mono PCM16).
        var sampleRate: Double
        /// Recognition provider at the tap (`soniox`, `bailian`, …): a name, never a key.
        var provider: String
        var profileId: String?
        /// `keyboard`.
        var source: String
        /// `recording` | `stopped`.
        var state: String
        /// Segment file names, in order, relative to the store directory.
        var segments: [String]
        /// `processToken` of the writer.
        var owner: String
        var heardSpeech: Bool
        /// The per-journal cap was reached: later audio went to the provider only.
        var capped: Bool
        /// KB3: a dropped dictation whose partial text was already delivered: `inserted` (into the field) or
        /// `latest` (kept as the latest dictation). nil = nothing was delivered (killed, or nothing recognized).
        var partial: String?

        init(id: String, startedAt: Double, provider: String, profileId: String?, sampleRate: Double = 16_000,
             source: String = "keyboard", owner: String = RecoveryJournal.processToken) {
            self.id = id
            self.startedAt = startedAt
            updatedAt = startedAt
            seconds = 0
            self.sampleRate = sampleRate
            self.provider = provider
            self.profileId = profileId
            self.source = source
            state = "recording"
            segments = []
            self.owner = owner
            heardSpeech = false
            capped = false
            partial = nil
        }

        /// Speech-level audio, or at least some audio (the level check is a hint, not a filter for words).
        var worthKeeping: Bool { seconds > 0 && (heardSpeech || seconds >= RecoveryJournal.minimumSeconds) }

        /// A live process owns it: this process holds it, or another touched it within `liveWithin`.
        func isLive(now: Double, held: Set<String>, token: String = RecoveryJournal.processToken) -> Bool {
            if held.contains(id) { return true }
            return owner != token && state == "recording" && now - updatedAt <= RecoveryJournal.liveWithin
        }
    }

    // MARK: Store

    final class Store: @unchecked Sendable {
        let directory: URL
        private let fm = FileManager.default

        init(directory: URL) { self.directory = directory }

        /// The App Group store (keyboard and app see the same files); nil without the App Group (fail closed).
        static func standard(group: String = RecoveryJournal.appGroup) -> Store? {
            guard !group.isEmpty, let c = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) else {
                return nil
            }
            return Store(directory: c.appendingPathComponent("Library/Application Support/Shinsoku/Recovery",
                                                             isDirectory: true))
        }

        func url(_ name: String) -> URL { directory.appendingPathComponent(name) }

        func prepare() throws {
            try fm.createDirectory(at: directory, withIntermediateDirectories: true)
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            var dir = directory
            try? dir.setResourceValues(values)
        }

        /// false = not written (disk full, no access).
        @discardableResult
        func save(_ entry: Entry) -> Bool {
            do {
                try prepare()
                let data = try JSONEncoder().encode(entry)
                let url = url(entry.id + ".json")
                #if os(iOS)
                try data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
                #else
                try data.write(to: url, options: .atomic)
                #endif
                var file = url
                var values = URLResourceValues()
                values.isExcludedFromBackup = true
                try? file.setResourceValues(values)
                return true
            } catch {
                return false
            }
        }

        func entry(_ id: String) -> Entry? {
            guard Self.validId(id), let data = try? Data(contentsOf: url(id + ".json")) else { return nil }
            return try? JSONDecoder().decode(Entry.self, from: data)
        }

        /// Every readable entry, newest first. Deletes entries older than `maxAge` and stray files.
        func entries(now: Double = Date().timeIntervalSince1970) -> [Entry] {
            guard let names = try? fm.contentsOfDirectory(atPath: directory.path) else { return [] }
            var out: [Entry] = []
            var owned = Set<String>()
            let held = RecoveryJournal.held
            for name in names where name.hasSuffix(".json") {
                guard let e = entry(String(name.dropLast(5))) else {
                    if age(name, now) > RecoveryJournal.strayAge { try? fm.removeItem(at: url(name)) }
                    continue
                }
                if now - e.startedAt > RecoveryJournal.maxAge, !held.contains(e.id) {
                    remove(e)
                    continue
                }
                out.append(e)
                owned.insert(e.id + ".json")
                e.segments.forEach { owned.insert($0) }
            }
            for name in names where !owned.contains(name) && !name.hasSuffix(".json") {
                // A segment whose entry was never written (killed before the first save) or already removed.
                if age(name, now) > RecoveryJournal.strayAge { try? fm.removeItem(at: url(name)) }
            }
            return out.sorted { $0.startedAt > $1.startedAt }
        }

        /// Entries to offer now: not live, with audio worth keeping. A dead entry without any is deleted.
        func recoverable(now: Double = Date().timeIntervalSince1970,
                         token: String = RecoveryJournal.processToken) -> [Entry] {
            let held = RecoveryJournal.held
            return entries(now: now).filter { e in
                if e.isLive(now: now, held: held, token: token) { return false }
                if e.worthKeeping || hasAudio(e) { return true }
                remove(e)
                return false
            }
        }

        /// The entry's audio, headers repaired (a killed writer's tail is counted), in order; empty files skipped.
        func audioURLs(_ e: Entry) -> [URL] {
            e.segments.map(url).filter { fm.fileExists(atPath: $0.path) && WavWriter.repair($0) > 0 }
        }

        /// Seconds actually on disk (after repair), which may exceed the last flushed `seconds`.
        func audioSeconds(_ e: Entry) -> Double {
            Double(audioURLs(e).map { WavWriter.frames($0) }.reduce(0, +)) / max(1, e.sampleRate)
        }

        private func hasAudio(_ e: Entry) -> Bool { audioSeconds(e) >= RecoveryJournal.minimumSeconds }

        /// Bytes of every file in the store.
        func totalBytes() -> Int64 {
            let names = (try? fm.contentsOfDirectory(atPath: directory.path)) ?? []
            return names.reduce(Int64(0)) { $0 + size($1) }
        }

        /// Store cap: deletes the oldest entries that no live process owns until the store fits in `limit`.
        func prune(limit: Int64 = RecoveryJournal.maxStoreBytes, now: Double = Date().timeIntervalSince1970) {
            var total = totalBytes()
            guard total > limit else { return }
            let held = RecoveryJournal.held
            for e in entries(now: now).reversed() where total > limit && !e.isLive(now: now, held: held) {
                let bytes = (e.segments + [e.id + ".json"]).reduce(Int64(0)) { $0 + size($1) }
                remove(e)
                total -= bytes
            }
        }

        private func size(_ name: String) -> Int64 {
            let n = (try? fm.attributesOfItem(atPath: url(name).path))?[.size] as? NSNumber
            return n?.int64Value ?? 0
        }

        func remove(_ e: Entry) { remove(id: e.id, segments: e.segments) }

        func remove(id: String) {
            guard Self.validId(id) else { return }
            remove(id: id, segments: entry(id)?.segments ?? [])
        }

        private func remove(id: String, segments: [String]) {
            for s in segments where !s.contains("/") { try? fm.removeItem(at: url(s)) }
            for name in (try? fm.contentsOfDirectory(atPath: directory.path)) ?? [] where name.hasPrefix(id + "-") {
                try? fm.removeItem(at: url(name))
            }
            try? fm.removeItem(at: url(id + ".json"))
        }

        /// Ids come from our own UUIDs; anything with a path separator or dots is refused (the app passes ids back).
        static func validId(_ id: String) -> Bool {
            !id.isEmpty && id.count <= 64 && id.allSatisfy { $0.isLetter || $0.isNumber || $0 == "-" }
        }

        private func age(_ name: String, _ now: Double) -> Double {
            let attrs = try? fm.attributesOfItem(atPath: url(name).path)
            let date = (attrs?[.modificationDate] as? Date)?.timeIntervalSince1970 ?? now
            return now - date
        }
    }

    // MARK: Recorder

    /// One dictation's journal while it is captured. Thread-safe (audio and the flush timer may be on different
    /// threads). A timer flushes every `flushEvery` and keeps touching the entry until `release`.
    final class Recorder: @unchecked Sendable {
        let id: String
        let store: Store
        let sampleRate: Double
        private let segmentFrames: Int64
        private let capFrames: Int64
        private let now: () -> Double
        private let lock = NSLock()
        private var entry: Entry
        private var writer: WavWriter?
        private var segmentIndex = 0
        private var totalFrames: Int64 = 0
        private var timer: DispatchSourceTimer?
        private var released = false
        private var writeFailed = false

        /// Some audio could not be written (disk full, no access); the dictation goes on.
        var failed: Bool { lock.withLock { writeFailed } }
        var capped: Bool { lock.withLock { entry.capped } }
        var seconds: Double { lock.withLock { Double(totalFrames) / sampleRate } }
        var heardSpeech: Bool { lock.withLock { entry.heardSpeech } }
        var segmentURLs: [URL] { lock.withLock { entry.segments.map(store.url) } }

        /// [autoFlush] false: the caller flushes (checks). [segmentSeconds] / [maxSeconds]: overridable for checks.
        init(store: Store, provider: String, profileId: String?, sampleRate: Double = 16_000,
             segmentSeconds: Double = RecoveryJournal.segmentSeconds,
             maxSeconds: Double = RecoveryJournal.maxSecondsPerJournal, autoFlush: Bool = true,
             id: String = UUID().uuidString, owner: String = RecoveryJournal.processToken,
             now: @escaping () -> Double = { Date().timeIntervalSince1970 }) throws {
            self.id = id
            self.store = store
            self.sampleRate = sampleRate
            self.now = now
            segmentFrames = max(1, Int64(segmentSeconds * sampleRate))
            capFrames = max(1, Int64(maxSeconds * sampleRate))
            entry = Entry(id: id, startedAt: now(), provider: provider, profileId: profileId, sampleRate: sampleRate,
                          owner: owner)
            RecoveryJournal.hold(id)
            do {
                try store.prepare()
                try openSegment()
            } catch {
                RecoveryJournal.unhold(id)
                throw error
            }
            store.save(entry)
            if autoFlush {
                let timer = DispatchSource.makeTimerSource(queue: DispatchQueue(label: "shinsoku.recovery.flush"))
                timer.schedule(deadline: .now() + RecoveryJournal.flushEvery, repeating: RecoveryJournal.flushEvery)
                timer.setEventHandler { [weak self] in self?.flush() }
                timer.resume()
                self.timer = timer
            }
        }

        deinit { timer?.cancel() }

        private func openSegment() throws {
            let name = "\(id)-\(segmentIndex).wav"
            writer = try WavWriter(url: store.url(name), sampleRate: sampleRate)
            entry.segments.append(name)
        }

        /// Appends 16-bit mono little-endian samples, rolling over to a new segment when one is full; stops at the
        /// per-journal cap.
        func append(pcm16 data: Data) {
            guard data.count >= 2 else { return }
            lock.withLock {
                guard !released, entry.state == "recording", !entry.capped else { return }
                var rest = data.prefix(data.count & ~1)
                if !entry.heardSpeech, Self.peak(rest) > RecoveryJournal.speechPeak { entry.heardSpeech = true }
                while !rest.isEmpty {
                    let capRoom = Int(capFrames - totalFrames) * 2
                    if capRoom <= 0 {
                        entry.capped = true
                        return
                    }
                    guard let w = writer else { return }
                    let room = Int(segmentFrames - w.frames) * 2
                    if room <= 0 {
                        w.close()
                        segmentIndex += 1
                        do { try openSegment() } catch {
                            writer = nil
                            writeFailed = true
                            return
                        }
                        // Listed at once: a kill before the next flush must not orphan the new segment.
                        entry.seconds = Double(totalFrames) / sampleRate
                        if !store.save(entry) { writeFailed = true }
                        continue
                    }
                    let take = min(rest.count, room, capRoom)
                    let before = w.frames
                    w.append(rest.prefix(take))
                    if w.frames - before < Int64(take / 2) { writeFailed = true }
                    totalFrames += w.frames - before // what is on disk
                    rest = rest.dropFirst(take)
                }
            }
        }

        /// Patches the WAV header and saves the entry with a fresh `updatedAt`. Called by the timer.
        func flush() {
            lock.withLock {
                guard !released else { return }
                writer?.flush()
                entry.seconds = Double(totalFrames) / sampleRate
                entry.updatedAt = now()
                if !store.save(entry) { writeFailed = true }
            }
        }

        /// The owner is done. [delete] true: the text was inserted / kept as the latest, or nothing was recorded;
        /// false: leave it for the app ("Recovered"), with [partial] when part of its text was delivered. Idempotent.
        func release(delete: Bool, partial: String? = nil) {
            timer?.cancel()
            timer = nil
            let e: Entry? = lock.withLock {
                if released { return nil }
                writer?.close()
                writer = nil
                if !delete {
                    entry.seconds = Double(totalFrames) / sampleRate
                    entry.partial = partial
                    entry.state = "stopped"
                    entry.updatedAt = now()
                    store.save(entry)
                }
                released = true
                return entry
            }
            RecoveryJournal.unhold(id)
            if delete, let e { store.remove(e) }
        }

        /// Checks: the process died right now (no close, no save, no release).
        func abandon() {
            timer?.cancel()
            timer = nil
            lock.withLock { released = true }
            RecoveryJournal.unhold(id)
        }

        private static func peak(_ data: Data) -> Int16 {
            var top: Int16 = 0
            data.withUnsafeBytes { raw in
                var i = 0
                while i + 1 < raw.count {
                    let v = Int16(littleEndian: raw.loadUnaligned(fromByteOffset: i, as: Int16.self))
                    let a = v == .min ? .max : abs(v)
                    if a > top { top = a }
                    i += 2
                }
            }
            return top
        }
    }

    // MARK: WAV

    /// 16-bit mono PCM WAV that stays readable if the writer dies: the 44-byte header's sizes are patched on every
    /// `flush`, and `repair` derives them from the file length.
    final class WavWriter {
        let url: URL
        let sampleRate: Double
        private(set) var frames: Int64 = 0
        private var handle: FileHandle?

        init(url: URL, sampleRate: Double) throws {
            self.url = url
            self.sampleRate = sampleRate
            var attrs: [FileAttributeKey: Any] = [:]
            #if os(iOS)
            attrs[.protectionKey] = FileProtectionType.completeUntilFirstUserAuthentication
            #endif
            guard FileManager.default.createFile(atPath: url.path,
                                                 contents: Self.header(sampleRate: sampleRate, dataBytes: 0),
                                                 attributes: attrs) else {
                throw CocoaError(.fileWriteUnknown)
            }
            var u = url
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try? u.setResourceValues(values)
            handle = try FileHandle(forWritingTo: url)
            try handle?.seekToEnd()
        }

        func append(_ data: Data) {
            guard let handle, !data.isEmpty else { return }
            do {
                try handle.write(contentsOf: data)
                frames += Int64(data.count / 2)
            } catch {
                // A partial write (disk full) counts what reached the disk, cut to whole samples.
                if let end = try? handle.seekToEnd(), end >= 44 {
                    frames = (Int64(end) - 44) / 2
                    try? handle.truncate(atOffset: UInt64(44 + frames * 2))
                    _ = try? handle.seekToEnd()
                }
            }
        }

        /// Header sizes = what was written.
        func flush() {
            guard let handle else { return }
            Self.patch(handle, dataBytes: frames * 2)
            _ = try? handle.seekToEnd()
            try? handle.synchronize()
        }

        func close() {
            flush()
            try? handle?.close()
            handle = nil
        }

        /// Frames per the file length (whole samples after the 44-byte header).
        static func frames(_ url: URL) -> Int64 {
            guard let size = (try? FileManager.default.attributesOfItem(atPath: url.path))?[.size] as? NSNumber,
                  size.int64Value >= 44 else { return 0 }
            return (size.int64Value - 44) / 2
        }

        /// Fixes the header from the file length (an odd torn byte is left out); returns the frame count.
        @discardableResult
        static func repair(_ url: URL) -> Int64 {
            guard let size = (try? FileManager.default.attributesOfItem(atPath: url.path))?[.size] as? NSNumber,
                  size.int64Value >= 44, let h = try? FileHandle(forUpdating: url) else { return 0 }
            defer { try? h.close() }
            guard let head = try? h.read(upToCount: 4), head == Data("RIFF".utf8) else { return 0 }
            let bytes = (size.int64Value - 44) & ~1
            patch(h, dataBytes: bytes)
            return bytes / 2
        }

        private static func patch(_ h: FileHandle, dataBytes: Int64) {
            let data = UInt32(clamping: dataBytes)
            do {
                try h.seek(toOffset: 4)
                try h.write(contentsOf: le32(36 &+ data))
                try h.seek(toOffset: 40)
                try h.write(contentsOf: le32(data))
            } catch {}
        }

        static func header(sampleRate: Double, dataBytes: UInt32) -> Data {
            let rate = UInt32(sampleRate.rounded())
            var d = Data()
            d.append(contentsOf: Array("RIFF".utf8))
            d.append(le32(36 &+ dataBytes))
            d.append(contentsOf: Array("WAVEfmt ".utf8))
            d.append(le32(16))
            d.append(le16(1)) // PCM
            d.append(le16(1)) // mono
            d.append(le32(rate))
            d.append(le32(rate * 2))
            d.append(le16(2))
            d.append(le16(16))
            d.append(contentsOf: Array("data".utf8))
            d.append(le32(dataBytes))
            return d
        }

        private static func le32(_ v: UInt32) -> Data { withUnsafeBytes(of: v.littleEndian) { Data($0) } }
        private static func le16(_ v: UInt16) -> Data { withUnsafeBytes(of: v.littleEndian) { Data($0) } }
    }
}
