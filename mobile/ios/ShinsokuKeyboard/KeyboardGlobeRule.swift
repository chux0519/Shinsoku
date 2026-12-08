import CoreGraphics

/// duo-110 (#110, App Review 4.4.1): whether the keyboard shows its own globe (next keyboard) key.
///
/// iOS reports `needsInputModeSwitchKey == false` when it means to draw the switch key itself: on Face ID iPhones
/// that is the row with the globe and the dictation mic below every keyboard. iPhone Duo (iOS 27.1, outer display and
/// unfolded) also reports false but draws no such row — the keyboard's input view reaches the bottom of the screen
/// and neither the app nor SpringBoard has a "Next keyboard" control — so trusting the flag leaves a Duo user with no
/// way to switch keyboards.
///
/// The keyboard extension cannot see the system row (it lives outside the extension's window), so the rule trusts the
/// flag only where the row is known to exist: tall, phone-shaped screens (every Face ID iPhone is ≈ 19.5 : 9, long ÷
/// short ≥ 2.16). Every other shape (iPhone Duo ≈ 1.45, iPad ≈ 1.33–1.43, home-button iPhones ≈ 1.78, which report
/// true anyway) shows our globe. An unknown screen (zero size) shows it too: a second globe is a cosmetic defect, a
/// missing one is a rejection.
enum KeyboardGlobeRule {
    /// Long side ÷ short side from which iOS draws the system switch row (Face ID iPhones: ≥ 2.16).
    static let systemRowMinAspect: CGFloat = 2.0

    /// True when the screen is shaped like a Face ID iPhone, where the system draws its own globe row.
    static func systemDrawsSwitchRow(screen: CGSize) -> Bool {
        let long = max(screen.width, screen.height)
        let short = min(screen.width, screen.height)
        guard short > 0 else { return false }
        return long / short >= systemRowMinAspect
    }

    /// Our globe is shown when iOS asks for it, or when the system draws none of its own.
    static func showsGlobe(needsInputModeSwitchKey: Bool, screen: CGSize) -> Bool {
        needsInputModeSwitchKey || !systemDrawsSwitchRow(screen: screen)
    }
}
