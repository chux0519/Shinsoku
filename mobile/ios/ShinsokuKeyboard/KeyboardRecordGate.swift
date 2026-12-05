import Foundation

/// kb-inline-01 K1: decides whether a Record tap records inside the keyboard or opens the app (invariant KB1).
/// Pure: no UIKit, no I/O, so `SessionChecks` runs it on the Mac. The controller gathers the inputs
/// (`KeyboardRecordConditions.current`) and the state machine (`KeyboardDictationSession`) asks the gate.
enum KeyboardFallbackReason: String, Equatable, CaseIterable {
    /// The "Record inside the keyboard" setting is off (App Group `kb.recordInKeyboard` = false).
    case killSwitchOff = "kill_switch_off"
    case noFullAccess = "no_full_access"
    /// The provider's key is not readable from the shared keychain (K2).
    case noKey = "no_key"
    /// Free memory below `KeyboardMemory.startMinimum` at the tap, or a memory warning while starting.
    case lowMemory = "low_memory"
    /// The app's microphone permission is denied (known before the tap, or `NotAllowedError` from the page).
    case micDenied = "mic_denied"
    /// The page did not deliver audio before the start timeout.
    case startTimeout = "start_timeout"
    /// The recognition provider failed before any audio was heard (nothing to keep, so the app records instead).
    case providerFailed = "provider_failed"
}

/// Everything the gate looks at, read once per tap. No key values: only whether one is present.
struct KeyboardRecordConditions: Equatable {
    var killSwitchOn: Bool
    var fullAccess: Bool
    var keyPresent: Bool
    var freeMemoryBytes: UInt64
    /// True only when the app is known to have no microphone permission; unknown counts as allowed (the page then
    /// reports `NotAllowedError`, which is `mic_denied`).
    var micDenied: Bool

    static let allClear = KeyboardRecordConditions(killSwitchOn: true, fullAccess: true, keyPresent: true,
                                                   freeMemoryBytes: KeyboardMemory.startMinimum, micDenied: false)
}

enum KeyboardRecordGate {
    /// nil = record inside the keyboard; otherwise the first reason to open the app instead. Order is fixed so the
    /// log names the most fundamental cause (a person who turned the setting off never sees "no key").
    static func fallbackReason(_ c: KeyboardRecordConditions) -> KeyboardFallbackReason? {
        if !c.killSwitchOn { return .killSwitchOff }
        if !c.fullAccess { return .noFullAccess }
        if !c.keyPresent { return .noKey }
        if c.freeMemoryBytes < KeyboardMemory.startMinimum { return .lowMemory }
        if c.micDenied { return .micDenied }
        return nil
    }

    static func canRecordHere(_ c: KeyboardRecordConditions) -> Bool { fallbackReason(c) == nil }
}

/// Whether the active provider's key can be read by the keyboard. K2 provides the shared-keychain reader; until
/// then `NoProviderKeys` keeps every tap on today's open-the-app path.
protocol KeyboardKeyPresence {
    func hasKey(provider: String) -> Bool
}

struct NoProviderKeys: KeyboardKeyPresence {
    func hasKey(provider: String) -> Bool { false }
}

/// App Group flags the keyboard reads (never key values, KB6).
enum KeyboardRecordSettings {
    static let recordInKeyboardKey = "kb.recordInKeyboard"
    /// Written by the app when it learns its microphone permission (optional; absent = unknown).
    static let micDeniedKey = "kb.micDenied"

    /// Kill switch: default on when the app never wrote it.
    static func recordInKeyboard(_ defaults: UserDefaults?) -> Bool {
        (defaults?.object(forKey: recordInKeyboardKey) as? Bool) ?? true
    }

    static func micDenied(_ defaults: UserDefaults?) -> Bool {
        (defaults?.object(forKey: micDeniedKey) as? Bool) ?? false
    }
}
