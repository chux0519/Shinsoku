import XCTest

/// Tier-B scene for the keyboard's profile switch (docs/iterations/profile-01, P3 scene).
///
/// Run by the coordinator only: `SCENE_TEST=KeyboardSceneTests/ProfileKeyboardSceneTests tool/ios_keyboard_scene.sh
/// <UDID> <out-dir>`. Every step attaches `PHASE-xx-<name>`; a failed wait attaches `FAIL-<step>` (screenshot +
/// element trees). Helpers live in `SceneSupport.swift`.
///
/// Checks PR1 (Record uses the shown profile), PR2 (strict precedence: manual > automation > field rule >
/// default) and PR4 (read-only without Full Access) of `docs/design/state_invariants.md`.
///
/// Profiles: the app's built-in list (`defaultVoiceProfiles`): Dictation (`dictation`, the default), Chat, Review,
/// and a translation profile whose name depends on the region defaults ("ZH -> EN", "Translate -> EN", …), so the
/// scene only names the three it uses. A simulator whose profiles were edited in the app fails at the first name
/// check.
///
/// Seed (Runner Debug launch argument `-ShinsokuSceneResetSelection`, `AppDelegate.applySceneProfileArguments`):
/// the selection is removed, so Dart's launch sync publishes the list and writes the default selection.
/// Field rule `Search → Review` is set through the app's UI (`shinsoku://settings/field-rules` opens Settings ›
/// Profiles › Field rules; scrolling Settings left Flutter's element tree stale): Dart owns the
/// rules and mirrors its own copy to `fieldRules.v1` on every launch, so a native seed would be overwritten.
/// A teardown block sets it back to None, also after a failure.
///
/// The keyboard's profile control is a button labelled "Profile" (id `kb.profile`) whose accessibility value is the
/// profile name (`"<name>, read only"` without Full Access). kb-inline-01 K5b: a tap or a long-press opens the profile
/// tray over the key rows (tap-to-cycle and the menu are gone); its cells are buttons labelled with the profile name
/// (ids `kb.tray.<profile id>`, the current one selected), ✕ is `kb.tray.close`.
///
/// Record (PR1) goes to the app: the seed turns "Record inside the keyboard" off (`-ShinsokuSceneRecordInKeyboard
/// NO`), so the Record key says "Open Shinsoku" and opens `<scheme>://dictation?profile=…`; the teardown resets it.
final class ProfileKeyboardSceneTests: SceneTestCase {
    private enum Profile {
        /// The built-ins the scene picks (the fourth one's name varies with the region defaults).
        static let used = ["Dictation", "Chat", "Review"]
        static let defaultName = "Dictation"
        static let chat = "Chat"
        static let review = "Review"
    }

    /// pricing-01: field rules and Shortcuts switching are Shinsoku Pro; the Debug fixture makes the mirror owned.
    private static let seedArguments = ["-ShinsokuSceneResetSelection", "YES", "-ShinsokuSceneProFixture", "owned",
                                        "-ShinsokuSceneRecordInKeyboard", "NO", "-ShinsokuSceneKeyboardFake", "off"]
    private static let searchKind = "Search"
    private static let fieldRulesURL = appURL("settings/field-rules")
    private static let noRule = "None"
    private static let lockedStatus = "Turn on Full Access to switch profiles"
    private static let cancel = ["Cancel", "取消"]

    func testProfileKeyboardScene() throws {
        // 0. Keyboard added, Full Access on (idempotent).
        ensureKeyboardAdded()
        setFullAccess(true)
        shot("full-access-on")

        // 1. Seed: profiles published, selection reset to default; field rule Search → Review set in the app.
        launchSeededRunner("seed", searchRule: Profile.review)
        addTeardownBlock { [unowned self] in
            self.launchRunner(["-ShinsokuSceneProFixture", "owned", "-ShinsokuSceneRecordInKeyboard", "reset"],
                              shotName: "runner-rule-reset")
            self.setSearchRule(Self.noRule, step: "field-rules-reset")
            self.runner.terminate()
        }

        // 2. Textarea (kind other): no rule applies → the default profile.
        focusFieldWithShinsoku()
        expectProfile(Profile.defaultName, step: "textarea-default")
        shot("textarea-default")

        // 3. Tap opens the tray (all profiles, the shown one selected); a pick is a manual pick. Long-press opens the
        //    same tray; ✕ closes it without a change. Ends on Chat.
        tap(profileButton(), "profile-tap")
        expectTray(selected: Profile.defaultName, step: "tray-open")
        shot("tray-open")
        tap(trayCell(Profile.chat), "tray-pick-chat")
        expectTrayClosed(step: "tray-closed-after-pick")
        expectProfile(Profile.chat, step: "tray-chat")
        shot("tray-chat")
        profileButton().press(forDuration: 1.0)
        expectTray(selected: Profile.chat, step: "tray-long-press")
        tap(trayCell(Profile.review), "tray-pick-review")
        expectProfile(Profile.review, step: "tray-review")
        shot("tray-review")
        tap(profileButton(), "profile-tap-close")
        expectTray(selected: Profile.review, step: "tray-open-again")
        tap(kb("kb.tray.close"), "tray-close")
        expectTrayClosed(step: "tray-closed")
        expectProfile(Profile.review, step: "tray-close-keeps-review")
        tap(profileButton(), "profile-tap-chat")
        expectTray(selected: Profile.review, step: "tray-open-chat")
        tap(trayCell(Profile.chat), "tray-pick-chat-2")
        expectProfile(Profile.chat, step: "picked-chat")
        shot("picked-chat")

        // 4. Record (kill switch off: "Open Shinsoku") → <scheme>://dictation?profile=chat → the app records with
        //    Chat (PR1).
        expectRecordKey("Open Shinsoku", step: "record-key-opens-app")
        tap(recordKey(), "keyboard-record")
        acceptOpenConfirmation(step: "keyboard-record")
        expectDictationStarted(runner, step: "keyboard-record")
        let chatSelected = runner.descendants(matching: .any).matching(NSPredicate(
            format: "label BEGINSWITH %@ AND selected == YES", Profile.chat
        )).firstMatch
        require(chatSelected, "record-shows-chat", timeout: 5)
        shot("record-chat")
        runner.terminate()

        // 5. Selection back to default; Safari's address bar (kind search) → the field rule: Review.
        launchSeededRunner("reset")
        focusAddressBarWithShinsoku(step: "address-bar-rule")
        expectProfile(Profile.review, step: "address-bar-rule")
        shot("address-bar-rule-review")

        // 6. "Set Shinsoku Profile: Chat" (automation) → the address bar shows Chat, not Review (PR2).
        runAppShortcut(Self.setTitles, step: "set-chat", pick: Profile.chat)
        expectDialog("Shinsoku profile: \(Profile.chat)", step: "set-chat")
        shortcuts.terminate()
        focusAddressBarWithShinsoku(step: "address-bar-automation")
        expectProfile(Profile.chat, step: "address-bar-automation")
        shot("address-bar-automation-chat")
        leaveAddressBar()

        // 7. Full Access off → last shown name, read-only with the lock; tap explains why (PR4).
        setFullAccess(false)
        shot("full-access-off")
        focusFieldWithShinsoku()
        expectProfile("\(Profile.chat), read only", step: "read-only-chat")
        shot("read-only-chat")
        tap(profileButton(), "read-only-tap")
        require(statusText(Self.lockedStatus), "read-only-status", timeout: 5)
        expectTrayClosed(step: "read-only-no-tray")
        shot("read-only-explained")
        profileButton().press(forDuration: 1.0)
        expectTrayClosed(step: "read-only-long-press-no-tray")
        setFullAccess(true)
        shot("full-access-restored")

        // 8. Leave the system keyboard selected for the next scene.
        restoreSystemKeyboard()
    }

    // MARK: Steps

    /// Launches Shinsoku with the seed arguments and waits for the Record tab (Dart's launch sync has run by
    /// then: the profile list is published, the default selection and the field rules written). With
    /// `searchRule`, sets Search → that profile in Settings › Profiles › Field rules before leaving.
    private func launchSeededRunner(_ name: String, searchRule: String? = nil) {
        launchRunner(Self.seedArguments, shotName: "runner-\(name)")
        require(runner.descendants(matching: .any).matching(labelContainsAny: Self.recordTab).firstMatch,
                "runner-\(name)-ready", timeout: 15)
        if let searchRule {
            setSearchRule(searchRule, step: "field-rules-\(name)")
        }
        runner.terminate()
    }

    /// In the running app: opens `shinsoku://settings/field-rules` (the app selects the Settings tab and pushes
    /// Field rules; no scrolling, Search is the first row), sets Search → `profile` (a profile name or None),
    /// checks the row shows it, attaches `PHASE-xx-<step>` of the Field rules page, then goes back. Saving the
    /// pick mirrors the rules to `fieldRules.v1` (the keyboard reads it on its next appearance).
    private func setSearchRule(_ profile: String, step: String) {
        openDeepLink(Self.fieldRulesURL, step: "\(step)-link")
        let search = searchRow()
        waitHittable(search, "\(step)-search-row")
        if !search.label.contains(profile) {
            search.tap()
            let option = runner.buttons.matching(NSPredicate(format: "label == %@ OR label BEGINSWITH %@",
                                                             profile, "\(profile)\n")).firstMatch
            waitHittable(option, "\(step)-option-\(profile)")
            option.tap()
        }
        let picked = runner.buttons.matching(NSPredicate(
            format: "label BEGINSWITH %@ AND label CONTAINS %@", Self.searchKind, profile
        )).firstMatch
        require(picked, "\(step)-shows-\(profile)", timeout: 5)
        print("SCENE \(step): Search -> \(profile) (\(picked.label.replacingOccurrences(of: "\n", with: " | ")))")
        shot(step)
        let back = runner.buttons.matching(labelEquals: ["Back"]).firstMatch
        if back.exists { back.tap() }
    }

    /// The Field rules page's Search row (`"Search\n<profile>"`); not the Settings row whose subtitle starts
    /// "Search, web address, …".
    private func searchRow() -> XCUIElement {
        runner.buttons.matching(NSPredicate(
            format: "label == %@ OR label BEGINSWITH %@", Self.searchKind, "\(Self.searchKind)\n"
        )).firstMatch
    }

    /// Waits (up to `timeout`) until a Flutter element has a real frame and is hittable (after a push or a
    /// sheet animation the tree lags the screen).
    private func waitHittable(_ element: XCUIElement, _ step: String, timeout: TimeInterval = 10) {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline, !(element.exists && !element.frame.isEmpty && element.isHittable) {
            Thread.sleep(forTimeInterval: 0.3)
        }
        check(element.exists && !element.frame.isEmpty && element.isHittable, step, "\(step): not hittable")
    }

    /// Safari's address bar focused (keyboard type `.webSearch` → field kind search) with Shinsoku up.
    /// iOS 27: while the page's textarea has focus the bar is a minimized, unlabelled capsule; end the page edit
    /// (form toolbar Done), then tap the bar (capsule → expanded → editing may take two taps) until an address
    /// text field has keyboard focus.
    private func focusAddressBarWithShinsoku(step: String) {
        if safari.state == .notRunning {
            safari.launch()
        } else {
            safari.activate()
        }
        var input = focusedAddressInput()
        if input == nil {
            let done = safari.buttons.matching(labelEquals: L.done).firstMatch
            if done.waitForExistence(timeout: 2), field().exists, hasKeyboardFocus(field()) {
                done.tap()
            }
        }
        for _ in 0..<4 where input == nil {
            let bar = safariAddressBar()
            if bar.waitForExistence(timeout: 3) {
                bar.tap()
            } else {
                // Bars can stay hidden after a scroll: a small drag down brings them back.
                safari.swipeDown()
            }
            Thread.sleep(forTimeInterval: 1)
            input = focusedAddressInput()
        }
        guard let input else {
            check(false, "\(step)-address-field", "\(step): no focused address field")
            return
        }
        print("SCENE \(step): address field '\(input.label)' focused")
        switchToShinsoku(retapping: input, step: "\(step)-shinsoku-keyboard")
    }

    /// The address bar's text field (or search field) when it has keyboard focus.
    private func focusedAddressInput() -> XCUIElement? {
        for query in [safari.textFields, safari.searchFields] {
            let focused = query.matching(NSPredicate(format: "hasKeyboardFocus == YES")).firstMatch
            if focused.exists { return focused }
        }
        return nil
    }

    private func hasKeyboardFocus(_ element: XCUIElement) -> Bool {
        (element.value(forKey: "hasKeyboardFocus") as? Bool) ?? false
    }

    /// Ends address-bar editing (Cancel), so the page's textarea is reachable again.
    private func leaveAddressBar() {
        let cancel = safari.buttons.matching(labelEquals: Self.cancel).firstMatch
        if cancel.waitForExistence(timeout: 2) {
            cancel.tap()
        }
    }

    // MARK: Elements

    private func profileButton() -> XCUIElement {
        safari.buttons.matching(NSPredicate(
            format: "identifier == 'kb.profile' OR label IN %@", Self.variants("Profile")
        )).firstMatch
    }

    /// A tray cell by profile name (ids are `kb.tray.<profile id>`; the name is the label).
    private func trayCell(_ name: String) -> XCUIElement {
        safari.descendants(matching: .any).matching(NSPredicate(
            format: "identifier BEGINSWITH 'kb.tray.' AND label == %@", name
        )).firstMatch
    }

    /// The tray is open with the profiles the scene uses, every cell named, and exactly `selected` selected.
    private func expectTray(selected: String, step: String) {
        require(kb("kb.tray.close"), "\(step)-tray", timeout: 5)
        let cells = safari.descendants(matching: .any).matching(NSPredicate(
            format: "identifier BEGINSWITH 'kb.tray.' AND NOT identifier IN {'kb.tray.close', 'kb.tray.all'}"
        )).allElementsBoundByIndex
        let names = cells.map(\.label)
        let picked = cells.filter(\.isSelected).map(\.label)
        print("SCENE \(step): tray \(names), selected \(picked)")
        let missing = Profile.used.filter { !names.contains($0) }
        check(missing.isEmpty, "\(step)-cells", "\(step): tray \(names) misses \(missing)")
        check(!names.contains(""), "\(step)-names", "\(step): a tray cell has no name: \(names)")
        check(picked == [selected], "\(step)-selected", "\(step): selected \(picked), expected [\(selected)]")
    }

    private func expectTrayClosed(step: String) {
        let closed = waitUntil(timeout: 3) { !self.kb("kb.tray.close").exists }
        check(closed, step, "\(step): the profile tray should be closed")
    }

    private func expectProfile(_ value: String, step: String) {
        let shown = safari.buttons.matching(NSPredicate(
            format: "label IN %@ AND value IN %@", Self.variants("Profile"), Self.variants(value)
        )).firstMatch
        if !shown.waitForExistence(timeout: 5) {
            let actual = profileButton().exists ? (profileButton().value as? String ?? "nil") : "no profile button"
            check(false, step, "\(step): keyboard should show '\(value)', shows '\(actual)'")
        }
        print("SCENE \(step): profile \(value)")
    }
}
