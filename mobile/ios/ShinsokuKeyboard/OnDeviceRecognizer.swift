import AVFoundation
import Foundation
#if canImport(Speech)
import Speech
#endif

// kb-inline-01 K8: iOS on-device recognition (Apple SpeechAnalyzer), shared by the keyboard (`OnDeviceDictationBackend`)
// and the app (`Runner/OnDeviceSpeechChannel.swift`). Joins both targets. Spike and sources:
// docs/research/kb-inline-01/on-device-recognition.md. The model runs in a system process; this process holds only
// the analyzer, a converter and the text. No speech-recognition permission is needed for SpeechAnalyzer modules
// (only the microphone, which the capture path already owns). iOS 26+; below that the option is disabled.
// Conversion and analyzer setup adapted from Hisoyaka `app/ios/HisoyakaKeyboard/KeyboardEngine.swift`
// (`KeyboardLivePreview`).

/// K5b ↔ K8 contract: whether on-device can record a locale in the keyboard right now.
enum OnDeviceStatus: Equatable {
    case available
    case needsIOS26
    case localeNotInstalled
    case lowMemory
}

/// Rules both sides share (pure, host-checked by `OnDeviceChecks`).
enum OnDeviceSpeech {
    /// `ProviderSettings.speechProvider` value of "On this iPhone".
    static let providerId = "ondevice"
    /// App Group key: the locales (BCP 47, e.g. `zh-CN`) whose assets are installed, written by the app whenever it
    /// learns them (launch, Settings, after a download). The keyboard can't wait on `AssetInventory` at the tap, so
    /// it decides from this list and the recognizer checks again at start (not installed → `.failed`).
    static let localesKey = "kb.ondevice.locales"
    /// K8 decision (3): on-device starts in the keyboard only with this much free (provisional; tier B moves it).
    static let startMinimum: UInt64 = 60 << 20
    /// The capture's format: 16 kHz mono PCM16 (WebAudioRecorder in the keyboard, `record` in the app).
    static let sampleRate = 16_000.0

    static var osSupported: Bool {
        if #available(iOS 26, macOS 26, *) { return true }
        return false
    }

    /// K8 decision (4): the first language hint of the active provider, else the first device language. For the
    /// on-device provider itself: the Soniox hints, then the Bailian hint (the language setting the person last
    /// made), then the device. Dart: `onDeviceLocaleId` in `mobile/lib/services/on_device_speech.dart`.
    static func preferredLocaleId(provider: String, sonioxHints: [String], bailianHint: String,
                                  deviceLanguages: [String]) -> String {
        let soniox = sonioxHints.first { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        let bailian = bailianHint.trimmingCharacters(in: .whitespaces)
        let hint: String?
        switch provider {
        case "soniox": hint = soniox
        case "bailian": hint = bailian.isEmpty ? nil : bailian
        default: hint = soniox ?? (bailian.isEmpty ? nil : bailian)
        }
        if let hint { return normalize(hint) }
        return normalize(deviceLanguages.first ?? "en-US")
    }

    /// zh-hant-01: a Chinese locale follows the Chinese output setting (`tw` → zh-TW, `hk` → zh-HK, `hans` → zh-CN);
    /// others and As recognized are unchanged. Dart: `zhOnDeviceLocale` (shared fixture `zh_hant/ondevice_locale.json`).
    static func chineseOutputLocale(_ locale: String, _ chineseOutput: String) -> String {
        guard locale.split(separator: "-").first == "zh" else { return locale }
        switch chineseOutput {
        case "tw": return "zh-TW"
        case "hk": return "zh-HK"
        case "hans": return "zh-CN"
        default: return locale
        }
    }

    /// `zh_Hans_CN` / `en_us` → `zh-Hans-CN` / `en-US`.
    static func normalize(_ id: String) -> String {
        let parts = id.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "_", with: "-")
            .split(separator: "-").map(String.init)
        guard let first = parts.first else { return "" }
        return ([first.lowercased()] + parts.dropFirst().map { $0.count == 2 ? $0.uppercased() : $0.capitalized })
            .joined(separator: "-")
    }

    /// The installed locale to record `wanted` with: the same identifier, else the same language and region, else
    /// the same language and script (zh-Hant ↔ zh-TW / zh-HK), else the first with the same language. Nil = not
    /// installed (the keyboard then keeps the cloud provider or opens the app).
    static func match(_ wanted: String, installed: [String]) -> String? {
        let want = parts(wanted)
        let list = installed.map { (id: $0, p: parts($0)) }.filter { !$0.p.language.isEmpty }
        if let exact = list.first(where: { normalize($0.id) == normalize(wanted) }) { return exact.id }
        let sameLanguage = list.filter { $0.p.language == want.language }
        if let region = want.region, let hit = sameLanguage.first(where: { $0.p.region == region }) { return hit.id }
        if let script = want.script ?? impliedScript(want) {
            if let hit = sameLanguage.first(where: { ($0.p.script ?? impliedScript($0.p)) == script }) { return hit.id }
            if want.language == "zh" { return nil } // never write Simplified for Traditional or back
        }
        return sameLanguage.first?.id
    }

    struct Parts: Equatable {
        var language = ""
        var script: String?
        var region: String?
    }

    static func parts(_ id: String) -> Parts {
        var p = Parts()
        for (i, piece) in normalize(id).split(separator: "-").map(String.init).enumerated() {
            if i == 0 { p.language = piece } else if piece.count == 4 { p.script = piece } else { p.region = piece }
        }
        return p
    }

    private static func impliedScript(_ p: Parts) -> String? {
        guard p.language == "zh" else { return nil }
        switch p.region {
        case "TW", "HK", "MO": return "Hant"
        case "CN", "SG": return "Hans"
        default: return nil
        }
    }

    /// The keyboard's availability rule (`AppGroupOnDeviceAvailability`): OS, then language, then memory.
    static func status(localeId: String, osSupported: Bool, installed: [String], freeMemory: UInt64) -> OnDeviceStatus {
        guard osSupported else { return .needsIOS26 }
        guard match(localeId, installed: installed) != nil else { return .localeNotInstalled }
        guard freeMemory >= startMinimum else { return .lowMemory }
        return .available
    }

    static func installedLocales(_ defaults: UserDefaults?) -> [String] {
        (defaults?.stringArray(forKey: localesKey)) ?? []
    }

    /// zh / ja: SpeechTranscriber leaves a space before full-width punctuation ("准备好 ，"; Hisoyaka proto-01).
    static func tidy(_ text: String) -> String {
        var out = text
        for mark in ["，", "。", "！", "？", "、", "；", "：", "」", "）"] {
            while out.contains(" " + mark) { out = out.replacingOccurrences(of: " " + mark, with: mark) }
        }
        return out
    }
}

#if canImport(Speech)
/// One on-device recognition: feed 16 kHz mono PCM16 with `append`, end with `finish` (last finals, then `.done`)
/// or `cancel` (no more events). Events may arrive on any thread. Audio sent before the analyzer is ready is
/// buffered (≈ 32 KB per second of speech).
@available(iOS 26, macOS 26, *)
final class OnDeviceRecognizer: @unchecked Sendable {
    enum Event: Equatable {
        /// Volatile words: replace the pending text.
        case partial(String)
        /// Final words: append.
        case final(String)
        case done
        case failed(Failure)
    }

    enum Failure: String, Equatable {
        /// The device has neither transcriber (or the OS refused the module).
        case unavailable
        case unsupportedLocale = "unsupported_locale"
        /// The locale's assets are not on the device (download them in the app).
        case notInstalled = "not_installed"
        case analyzer
    }

    let localeId: String
    private let onEvent: @Sendable (Event) -> Void
    private let audio: AsyncStream<Data>
    private let audioInput: AsyncStream<Data>.Continuation
    private let lock = NSLock()
    private var task: Task<Void, Never>?
    private var cancelled = false
    private var ended = false

    init(localeId: String, onEvent: @escaping @Sendable (Event) -> Void) {
        self.localeId = localeId
        self.onEvent = onEvent
        (audio, audioInput) = AsyncStream.makeStream(of: Data.self, bufferingPolicy: .unbounded)
    }

    func start() {
        lock.lock()
        defer { lock.unlock() }
        guard task == nil, !cancelled else { return }
        task = Task { [self] in await run() }
    }

    func append(_ pcm16k: Data) {
        guard !pcm16k.isEmpty else { return }
        audioInput.yield(pcm16k)
    }

    func finish() { audioInput.finish() }

    func cancel() {
        lock.lock()
        cancelled = true
        let task = self.task
        lock.unlock()
        audioInput.finish()
        task?.cancel()
    }

    private var isCancelled: Bool {
        lock.lock()
        defer { lock.unlock() }
        return cancelled
    }

    /// At most one terminal event (`.done` / `.failed`), none after `cancel`.
    private func emit(_ event: Event) {
        lock.lock()
        let drop = cancelled || ended
        if case .done = event { ended = true }
        if case .failed = event { ended = true }
        lock.unlock()
        guard !drop else { return }
        onEvent(event)
    }

    // MARK: Status and assets (the app's Settings; the keyboard reads the App Group list instead)

    enum Status: String {
        case unavailable
        case unsupportedLocale = "unsupported_locale"
        case notInstalled = "not_installed"
        case downloading
        case installed
    }

    /// SpeechTranscriber where the hardware has it, else DictationTranscriber (Apple's advice for older devices).
    static var usesSpeechTranscriber: Bool { SpeechTranscriber.isAvailable }

    /// The module for `localeId`, or nil when the locale isn't supported here. An installed locale that matches
    /// (`OnDeviceSpeech.match`: zh-Hant never becomes zh-CN) wins over the system's equivalent.
    static func module(for localeId: String, live: Bool) async -> (any SpeechModule)? {
        let installedMatch = OnDeviceSpeech.match(localeId, installed: await installedLocaleIds())
        let wanted = Locale(identifier: installedMatch ?? localeId)
        if usesSpeechTranscriber {
            guard let locale = await SpeechTranscriber.supportedLocale(equivalentTo: wanted) else { return nil }
            return SpeechTranscriber(locale: locale, transcriptionOptions: [],
                                     reportingOptions: live ? [.volatileResults, .fastResults] : [],
                                     attributeOptions: [])
        }
        guard let locale = await DictationTranscriber.supportedLocale(equivalentTo: wanted) else { return nil }
        return DictationTranscriber(locale: locale, contentHints: [], transcriptionOptions: [.punctuation],
                                    reportingOptions: live ? [.volatileResults] : [], attributeOptions: [])
    }

    static func status(localeId: String) async -> Status {
        guard let module = await module(for: localeId, live: false) else {
            let any = usesSpeechTranscriber ? await SpeechTranscriber.supportedLocales
                : await DictationTranscriber.supportedLocales
            return any.isEmpty ? .unavailable : .unsupportedLocale
        }
        if await ready(module, localeId: localeId) { return .installed }
        switch await AssetInventory.status(forModules: [module]) {
        case .installed: return .installed
        case .downloading: return .downloading
        case .supported: return .notInstalled
        default: return .unsupportedLocale
        }
    }

    /// Downloads and installs the locale's assets; `progress` gets 0…1. Frees the oldest reservation when the app is
    /// at its cap (Hisoyaka proto-01 finding 3: the 6th download otherwise fails silently).
    static func install(localeId: String, progress: @escaping @Sendable (Double) -> Void) async throws -> Status {
        guard let module = await module(for: localeId, live: false) else { return .unsupportedLocale }
        if await AssetInventory.status(forModules: [module]) == .installed { return .installed }
        let reserved = await AssetInventory.reservedLocales
        if reserved.count >= AssetInventory.maximumReservedLocales, let oldest = reserved.first {
            _ = await AssetInventory.release(reservedLocale: oldest)
        }
        if let request = try await AssetInventory.assetInstallationRequest(supporting: [module]) {
            let observer = request.progress.observe(\.fractionCompleted) { p, _ in progress(p.fractionCompleted) }
            defer { observer.invalidate() }
            try await request.downloadAndInstall()
        }
        progress(1)
        return await status(localeId: localeId)
    }

    /// The model is on the device. `AssetInventory.status` is per process: a process that never reserved the locale
    /// (the keyboard extension, a host check) sees `.supported` although the system has the model (seen on the Mac,
    /// 2026-12-06: en-US in `installedLocales`, status `.supported`). So the system-wide installed list counts too.
    static func ready(_ module: any SpeechModule, localeId: String) async -> Bool {
        if await AssetInventory.status(forModules: [module]) == .installed { return true }
        return OnDeviceSpeech.match(localeId, installed: await installedLocaleIds()) != nil
    }

    /// Installed locales (BCP 47) for the App Group list.
    static func installedLocaleIds() async -> [String] {
        let locales = usesSpeechTranscriber ? await SpeechTranscriber.installedLocales
            : await DictationTranscriber.installedLocales
        return locales.map { $0.identifier(.bcp47) }
    }

    // MARK: Recognition

    private func run() async {
        guard let module = await Self.module(for: localeId, live: true) else {
            let any = Self.usesSpeechTranscriber ? await SpeechTranscriber.supportedLocales
                : await DictationTranscriber.supportedLocales
            return emit(.failed(any.isEmpty ? .unavailable : .unsupportedLocale))
        }
        guard await Self.ready(module, localeId: localeId) else { return emit(.failed(.notInstalled)) }
        guard let target = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [module]),
              let source = AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: OnDeviceSpeech.sampleRate,
                                         channels: 1, interleaved: true),
              let converter = AVAudioConverter(from: source, to: target)
        else { return emit(.failed(.analyzer)) }
        guard !isCancelled else { return }

        let analyzer = SpeechAnalyzer(modules: [module], options: .init(priority: .userInitiated,
                                                                         modelRetention: .whileInUse))
        let (input, inputContinuation) = AsyncStream.makeStream(of: AnalyzerInput.self)
        let results = Task { [self] in await consume(module) }
        do {
            try await analyzer.start(inputSequence: input)
        } catch {
            inputContinuation.finish()
            results.cancel()
            await analyzer.cancelAndFinishNow()
            return emit(.failed(.analyzer))
        }
        for await chunk in audio {
            if isCancelled { break }
            if let buffer = Self.convert(chunk, from: source, to: target, with: converter) {
                inputContinuation.yield(AnalyzerInput(buffer: buffer))
            }
        }
        inputContinuation.finish()
        if isCancelled {
            results.cancel()
            await analyzer.cancelAndFinishNow()
            return
        }
        do {
            try await analyzer.finalizeAndFinishThroughEndOfInput()
        } catch {
            results.cancel()
            return emit(.failed(.analyzer))
        }
        await results.value
        emit(.done)
    }

    private func consume(_ module: any SpeechModule) async {
        do {
            if let t = module as? SpeechTranscriber {
                for try await r in t.results { deliver(String(r.text.characters), final: r.isFinal) }
            } else if let t = module as? DictationTranscriber {
                for try await r in t.results { deliver(String(r.text.characters), final: r.isFinal) }
            }
        } catch {
            if !isCancelled { emit(.failed(.analyzer)) }
        }
    }

    private func deliver(_ raw: String, final: Bool) {
        let text = OnDeviceSpeech.tidy(raw)
        emit(final ? .final(text) : .partial(text))
    }

    static func convert(_ pcm16: Data, from source: AVAudioFormat, to target: AVAudioFormat,
                        with converter: AVAudioConverter) -> AVAudioPCMBuffer? {
        let frames = AVAudioFrameCount(pcm16.count / 2)
        guard frames > 0, let src = AVAudioPCMBuffer(pcmFormat: source, frameCapacity: frames) else { return nil }
        src.frameLength = frames
        pcm16.withUnsafeBytes { raw in
            if let base = raw.baseAddress, let dst = src.int16ChannelData?[0] { memcpy(dst, base, Int(frames) * 2) }
        }
        let capacity = AVAudioFrameCount(Double(frames) * target.sampleRate / source.sampleRate) + 32
        guard let out = AVAudioPCMBuffer(pcmFormat: target, frameCapacity: capacity) else { return nil }
        var given = false
        var error: NSError?
        converter.convert(to: out, error: &error) { _, status in
            if given {
                status.pointee = .noDataNow
                return nil
            }
            given = true
            status.pointee = .haveData
            return src
        }
        return error == nil && out.frameLength > 0 ? out : nil
    }
}

#endif
