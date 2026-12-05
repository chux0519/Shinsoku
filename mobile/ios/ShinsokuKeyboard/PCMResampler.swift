import Foundation

/// Streaming 16-bit mono resampler to the providers' 16 kHz. The web page records at the audio context's rate
/// (48 kHz or 44.1 kHz on iPhone); each output sample is the mean of the input samples in its window (a box
/// low-pass, enough for speech recognition), so 48 kHz → 16 kHz averages exactly 3 samples. State carries across
/// chunks: concatenating the outputs equals resampling the concatenated input. Pure, host-checked.
struct PCMResampler {
    static let targetRate: Double = 16_000

    let inputRate: Double
    private let ratio: Double
    private var buffer: [Int16] = []
    /// Input samples already dropped from `buffer` (absolute index of `buffer[0]`).
    private var dropped = 0
    /// Output samples produced so far; window n is input [⌊n·ratio⌋, ⌊(n+1)·ratio⌋), computed from absolute
    /// indices so chunk boundaries never shift a window.
    private var produced = 0

    init(inputRate: Double, outputRate: Double = PCMResampler.targetRate) {
        self.inputRate = inputRate > 0 ? inputRate : outputRate
        ratio = self.inputRate / outputRate
    }

    /// Little-endian PCM16 in → PCM16 at 16 kHz out (possibly empty while a window fills).
    mutating func process(_ data: Data) -> Data {
        let count = data.count / 2
        guard count > 0 else { return Data() }
        data.withUnsafeBytes { raw in
            for k in 0..<count {
                buffer.append(Int16(littleEndian: raw.loadUnaligned(fromByteOffset: k * 2, as: Int16.self)))
            }
        }
        return Self.encode(drain())
    }

    mutating func process(_ samples: [Int16]) -> [Int16] {
        buffer.append(contentsOf: samples)
        return drain()
    }

    private mutating func drain() -> [Int16] {
        if ratio == 1 {
            defer { buffer.removeAll(keepingCapacity: true) }
            return buffer
        }
        var out: [Int16] = []
        out.reserveCapacity(Int(Double(buffer.count) / ratio) + 1)
        let received = dropped + buffer.count
        while true {
            let lo = Int((Double(produced) * ratio).rounded(.down))
            let hi = max(lo + 1, Int((Double(produced + 1) * ratio).rounded(.down)))
            guard hi <= received else { break }
            var sum = 0
            for k in lo..<hi { sum += Int(buffer[k - dropped]) }
            out.append(Int16(clamping: sum / (hi - lo)))
            produced += 1
        }
        let keepFrom = min(Int((Double(produced) * ratio).rounded(.down)), received)
        buffer.removeFirst(keepFrom - dropped)
        dropped = keepFrom
        return out
    }

    static func encode(_ samples: [Int16]) -> Data {
        var data = Data(capacity: samples.count * 2)
        for s in samples { withUnsafeBytes(of: s.littleEndian) { data.append(contentsOf: $0) } }
        return data
    }
}
