import XCTest

/// Shared helpers of the tier-B scenes (KeyboardSceneTests, ProfileIntentSceneTests, ProfileKeyboardSceneTests).
/// Moved here unchanged from the first two scenes (profile-01 P3 scene) so the profile keyboard scene can reuse
/// the Settings, Safari-field, Shortcuts and Runner helpers.
///
/// Contract: every step attaches `PHASE-xx-<name>` (`shot`); a failed wait attaches `FAIL-<step>` (screenshot +
/// element tree of the foreground app and of SpringBoard) before failing (`check`, `require`). The script
/// `tool/ios_keyboard_scene.sh` exports both.
///
/// Language: the shared simulators run in Chinese and must not be changed. System apps are launched with
/// `-AppleLanguages (en) -AppleLocale en_US`; every system label is still matched in English and Chinese.
class SceneTestCase: XCTestCase {
    let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
    let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
    let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    let shortcuts = XCUIApplication(bundleIdentifier: "com.apple.shortcuts")
    let siri = XCUIApplication(bundleIdentifier: "com.apple.siri")
    let runner = XCUIApplication()

    static let englishArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
    static let keyboardName = "Shinsoku"
    static let appName = "Shinsoku"
    /// Bundle ids of the build under test (tool/ios_keyboard_scene.sh passes them as TEST_RUNNER_SHINSOKU_APP_ID /
    /// _KEYBOARD_ID; scene builds are Debug = the dev flavor otherwise). Settings rows carry them as identifiers:
    /// Add New Keyboard lists the app, Keyboards lists the extension; both flavors are named "Shinsoku".
    static let appBundleId = ProcessInfo.processInfo.environment["SHINSOKU_APP_ID"] ?? "net.potafree.shinsoku.dev"
    static let keyboardBundleId = ProcessInfo.processInfo.environment["SHINSOKU_KEYBOARD_ID"]
        ?? "\(appBundleId).keyboard"
    static let setTitles = ["Set Profile", "Set Shinsoku Profile", "设置模式", "设置 Shinsoku 模式"]
    static let getTitles = ["Get Profile", "Get Shinsoku Profile", "获取模式", "获取 Shinsoku 模式"]
    /// Runner (Flutter) labels in English and zh-Hans: scenes launch the runner in English, but a runner the
    /// keyboard opens (`shinsoku://dictation`) follows the system language.
    static let recordTab = ["Record", "录音"]
    static let idleStatus = ["Ready to record", "可以录音"]
    /// Statuses the record path reaches after `shinsoku://dictation` (mobile_shell `_startRecording`):
    /// recording, or a stop on the way (no provider on the simulator, permission off, recorder not ready),
    /// or the warm-path note when a recording is already running.
    static let dictationStatuses = [
        "Listening", "Provider settings required", "Microphone access is off", "Recording failed",
        "already recording",
        "正在聆听", "需要设置服务", "麦克风访问已关闭", "录音失败", "已在录音",
    ]
    static let pageHTML = "<meta name=viewport content='width=device-width'>"
        + "<textarea id=t aria-label='Scene field' style='width:95%;height:30vh;font-size:20px'></textarea>"
    static let pageURLString = "data:text/html;charset=utf-8,"
        + pageHTML.addingPercentEncoding(withAllowedCharacters: .alphanumerics)!

    /// Shinsoku's own keyboard strings in zh-Hans (i18n-01 I5). The keyboard extension runs in the system
    /// language (the shared simulators are Chinese; `-AppleLanguages` does not reach it), so every keyboard
    /// match accepts the English text and its zh-Hans translation. Generated from `tool/i18n/native.json`
    /// (ShinsokuKeyboard catalog); keep in sync when a keyboard string changes.
    static let keyboardZhHans: [String: String] = [
        "Add a recognition key in Shinsoku": "在 Shinsoku 中添加密钥",
        "All profiles": "全部模式",
        "Allow the microphone in Shinsoku": "请在 Shinsoku 中允许麦克风",
        "Already inserted": "已插入",
        "As said": "按原话",
        "As spoken": "按原话",
        "Call": "紧急呼叫",
        "Cancel": "取消",
        "Cancelled — Insert puts it back": "已取消 — 按“插入”可放回",
        "Check, then insert": "确认后插入",
        "Close": "关闭",
        "Connection lost": "连接中断",
        "Connection lost — inserted what was heard": "连接中断 — 已插入听到的内容",
        "Continue": "继续",
        "Delete": "删除",
        "Discard": "丢弃",
        "Dismiss": "关闭",
        "Done": "完成",
        "Finishing…": "收尾中…",
        "Full Access is off": "完全访问已关闭",
        "Go": "前往",
        "Insert": "插入",
        "Insert latest text": "插入最新的文本",
        "Inserted": "已插入",
        "Inserted again": "已再次插入",
        "Inserts nothing. Insert puts the words back later.": "不插入任何内容。之后可按“插入”放回。",
        "Inserts your exact words without polishing": "不润色，插入你说的原话",
        "Join": "加入",
        "Key not accepted": "密钥未被接受",
        "Latest text ready": "最新的文本已就绪",
        "Live text": "实时文字",
        "Needs Full Access": "需要完全访问",
        "New Shinsoku text": "新的 Shinsoku 文本",
        "Next": "下一步",
        "Next keyboard": "下一个键盘",
        "No quota left": "额度已用完",
        "Not enough memory here · Record opens Shinsoku": "内存不足 · 录音将打开 Shinsoku",
        "Not inserted — Insert puts it in": "未插入 — 按“插入”可放入",
        "Not polished · as said": "未润色 · 按原话",
        "Model unavailable · change in Shinsoku": "模型不可用 · 请在 Shinsoku 中更改",
        "Not replaced — the text changed": "未替换 — 文字已变动",
        "Nothing heard": "没有听到内容",
        "Nothing yet": "暂无内容",
        "Nothing yet — tap Record": "暂无内容 — 轻点“录音”",
        "Offline · on this iPhone, no polish": "离线 · 本机识别，不润色",
        "Offline · saved for later": "离线 · 稍后转写",
        "Offline — recording saved": "离线 — 录音已保存",
        "Open Shinsoku": "打开 Shinsoku",
        "Open Shinsoku from the Home Screen": "请从主屏幕打开 Shinsoku",
        "Open app": "打开 App",
        "Opening Shinsoku…": "正在打开 Shinsoku…",
        "Polishing…": "润色中…",
        "Profile": "模式",
        "Ready": "就绪",
        "Record": "录音",
        "Records in Shinsoku": "在 Shinsoku 中录音",
        "Redo with": "改用",
        "Removed — Insert puts it back": "已移除 — 按“插入”可放回",
        "Removes the text just inserted": "移除刚插入的文字",
        "Replaces the inserted text": "替换已插入的文字",
        "Retry": "重试",
        "Retry transcribes it once you're online. It is also waiting in Shinsoku.": "联网后点重试即可转写。它也保存在 Shinsoku 中。",
        "Return": "换行",
        "Route": "路线",
        "Search": "搜索",
        "Send": "发送",
        "Sending the recording again…": "正在重新发送录音…",
        "Shows the profiles": "显示模式",
        "Space": "空格",
        "Starts dictation": "开始听写",
        "Still offline — try again when connected": "仍然离线 — 联网后再试",
        "Stop": "停止",
        "Stopped": "已停止",
        "Stops recording and inserts the text": "停止录音并插入文字",
        "The recording is no longer here — open Shinsoku": "录音已不在这里 — 请打开 Shinsoku",
        "The recording is saved. Check your provider account, then try it again in Shinsoku.": "录音已保存。请检查服务商账号，再到 Shinsoku 重试。",
        "The recording is saved. Fix the key in Shinsoku and try it again there.": "录音已保存。请在 Shinsoku 中修正密钥，再到那里重试。",
        "The recording is saved. Retry sends it again.": "录音已保存。点重试会重新发送。",
        "Turn on Full Access to insert": "开启完全访问才能插入",
        "Turn on Full Access to switch profiles": "开启完全访问才能切换模式",
        "Undo": "撤销",
        "What I said": "我说的原话",
        "call": "紧急呼叫",
        "continue": "继续",
        "done": "完成",
        "go": "前往",
        "join": "加入",
        "low memory here": "内存不足",
        "next": "下一步",
        "on this iPhone": "在这台 iPhone 上",
        "records there": "在那里录音",
        "return": "换行",
        "route": "路线",
        "saved for later": "稍后转写",
        "search": "搜索",
        "send": "发送",
        "space": "空格",
        "to add a key": "添加密钥",
        "to allow the mic": "允许麦克风",
    ]

    /// The labels a Shinsoku string can have on screen: English plus zh-Hans. Covers the keyboard strings,
    /// "<name>, read only" and the intent dialog "Shinsoku profile: <name>".
    static func variants(_ english: String) -> [String] {
        if let zh = keyboardZhHans[english] { return [english, zh] }
        if english.hasSuffix(", read only") {
            return [english, english.dropLast(", read only".count) + "，只读"]
        }
        if english.hasPrefix("Shinsoku profile: ") {
            return [english, "Shinsoku 模式：" + english.dropFirst("Shinsoku profile: ".count)]
        }
        if english.hasPrefix("Back to ") {
            return [english, "改回 " + english.dropFirst("Back to ".count)]
        }
        if english.hasPrefix("Field rule: ") {
            return [english, "输入框规则：" + english.dropFirst("Field rule: ".count)]
        }
        return [english]
    }

    /// System labels, English first then Chinese (zh-Hans).
    enum L {
        static let general = ["General", "通用"]
        static let keyboard = ["Keyboard", "键盘"]
        static let keyboards = ["Keyboards", "键盘"]
        static let addNewKeyboard = ["Add New Keyboard", "添加新键盘"]
        static let allowFullAccess = ["Allow Full Access", "允许完全访问"]
        static let allow = ["Allow", "允许"]
        static let deny = ["Don", "不允许"]
        static let nextKeyboard = ["Next keyboard", "下一个键盘", "切换键盘"]
        static let address = ["Address", "地址"]
        static let addressPlaceholder = ["Search or enter website name", "搜索或输入网站名称"]
        static let open = ["Open", "打开"]
        static let allowExact = ["Allow", "允许", "OK", "好"]
        static let pastePrompt = ["Allow Paste", "pasted from", "允许粘贴", "粘贴自", "已粘贴"]
        static let back = ["Back", "返回", "Shortcuts", "快捷指令"]
        static let done = ["Done", "完成", "OK", "好"]
        static let intentAllow = ["Allow", "允许", "Always Allow", "始终允许"]
    }

    private var phase = 0

    override func setUp() {
        continueAfterFailure = false
        settings.launchArguments = Self.englishArguments
        safari.launchArguments = Self.englishArguments
        shortcuts.launchArguments = Self.englishArguments
        runner.launchArguments = Self.englishArguments
        // Relaunch so the English launch arguments apply.
        settings.terminate()
        safari.terminate()
        shortcuts.terminate()
    }

    // MARK: Settings › Keyboards

    func openKeyboardsList() {
        settings.terminate()
        settings.launch()
        // Settings may restore a deeper page: walk back to the root.
        _ = settings.navigationBars.firstMatch.waitForExistence(timeout: 10)
        for _ in 0..<8 where !settingsItem(L.general).isHittable {
            let back = settings.navigationBars.buttons.element(boundBy: 0)
            guard back.exists else { break }
            back.tap()
        }
        navTap(L.general, "settings-general")
        navTap(L.keyboard, "settings-keyboard")
        navTap(L.keyboards, "settings-keyboards")
    }

    /// This build's keyboard in Settings › Keyboards, by the extension's bundle id (the row's identifier). Never by
    /// the name: the other flavor's keyboard and the Add New Keyboard sheet's app row are "Shinsoku" too (K7s run 2:
    /// the still-open sheet's row passed the "added" check).
    func keyboardCell() -> XCUIElement {
        settings.descendants(matching: .any).matching(identifier: Self.keyboardBundleId).firstMatch
    }

    /// The app's row in the Add New Keyboard sheet (Third-Party Keyboards), by the app's bundle id.
    func addListRow() -> XCUIElement {
        settings.descendants(matching: .any).matching(identifier: Self.appBundleId).firstMatch
    }

    /// The Add New Keyboard sheet is up (its title is in a navigation bar).
    func addKeyboardSheetOpen() -> Bool {
        settings.navigationBars.matching(NSPredicate(format: "identifier IN %@", L.addNewKeyboard)).firstMatch.exists
            || settings.navigationBars.staticTexts.matching(labelEquals: L.addNewKeyboard).firstMatch.exists
    }

    /// Adds this build's keyboard unless it is already in the list. The sheet's row is tapped only when it is clear
    /// of iOS 27's floating search bar, and the tap counts only once the sheet has closed.
    func ensureKeyboardAdded() {
        openKeyboardsList()
        if !scrollToExist(keyboardCell(), wait: 2, maxSwipes: 2) {
            navTap(L.addNewKeyboard, "add-new-keyboard", prefix: true)
            for attempt in 1...3 {
                let row = addListRow()
                scrollToExist(row)
                require(row, "shinsoku-in-add-list")
                tapClearOfSearchBar(row, step: "shinsoku-in-add-list")
                if waitUntil(timeout: 5, { !self.addKeyboardSheetOpen() }) { break }
                print("SCENE add-keyboard: sheet still open after tap \(attempt)")
                check(attempt < 3, "add-sheet-closed", "Add New Keyboard sheet did not close after 3 taps")
            }
        }
        scrollToExist(keyboardCell())
        require(keyboardCell(), "shinsoku-in-keyboards-list")
        print("SCENE keyboard in list: \(Self.keyboardBundleId)")
    }

    /// Scrolls Settings until `element` sits in the screen's middle band — below the sheet header, above the
    /// floating search bar at the bottom — then taps its leading part.
    func tapClearOfSearchBar(_ element: XCUIElement, step: String) {
        let screen = settings.frame
        let search = settings.searchFields.firstMatch
        let searchTop = search.exists && search.frame.minY > screen.midY ? search.frame.minY : screen.maxY - 120
        let bottomLimit = searchTop - 16
        let topLimit = screen.minY + 160
        let origin = settings.coordinate(withNormalizedOffset: .zero)
        for _ in 0..<8 {
            let frame = element.frame
            if frame.minY >= topLimit, frame.maxY <= bottomLimit { break }
            // Drag by about the distance to the band's middle, slowly and held, so the list stops there.
            let middle = (topLimit + bottomLimit) / 2
            let delta = max(min(middle - frame.midY, 300), -300)
            let start = origin.withOffset(CGVector(dx: screen.midX, dy: middle))
            start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 0, dy: delta)),
                        withVelocity: .slow, thenHoldForDuration: 0.3)
        }
        let frame = element.frame
        print("SCENE \(step): row \(frame) band \(topLimit)…\(bottomLimit)")
        check(frame.midY > topLimit - 20 && frame.maxY <= bottomLimit + 8, "\(step)-clear",
              "\(step): row \(frame) not clear of the search bar (top \(searchTop))")
        origin.withOffset(CGVector(dx: frame.minX + 60, dy: frame.midY)).tap()
    }

    /// Polls `condition` every 0.25 s.
    func waitUntil(timeout: TimeInterval, _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while !condition() {
            if Date() >= deadline { return false }
            Thread.sleep(forTimeInterval: 0.25)
        }
        return true
    }

    func setFullAccess(_ on: Bool) {
        settings.activate()
        if !fullAccessToggle().exists {
            openKeyboardsList()
            tap(keyboardCell(), "shinsoku-in-keyboards-list")
        }
        let allowRow = settings.descendants(matching: .any).matching(labelBeginsWith: L.allowFullAccess).firstMatch
        scrollToExist(allowRow)
        require(allowRow, "allow-full-access-switch")
        let toggle = fullAccessToggle()
        let allow = settings.alerts.buttons.matching(labelEquals: L.allow).firstMatch
        if isOn(toggle) != on {
            toggle.tap()
            if on, allow.waitForExistence(timeout: 5) {
                allow.tap()
            }
            if isOn(toggle) != on {
                // Some iOS versions only toggle when the switch itself (right edge) is tapped.
                toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
                if on, allow.waitForExistence(timeout: 5) {
                    allow.tap()
                }
            }
        }
        check(isOn(toggle) == on, "full-access-\(on ? "on" : "off")", "Allow Full Access should be \(on)")
    }

    private func isOn(_ toggle: XCUIElement) -> Bool {
        (toggle.value as? String) == "1"
    }

    /// The switch if Settings exposes one, otherwise whatever element carries the label.
    private func fullAccessToggle() -> XCUIElement {
        let toggle = settings.switches.matching(labelBeginsWith: L.allowFullAccess).firstMatch
        return toggle.exists ? toggle : settingsItem(L.allowFullAccess, prefix: true)
    }

    /// A Settings row by label, whatever its element type (iOS 27 rows are not always cells).
    /// Exact label or "<label>, <value>"; with `prefix`, any label starting with one of `labels`.
    /// Skips matches inside the navigation bar (e.g. the page title 键盘 on the 键盘 page).
    func settingsItem(_ labels: [String], prefix: Bool = false) -> XCUIElement {
        let predicates = labels.flatMap { label -> [NSPredicate] in
            prefix
                ? [NSPredicate(format: "label BEGINSWITH %@", label)]
                : [NSPredicate(format: "label == %@", label), NSPredicate(format: "label BEGINSWITH %@", label + ",")]
        }
        let query = settings.descendants(matching: .any)
            .matching(NSCompoundPredicate(orPredicateWithSubpredicates: predicates))
        guard query.firstMatch.exists else { return query.firstMatch }
        let bar = settings.navigationBars.firstMatch
        let barBottom = bar.exists ? bar.frame.maxY : 0
        let count = min(query.count, 12)
        for index in 0..<count {
            let candidate = query.element(boundBy: index)
            if candidate.frame.minY >= barBottom - 1 {
                return candidate
            }
        }
        return query.firstMatch
    }

    /// Settings rows can be lazy (M20): a row below the fold is not in the accessibility tree until scrolled (iPhone
    /// Duo unfolded shows only the first rows of General). Waits briefly, then swipes the list up (≤ 8), then back
    /// down (≤ 8), re-querying each time. Returns whether the element exists; scrolls nothing when it is already there.
    @discardableResult
    func scrollToExist(
        _ first: XCUIElement, find: (() -> XCUIElement)? = nil, wait: TimeInterval = 3, maxSwipes: Int = 8
    ) -> Bool {
        let lookup = find ?? { first }
        if lookup().waitForExistence(timeout: wait) { return true }
        for _ in 0..<maxSwipes where settings.state == .runningForeground {
            settings.swipeUp()
            if lookup().waitForExistence(timeout: 0.5) { return true }
        }
        for _ in 0..<maxSwipes where settings.state == .runningForeground {
            settings.swipeDown()
            if lookup().waitForExistence(timeout: 0.5) { return true }
        }
        return lookup().waitForExistence(timeout: 5)
    }

    /// Waits for a Settings row, scrolls it into view and taps it (coordinate tap at its centre as fallback).
    func navTap(
        _ labels: [String], _ step: String, prefix: Bool = false,
        file: StaticString = #filePath, line: UInt = #line
    ) {
        _ = scrollToExist(settingsItem(labels, prefix: prefix), find: { self.settingsItem(labels, prefix: prefix) })
        var item = settingsItem(labels, prefix: prefix)
        check(item.exists, step, "\(step): \(labels) not found", file: file, line: line)
        var swipes = 0
        while !item.isHittable, swipes < 6 {
            settings.swipeUp()
            swipes += 1
            item = settingsItem(labels, prefix: prefix)
        }
        if item.isHittable {
            item.tap()
        } else {
            let frame = item.frame
            settings.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: frame.midX, dy: frame.midY))
                .tap()
        }
    }

    // MARK: Safari field and keyboard

    /// Opens the Safari `data:` page and focuses its textarea with the Shinsoku keyboard up.
    func focusFieldWithShinsoku() {
        if safari.state == .notRunning {
            safari.launch()
        } else {
            safari.activate()
        }
        if !field().waitForExistence(timeout: 2) {
            safari.open(URL(string: Self.pageURLString)!)
        }
        if !field().waitForExistence(timeout: 15) {
            loadPageThroughAddressBar()
        }
        let area = field()
        require(area, "safari-textarea", timeout: 15)
        area.tap()
        switchToShinsoku(retapping: area, step: "shinsoku-keyboard")
    }

    /// Cycles input modes with the globe until the Shinsoku keyboard (its Record key) is up.
    func switchToShinsoku(retapping target: XCUIElement, step: String) {
        for _ in 0..<6 {
            if recordKey().waitForExistence(timeout: 3) { return }
            let globe = globeButton()
            if globe.exists {
                globe.tap()
            } else if target.exists {
                target.tap()
            } else if field().exists {
                // duo-110: the element the caller passed can go stale (Safari rebuilt the page's tree).
                field().tap()
            }
        }
        require(recordKey(), step, timeout: 3)
    }

    /// Safari's address bar before editing: the tab bar item, iOS 27's minimized capsule (`CapsuleNavigationBar?…`,
    /// no label; shown while a page field has focus), or any element labelled Address / the search placeholder.
    func safariAddressBar() -> XCUIElement {
        safari.descendants(matching: .any).matching(NSPredicate(
            format: "identifier IN {'TabBarItemTitle', 'URL', 'Address'}"
                + " OR identifier BEGINSWITH 'CapsuleNavigationBar' OR label IN %@ OR label IN %@",
            L.address, L.addressPlaceholder
        )).firstMatch
    }

    /// Fallback when Safari ignores an externally opened data: URL: type it into the address bar
    /// (needs the system keyboard, so switch away from Shinsoku first).
    func loadPageThroughAddressBar() {
        tap(safariAddressBar(), "safari-address-bar")
        for _ in 0..<6 where recordKey().waitForExistence(timeout: 1) {
            globeButton().tap()
        }
        let input = safari.textFields.firstMatch
        require(input, "safari-address-field", timeout: 5)
        input.typeText(Self.pageURLString + "\n")
    }

    /// Best effort, never fails the scene: focuses the Safari field and taps the globe until the Shinsoku
    /// keyboard (its Record key) is gone.
    func restoreSystemKeyboard() {
        safari.activate()
        guard field().waitForExistence(timeout: 5) else {
            print("SCENE system keyboard: field not found, not restored")
            return
        }
        field().tap()
        for _ in 0..<6 where recordKey().waitForExistence(timeout: 2) {
            let globe = globeButton()
            guard globe.exists else { break }
            globe.tap()
        }
        print("SCENE system keyboard restored: \(!recordKey().exists)")
    }

    func globeButton() -> XCUIElement {
        nextKeyboardButton(in: safari)
    }

    /// The control that switches to the next keyboard: Shinsoku's own globe (`kb.globe`, shown wherever the system
    /// draws none, e.g. iPhone Duo; duo-110) or the system's "Next keyboard" — in the app's tree or SpringBoard's
    /// (the Face ID row may be either). Returns the app's query when nothing exists yet, so callers can wait on it.
    func nextKeyboardButton(in app: XCUIApplication) -> XCUIElement {
        let predicate = NSPredicate(format: "identifier == 'kb.globe' OR label IN[c] %@ OR identifier IN[c] %@",
                                    L.nextKeyboard, L.nextKeyboard)
        // Our globe is a KeyboardKey (XCUI type Key, not Button): search every element type.
        let inApp = app.descendants(matching: .any).matching(predicate).firstMatch
        if inApp.exists { return inApp }
        let inSpringBoard = springboard.descendants(matching: .any).matching(predicate).firstMatch
        return inSpringBoard.exists ? inSpringBoard : inApp
    }

    func field() -> XCUIElement {
        safari.webViews.textViews.firstMatch
    }

    func fieldValue() -> String {
        let field = field()
        return field.exists ? (field.value as? String) ?? "" : ""
    }

    func key(_ label: String) -> XCUIElement {
        safari.descendants(matching: .any).matching(labelEquals: Self.variants(label)).firstMatch
    }

    /// A Shinsoku keyboard element by its accessibility identifier (`kb.record`, `kb.insert`, `kb.status`,
    /// `kb.pane`, `kb.chip`, `kb.stop`, `kb.cancel`, `kb.profile`, `kb.tray.<profile id>` …; KeyboardViewController).
    func kb(_ id: String, in app: XCUIApplication? = nil) -> XCUIElement {
        (app ?? safari).descendants(matching: .any).matching(identifier: id).firstMatch
    }

    /// The Record key in any state ("Record", "Open Shinsoku", in English or zh-Hans): by its id, else a keyboard
    /// key with one of those labels (keys only, so the app's Record tab never matches).
    func recordKey(in app: XCUIApplication? = nil) -> XCUIElement {
        let labels = Self.variants("Record") + Self.variants("Open Shinsoku")
        return (app ?? safari).descendants(matching: .any).matching(NSPredicate(
            format: "identifier == 'kb.record' OR (elementType == %lu AND label IN %@)",
            XCUIElement.ElementType.key.rawValue, labels
        )).firstMatch
    }

    /// The keyboard's status line text (`kb.status`), "" when not found.
    func statusLine() -> String {
        let status = kb("kb.status")
        return status.exists ? status.label : ""
    }

    /// Waits for the Record key to say `label` ("Record" / "Open Shinsoku", any language).
    func expectRecordKey(_ label: String, step: String, timeout: TimeInterval = 5) {
        let key = recordKey()
        let ok = waitUntil(timeout: timeout) { key.exists && Self.variants(label).contains(key.label) }
        check(ok, step, "\(step): Record key should say '\(label)', says '\(key.exists ? key.label : "nothing")' "
              + "(status '\(statusLine())')")
    }

    func statusText(_ text: String) -> XCUIElement {
        safari.staticTexts.matching(labelEquals: Self.variants(text)).firstMatch
    }

    func returnLabel() -> String {
        for candidate in ["Return", "Go", "Done", "Next", "Send", "Search"] where key(candidate).exists {
            return candidate
        }
        return "Return"
    }

    // MARK: Runner

    /// Launches Shinsoku (Debug build) with scene launch arguments handled in `AppDelegate`.
    func launchRunner(_ arguments: [String], shotName: String? = nil) {
        let app = XCUIApplication()
        // English app UI and English built-in profile names on a first launch (the simulators run in Chinese);
        // the keyboard still follows the system language, see `variants`.
        app.launchArguments = arguments.contains("-AppleLanguages") ? arguments : arguments + Self.englishArguments
        app.launch()
        check(app.wait(for: .runningForeground, timeout: 20), "runner-launch", "Shinsoku did not launch")
        // The seed/reset runs in didFinishLaunching; give the app a moment on screen before leaving it.
        _ = app.windows.firstMatch.waitForExistence(timeout: 10)
        Thread.sleep(forTimeInterval: 2)
        print("SCENE runner launched with \(arguments.first ?? "")")
        shot(shotName ?? "runner-\(arguments.first?.contains("Reset") == true ? "reset" : "seed")")
    }

    /// The app's URL scheme of the build under test: tool/ios_keyboard_scene.sh passes Info.plist
    /// `ShinsokuURLScheme` as TEST_RUNNER_SHINSOKU_URL_SCHEME; scene builds are Debug, so the dev scheme otherwise.
    static let appScheme = ProcessInfo.processInfo.environment["SHINSOKU_URL_SCHEME"] ?? "shinsoku-dev"

    /// `<scheme>://<path>` for the app under test.
    static func appURL(_ path: String) -> URL { URL(string: "\(appScheme)://\(path)")! }

    /// Opens <scheme>://dictation through the system (as another app would) and accepts the
    /// 'Open in "Shinsoku"?' confirmation if SpringBoard shows one.
    func openDeepLink(_ url: URL, step: String) {
        XCUIDevice.shared.system.open(url)
        acceptOpenConfirmation(step: step)
    }

    func acceptOpenConfirmation(step: String) {
        let open = springboard.buttons.matching(labelEquals: L.open).firstMatch
        if open.waitForExistence(timeout: 5) {
            print("SCENE \(step): open-in confirmation accepted")
            open.tap()
        } else {
            print("SCENE \(step): no open-in confirmation")
        }
    }

    /// Runner in front on Record, and the dictation path ran: a status from that path shows up. Accepts the
    /// microphone permission alert (SpringBoard) on the way; the alert itself gets no PHASE screenshot.
    func expectDictationStarted(_ runner: XCUIApplication, step: String) {
        check(runner.wait(for: .runningForeground, timeout: 20), "\(step)-foreground", "Shinsoku not in front")
        let status = runner.descendants(matching: .any).matching(labelContainsAny: Self.dictationStatuses).firstMatch
        let deadline = Date().addingTimeInterval(20)
        while !status.exists, Date() < deadline {
            let allow = [springboard, runner]
                .map { $0.alerts.buttons.matching(labelEquals: L.allowExact).firstMatch }
                .first { $0.exists }
            if let allow {
                print("SCENE \(step): microphone permission alert accepted")
                allow.tap()
            }
            _ = status.waitForExistence(timeout: 1)
        }
        require(status, "\(step)-dictation-status", timeout: 1)
        print("SCENE \(step): status \(status.label)")
        require(runner.descendants(matching: .any).matching(labelContainsAny: Self.recordTab).firstMatch,
                "\(step)-record-tab", timeout: 3)
    }

    // MARK: Shortcuts (profile App Intents, P2)

    /// Opens Shinsoku's App Shortcuts in the Shortcuts app and taps the tile's icon button (the tile container
    /// itself does not react); when `pick` is set, chooses that profile in the parameter picker.
    ///
    /// i18n-01 I4: the section also has a ready-made tile per profile ("Dictation", "Chat", …; Set Profile with that
    /// profile filled in). With `pick`, that tile runs when it is there; otherwise the generic tile and the picker.
    /// The picker path runs only when no such tile exists, so its wait cannot match a tile (K7s: it matched the
    /// "Chat" tile and the picker never showed).
    func runAppShortcut(_ titles: [String], step: String, pick: String?) {
        openAppShortcuts(step: step)
        if let pick {
            let ready = shortcuts.descendants(matching: .any).matching(labelEquals: [pick]).firstMatch
            if ready.waitForExistence(timeout: 2) {
                print("SCENE \(step): per-profile tile '\(pick)'")
                let button = ready.buttons.firstMatch
                tap(button.exists ? button : ready, "\(step)-profile-tile")
                return
            }
        }
        let tile = shortcuts.descendants(matching: .any).matching(labelEquals: titles).firstMatch
        require(tile, "\(step)-tile")
        let button = tile.buttons.firstMatch
        tap(button.exists ? button : tile, "\(step)-tile-button")
        if let pick {
            // The parameter picker: a list in Shortcuts, or a system snippet (SpringBoard / Siri).
            guard let option = waitInApps(labelEquals: [pick], timeout: 15) else {
                check(false, "\(step)-picker-\(pick)", "\(step): picker with \(pick) not shown")
                return
            }
            shot("\(step)-picker")
            option.tap()
        }
    }

    /// duo-110 (#110): whether an app is installed on this simulator. Launching a missing app fails the test outright
    /// ("Application info provider … returned nil"; the iPhone Duo iOS 27.1 runtime has no Shortcuts). Asks
    /// LaunchServices (`LSApplicationWorkspace.applicationIsInstalled:`, test runner only, never shipped); nil when
    /// that is unavailable, then the caller assumes the app is there.
    static func appInstalled(_ bundleId: String) -> Bool? {
        guard let type = NSClassFromString("LSApplicationWorkspace") as? NSObject.Type else { return nil }
        let defaultSel = NSSelectorFromString("defaultWorkspace")
        guard type.responds(to: defaultSel),
              let workspace = type.perform(defaultSel)?.takeUnretainedValue() as? NSObject else { return nil }
        let sel = NSSelectorFromString("applicationIsInstalled:")
        guard workspace.responds(to: sel) else { return nil }
        typealias IsInstalled = @convention(c) (AnyObject, Selector, NSString) -> Bool
        let call = unsafeBitCast(workspace.method(for: sel), to: IsInstalled.self)
        return call(workspace, sel, bundleId as NSString)
    }

    /// Shortcuts (com.apple.shortcuts) is on this simulator; prints `SCENE SKIP <step>` when it is not.
    func shortcutsAvailable(step: String) -> Bool {
        let installed = Self.appInstalled("com.apple.shortcuts")
        print("SCENE shortcuts installed: \(installed.map(String.init) ?? "unknown (assumed)")")
        if installed == false {
            print("SCENE SKIP \(step): com.apple.shortcuts is not installed on this simulator")
            return false
        }
        return true
    }

    /// Shortcuts › the Shinsoku app section (on the root page, next to the library). Shortcuts restores the
    /// last page (e.g. "All Shortcuts"), so walk back by tapping (back button, else an edge swipe) until the
    /// section shows; no typing needed. The section appears once the system has indexed the app's App Shortcuts
    /// (a few seconds after install). Last resort: the library search.
    func openAppShortcuts(step: String) {
        shortcuts.terminate()
        shortcuts.launch()
        check(shortcuts.wait(for: .runningForeground, timeout: 20), "shortcuts-launch", "Shortcuts did not launch")
        let section = shortcuts.buttons.matching(labelContainsAny: [Self.appName]).firstMatch
        for attempt in 0..<6 where !section.waitForExistence(timeout: attempt == 0 ? 5 : 2) {
            let back = shortcuts.navigationBars.buttons.matching(
                NSPredicate(format: "identifier == 'BackButton' OR label IN %@", L.back)
            ).firstMatch
            if back.exists, back.isHittable {
                back.tap()
            } else if attempt % 2 == 0 {
                // Interactive pop: drag from the left edge.
                let start = shortcuts.coordinate(withNormalizedOffset: CGVector(dx: 0.01, dy: 0.5))
                start.press(forDuration: 0.05, thenDragTo: shortcuts.coordinate(
                    withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5)))
            } else {
                shortcuts.swipeUp()
            }
        }
        if section.exists {
            tap(section, "\(step)-app-section")
        } else {
            print("SCENE \(step): Shinsoku section not found, using search")
            search(Self.appName, step: step)
        }
        shot("\(step)-app-shortcuts")
    }

    /// Focuses the search field, makes sure the system keyboard is up (not the Shinsoku keyboard, which an
    /// earlier scene may have left selected and which cannot type letters), then types.
    private func search(_ text: String, step: String) {
        let field = shortcuts.searchFields.firstMatch
        if !field.waitForExistence(timeout: 3) { shortcuts.swipeDown() }
        require(field, "\(step)-search-field")
        for _ in 0..<3 where !hasFocus(field) {
            field.tap()
            Thread.sleep(forTimeInterval: 1)
        }
        check(hasFocus(field), "\(step)-search-focus", "\(step): search field has no keyboard focus")
        ensureSystemKeyboard(in: shortcuts, step: step)
        field.typeText(text)
    }

    private func hasFocus(_ element: XCUIElement) -> Bool {
        (element.value(forKey: "hasKeyboardFocus") as? Bool) ?? false
    }

    /// If the Shinsoku keyboard is up (its Record key exists), taps the next-keyboard control (ours or the system's,
    /// app or SpringBoard tree; duo-110) until it is gone.
    func ensureSystemKeyboard(in app: XCUIApplication, step: String) {
        let record = recordKey(in: app)
        for _ in 0..<6 where record.waitForExistence(timeout: 1) {
            let globe = nextKeyboardButton(in: app)
            guard globe.waitForExistence(timeout: 2) else {
                print("SCENE \(step): no next-keyboard control (kb.globe / Next keyboard) in the app or SpringBoard")
                break
            }
            print("SCENE \(step): next keyboard via '\(globe.identifier.isEmpty ? globe.label : globe.identifier)'")
            globe.tap()
        }
        check(!record.exists, "\(step)-system-keyboard", "\(step): Shinsoku keyboard still selected")
    }

    /// The intent's dialog (shown by Shortcuts or as a system snippet). Accepts a first-run permission prompt.
    func expectDialog(_ text: String, step: String) {
        var dialog: XCUIElement?
        let deadline = Date().addingTimeInterval(20)
        while dialog == nil, Date() < deadline {
            let allow = [springboard, shortcuts]
                .map { $0.alerts.buttons.matching(labelEquals: L.intentAllow).firstMatch }
                .first { $0.exists }
            if let allow {
                print("SCENE \(step): permission prompt accepted")
                allow.tap()
            }
            dialog = waitInApps(labelContainsAny: Self.variants(text), timeout: 1)
        }
        guard let dialog else {
            check(false, "\(step)-dialog", "\(step): dialog '\(text)' not shown")
            return
        }
        print("SCENE \(step): \(dialog.label)")
        shot("\(step)-dialog")
        let done = [shortcuts, springboard, siri]
            .map { $0.buttons.matching(labelEquals: L.done).firstMatch }
            .first { $0.exists }
        done?.tap()
    }

    /// Apps that can host the picker or the dialog snippet.
    private var hosts: [XCUIApplication] { [shortcuts, springboard, siri] }

    private func waitInApps(labelEquals labels: [String], timeout: TimeInterval) -> XCUIElement? {
        waitInApps(timeout: timeout) { $0.descendants(matching: .any).matching(labelEquals: labels).firstMatch }
    }

    private func waitInApps(labelContainsAny parts: [String], timeout: TimeInterval) -> XCUIElement? {
        waitInApps(timeout: timeout) { $0.descendants(matching: .any).matching(labelContainsAny: parts).firstMatch }
    }

    /// Polls every host app (an element query on one app does not see the others).
    private func waitInApps(timeout: TimeInterval, _ query: (XCUIApplication) -> XCUIElement) -> XCUIElement? {
        let deadline = Date().addingTimeInterval(timeout)
        repeat {
            for app in hosts {
                let element = query(app)
                if element.exists { return element }
            }
            Thread.sleep(forTimeInterval: 0.5)
        } while Date() < deadline
        return nil
    }

    // MARK: Reporting

    /// Waits for the element; scrolls Settings or Shortcuts (whichever is in front) until it is hittable.
    func tap(_ element: XCUIElement, _ step: String, file: StaticString = #filePath, line: UInt = #line) {
        if settings.state == .runningForeground { scrollToExist(element) }
        require(element, step, file: file, line: line)
        if settings.state == .runningForeground {
            var swipes = 0
            while !element.isHittable, settings.state == .runningForeground, swipes < 6 {
                settings.swipeUp()
                swipes += 1
            }
        } else if shortcuts.state == .runningForeground {
            var swipes = 0
            while !element.isHittable, shortcuts.state == .runningForeground, swipes < 4 {
                shortcuts.swipeUp()
                swipes += 1
            }
        }
        element.tap()
    }

    /// Waits for the element; on timeout attaches `FAIL-<step>` and fails (the scene stops).
    func require(
        _ element: XCUIElement, _ step: String, timeout: TimeInterval = 10,
        file: StaticString = #filePath, line: UInt = #line
    ) {
        check(element.waitForExistence(timeout: timeout), step, "\(step): element not found", file: file, line: line)
    }

    /// `message` is built only on failure: it may read an element that is gone (polish-01 fix2: `.label` on a missing
    /// element fails the test with "Failed to get matching snapshot").
    func check(
        _ condition: Bool, _ step: String, _ message: @autoclosure () -> String,
        file: StaticString = #filePath, line: UInt = #line
    ) {
        guard !condition else { return }
        let message = message()
        attachFailure(step)
        print("SCENE FAIL \(step): \(message)")
        XCTFail(message, file: file, line: line)
    }

    /// `FAIL-<step>`: screenshot, element tree of the foreground app, and SpringBoard's (system snippets, alerts).
    /// Other apps a scene drives (e.g. Messages in StoreSceneTests): considered for the foreground tree.
    var extraFailureApps: [XCUIApplication] { [] }

    func attachFailure(_ step: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = "FAIL-\(step)"
        attachment.lifetime = .keepAlways
        add(attachment)
        let foreground = (extraFailureApps + [safari, settings, shortcuts, runner, springboard])
            .first { $0.state == .runningForeground } ?? springboard
        let trees = [("", foreground), ("-springboard", springboard)]
        for (suffix, app) in trees where suffix.isEmpty || app != foreground {
            let tree = XCTAttachment(string: app.debugDescription)
            tree.name = "FAIL-\(step)\(suffix)"
            tree.lifetime = .keepAlways
            add(tree)
        }
    }

    func shot(_ name: String) {
        phase += 1
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = String(format: "PHASE-%02d-%@", phase, name)
        attachment.lifetime = .keepAlways
        add(attachment)
        print("SCENE PHASE \(attachment.name ?? name)")
    }
}

extension XCUIElementQuery {
    func matching(labelBeginsWith prefixes: [String]) -> XCUIElementQuery {
        matching(NSCompoundPredicate(orPredicateWithSubpredicates: prefixes.map {
            NSPredicate(format: "label BEGINSWITH %@", $0)
        }))
    }

    func matching(labelContainsAny parts: [String]) -> XCUIElementQuery {
        matching(NSCompoundPredicate(orPredicateWithSubpredicates: parts.map {
            NSPredicate(format: "label CONTAINS %@", $0)
        }))
    }

    func matching(labelEquals labels: [String]) -> XCUIElementQuery {
        matching(NSPredicate(format: "label IN %@", labels))
    }
}
