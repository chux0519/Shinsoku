import Foundation

// kb-inline-01 K8: which recognizer a Record tap uses inside the keyboard — the cloud provider (K3) or iOS
// on-device recognition — per the K5b ↔ K8 contract (coordinator, 2026-12-06). Decisions (2026-12-05): offline
// with a cloud provider → on-device automatically when the locale is installed, without polishing ("Offline · on
// this iPhone, no polish"); on-device starts only with `OnDeviceSpeech.startMinimum` free; the locale comes from
// the existing language setting (`OnDeviceSpeech.preferredLocaleId`). K5b owns offline detection (NWPathMonitor)
// and passes `offline` in. `route` is pure (host-checked by `OnDeviceChecks`).

// `OnDeviceStatus` lives in OnDeviceRecognizer.swift (it also joins the Runner target).

protocol KeyboardOnDeviceAvailability {
    func onDeviceStatus(locale: Locale) -> OnDeviceStatus
}

enum BackendRoute: Equatable {
    case cloud
    /// `chosen`: the person picked "On this iPhone" (polished when there is a Bailian key).
    case onDevice(chosen: Bool)
    /// A cloud provider, but offline: on-device, never polished.
    case onDeviceOffline

    /// Polishing for this route (it needs a Bailian key and the network).
    func polishes(_ config: KeyboardProviderConfig) -> Bool {
        switch self {
        case .cloud, .onDevice: return config.polishes
        case .onDeviceOffline: return false
        }
    }

    /// The recovery journal's provider name (KB3: the app shows what recorded it).
    func providerName(_ config: KeyboardProviderConfig) -> String {
        self == .cloud ? config.speechProvider : OnDeviceSpeech.providerId
    }
}

enum KeyboardBackendFactory {
    /// The locale on-device recognition would use for this config (decision 4).
    static func onDeviceLocale(_ config: KeyboardProviderConfig,
                               deviceLanguages: [String] = Locale.preferredLanguages) -> Locale {
        Locale(identifier: OnDeviceSpeech.chineseOutputLocale(OnDeviceSpeech.preferredLocaleId(
            provider: config.speechProvider, sonioxHints: config.sonioxLanguageHints,
            bailianHint: config.bailianLanguageHint, deviceLanguages: deviceLanguages), config.chineseOutput))
    }

    /// nil = cannot record here (KB1 fallback / journal path).
    static func route(config: KeyboardProviderConfig, offline: Bool, onDeviceStatus: OnDeviceStatus) -> BackendRoute? {
        if config.speechProvider == OnDeviceSpeech.providerId {
            return onDeviceStatus == .available ? .onDevice(chosen: true) : nil
        }
        if offline {
            // No network: the cloud provider would fail; on-device if it can, else the app / journal path.
            return onDeviceStatus == .available ? .onDeviceOffline : nil
        }
        guard config.activeKeyPresent, config.streamsInKeyboard else { return nil }
        return .cloud
    }

    /// `profile`: the profile to polish with (defaulted so the contract's call shape compiles; pass it to polish).
    static func make(config: KeyboardProviderConfig, offline: Bool, onDevice: KeyboardOnDeviceAvailability,
                     profile: KeyboardPolishProfile? = nil) -> (backend: KeyboardDictationBackend, route: BackendRoute)? {
        let locale = onDeviceLocale(config)
        let needsOnDevice = offline || config.speechProvider == OnDeviceSpeech.providerId
        let status = needsOnDevice ? onDevice.onDeviceStatus(locale: locale) : .needsIOS26
        guard let route = route(config: config, offline: offline, onDeviceStatus: status) else {
            KeyboardMemory.mark("route_none_ondevice_\(needsOnDevice ? "\(status)" : "-")")
            return nil
        }
        KeyboardMemory.mark("route_\(route.logName)")
        switch route {
        case .cloud:
            return (ZhScriptBackend.wrap(ProviderDictationBackend(config: config, profile: profile),
                                         chineseOutput: config.chineseOutput), route)
        case .onDevice, .onDeviceOffline:
            guard #available(iOS 26, *) else { return nil }
            let polisher = route.polishes(config) ? ProviderDictationBackend(config: config, profile: profile) : nil
            return (ZhScriptBackend.wrap(OnDeviceDictationBackend(localeId: locale.identifier, polisher: polisher),
                                         chineseOutput: config.chineseOutput), route)
        }
    }
}

extension BackendRoute {
    var logName: String {
        switch self {
        case .cloud: return "cloud"
        case .onDevice(let chosen): return chosen ? "ondevice" : "ondevice_auto"
        case .onDeviceOffline: return "ondevice_offline"
        }
    }
}

/// The keyboard's real availability: iOS 26+, the locale in the App Group list the app writes
/// (`OnDeviceSpeech.localesKey`), and `OnDeviceSpeech.startMinimum` free.
struct AppGroupOnDeviceAvailability: KeyboardOnDeviceAvailability {
    var defaults: UserDefaults?
    var freeMemory: () -> UInt64 = { KeyboardMemory.available }
    var osSupported: Bool = OnDeviceSpeech.osSupported

    func onDeviceStatus(locale: Locale) -> OnDeviceStatus {
        OnDeviceSpeech.status(localeId: locale.identifier, osSupported: osSupported,
                              installed: OnDeviceSpeech.installedLocales(defaults), freeMemory: freeMemory())
    }
}
