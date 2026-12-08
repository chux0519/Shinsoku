import Foundation
import Speech
import AVFoundation
@main struct M { static func main() async throws {
  let loc = Locale(identifier: CommandLine.arguments[1])
  for path in CommandLine.arguments.dropFirst(2) {
    let t = SpeechTranscriber(locale: loc, preset: .transcription)
    let a = SpeechAnalyzer(modules: [t])
    let f = try AVAudioFile(forReading: URL(fileURLWithPath: path))
    async let text: String = { var s = ""; for try await r in t.results where r.isFinal { s += String(r.text.characters) }; return s }()
    if let last = try await a.analyzeSequence(from: f) { try await a.finalizeAndFinish(through: last) } else { await a.cancelAndFinishNow() }
    print(loc.identifier, (path as NSString).lastPathComponent, try await text)
  }
}}
