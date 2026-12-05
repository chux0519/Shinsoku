import Foundation
import OSLog
#if os(iOS)
import os
#endif

/// Free memory of the keyboard extension (`os_proc_available_memory`). Adapted from Hisoyaka
/// `app/ios/HisoyakaKeyboard/KeyboardEngine.swift` (`KeyboardMemory`). Keyboards get a small budget; recording
/// inside the keyboard starts only with `startMinimum` free and stops (keeping what was heard) below
/// `keepMinimum`. Every step logs one `mem <step> free=<n>MB` line (numbers only, never words or keys), which the
/// tier B gate reads in Console (subsystem `net.potafree.shinsoku.keyboard`, category `memory`).
enum KeyboardMemory {
    /// Hisoyaka's evidence-based floor (161 MB free measured with its keyboard up, 2026-11-24) with a margin; the
    /// Shinsoku keyboard is lighter (no on-device models). Move with tier B numbers.
    static let startMinimum: UInt64 = 40 << 20
    /// While recording: below this the recording stops and finishes with what was heard (`low_memory`).
    static let keepMinimum: UInt64 = 20 << 20

    static var available: UInt64 {
        #if os(iOS)
        return UInt64(os_proc_available_memory())
        #else
        return UInt64.max // host checks: no extension budget
        #endif
    }

    static var availableMB: Int { Int(min(available, UInt64(Int.max)) >> 20) }

    private static let log = Logger(subsystem: "net.potafree.shinsoku.keyboard", category: "memory")

    static func mark(_ step: String) {
        let mb = availableMB
        log.notice("mem \(step, privacy: .public) free=\(mb, privacy: .public)MB")
    }
}
