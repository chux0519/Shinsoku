import Foundation

// kb-inline-01 K8: `KeyboardDictationBackend` over `OnDeviceRecognizer` (K1 events). Polishing goes through the
// cloud polish client when the route polishes (on-device chosen, with a Bailian key); offline there is none.

#if canImport(Speech)
@available(iOS 26, macOS 26, *)
final class OnDeviceDictationBackend: KeyboardDictationBackend {
    private let localeId: String
    private let polisher: KeyboardDictationBackend?
    private var recognizer: OnDeviceRecognizer?

    init(localeId: String, polisher: KeyboardDictationBackend?) {
        self.localeId = localeId
        self.polisher = polisher
    }

    func startRecognition(onEvent: @escaping (KeyboardRecognitionEvent) -> Void) {
        recognizer?.cancel()
        KeyboardMemory.mark("ondevice_start")
        let forward = UncheckedSendable(onEvent)
        let recognizer = OnDeviceRecognizer(localeId: localeId) { event in
            switch event {
            case .partial(let words): forward.value(.partial(words))
            case .final(let words): forward.value(.final(words))
            case .done:
                KeyboardMemory.mark("ondevice_done")
                forward.value(.done)
            case .failed(let failure):
                // Before any words: K1 takes the app path (provider_failed); after: KB5 keeps what was heard.
                KeyboardMemory.mark("ondevice_failed_\(failure.rawValue)")
                forward.value(.dropped)
            }
        }
        self.recognizer = recognizer
        recognizer.start()
    }

    func sendAudio(_ pcm16k: Data) { recognizer?.append(pcm16k) }

    func finishRecognition() { recognizer?.finish() }

    func cancelRecognition() {
        recognizer?.cancel()
        recognizer = nil
        KeyboardMemory.mark("ondevice_cancel")
    }

    func polish(_ text: String, completion: @escaping (Result<String, Error>) -> Void) {
        guard let polisher else { return completion(.failure(CancellationError())) }
        polisher.polish(text, completion: completion)
    }
}

/// Carries a non-Sendable callback into the recognizer's `@Sendable` handler (the controller hops to the main actor
/// itself, see `KeyboardDictationController.run(.startRecognition)`).
struct UncheckedSendable<T>: @unchecked Sendable {
    let value: T
    init(_ value: T) { self.value = value }
}
#endif
