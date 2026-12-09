import XCTest

/// Tier-B scene for the Shinsoku keyboard extension (docs/iterations/ios-ui-01, U2).
///
/// Run by the coordinator only, through `tool/ios_keyboard_scene.sh <UDID> <out-dir>`, once per appearance.
/// Every step attaches a screenshot named `PHASE-xx-<name>`; the script exports them as PNGs. Helpers live in
/// `SceneSupport.swift`.
/// The scene is idempotent: the keyboard may already be added and Full Access may already be on.
/// Keys are found by their accessibility ids (`kb.*`, SceneSupport `kb` / `recordKey`); labels follow the state.
///
/// Language: the shared simulators run in Chinese and must not be changed. Settings and Safari are launched with
/// `-AppleLanguages (en) -AppleLocale en_US`; every system label is still matched in English and Chinese in case
/// an app ignores that. On a failed wait the scene attaches `FAIL-<step>` before asserting.
///
/// Text field host: a Safari `data:` page with a textarea. The app has no free text field that is reachable
/// without recording a draft or editing persisted provider settings.
final class KeyboardSceneTests: SceneTestCase {
    private static let latestText = "Scene text 1"
    private static let dictationURL = appURL("dictation")

    private var pasteBannerSeen: [String] = []

    func testKeyboardScene() throws {
        // 1. Add the keyboard (skipped when it is already in the list).
        ensureKeyboardAdded()
        shot("keyboard-added")

        // 2. Full Access OFF.
        setFullAccess(false)
        shot("full-access-off")

        // 3. Field + Shinsoku keyboard, no Full Access: Record opens the app ("Open Shinsoku · Full Access is off",
        //    K5b #58), the status says why Insert cannot work.
        focusFieldWithShinsoku()
        require(key("Insert latest text"), "insert-key-no-full-access", timeout: 3)
        expectRecordKey("Open Shinsoku", step: "record-key-no-full-access")
        require(statusText("Turn on Full Access to insert"), "status-needs-full-access", timeout: 5)
        checkPasteBanner("no-full-access")
        shot("no-full-access")

        // 4. Edit keys: Return, Space, Delete tap, 2 s Delete hold.
        tap(kb("kb.return"), "return-key")
        tap(kb("kb.space"), "space-key")
        tap(kb("kb.delete"), "delete-key")
        shot("edit-keys")
        kb("kb.delete").press(forDuration: 2.0)
        shot("delete-hold")
        check(fieldValue().isEmpty, "delete-hold-field-empty", "Delete hold should clear the field: '\(fieldValue())'")

        // 5. Full Access ON, App Group empty → "Ready", Insert says "Nothing yet". The idle status names what the
        //    next Record tap needs; a simulator has no provider key, so the Debug scene fake stands in for one
        //    (K7s; `-ShinsokuSceneKeyboardFake on`). Kill switch back to its default (on).
        setFullAccess(true)
        shot("full-access-on")
        launchRunner(["-ShinsokuSceneResetLatest", "YES", "-ShinsokuSceneKeyboardFake", "on",
                      "-ShinsokuSceneRecordInKeyboard", "reset"])
        focusFieldWithShinsoku()
        checkPasteBanner("no-latest")
        expectRecordKey("Record", step: "record-key-ready")
        require(statusText("Ready"), "status-ready", timeout: 5)
        shot("no-latest")
        tap(kb("kb.insert"), "insert-key-empty")
        require(statusText("Nothing yet — tap Record"), "status-nothing-yet", timeout: 5)
        shot("nothing-yet")

        // 6. The app publishes through the real path (Debug launch argument) → Insert.
        launchRunner(["-ShinsokuSceneSeedLatest", Self.latestText])
        focusFieldWithShinsoku()
        checkPasteBanner("latest-ready")
        require(statusText("Latest text ready"), "status-latest-ready", timeout: 5)
        shot("latest-ready")
        tap(kb("kb.insert"), "insert-key")
        require(statusText("Inserted"), "status-inserted", timeout: 5)
        shot("inserted")
        check(fieldValue().contains(Self.latestText), "field-contains-latest", "field: \(fieldValue())")

        // 7. Nothing new: Insert re-inserts the latest (the Insert key's path has no Undo; KB7 is the dictation's).
        tap(kb("kb.insert"), "insert-key-again")
        require(statusText("Inserted again"), "status-inserted-again", timeout: 5)
        shot("inserted-again")

        // 7b. Without the fake, the simulator's real state: no provider key → the status asks for one and Record opens
        //     the app ("Open Shinsoku · to add a key", K5b #58). A simulator with a dev key saved fails here.
        launchRunner(["-ShinsokuSceneKeyboardFake", "off"])
        focusFieldWithShinsoku()
        expectRecordKey("Open Shinsoku", step: "record-key-no-key")
        let caption = (recordKey().value as? String) ?? ""
        check(Self.variants("to add a key").contains(caption), "record-key-no-key-caption",
              "caption should be 'to add a key': '\(caption)' (status '\(statusLine())')")
        require(statusText("Add a recognition key in Shinsoku"), "status-needs-key", timeout: 5)
        shot("no-key")

        // 8. Deep link shinsoku://dictation, cold (Runner not running) and warm (Runner in the background).
        runner.terminate()
        openDeepLink(Self.dictationURL, step: "deeplink-cold")
        expectDictationStarted(runner, step: "deeplink-cold")
        shot("deeplink-cold")

        runner.launch()  // fresh and idle, so a status change below can only come from the link
        check(runner.wait(for: .runningForeground, timeout: 20), "deeplink-warm-launch", "Shinsoku did not launch")
        require(runner.descendants(matching: .any).matching(labelContainsAny: Self.idleStatus).firstMatch,
                "deeplink-warm-idle", timeout: 15)
        XCUIDevice.shared.press(.home)
        // Home Screen in front counts (the runner's reported state can lag behind); else wait up to 5 s for
        // Runner to report background or suspended.
        let runner = self.runner
        let inBackground = NSPredicate { _, _ in
            [.runningBackground, .runningBackgroundSuspended].contains(runner.state)
        }
        let homeInFront = springboard.wait(for: .runningForeground, timeout: 5)
        let reportedBackground = homeInFront || XCTWaiter().wait(
            for: [XCTNSPredicateExpectation(predicate: inBackground, object: nil)], timeout: 5
        ) == .completed
        print("SCENE deeplink-warm: home in front=\(homeInFront) runner state=\(runner.state.rawValue)")
        check(reportedBackground, "deeplink-warm-background", "Shinsoku did not go to the background")
        openDeepLink(Self.dictationURL, step: "deeplink-warm")
        expectDictationStarted(runner, step: "deeplink-warm")
        shot("deeplink-warm")
        runner.terminate()

        // 9. Leave the system keyboard selected, so the next scene (ProfileIntentSceneTests) can type.
        restoreSystemKeyboard()

        let summary = pasteBannerSeen.isEmpty ? "none" : pasteBannerSeen.joined(separator: ", ")
        print("SCENE paste-banner phases: \(summary)")
        XCTContext.runActivity(named: "paste banner phases: \(summary)") { _ in }
    }

    // MARK: Paste banner

    /// Records (screenshot + log) any paste prompt or "pasted from" banner; does not fail the scene.
    private func checkPasteBanner(_ where_: String) {
        let prompt = NSCompoundPredicate(orPredicateWithSubpredicates: L.pastePrompt.map {
            NSPredicate(format: "label CONTAINS[c] %@", $0)
        })
        let candidates = [
            safari.alerts.firstMatch,
            springboard.alerts.firstMatch,
            safari.buttons.matching(prompt).firstMatch,
            springboard.descendants(matching: .any).matching(prompt).firstMatch,
            safari.staticTexts.matching(prompt).firstMatch,
        ]
        _ = candidates[0].waitForExistence(timeout: 1.5)
        guard let hit = candidates.first(where: { $0.exists }) else {
            print("SCENE paste-banner \(where_): none")
            return
        }
        print("SCENE paste-banner \(where_): \(hit.label)")
        pasteBannerSeen.append(where_)
        shot("paste-banner-\(where_)")
        let deny = safari.alerts.buttons.matching(labelBeginsWith: L.deny).firstMatch
        if deny.exists { deny.tap() }
    }
}

/// Tier-B scene for recording inside the keyboard (kb-inline-01 K5a/K5b, K7s).
///
/// Run by the coordinator only: `SCENE_TEST=KeyboardSceneTests/InlineDictationSceneTests tool/ios_keyboard_scene.sh
/// <UDID> <out-dir>`. Lives in this file so the test target needs no new project entry.
///
/// No microphone, no provider key: the Runner (Debug) is launched with `-ShinsokuSceneKeyboardFake on`, so the
/// Debug keyboard (`SHINSOKU_SCENE_HOOKS`, KeyboardDictationController.swift `KeyboardSceneFake`) records silence and
/// "hears" fixed words; its polish returns a fixed text. Everything else is the real keyboard: the session (KB1–KB5),
/// the insert rules (KB7: Undo, What I said, Insert puts it back), the kill switch.
///
/// Checks: Record → live pane (words, Stop) → Stop → polished text + the profile's suffix inserted, Insert key is
/// Undo, chip "What I said" → the spoken words replace it → Undo removes it → Insert puts it back; Cancel while
/// listening inserts nothing; kill switch off → the Record key says "Open Shinsoku" and a tap opens this build's app
/// (the dev URL scheme) on Record.
final class InlineDictationSceneTests: SceneTestCase {
    /// Same strings as `KeyboardSceneFake` (keyboard).
    private enum Fake {
        static let spoken = "Scene words from the keyboard"
        static let polished = "Scene text, polished."
    }

    /// Dictation (the default profile after the selection reset): auto insert, suffix a space.
    private static let suffix = " "

    func testInlineDictationScene() throws {
        // 0. Keyboard added, Full Access on; the fake on, the kill switch at its default (on), default profile.
        ensureKeyboardAdded()
        setFullAccess(true)
        shot("full-access-on")
        addTeardownBlock { [unowned self] in
            self.launchRunner(["-ShinsokuSceneKeyboardFake", "off", "-ShinsokuSceneRecordInKeyboard", "reset"],
                              shotName: "runner-reset")
            self.runner.terminate()
            self.restoreSystemKeyboard()
        }
        launchRunner(["-ShinsokuSceneKeyboardFake", "on", "-ShinsokuSceneRecordInKeyboard", "reset",
                      "-ShinsokuSceneResetSelection", "YES", "-ShinsokuSceneResetLatest", "YES"],
                     shotName: "runner-fake-on")
        focusFieldWithShinsoku()
        kb("kb.delete").press(forDuration: 2.0)
        expectRecordKey("Record", step: "record-key-here")
        require(statusText("Ready"), "idle-ready", timeout: 5)
        shot("idle")

        // 1. Record → the live pane with the words, Stop and Cancel (the Record/Insert row is replaced).
        tap(recordKey(), "record-tap")
        require(kb("kb.pane"), "live-pane", timeout: 5)
        require(kb("kb.stop"), "stop-key", timeout: 3)
        require(kb("kb.cancel"), "cancel-key", timeout: 3)
        waitStatus(prefixes: ["Listening", "聆听中"], step: "status-listening")
        waitValue(kb("kb.pane"), containing: Fake.spoken, step: "pane-words", timeout: 5)
        shot("listening")

        // 2. Stop → polished text + suffix inserted; Insert is Undo; chip "What I said".
        tap(kb("kb.stop"), "stop-tap")
        waitField(containing: Fake.polished + Self.suffix, step: "inserted-polished", timeout: 8)
        require(statusText("Inserted"), "status-inserted", timeout: 5)
        expectLabel(kb("kb.insert"), "Undo", step: "insert-is-undo")
        expectLabel(kb("kb.chip"), "What I said", step: "chip-what-i-said")
        check(!kb("kb.pane").isHittable, "pane-closed", "the live pane should be gone after the insert")
        shot("inserted")

        // 3. What I said → the spoken words replace the polished text (KB7 swap).
        tap(kb("kb.chip"), "what-i-said-tap")
        waitField(containing: Fake.spoken + Self.suffix, step: "swapped-spoken", timeout: 5)
        check(!fieldValue().contains(Fake.polished), "polished-replaced", "field: '\(fieldValue())'")
        require(statusText("As said"), "status-as-said", timeout: 5)
        shot("as-said")

        // 4. Undo → removed; Insert puts the same dictation back (with Undo again).
        tap(kb("kb.insert"), "undo-tap")
        check(waitUntil(timeout: 5) { !self.fieldValue().contains(Fake.spoken) }, "undone",
              "Undo should remove the words: '\(fieldValue())'")
        require(statusText("Removed — Insert puts it back"), "status-removed", timeout: 5)
        shot("undone")
        tap(kb("kb.insert"), "reinsert-tap")
        waitField(containing: Fake.spoken, step: "reinserted", timeout: 5)
        require(statusText("Inserted"), "status-reinserted", timeout: 5)
        expectLabel(kb("kb.insert"), "Undo", step: "reinsert-undo")
        shot("reinserted")

        // 5. Cancel while listening: nothing is inserted; the words stay for the Insert key.
        let before = fieldValue()
        tap(recordKey(), "record-tap-2")
        waitValue(kb("kb.pane"), containing: Fake.spoken, step: "pane-words-2", timeout: 6)
        tap(kb("kb.cancel"), "cancel-tap")
        require(statusText("Cancelled — Insert puts it back"), "status-cancelled", timeout: 5)
        Thread.sleep(forTimeInterval: 1)
        check(fieldValue() == before, "cancel-inserts-nothing", "field changed: '\(before)' → '\(fieldValue())'")
        shot("cancelled")

        // 6. Kill switch off → "Open Shinsoku · records there"; a tap opens this build's app (dev scheme) on Record.
        launchRunner(["-ShinsokuSceneRecordInKeyboard", "NO"], shotName: "runner-kill-switch-off")
        runner.terminate()
        focusFieldWithShinsoku()
        expectRecordKey("Open Shinsoku", step: "record-key-kill-switch")
        let caption = (recordKey().value as? String) ?? ""
        check(Self.variants("records there").contains(caption), "record-key-caption",
              "caption should be 'records there': '\(caption)'")
        shot("kill-switch-off")
        tap(recordKey(), "record-opens-app")
        acceptOpenConfirmation(step: "record-opens-app")
        expectDictationStarted(runner, step: "record-opens-app")
        shot("app-recording")
        runner.terminate()
    }

    // MARK: Helpers

    private func waitStatus(prefixes: [String], step: String) {
        let ok = waitUntil(timeout: 5) { prefixes.contains { self.statusLine().hasPrefix($0) } }
        check(ok, step, "\(step): status '\(statusLine())' should start with \(prefixes)")
    }

    private func waitValue(_ element: XCUIElement, containing part: String, step: String, timeout: TimeInterval) {
        let ok = waitUntil(timeout: timeout) { ((element.value as? String) ?? "").contains(part) }
        check(ok, step, "\(step): '\(part)' not in '\(element.exists ? (element.value as? String) ?? "nil" : "no element")'")
    }

    private func waitField(containing part: String, step: String, timeout: TimeInterval) {
        let ok = waitUntil(timeout: timeout) { self.fieldValue().contains(part) }
        check(ok, step, "\(step): '\(part)' not in field '\(fieldValue())' (status '\(statusLine())')")
        print("SCENE \(step): field '\(fieldValue())'")
    }

    private func expectLabel(_ element: XCUIElement, _ english: String, step: String) {
        let ok = waitUntil(timeout: 5) { element.exists && Self.variants(english).contains(element.label) }
        check(ok, step, "\(step): should say '\(english)', says '\(element.exists ? element.label : "nothing")'")
    }
}

/// Tier-B scene for a retired post-processing model (polish-01 P4, invariant KB8).
///
/// Run by the coordinator only: `SCENE_TEST=KeyboardSceneTests/PolishModelSceneTests tool/ios_keyboard_scene.sh
/// <UDID> <out-dir>`. Lives in this file so the test target needs no new project entry.
///
/// The Runner (Debug) is launched with `-ShinsokuSceneKeyboardFake on`, `-ShinsokuSceneKeyboardFakePolish
/// model_unavailable` and `-ShinsokuScenePolishModel example-retired-model`: the Debug keyboard's fake polish fails
/// as a retired model and writes the flag with the keyboard's real `KeychainKeys.writeModelUnavailable` (shared
/// keychain group; the build must carry a team-prefixed group, else the write is refused and the Settings step
/// fails — see the keyboard log line "scene fake polish: … flag written=").
///
/// Checks: Record → Stop → the spoken words are inserted as said (no polished text) and the status says "Model
/// unavailable — change it in Shinsoku" (PHASE) → the app via `<scheme>://settings/post-processing` shows the
/// warning for example-retired-model on the post-processing card (PHASE) → Browse opens the model sheet (PHASE;
/// any end state: list, key rejected or network error).
final class PolishModelSceneTests: SceneTestCase {
    private enum Fake {
        static let spoken = "Scene words from the keyboard"
        static let polished = "Scene text, polished."
        static let model = "example-retired-model"
    }

    func testRetiredModelScene() throws {
        ensureKeyboardAdded()
        setFullAccess(true)
        shot("full-access-on")
        addTeardownBlock { [unowned self] in
            self.launchRunner(["-ShinsokuSceneKeyboardFake", "off", "-ShinsokuSceneKeyboardFakePolish", "reset",
                               "-ShinsokuScenePolishModel", "reset", "-ShinsokuSceneRecordInKeyboard", "reset"],
                              shotName: "runner-reset")
            self.runner.terminate()
            self.restoreSystemKeyboard()
        }
        launchRunner(["-ShinsokuSceneKeyboardFake", "on", "-ShinsokuSceneKeyboardFakePolish", "model_unavailable",
                      "-ShinsokuScenePolishModel", Fake.model, "-ShinsokuSceneRecordInKeyboard", "reset",
                      "-ShinsokuSceneResetSelection", "YES", "-ShinsokuSceneResetLatest", "YES"],
                     shotName: "runner-retired-model")
        runner.terminate()

        // 1. Dictate in Safari: the polish fails as a retired model → the words as said + the status.
        focusFieldWithShinsoku()
        kb("kb.delete").press(forDuration: 2.0)
        expectRecordKey("Record", step: "record-key-here")
        tap(recordKey(), "record-tap")
        require(kb("kb.stop"), "stop-key", timeout: 5)
        let heard = waitUntil(timeout: 5) { ((self.kb("kb.pane").value as? String) ?? "").contains(Fake.spoken) }
        check(heard, "pane-words", "pane: '\(kb("kb.pane").exists ? (kb("kb.pane").value as? String) ?? "nil" : "no pane")'")
        tap(kb("kb.stop"), "stop-tap")
        let inserted = waitUntil(timeout: 8) { self.fieldValue().contains(Fake.spoken) }
        check(inserted, "inserted-as-said", "field '\(fieldValue())' (status '\(statusLine())')")
        check(!fieldValue().contains(Fake.polished), "not-polished", "field '\(fieldValue())'")
        require(statusText("Model unavailable · change in Shinsoku"), "status-model-unavailable", timeout: 5)
        // polish-01 fix: a removed model cannot be retried — no Retry chip, which would hide the status text.
        let chip = kb("kb.chip")
        check(!chip.exists, "no-retry-chip", "chip '\(chip.exists ? chip.label : "gone")'")
        print("SCENE inserted: field '\(fieldValue())' status '\(statusLine())'")
        shot("keyboard-model-unavailable")

        // 2. The app (English UI) at Settings › Post-processing: the warning names the retired model.
        launchRunner([], shotName: "runner-relaunched")
        openDeepLink(Self.appURL("settings/post-processing"), step: "settings-link")
        check(runner.wait(for: .runningForeground, timeout: 15), "settings-link-foreground", "Shinsoku not in front")
        let warning = runner.descendants(matching: .any).matching(NSPredicate(
            format: "elementType != %lu AND label CONTAINS %@ AND label CONTAINS[c] 'unavailable'",
            XCUIElement.ElementType.textField.rawValue, Fake.model
        )).firstMatch
        require(warning, "settings-warning", timeout: 10)
        print("SCENE settings warning: '\(warning.label)'")
        shot("settings-model-warning")

        // 3. Browse → the model sheet opens and settles (list, or an error state without a key / network).
        let browse = runner.buttons.matching(labelEquals: ["Browse models"]).firstMatch
        tap(browse, "browse-tap")
        let title = runner.descendants(matching: .any).matching(labelEquals: ["Models"]).firstMatch
        require(title, "browse-sheet", timeout: 5)
        let loading = runner.descendants(matching: .any).matching(labelEquals: ["Loading models…"]).firstMatch
        _ = waitUntil(timeout: 15) { !loading.exists }
        shot("browse-sheet")
        runner.terminate()
    }
}


/// Tier-B scene for Chinese output (zh-hant-01 Z5, state invariants Z1–Z3).
///
/// Run by the coordinator only: `SCENE_TEST=KeyboardSceneTests/ChineseOutputSceneTests tool/ios_keyboard_scene.sh
/// <UDID> <out-dir>`. Lives in this file so the test target needs no new project entry.
///
/// No microphone, no key. Step 1 picks Traditional (Taiwan) through the app's Settings UI, without Save (zh-hant-02:
/// the row stores on pick). Debug-only hooks (R10): `-ShinsokuSceneChineseOutput tw|hk|reset` writes the setting as
/// the row would (shared keychain) for the later steps and the reset; `-ShinsokuSceneKeyboardFake on` +
/// `-ShinsokuSceneKeyboardFakeScript zh` make the Debug keyboard "hear" Simplified words (软件 / 视频 / 头发, one event
/// every 0.8 s, the last sentence at Stop) through the real `ZhScriptBackend`, with a polish that returns its input;
/// the app replays `bailian_zh_scene` (`-ShinsokuSceneLiveFixture`). All strings below are
/// `mobile/test/fixtures/zh_hant/scene.json` (`tool/gen_zh_hant.py`; `live_fixture_test.dart` and
/// `zh_script_converter_test.dart` check them against this file).
///
/// Checks: keyboard, Taiwan: the live pane shows the finished clause converted (PHASE), then the open sentence
/// converted as pending (PHASE), never a Simplified character; Stop → the Taiwan text + the suffix is inserted
/// (PHASE). Keyboard, Hong Kong, once: the converted clause live, then the Hong Kong text inserted. App Record screen,
/// Taiwan: the converted clause live (PHASE), Stop → exactly the Taiwan text (PHASE).
final class ChineseOutputSceneTests: SceneTestCase {
    /// `scene.json` `targets.<t>.steps[2].shown_committed`, `steps[3]` (committed + pending) and `final`.
    private enum Taiwan {
        static let clause = "這個軟體可以剪影片。"
        static let pending = "這個軟體可以剪影片。我昨天去剪了頭髮，感覺"
        static let final = "這個軟體可以剪影片。我昨天去剪了頭髮，感覺很好。"
    }

    private enum HongKong {
        static let clause = "這個軟件可以剪視頻。"
        static let final = "這個軟件可以剪視頻。我昨天去剪了頭髮，感覺很好。"
    }

    /// Simplified-only characters of the spoken words: none may be shown or inserted.
    private static let simplified = Set("这软视频头发觉")
    /// Dictation (the default profile after the selection reset): suffix a space.
    private static let suffix = " "

    func testChineseOutputScene() throws {
        ensureKeyboardAdded()
        setFullAccess(true)
        shot("full-access-on")
        addTeardownBlock { [unowned self] in
            self.launchRunner(["-ShinsokuSceneKeyboardFake", "off", "-ShinsokuSceneKeyboardFakeScript", "reset",
                               "-ShinsokuSceneChineseOutput", "reset", "-ShinsokuSceneRecordInKeyboard", "reset"],
                              shotName: "runner-reset")
            self.runner.terminate()
            self.restoreSystemKeyboard()
        }

        // 1. Keyboard, Traditional (Taiwan), picked the way a user does (zh-hant-02): Settings › Chinese output →
        //    Traditional Chinese (Taiwan), then leave Settings without tapping Save. The launch starts from As
        //    recognized (`reset`), so only the pick can make the keyboard convert.
        launchRunner(["-ShinsokuSceneKeyboardFake", "on", "-ShinsokuSceneKeyboardFakeScript", "zh",
                      "-ShinsokuSceneChineseOutput", "reset", "-ShinsokuSceneRecordInKeyboard", "reset",
                      "-ShinsokuSceneResetSelection", "YES", "-ShinsokuSceneResetLatest", "YES"],
                     shotName: "runner-as-recognized")
        pickChineseOutput("tw", label: "Traditional Chinese (Taiwan)")
        runner.terminate()
        focusFieldWithShinsoku()
        kb("kb.delete").press(forDuration: 2.0)
        expectRecordKey("Record", step: "record-key-here")
        tap(recordKey(), "tw-record-tap")
        require(kb("kb.stop"), "tw-stop-key", timeout: 5)
        paneShows(Taiwan.clause, step: "tw-pane-clause")
        shot("kb-tw-live-clause")
        // While listening, the pane's VoiceOver value leaves out the unstable live tail (KeyboardLivePane.show),
        // so the open sentence is checked by eye on this PHASE; Stop below checks the exact converted text.
        Thread.sleep(forTimeInterval: 2.5) // fake events every 0.8 s: the open sentence is on screen by now
        shot("kb-tw-live-pending")
        tap(kb("kb.stop"), "tw-stop-tap")
        inserted(Taiwan.final, step: "tw-inserted")
        shot("kb-tw-inserted")

        // 2. Keyboard, Traditional (Hong Kong), once.
        launchRunner(["-ShinsokuSceneChineseOutput", "hk"], shotName: "runner-hong-kong")
        runner.terminate()
        focusFieldWithShinsoku()
        kb("kb.delete").press(forDuration: 2.0)
        expectRecordKey("Record", step: "hk-record-key")
        tap(recordKey(), "hk-record-tap")
        require(kb("kb.stop"), "hk-stop-key", timeout: 5)
        paneShows(HongKong.clause, step: "hk-pane-clause")
        shot("kb-hk-live-clause")
        tap(kb("kb.stop"), "hk-stop-tap")
        // The delete hold may leave the Taiwan text with the caret at the start (seen on iPhone 17), so the Hong
        // Kong text is checked as a whole run, not as the field's suffix.
        inserted(HongKong.final, step: "hk-inserted", anywhere: true)
        shot("kb-hk-inserted")

        // 3. The app's Record screen, Traditional (Taiwan): the streaming fixture through the real service.
        launchRunner(["-ShinsokuSceneLiveFixture", "bailian_zh_scene", "-ShinsokuSceneChineseOutput", "tw",
                      "-ShinsokuSceneResetSelection", "YES"], shotName: "runner-record-taiwan")
        require(runnerText("Ready to record"), "app-idle", timeout: 15)
        Thread.sleep(forTimeInterval: 1) // the stored settings are read at launch
        tap(runner.buttons.matching(labelEquals: ["Start recording"]).firstMatch, "app-record-start")
        let area = runner.descendants(matching: .any).matching(identifier: "transcript-area").firstMatch
        require(area, "transcript-area")
        areaShows(area, Taiwan.clause, step: "app-live-clause")
        shot("app-tw-live-clause")
        tap(runner.buttons.matching(labelEquals: ["Stop recording"]).firstMatch, "app-record-stop")
        require(runnerText("Recording transcribed"), "app-transcribed", timeout: 20)
        let final = areaShows(area, Taiwan.final, step: "app-final")
        check(final == Taiwan.final, "app-final-exact", "app text '\(final)'")
        shot("app-tw-done")
        runner.terminate()
    }

    // MARK: Helpers

    /// In the running app (English UI): Settings tab → the Chinese output row (on the first screen, no scrolling:
    /// M07) → the choice `chinese-output.<value>` → the row shows it. Leaves for Record without Save.
    private func pickChineseOutput(_ value: String, label: String) {
        tap(runner.buttons.matching(labelEquals: ["Settings"]).firstMatch, "settings-tab")
        let row = runner.descendants(matching: .any).matching(identifier: "settings.chinese-output").firstMatch
        require(row, "chinese-output-row")
        check(row.isHittable, "chinese-output-row-on-screen", "the row should be on the first Settings screen")
        shot("settings-chinese-output")
        tap(row, "chinese-output-open")
        let choice = runner.descendants(matching: .any).matching(identifier: "chinese-output.\(value)").firstMatch
        require(choice, "chinese-output-sheet", timeout: 5)
        shot("chinese-output-sheet")
        tap(choice, "chinese-output-pick")
        let picked = waitUntil(timeout: 5) {
            !choice.exists && runner.descendants(matching: .any)
                .matching(NSPredicate(format: "label CONTAINS %@", label)).firstMatch.exists
        }
        check(picked, "chinese-output-picked", "the row should show '\(label)' after the pick")
        shot("settings-chinese-output-picked")
        // Leave Settings without Save: the pick alone must be stored.
        tap(runner.buttons.matching(labelEquals: ["Record"]).firstMatch, "record-tab")
    }

    private func paneValue() -> String {
        let pane = kb("kb.pane")
        return pane.exists ? (pane.value as? String) ?? "" : ""
    }

    /// Waits for the live pane to contain `part`; no Simplified character may show on the way.
    private func paneShows(_ part: String, step: String) {
        var seenSimplified = ""
        let ok = waitUntil(timeout: 8) {
            let v = self.paneValue()
            if v.contains(where: { Self.simplified.contains($0) }) { seenSimplified = v }
            return v.contains(part)
        }
        print("SCENE \(step): pane '\(paneValue())'")
        check(ok, step, "\(step): '\(part)' not in pane '\(paneValue())'")
        check(seenSimplified.isEmpty, "\(step)-converted", "Simplified shown in the pane: '\(seenSimplified)'")
    }

    /// The field ends with exactly `text` + the suffix, and holds no Simplified character.
    private func inserted(_ text: String, step: String, anywhere: Bool = false) {
        let ok = waitUntil(timeout: 8) {
            let v = self.fieldValue()
            return anywhere ? v.contains(text + Self.suffix) : v.hasSuffix(text + Self.suffix)
        }
        let field = fieldValue()
        print("SCENE \(step): field '\(field)' status '\(statusLine())'")
        check(ok, step, "\(step): field '\(field)' should end with '\(text + Self.suffix)'")
        check(!field.contains(where: { Self.simplified.contains($0) }), "\(step)-converted", "field '\(field)'")
    }

    private func runnerText(_ text: String) -> XCUIElement {
        runner.descendants(matching: .any).matching(labelContainsAny: [text]).firstMatch
    }

    /// The Record area's text (read-only it is the container's value; else an inner text view / field).
    private func areaValue(_ area: XCUIElement) -> String {
        guard area.exists else { return "" }
        let own = (area.value as? String) ?? ""
        if !own.isEmpty { return own }
        let inner = area.descendants(matching: .any).matching(NSPredicate(format: "elementType IN %@", [
            XCUIElement.ElementType.textView.rawValue, XCUIElement.ElementType.textField.rawValue,
        ])).firstMatch
        return inner.exists ? (inner.value as? String) ?? "" : ""
    }

    @discardableResult
    private func areaShows(_ area: XCUIElement, _ part: String, step: String) -> String {
        var seenSimplified = ""
        let ok = waitUntil(timeout: 15) {
            let v = self.areaValue(area)
            if v.contains(where: { Self.simplified.contains($0) }) { seenSimplified = v }
            return v.contains(part)
        }
        let value = areaValue(area)
        print("SCENE \(step): area '\(value)'")
        check(ok, step, "\(step): '\(part)' not in '\(value)'")
        check(seenSimplified.isEmpty, "\(step)-converted", "Simplified shown in the Record area: '\(seenSimplified)'")
        return value
    }
}
