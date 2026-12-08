import Foundation
/// Prototype OpenCC-compatible converter (zh-hant-01 research). Dicts: TSV "key\tvalue", first candidate only.
/// Pipeline: normalize (chars) -> max-match segmentation on phrases -> per segment, each stage = ordered dicts,
/// short-circuit: the first dict with any prefix match wins, longest match inside it; unmatched char copied.
final class Dict {
    let map: [String: String]; let maxLen: Int
    init(path: String) throws {
        var m: [String: String] = [:]; var ml = 1
        let s = try String(contentsOfFile: path, encoding: .utf8)
        m.reserveCapacity(s.utf8.count / 20)
        for line in s.split(separator: "\n", omittingEmptySubsequences: true) {
            guard let tab = line.firstIndex(of: "\t") else { continue }
            let k = String(line[..<tab]); m[k] = String(line[line.index(after: tab)...]); ml = max(ml, k.unicodeScalars.count)
        }
        map = m; maxLen = ml
    }
    /// longest prefix of s[i...] (unicode scalars) present; returns (length, value)
    func match(_ s: [Unicode.Scalar], _ i: Int) -> (Int, String)? {
        var n = min(maxLen, s.count - i)
        while n > 0 {
            var k = String.UnicodeScalarView(); k.append(contentsOf: s[i..<i+n])
            if let v = map[String(k)] { return (n, v) }
            n -= 1
        }
        return nil
    }
}
final class ZhConverter {
    let norm: Dict, seg: Dict, stages: [[Dict]]
    init(dir: String) throws {
        func d(_ n: String) throws -> Dict { try Dict(path: dir + "/" + n + ".tsv") }
        norm = try d("norm"); seg = try d("st_phrases")
        stages = [[seg, try d("st_chars")], [try d("tw_phrases"), try d("twv_phrases"), try d("tw_chars")], [try d("tai")]]
    }
    private func apply(_ dicts: [Dict], _ text: String) -> String {
        let s = Array(text.unicodeScalars); var out = ""; var i = 0
        while i < s.count {
            var hit: (Int, String)? = nil
            for d in dicts { if let m = d.match(s, i) { hit = m; break } }
            if let (n, v) = hit { out += v; i += n } else { out.unicodeScalars.append(s[i]); i += 1 }
        }
        return out
    }
    func convert(_ text: String) -> String {
        let s = Array(apply([norm], text).unicodeScalars)
        var segs: [String] = []; var i = 0; var pending = String.UnicodeScalarView()
        while i < s.count {
            if let (n, _) = seg.match(s, i) {
                if !pending.isEmpty { segs.append(String(pending)); pending = .init() }
                var k = String.UnicodeScalarView(); k.append(contentsOf: s[i..<i+n]); segs.append(String(k)); i += n
            } else { pending.append(s[i]); i += 1 }
        }
        if !pending.isEmpty { segs.append(String(pending)) }
        return segs.map { seg in stages.reduce(seg) { apply($1, $0) } }.joined()
    }
}
