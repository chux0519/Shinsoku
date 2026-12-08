import CoreGraphics
import Foundation

// kb-inline-01 K5b: the pure decisions behind the keyboard's part-2 UI — where the next Record tap goes (shown on the
// key before the tap, KB1), the profile tray's grid (#56), how a provider failure is classified, and what a held
// (failed) dictation offers (#58). Foundation only, so `SessionChecks` runs them on the Mac.

/// Where the next Record tap goes. The key shows it before the tap, and the tap takes exactly this path (KB1).
enum KeyboardRecordPath: Equatable {
    /// Records inside the keyboard.
    case here(Note)
    /// Opens Shinsoku; `reason` names why (shown as the key's caption).
    case app(AppReason)

    enum Note: Equatable {
        case normal
        /// Offline, cloud provider: on-device recognition takes over, no polish (K8, decision 8).
        case onDeviceOffline
        /// Offline, no on-device recognition: the recording goes into the journal; Retry once online (decision 8).
        case offlineSaves
    }

    enum AppReason: Equatable {
        case gate(KeyboardFallbackReason)
        /// The provider records only in the app (Bailian batch mode).
        case recordsInApp
    }

    /// `BackendRoute` (K8) as the path needs it (kept separate so the host checks don't need K8's files).
    enum Route: Equatable { case cloud, onDevice, onDeviceOffline }

    var recordsHere: Bool { if case .here = self { return true } else { return false } }

    /// `conditions` as read now; `streams` = the provider streams in the keyboard; `offline` from the path monitor;
    /// `route` = what `KeyboardBackendFactory.make` returned (nil = no backend). The gate's order is kept (KB1):
    /// kill switch, Full Access, key, memory, mic, then the provider and the network.
    /// `onDeviceProvider` = the person picked on-device recognition as the provider (K8).
    static func decide(_ conditions: KeyboardRecordConditions, streams: Bool, offline: Bool,
                       route: Route?, onDeviceProvider: Bool = false) -> KeyboardRecordPath
    {
        let c = gateConditions(conditions, route: route, onDeviceProvider: onDeviceProvider)
        if let reason = KeyboardRecordGate.fallbackReason(c) { return .app(.gate(reason)) }
        switch route {
        case .some(.onDeviceOffline): return .here(.onDeviceOffline)
        case .some: return .here(.normal)
        case .none:
            // On-device picked but not available here (OS, locale, memory): the app records.
            if !streams || onDeviceProvider { return .app(.recordsInApp) }
            return offline ? .here(.offlineSaves) : .app(.gate(.providerFailed))
        }
    }

    /// The conditions the gate judges: on-device recognition needs no provider key.
    static func gateConditions(_ conditions: KeyboardRecordConditions, route: Route?,
                               onDeviceProvider: Bool) -> KeyboardRecordConditions
    {
        var c = conditions
        if route != nil, route != .cloud { c.keyPresent = true }
        if onDeviceProvider, route == nil, KeyboardRecordGate.fallbackReason(c) == .noKey { c.keyPresent = true }
        return c
    }

    /// The conditions a tap on an app path hands the session (`conditions` from `gateConditions`), so its gate falls
    /// back with the reason the key showed.
    func fallbackConditions(_ conditions: KeyboardRecordConditions) -> KeyboardRecordConditions {
        var c = conditions
        if case .app = self, KeyboardRecordGate.canRecordHere(c) { c.keyPresent = false }
        return c
    }
}

/// #56 option C: the profile tray's grid. 2 columns on phones, 3 from 600 pt (landscape phones, iPhone Duo
/// unfolded); as many 36 pt rows as fit; more profiles than cells → the last cell is "All profiles" (opens the app).
enum KeyboardTrayLayout {
    static let headerHeight: CGFloat = 28
    static let rowHeight: CGFloat = 36
    static let rowSpacing: CGFloat = 6
    static let noteHeight: CGFloat = 18

    enum Cell: Equatable {
        case profile(String)
        case allProfiles
    }

    static func columns(width: CGFloat) -> Int { width >= 600 ? 3 : 2 }

    /// Rows that fit under the header (and the field-rule note when shown).
    static func rows(height: CGFloat, note: Bool) -> Int {
        let room = height - headerHeight - (note ? noteHeight + rowSpacing : 0) + rowSpacing
        return max(1, Int(room / (rowHeight + rowSpacing)))
    }

    static func cells(_ ids: [String], capacity: Int) -> [Cell] {
        guard ids.count > capacity else { return ids.map(Cell.profile) }
        return ids.prefix(max(0, capacity - 1)).map(Cell.profile) + [.allProfiles]
    }
}

/// #58 option B: a dictation that ended in a failure after the start. The pane keeps the words (KB5) with a warning
/// outline; nothing is inserted until the person picks. The text is already the latest dictation and the journal
/// stays for the app (KB3), so Dismiss loses nothing.
struct KeyboardHeldDictation: Equatable {
    enum Action: Equatable { case insert, retry, openApp, dismiss }

    let failure: KeyboardProviderFailure
    /// Words heard before the failure (committed + pending); may be empty.
    let text: String
    /// The kept recovery journal (Retry re-sends it); nil when it could not be written.
    let journalId: String?

    /// Primary (accent) key, secondary key, and the status-row chip.
    var actions: (primary: Action, secondary: Action, chip: Action?) {
        let fix: Action = failure.retryable && journalId != nil ? .retry : .openApp
        if text.isEmpty { return (fix, .dismiss, nil) }
        return (.insert, fix, .dismiss)
    }
}
