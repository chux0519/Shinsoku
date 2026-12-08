import Foundation
/// Same interface as Dict, but over a memory-mapped TSV sorted by key bytes (LC_ALL=C sort): an offsets index + binary search.
final class Dict {
    let data: Data; var offs: [Int32] = []; var maxLen = 1
    init(path: String) throws {
        data = try Data(contentsOf: URL(fileURLWithPath: path), options: .alwaysMapped)
        data.withUnsafeBytes { (b: UnsafeRawBufferPointer) in
            var start = 0
            for i in 0..<b.count where b[i] == 0x0A { offs.append(Int32(start)); start = i + 1 }
            for o in offs { var n = 0; var j = Int(o); while b[j] != 0x09 { if b[j] & 0xC0 != 0x80 { n += 1 }; j += 1 }; maxLen = max(maxLen, n) }
        }
    }
    private func lookup(_ key: [UInt8]) -> String? {
        data.withUnsafeBytes { (b: UnsafeRawBufferPointer) -> String? in
            var lo = 0, hi = offs.count - 1
            while lo <= hi {
                let mid = (lo + hi) / 2; var j = Int(offs[mid]); var k = 0; var c = 0
                while true {
                    let x = b[j]; let kEnd = k == key.count
                    if x == 0x09 { c = kEnd ? 0 : 1; break }      // entry key ended: equal or entry < key
                    if kEnd { c = -1; break }                       // key ended first: key < entry
                    if key[k] != x { c = key[k] < x ? -1 : 1; break }
                    j += 1; k += 1
                }
                if c == 0 { j += 1; let s = j; while b[j] != 0x0A { j += 1 }; return String(decoding: UnsafeRawBufferPointer(rebasing: b[s..<j]), as: UTF8.self) }
                if c < 0 { hi = mid - 1 } else { lo = mid + 1 }
            }
            return nil
        }
    }
    func match(_ s: [Unicode.Scalar], _ i: Int) -> (Int, String)? {
        var n = min(maxLen, s.count - i)
        while n > 0 {
            var k = String.UnicodeScalarView(); k.append(contentsOf: s[i..<i+n])
            if let v = lookup(Array(String(k).utf8)) { return (n, v) }
            n -= 1
        }
        return nil
    }
}
