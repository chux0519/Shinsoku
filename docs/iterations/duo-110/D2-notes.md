# duo-110 D2 — iPhone Duo keyboard switch + scene harness (issue #110)

Implementer notes. Branch `duo-110`, tier A only (no simulator booted; tier B on the Duo is the coordinator's).

## 1. Product: a way to switch keyboards on iPhone Duo (App Review 4.4.1)

**What the evidence shows** (`build/ui-review/kb-inline-01/round-02/tierc-r2/duo/LiveSceneTests/light`, Duo iOS 27.1,
outer display 466 × 678 pt): iOS reports `needsInputModeSwitchKey == false`, so our globe was hidden as on Face ID
iPhones. But the keyboard's inputView reaches the bottom of the screen (`inputView` 425 … 678 in the app's tree),
nothing is drawn below it, and neither the app nor SpringBoard has a "Next keyboard" control. The Duo has no Face ID
(Touch ID in the side button), so there is no Face-ID-style row with the globe and the mic.

**Why the extension can't just measure it:** the system row lives outside the extension's window (in the host's
keyboard window), so the extension's own geometry and safe area don't tell whether the row exists.

**Rule** (`ShinsokuKeyboard/KeyboardGlobeRule.swift`, pure):
`showsGlobe = needsInputModeSwitchKey || !systemDrawsSwitchRow(screen)`, where `systemDrawsSwitchRow` = the screen
is shaped like a Face ID iPhone (long ÷ short ≥ 2.0; every Face ID iPhone is ≈ 2.16; iPhone Duo outer ≈ 1.45, inner
≈ 1.42; iPad ≈ 1.33–1.43; home-button iPhones ≈ 1.78 and report true anyway). Unknown screen (zero) → shown: a
second globe is cosmetic, a missing one is a rejection. Screen = `view.window?.windowScene?.screen ?? UIScreen.main`.
`KeyboardViewController.updateGlobeKey` applies it in `viewWillLayoutSubviews` (so fold / unfold re-evaluates) and
logs `globe: shown=… needsSwitchKey=… screen=WxH` (category `k5a`) when the outcome changes — **tier B: check that
line on the Duo (folded and unfolded) and on iPhone 17.**

iPhone 17 is unchanged: 402 × 874 → aspect 2.17 → system row → ours hidden (as before).

**Checks**
- SessionChecks G1–G4: iPhone 17 / Pro Max portrait + landscape hidden; Duo outer, unfolded landscape + portrait
  shown; needs = true always shown (iPhone 17, SE, Duo, iPad); zero screen shown.
- RenderChecks: every canvas carries its device screen and `needsInputModeSwitchKey = false`; the run fails
  (exit 4, `GLOBE …`) unless the globe is visible (≥ 44 pt wide, inside the keyboard) on exactly the three Duo
  canvases. Store scenes stand for a 440 × 956 Face ID iPhone (globe hidden, as before).
- Lint R13 + review rule R13: globe visibility only via `KeyboardGlobeRule.showsGlobe`.

## 2. ProfileKeyboardSceneTests — profiles by id

Built-in profile names are user data in the language of the first launch (the Duo sim has 听写 / 聊天 / 检查). The
scene now works with ids (`dictation`, `chat`, `review`): step 2 opens the tray once, reads each `kb.tray.<id>`'s
label into `names`, closes it; all later checks use `name(id)` (button value, read-only value, app's selected chip,
Shortcuts pick, intent dialog). Tray cells are found and the selection checked by id. The field rule Search → Review
moved from the first seed to step 5's seed (same order of effects: the rule is only needed at the address bar), so it
is set by the name the keyboard showed. The field-rules option sheet is swiped up (≤ 4) until the option is hittable
(M20). App UI strings (Search, None, Back) stay English: the runner is launched with English arguments.

## 3. Shortcuts missing → SCENE SKIP

`SceneTestCase.appInstalled(bundleId)` asks LaunchServices (`LSApplicationWorkspace.applicationIsInstalled:`,
test runner only); nil when unavailable → assumed installed (old behaviour). `shortcutsAvailable(step:)` prints
`SCENE shortcuts installed: …` and, when missing, `SCENE SKIP <step>`.
- ProfileIntentSceneTests: skipped as a whole (`XCTSkip`).
- ProfileKeyboardSceneTests step 6 (automation via Shortcuts): skipped; step 7 then expects the last shown profile,
  Review (the field rule), read-only. **Unverified assumption** (PR4 "last known profile"): tier B on the Duo shows
  whether the read-only name is Review there.

## 4. LiveSceneTests / ensureSystemKeyboard

`nextKeyboardButton(in:)`: our `kb.globe` or a button labelled / identified "Next keyboard" (en / zh), in the app's
tree first, then SpringBoard's. Used by `ensureSystemKeyboard` (prints which control it tapped, or that none was
found) and by `globeButton()` (Safari: switchToShinsoku, restoreSystemKeyboard, loadPageThroughAddressBar). With
our globe now visible on the Duo, the Live scene's switch back to the system keyboard should go through `kb.globe`.

## Verified (tier A)

See the commit for the exact source state. SessionChecks + the other Swift checks, RenderChecks (10 languages, 0
truncations, 0 globe problems), review_lint (R13 new), flutter analyze, test_diff (no new failures),
`tool/ios_keyboard_scene.sh --build-only` (Xcode 27.2). Renders: `build/ui-review/duo-110/round-01/render*`
(`duo-*-idle-light.png` shows the globe, `iphone-idle-light.png` doesn't).

## Open for the coordinator (tier B, Duo folded + unfolded, iPhone 17)

1. Keyboard log line `globe: shown=true … screen=466x678` (folded) and `951x669` (unfolded); tapping the globe
   switches keyboards; long-press shows the input mode list. iPhone 17: `shown=false`, system row as before.
2. LiveSceneTests: `SCENE runner: next keyboard via 'kb.globe'` and no "still selected" failure.
3. ProfileKeyboardSceneTests: `SCENE profile names: …` with the Duo's names; `SCENE SKIP set-chat-automation`.
4. ProfileIntentSceneTests: `SCENE SKIP profile-intent`, test skipped.

## Round 2 (after tier B @ 96ed384)

Tier B: product globe confirmed (Duo `shown=true … 466x678`, iPhone 17 `shown=false … 402x874`). Two harness fixes:
1. `nextKeyboardButton` searched `buttons`; our globe is a `KeyboardKey` (XCUI type **Key**, `kb.globe`). Now
   `descendants(matching: .any)` in the app and SpringBoard.
2. ProfileKeyboard step 7 on Duo: with step 6 skipped, `leaveAddressBar` found no "Cancel" (Duo's editing bar has a
   ✕ Close and covers the page with the start page), so the textarea went stale and `switchToShinsoku` tapped a
   missing element. Now: Cancel / Close (en, zh); if the textarea is still not hittable, the scene page is reopened.
   `switchToShinsoku` falls back to a fresh `field()` when the passed element is gone.
Checks: scene `--build-only` (Xcode 27.2), review_lint.
