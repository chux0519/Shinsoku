import Foundation

/// Chinese script conversion (zh-hant-01): Simplified ↔ Traditional (Taiwan / Hong Kong), the keyboard twin of
/// `mobile/lib/services/zh_script_converter.dart`. Same data (`zh_hant/*.tsv`, generated from OpenCC 1.4.2 by
/// `tool/gen_zh_hant.py`, Apache-2.0, see `zh_hant/NOTICE`), same algorithm; both must match
/// `test/fixtures/zh_hant/{parity,pipeline}.json` byte for byte (`ZhScriptChecks/run.sh`).
///
/// Memory: the keyboard has a small budget, so the dictionaries stay memory-mapped (clean pages, not in the
/// footprint); only an offset index per file is built (~56k `Int32` in all). Loaded lazily on first use.
enum ZhScript: String {
    case hans, tw, hk
}

final class ZhScriptConverter {
    static let clauseSeparators: Set<Unicode.Scalar> = Set("，。！？；：、,.!?;:\n".unicodeScalars)

    /// The bundled converter (`zh_hant` folder in the extension's bundle); nil when the data is missing.
    /// Settable for the host checks (they point it at `mobile/assets/zh_hant`).
    static var shared: ZhScriptConverter? = {
        guard let dir = Bundle.main.url(forResource: "zh_hant", withExtension: nil) else { return nil }
        return try? ZhScriptConverter(directory: dir)
    }()

    private struct Pipeline {
        let segment: MappedDict?
        let stages: [[MappedDict]]
    }

    private let norm: MappedDict
    private let pipelines: [ZhScript: Pipeline]
    private let simplifiedOnly: Set<Unicode.Scalar>
    private let traditionalOnly: Set<Unicode.Scalar>

    init(directory: URL) throws {
        func d(_ name: String) throws -> MappedDict { try MappedDict(url: directory.appendingPathComponent("\(name).tsv")) }
        func chars(_ name: String) throws -> Set<Unicode.Scalar> {
            Set(try String(contentsOf: directory.appendingPathComponent(name), encoding: .utf8).unicodeScalars
                .filter { $0 != "\n" })
        }
        norm = try d("norm")
        let stPhrases = try d("st_phrases")
        let stStage = [stPhrases, try d("st_chars")]
        pipelines = [
            .tw: Pipeline(segment: stPhrases, stages: [
                stStage, [try d("tw_phrases"), try d("tw_variant_phrases"), try d("tw_variants")], [try d("tw_tai")],
            ]),
            .hk: Pipeline(segment: stPhrases, stages: [stStage, [try d("hk_variant_phrases"), try d("hk_variants")]]),
            .hans: Pipeline(segment: nil, stages: [[try d("ts_phrases"), try d("ts_chars")]]),
        ]
        simplifiedOnly = try chars("st_only.txt")
        traditionalOnly = try chars("ts_only.txt")
    }

    // MARK: gate

    private static func isHan(_ v: UInt32) -> Bool {
        (0x3400...0x4DBF).contains(v) || (0x4E00...0x9FFF).contains(v) || (0xF900...0xFAFF).contains(v)
            || (0x20000...0x3134F).contains(v)
    }

    private static func isKanaOrHangul(_ v: UInt32) -> Bool {
        (0x3040...0x30FF).contains(v) || (0x31F0...0x31FF).contains(v) || (0xFF66...0xFF9F).contains(v)
            || (0xAC00...0xD7AF).contains(v) || (0x1100...0x11FF).contains(v) || (0x3130...0x318F).contains(v)
    }

    /// Chinese gate: at least one Han character and no kana or hangul.
    static func isChinese(_ text: String) -> Bool {
        var han = false
        for s in text.unicodeScalars {
            if isKanaOrHangul(s.value) { return false }
            if isHan(s.value) { han = true }
        }
        return han
    }

    // MARK: conversion

    private func apply(_ dicts: [MappedDict], _ s: [Unicode.Scalar]) -> String {
        var out = String.UnicodeScalarView()
        var i = 0
        while i < s.count {
            var hit: (Int, String)?
            for d in dicts {
                if let m = d.match(s, i) { hit = m; break }
            }
            if let (n, v) = hit { out.append(contentsOf: v.unicodeScalars); i += n } else { out.append(s[i]); i += 1 }
        }
        return String(out)
    }

    /// One OpenCC-equivalent pass (no gate). Exposed for the parity fixture.
    func stage(_ text: String, _ target: ZhScript) -> String {
        let p = pipelines[target]!
        let s = Array(apply([norm], Array(text.unicodeScalars)).unicodeScalars)
        var segments: [ArraySlice<Unicode.Scalar>] = []
        if let seg = p.segment {
            var i = 0, pendingStart = -1
            while i < s.count {
                if let (n, _) = seg.match(s, i) {
                    if pendingStart >= 0 { segments.append(s[pendingStart..<i]); pendingStart = -1 }
                    segments.append(s[i..<i + n]); i += n
                } else {
                    if pendingStart < 0 { pendingStart = i }
                    i += 1
                }
            }
            if pendingStart >= 0 { segments.append(s[pendingStart..<s.count]) }
        } else {
            segments = [s[...]]
        }
        return segments.map { g in
            p.stages.reduce(String(String.UnicodeScalarView(g))) { t, st in apply(st, Array(t.unicodeScalars)) }
        }.joined()
    }

    private func hasAny(_ text: String, _ set: Set<Unicode.Scalar>) -> Bool { text.unicodeScalars.contains(where: set.contains) }

    /// One clause, no gate. tw/hk: Traditional-only characters present (e.g. on-device zh-TW output) → hans
    /// first. hans: converts only when Traditional-only characters occur.
    private func clause(_ s: String, _ target: ZhScript) -> String {
        let traditional = hasAny(s, traditionalOnly)
        if target == .hans { return traditional ? stage(s, .hans) : s }
        return stage(traditional ? stage(s, .hans) : s, target)
    }

    /// Applies `convert` clause by clause (split at `clauseSeparators`, which are copied). Clause-local, so
    /// `full(a + sep + b) == full(a + sep) + full(b)` once the gate passes; the live preview relies on it (Z1).
    private func clauses(_ text: String, _ convert: (String) -> String) -> String {
        var out = "", clause = String.UnicodeScalarView()
        func flush() {
            guard !clause.isEmpty else { return }
            out += convert(String(clause))
            clause = .init()
        }
        for ch in text.unicodeScalars {
            if Self.clauseSeparators.contains(ch) { flush(); out.unicodeScalars.append(ch) } else { clause.append(ch) }
        }
        flush()
        return out
    }

    /// Full conversion of recognizer text: Chinese gate on the whole text (`isChinese`), then clause by clause.
    func full(_ text: String, _ target: ZhScript) -> String {
        Self.isChinese(text) ? clauses(text) { clause($0, target) } : text
    }

    /// After polish: converts only clauses that still contain a character of the wrong script; keeps the others
    /// exactly. Idempotent on text already in `target`.
    func guarded(_ text: String, _ target: ZhScript) -> String {
        guard Self.isChinese(text) else { return text }
        let wrong = target == .hans ? traditionalOnly : simplifiedOnly
        return clauses(text) { hasAny($0, wrong) ? clause($0, target) : $0 }
    }
}

/// Live preview (state invariant Z1), the Swift twin of Dart's `ZhLiveMapper`: finished clauses of the provider's
/// committed text are converted once and only appended to (L1); the open clause and the pending words are shown
/// converted as pending. Checked against `test/fixtures/zh_hant/live.json`.
final class ZhLiveMapper {
    private let converter: ZhScriptConverter
    private let target: ZhScript
    private var rawHead: [Unicode.Scalar] = []
    private(set) var shownHead = ""

    init(converter: ZhScriptConverter, target: ZhScript) {
        self.converter = converter
        self.target = target
    }

    /// (shown committed, shown pending) for the provider's (committed, pending).
    func map(_ committed: String, _ pending: String) -> (String, String) {
        let s = Array(committed.unicodeScalars)
        let k = s.lastIndex(where: ZhScriptConverter.clauseSeparators.contains) ?? -1
        let head = Array(s[0..<(k + 1)])
        let tail = String(String.UnicodeScalarView(s[(k + 1)...]))
        if head != rawHead {
            if head.starts(with: rawHead) {
                shownHead += converter.full(String(String.UnicodeScalarView(head[rawHead.count...])), target)
            } else {
                shownHead = converter.full(String(String.UnicodeScalarView(head)), target)
            }
            rawHead = head
        }
        return (shownHead, converter.full(tail + pending, target))
    }

    /// The text the recording delivers: the preview of all of `committed` with nothing pending.
    func finalText(_ committed: String) -> String {
        let (c, p) = map(committed, "")
        return c + p
    }
}

/// zh-hant-01: wraps a dictation backend so its words reach the session converted (`ZhLiveMapper`): `.final`
/// carries only newly finished clauses (converted), the open clause travels as `.partial`. The session's preview
/// (committed + pending) is then the mapper's preview, and what it delivers at `.done` / `.dropped` is the
/// converted text (KB4/KB5 unchanged). Polishing is passed through; `PolishClient` applies the guarded pass.
final class ZhScriptBackend: KeyboardDictationBackend {
    private let inner: KeyboardDictationBackend
    private let converter: ZhScriptConverter
    private let target: ZhScript
    private let lock = NSLock()
    private var mapper: ZhLiveMapper
    private var rawCommitted = ""
    private var shownCommitted: [Unicode.Scalar] = []

    init(inner: KeyboardDictationBackend, converter: ZhScriptConverter, target: ZhScript) {
        self.inner = inner
        self.converter = converter
        self.target = target
        mapper = ZhLiveMapper(converter: converter, target: target)
    }

    /// `backend` wrapped when the Chinese output setting asks for a script and the data is there; else unchanged
    /// (As recognized = the 1.1.0 path).
    static func wrap(_ backend: KeyboardDictationBackend, chineseOutput: String,
                     converter: ZhScriptConverter? = ZhScriptConverter.shared) -> KeyboardDictationBackend {
        guard let target = ZhScript(rawValue: chineseOutput), let converter else { return backend }
        return ZhScriptBackend(inner: backend, converter: converter, target: target)
    }

    /// The guarded pass for polished text (`ProviderSettings.chineseOutput` value); unchanged for As recognized.
    static func guarded(_ text: String, chineseOutput: String,
                        converter: ZhScriptConverter? = ZhScriptConverter.shared) -> String {
        guard let target = ZhScript(rawValue: chineseOutput), let converter else { return text }
        return converter.guarded(text, target)
    }

    /// The converted events for one provider event (what the session receives).
    func map(_ event: KeyboardRecognitionEvent) -> [KeyboardRecognitionEvent] {
        lock.lock()
        defer { lock.unlock() }
        switch event {
        case .partial(let words):
            return [.partial(mapper.map(rawCommitted, words).1)]
        case .final(let words):
            rawCommitted += words
            let (shown, pending) = mapper.map(rawCommitted, "")
            let scalars = Array(shown.unicodeScalars)
            let delta = String(String.UnicodeScalarView(scalars[shownCommitted.count...]))
            shownCommitted = scalars
            return (delta.isEmpty ? [] : [.final(delta)]) + [.partial(pending)]
        default:
            return [event]
        }
    }

    func startRecognition(onEvent: @escaping (KeyboardRecognitionEvent) -> Void) {
        lock.lock()
        mapper = ZhLiveMapper(converter: converter, target: target)
        rawCommitted = ""
        shownCommitted = []
        lock.unlock()
        inner.startRecognition { [weak self] event in
            guard let self else { return onEvent(event) }
            for mapped in self.map(event) { onEvent(mapped) }
        }
    }

    func sendAudio(_ pcm16k: Data) { inner.sendAudio(pcm16k) }
    func finishRecognition() { inner.finishRecognition() }
    func cancelRecognition() { inner.cancelRecognition() }
    func polish(_ text: String, completion: @escaping (Result<String, Error>) -> Void) {
        inner.polish(text, completion: completion)
    }
}

/// A memory-mapped `key\tvalue\n` file sorted by key UTF-8 bytes: an offset index + binary search.
final class MappedDict {
    private let data: Data
    private var offsets: [Int32] = []
    private(set) var maxLen = 1

    init(url: URL) throws {
        data = try Data(contentsOf: url, options: .alwaysMapped)
        var offs: [Int32] = []
        var longest = 1
        data.withUnsafeBytes { (b: UnsafeRawBufferPointer) in
            var start = 0, scalars = 0, inKey = true
            for i in 0..<b.count {
                let x = b[i]
                if x == 0x0A {
                    if i > start { offs.append(Int32(start)) }
                    start = i + 1; scalars = 0; inKey = true
                } else if inKey {
                    if x == 0x09 { inKey = false; longest = max(longest, scalars) } else if x & 0xC0 != 0x80 { scalars += 1 }
                }
            }
        }
        offsets = offs
        maxLen = longest
    }

    private func lookup(_ key: [UInt8]) -> String? {
        data.withUnsafeBytes { (b: UnsafeRawBufferPointer) -> String? in
            var lo = 0, hi = offsets.count - 1
            while lo <= hi {
                let mid = (lo + hi) / 2
                var j = Int(offsets[mid]), k = 0, c = 0
                while true {
                    let x = b[j]
                    let keyEnded = k == key.count
                    if x == 0x09 { c = keyEnded ? 0 : 1; break }
                    if keyEnded { c = -1; break }
                    if key[k] != x { c = key[k] < x ? -1 : 1; break }
                    j += 1; k += 1
                }
                if c == 0 {
                    j += 1
                    let s = j
                    while j < b.count && b[j] != 0x0A { j += 1 }
                    return String(decoding: UnsafeRawBufferPointer(rebasing: b[s..<j]), as: UTF8.self)
                }
                if c < 0 { hi = mid - 1 } else { lo = mid + 1 }
            }
            return nil
        }
    }

    /// Longest key that is a prefix of `s[i...]`: (length in scalars, value).
    func match(_ s: [Unicode.Scalar], _ i: Int) -> (Int, String)? {
        var n = min(maxLen, s.count - i)
        while n > 0 {
            var key: [UInt8] = []
            key.reserveCapacity(n * 4)
            for sc in s[i..<i + n] { UTF8.encode(sc) { key.append($0) } }
            if let v = lookup(key) { return (n, v) }
            n -= 1
        }
        return nil
    }
}
