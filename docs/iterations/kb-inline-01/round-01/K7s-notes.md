# K7s notes — simulator scene tests (XCUITest) for the new keyboard

Unit K7s of kb-inline-01 (issue #60). Branch `kb-k7-scenes`, PR into `kb-inline-01-int`. Implementer: Opus.
Build-only here (no simulator); the coordinator runs the scenes and sends results.

## What the coordinator's run showed, and why
1. **Run 1 — wrong keyboard.** The release-id app (`net.potafree.shinsoku`) was still installed next to the dev
   flavor: two keyboards named "Shinsoku", the scene drove the old one (old App Group).
   Fix: `tool/ios_keyboard_scene.sh` uninstalls the other flavor (`<id>` ↔ `<id>.dev`; its keyboard goes with it)
   before installing; `SCENE_KEEP_OTHER_FLAVOR=1` keeps it (warns). Scenes no longer match the keyboard by name.
2. **Run 2, light — false "added".** `FAIL-shinsoku-in-keyboards-list`: in Add New Keyboard the Shinsoku row sat at
   y≈1790/2622, under iOS 27's floating Search bar; the tap hit the bar, the sheet stayed open, and
   `require(keyboardCell())` matched the sheet's own "Shinsoku" row (label prefix). PHASE-01 "keyboard-added" shows
   the still-open sheet. Settings › Keyboards then had no Shinsoku row.
   Fix: rows are found by bundle id — the Add list row's identifier is the **app** id
   (`net.potafree.shinsoku.dev`), the Keyboards row's is the **extension** id (`…dev.keyboard`), both seen in the
   run's logs/trees. The add row is scrolled into the band between the sheet header and the search bar
   (`tapClearOfSearchBar`, slow held drags) before the tap, and the tap counts only once the sheet has closed (up to
   3 tries). The script also waits (≤ 30 s) for pluginkit to list the keyboard after install and fails otherwise.
3. **Run 2, dark + other scenes — keyboard "not found".** The Shinsoku keyboard was up (its log has two
   `viewWillAppear`; the globe's value was "Shinsoku"), but the scene looked for a key labelled "Record". Since K5b
   the Record key is labelled **"Open Shinsoku"** whenever the tap goes to the app (Full Access off, no key, kill
   switch, low memory, mic denied). The scene cycled the globe away each time.
   Fix: every key, the status label, the pane, the profile button and the tray carry an `accessibilityIdentifier`
   (`kb.record`, `kb.insert`, `kb.delete`, `kb.space`, `kb.return`, `kb.globe`, `kb.stop`, `kb.asSpoken`,
   `kb.reviewInsert`, `kb.cancel`, `kb.chip`, `kb.profile`, `kb.status`, `kb.pane`, `kb.tray`, `kb.tray.<profile id>`,
   `kb.tray.all`, `kb.tray.close`). Scenes match `kb.record` OR a keyboard **key** labelled Record / Open Shinsoku
   (en + zh-Hans) — key type only, so the app's Record tab never matches. Identifiers are not user-visible and not
   spoken by VoiceOver; same in Release.
4. **Simulator reality for the new idle state.** No provider key on the simulator → the idle status is "Add a
   recognition key in Shinsoku", not "Ready", and Record opens the app. `os_proc_available_memory` in a simulator
   extension is not a meaningful budget either. Hence the scene fake (below) for every step that needs the
   in-keyboard path.

## Scene fake (Debug only)
- Flag `SHINSOKU_SCENE_HOOKS`: `ShinsokuKeyboard/Version.xcconfig` sets
  `SWIFT_ACTIVE_COMPILATION_CONDITIONS[config=Debug] = $(inherited) SHINSOKU_SCENE_HOOKS`. The keyboard target has
  no `DEBUG` condition at all (checked in the pbxproj), so `#if DEBUG` would never compile in. No pbxproj change.
- App switch: Runner (Debug) `-ShinsokuSceneKeyboardFake on|off` → App Group bool `scene.keyboardFake`;
  `-ShinsokuSceneRecordInKeyboard YES|NO|reset` → the kill switch `kb.recordInKeyboard` (reset = removed = on, as
  Dart never rewrites it at launch). In `AppDelegate.applySceneLaunchArguments` (`#if DEBUG`).
- Keyboard (`KeyboardDictationController.swift`, end of file, all inside `#if SHINSOKU_SCENE_HOOKS`):
  `KeyboardSceneFake` (flag read at each appearance), `KeyboardSceneRecorder` (real `WebAudioRecorder`, or 100 ms
  chunks of silence on a timer while the fake is on; stop/flush like the page), `KeyboardSceneFakeBackend` (partial
  "Scene words" at 0.5 s, final "Scene words from the keyboard" at 1 s, `.done` after the audio ends, polish →
  "Scene text, polished." after 0.3 s). `KeyboardViewController.sceneFakePlan`: route cloud, key and memory count
  as present; **kill switch, Full Access and mic-denied stay real**; a profile is always there so it polishes.
- Seam in shipping code (all builds): `protocol KeyboardAudioCapture` (start/stop/stopNow + the two callbacks),
  `WebAudioRecorder` conforms; the controller holds `KeyboardAudioCapture`. Behaviour unchanged.
- Lint **R10** (`tool/review_lint.py`, `docs/review_rules.md`): any `-ShinsokuScene…`, `scene.keyboardFake`,
  `KeyboardScene(Fake|Recorder)` or `SHINSOKU_SCENE_HOOKS` line in Runner / keyboard Swift must sit in an active
  `#if DEBUG` / `#if SHINSOKU_SCENE_HOOKS` branch; the flag may appear in build settings only as the
  `[config=Debug]` line in an xcconfig. Mutation-checked: unguarding one call → 1 problem; adding an unconditional
  xcconfig line → 1 problem. New reading rule **M17** (find keys by id, Settings rows by bundle id, tap clear of the
  search bar).

## Scenes
- `KeyboardSceneTests` (updated): Full Access off → Record key "Open Shinsoku", status "Turn on Full Access to
  insert"; edit keys by id; Full Access on + fake on + latest reset → Record, "Ready"; Insert → "Nothing yet — tap
  Record"; seeded latest → "Latest text ready" → Inserted → Inserted again; then fake off: the simulator has no
  provider key → Record key "Open Shinsoku" with caption "to add a key", status "Add a recognition key in Shinsoku"
  (asserted, coordinator 2026-12-06; a simulator with a dev key saved fails here); deep links cold/warm unchanged.
- `InlineDictationSceneTests` (new class, in `KeyboardSceneTests.swift` so the test target needs no pbxproj entry):
  Record → pane with the words, Stop + Cancel, status "Listening…" → Stop → "Scene text, polished. " in the field,
  "Inserted", Insert key = Undo, chip "What I said" → spoken words replace it, "As said" → Undo removes it, "Removed —
  Insert puts it back" → Insert puts it back (Undo again) → Record again + Cancel while listening: field unchanged,
  "Cancelled — Insert puts it back" → kill switch off: Record key "Open Shinsoku", caption "records there" → tap →
  this build's app (dev scheme) in front on Record with a dictation status. Teardown: fake off, kill switch reset.
- `ProfileKeyboardSceneTests` (updated): tap opens the tray (all 4 built-ins, the shown one selected) → pick Chat;
  long-press opens it → pick Review; ✕ closes without change; pick Chat. Record goes to the app (seed sets the kill
  switch off), PR1 check unchanged. Read-only: tap → "Turn on Full Access to switch profiles", no tray on tap or
  long-press (was a soft "menu" check; the soft-failure mechanism is gone with the menu). Teardown resets the kill
  switch.
- `LiveSceneTests`: unchanged; it only failed on the keyboard detection, fixed in SceneSupport.
- `SceneSupport.keyboardZhHans` regenerated from `tool/i18n/native.json` (98 keyboard strings; two stale ones
  dropped); `variants` also knows "Back to …" and "Field rule: …".

## How to run (coordinator)
Simulator `iPhone 17` 9080FE77-1FF9-49A1-B165-55DCA4ECED64, booted by you; Xcode 27.2 wrapper as before. The first
scene installs the build and removes the other flavor's app.
```
cd /Volumes/ZT/repos/Shinsoku-wt/<worktree on this branch>
for t in KeyboardSceneTests InlineDictationSceneTests ProfileKeyboardSceneTests LiveSceneTests; do
  SCENE_TEST=KeyboardSceneTests/$t bash /Volumes/ZT/dev/Xcode/with-xcode.sh 27.2 \
    bash tool/ios_keyboard_scene.sh 9080FE77-1FF9-49A1-B165-55DCA4ECED64 \
    build/ui-review/kb-inline-01/round-01/sim-k7s/$t 2>&1 | tee /tmp/kb-scene-k7s-$t.log
done
```
Each run rebuilds (the script always does build-for-testing); to save time you may run only the first with a fresh
build — the others rebuild incrementally. Send me: the console logs `/tmp/kb-scene-k7s-*.log` (they include the
SCENE lines) and the `FAIL-*` files of any failed look.

## Checks — exact source state `11a7406` (code; this notes commit follows)
- `tool/ios_keyboard_scene.sh --build-only` under Xcode 27.2: `** TEST BUILD SUCCEEDED **`, 0 errors, no warnings
  in ShinsokuKeyboard / KeyboardSceneTests; App Group entitlements present on app and appex.
- Debug appex contains the fake (`strings` finds `scene.keyboardFake` / the fake text); `xcodebuild -target
  ShinsokuKeyboard -sdk iphoneos -configuration Release CODE_SIGNING_ALLOWED=NO`: BUILD SUCCEEDED, **0** hits.
- `swiftc -typecheck` keyboard sources, iOS 15, Swift 5 and 6, with and without `SHINSOKU_SCENE_HOOKS`, and the
  RenderChecks configuration (`SHINSOKU_HOST_RENDER`, Catalyst): no diagnostics in K7s code (only the existing
  KeyRepeater Swift 6 warnings).
- `SessionChecks` (seeds 1/7/42), `ClientChecks`, `OnDeviceChecks`: pass.
- `python3 tool/review_lint.py`: all ok (R10 new; mutation-checked as above).
- `tool/test_diff.sh`: no new failures (0 known). No Dart changed, so `flutter analyze` was not needed.
- Not run here: the scenes themselves (simulator = coordinator).

## Decisions (coordinator, 2026-12-06)
1. The script uninstalls the other flavor by default (the simulators are dedicated); `SCENE_KEEP_OTHER_FLAVOR=1`
   keeps it.
2. `KeyboardSceneTests` 7b asserts the no-key state (it no longer only logs it).

## Round 2 (coordinator sim run on 9aff81a, iPhone 17 iOS 27.2)
KeyboardSceneTests PASS (34 phases), InlineDictationSceneTests PASS (26), LiveSceneTests PASS (22).
ProfileKeyboardSceneTests FAIL `tray-open-cells`: the 4th built-in is "Translate -> EN" on that simulator (its name
follows the region defaults; "ZH -> EN" elsewhere). Fix: the tray check no longer lists every built-in by name. It
asserts that the three profiles the scene picks (Dictation, Chat, Review) are there, that every cell has a name and
that exactly the expected profile is selected, and it logs the whole list (`SCENE tray-…: tray [...]`). The test
runner cannot read the App Group, so it can't take the names from there; a seed would change the profiles PR1/PR2
are checked against.

## Round 3 (coordinator light run on 24e3ca7)
Tray checks pass (`tray [Dictation, Chat, Review, Translate -> EN]`). `tray-open-chat … selected ["Review"]` is
intended: that tray opens while Review is still the current profile, then the scene picks Chat.
New FAIL `set-chat-dialog`: **not the dev flavor and not flakiness.** Since i18n-01 I4 (`1707f58`), Shortcuts' Shinsoku
section has a ready-made tile per profile (PHASE-12/13: Set Profile, Dictation, Chat, Review, Translate -> EN). After
tapping Set Profile, the picker wait (`label == "Chat"`, any element) immediately matched the section's own **Chat
tile**, tapped its label (the container does not react), and no intent ran, so no dialog. The scene predates I4.
Fix (`SceneSupport.runAppShortcut`, also used by ProfileIntentSceneTests): with a `pick`, the per-profile tile's
button runs when the tile exists (the same Set Profile intent, profile filled in, still an automation source);
otherwise Set Profile + the picker as before.

## Round 4 — merged kb-inline-01-int (175a899, with #87 crash fix)
Conflicts only in `docs/review_rules.md` and `tool/review_lint.py` (both sides appended): kept both, R10/M17 (K7s)
then R11/M18 (#87). The merge also split R10's final `return problems`, which made the rule return None; I restored
it. Lint: all 11 rules ok. SessionChecks OK (incl. D1–D5). Build-only TEST BUILD SUCCEEDED; the Debug appex still
carries the scene fake.
