import XCTest

/// Tier-B scene for provider-import-01 / provider-configs-01: a provider setup link opened from outside the app adds
/// a service configuration; switching back restores the person's own.
///
/// Run by the coordinator only: `SCENE_TEST=KeyboardSceneTests/ProviderLinkSceneTests tool/ios_keyboard_scene.sh
/// <UDID> <out-dir>`. Every step attaches `PHASE-xx-<name>`; a failed wait attaches `FAIL-<step>`. Helpers live in
/// `SceneSupport.swift`. No Flutter page is scrolled (M07): after Import the app itself scrolls Settings to the
/// recognition provider's card (`SettingsView.revealRecognition`), where the server row is.
///
/// The link is built like `tool/provider_link.py` (compact JSON, base64url without padding) with an
/// `example-relay.net` host and a fake token; it is never used to connect.
///
/// Steps:
/// 1. Open `<scheme>://setup?c=…` through the system (accept "Open in Shinsoku?"), the confirm sheet lists the
///    changes (Soniox · example-relay.net · stt-rt-v6, "API key: replaced") and never the token.
/// 2. Add and use → "Now using Example relay.", Settings shows Server = example-relay.net and the model stt-rt-v6.
/// 3. `<scheme>://settings/service-configs` opens the configurations page (no scrolling): "My configuration" and
///    "Example relay · example-relay.net", the new one in use (selected).
/// 4. Tap "My configuration" → "Now using My configuration.", it is selected; back in Settings the relay server row
///    is gone (the person's own settings are live again).
///
/// Leaves nothing behind: the first launch takes `-ShinsokuSceneProviderSettings snapshot` (every stored provider
/// setting and the configuration list, before Dart reads them) and the teardown, which also runs after a failure, relaunches with `restore`.
/// KeyboardSceneTests / InlineDictationSceneTests expect the simulator's no-key state; the fake token left in place
/// made the keyboard pass the key check and stop at the simulator's memory check ("Not enough memory here").
final class ProviderLinkSceneTests: SceneTestCase {
    private static let host = "example-relay.net"
    private static let model = "stt-rt-v6"
    private static let token = "example-relay-token-0001"
    private static let label = "Example relay"
    private static let mine = "My configuration"

    /// `tool/provider_link.py` output for the scene's link JSON.
    static func setupLink() -> URL {
        let payload: [String: Any] = [
            "v": 1,
            "label": label,
            "asr": [
                "provider": "soniox",
                "url": "wss://\(host)/soniox-rt/transcribe-websocket",
                "key": token,
                "model": model,
            ],
            "polish": [
                "base": "https://\(host)/dashscope/compatible-mode/v1",
                "key": token,
                "model": "qwen-flash",
            ],
        ]
        let data = try! JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys])
        let encoded = data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
        return appURL("setup?c=\(encoded)")
    }

    func testProviderLinkScene() throws {
        addTeardownBlock { [unowned self] in
            self.runner.terminate()
            // Put the provider settings back exactly as the snapshot found them (see the type comment).
            self.launchRunner(["-ShinsokuSceneProviderSettings", "restore"], shotName: "runner-restored")
            self.runner.terminate()
        }

        // 0. The app running (English UI), Record in front; the stored provider settings snapshotted first.
        runner.terminate()
        launchRunner(["-ShinsokuSceneProviderSettings", "snapshot"], shotName: "runner-start")

        // 1. The link from outside → confirm sheet.
        openDeepLink(Self.setupLink(), step: "open-link")
        check(runner.wait(for: .runningForeground, timeout: 20), "link-foreground", "Shinsoku not in front")
        let changes = runner.descendants(matching: .any).matching(identifier: "import.changes").firstMatch
        require(changes, "import-sheet", timeout: 15)
        let recognition = runner.descendants(matching: .any)
            .matching(labelContainsAny: ["Soniox · \(Self.host) · \(Self.model)"]).firstMatch
        require(recognition, "import-row-recognition", timeout: 5)
        require(runnerText("API key: replaced"), "import-row-key", timeout: 5)
        check(!tokenOnScreen(), "import-no-token", "the token must never show on the sheet")
        shot("import-sheet")

        require(runnerText("Add only"), "import-add-only", timeout: 5)

        // 2. Add and use → Settings, scrolled to the Soniox card.
        tap(runner.descendants(matching: .any).matching(identifier: "import.confirm").firstMatch, "import-confirm")
        require(runnerText("Now using \(Self.label)."), "imported-snackbar", timeout: 10)
        let server = runner.descendants(matching: .any).matching(identifier: "settings.server").firstMatch
        require(server, "settings-server-row", timeout: 10)
        let shown = waitUntil(timeout: 5) { self.label(of: server).contains(Self.host) }
        check(shown, "settings-server-host", "server row should show \(Self.host): '\(self.label(of: server))'")
        let modelField = runner.descendants(matching: .any)
            .matching(NSPredicate(format: "value == %@ OR label == %@", Self.model, Self.model)).firstMatch
        require(modelField, "settings-soniox-model", timeout: 5)
        check(!tokenOnScreen(), "settings-no-token", "the token must not show in Settings (fields are obscured)")
        shot("settings-imported")

        // 3. The configurations page (deep link, no scrolling): the new one is in use.
        openDeepLink(Self.appURL("settings/service-configs"), step: "open-configs")
        check(runner.wait(for: .runningForeground, timeout: 20), "configs-foreground", "Shinsoku not in front")
        let entries = runner.descendants(matching: .any).matching(identifier: "configs.entry")
        require(entries.firstMatch, "configs-page", timeout: 10)
        let relayEntry = entries.matching(labelContainsAny: [Self.label]).firstMatch
        let mineEntry = entries.matching(labelContainsAny: [Self.mine]).firstMatch
        require(relayEntry, "configs-relay", timeout: 5)
        require(mineEntry, "configs-mine", timeout: 5)
        check(label(of: relayEntry).contains(Self.host), "configs-relay-host",
              "the linked entry should show \(Self.host): '\(label(of: relayEntry))'")
        check(relayEntry.isSelected, "configs-relay-selected", "the imported configuration should be in use")
        check(!tokenOnScreen(), "configs-no-token", "the token must never show on the configurations page")
        shot("configs-imported")

        // 4. Switch back to the person's own configuration.
        tap(mineEntry, "configs-switch-mine")
        require(runnerText("Now using \(Self.mine)."), "switched-snackbar", timeout: 10)
        let selected = waitUntil(timeout: 5) { mineEntry.isSelected && !relayEntry.isSelected }
        check(selected, "configs-mine-selected", "My configuration should be in use after the switch")
        shot("configs-switched")
        let back = runner.buttons.matching(labelEquals: ["Back"]).firstMatch
        tap(back, "configs-back")
        let gone = waitUntil(timeout: 5) { !server.exists }
        check(gone, "settings-server-gone", "the relay server row should be gone after switching back")
        shot("settings-switched-back")
    }

    // MARK: Helpers

    private func runnerText(_ text: String) -> XCUIElement {
        runner.descendants(matching: .any).matching(labelContainsAny: [text]).firstMatch
    }

    /// The row's label, or its children's (Flutter may keep the two lines as separate nodes).
    private func label(of element: XCUIElement) -> String {
        guard element.exists else { return "gone" }
        let own = element.label
        if own.contains(Self.host) { return own }
        let texts = element.descendants(matching: .any).allElementsBoundByIndex.map(\.label)
        return ([own] + texts).joined(separator: " | ")
    }

    private func tokenOnScreen() -> Bool {
        runner.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@", Self.token, Self.token))
            .firstMatch.exists
    }
}
