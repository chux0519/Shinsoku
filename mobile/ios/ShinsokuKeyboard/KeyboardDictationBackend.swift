import Foundation

// kb-inline-01: the seam between K1's dictation controller and K3's provider clients. Moved out of
// `KeyboardDictationController.swift` (K1, UIKit) into a Foundation-only file so the host-run `ClientChecks` can
// compile `ProviderDictationBackend` against it. Same declarations as K1's; when #63 lands, the copy in
// `KeyboardDictationController.swift` is removed.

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
    /// Interim words: replace the pending text.
    case partial(String)
    /// Newly final words: appended to the committed text.
    case final(String)
    case done
    /// Network / provider error (never carries a key or the request).
    case dropped
}
