# Z5 — tier-B scene for Chinese output (implementation notes)

Part of #117. Branch `zh-hant-01-scene`. Scene: `SCENE_TEST=KeyboardSceneTests/ChineseOutputSceneTests
tool/ios_keyboard_scene.sh <UDID> <out-dir>` (coordinator only; not run here).

## What
- **Strings from one place:** `tool/gen_zh_hant.py` writes `mobile/test/fixtures/zh_hant/scene.json`. It holds the fake
  recognizer's events (Simplified, with 软件 / 视频 / 头发; the last sentence arrives at Stop) and, for tw and hk, the
  converted live preview per event and the delivered text (reference `LiveMapper`).
  Taiwan: 這個軟體可以剪影片。我昨天去剪了頭髮，感覺很好。 Hong Kong: 這個軟件可以剪視頻。我昨天去剪了頭髮，感覺很好。
- **Debug-only hooks (R10):**
  - Runner `#if DEBUG`: `-ShinsokuSceneChineseOutput tw|hk|hans|reset` writes `provider_settings.chineseOutput` to
    the shared keychain, as Settings + Save would. `-ShinsokuSceneKeyboardFakeScript zh|reset` sets the App Group
    string `scene.keyboardFakeScript`.
  - Keyboard `#if SHINSOKU_SCENE_HOOKS`: `KeyboardSceneFake.zhEvents`. `KeyboardSceneFakeBackend(script:)` sends one
    event every 0.8 s, and the last final at Stop. Its polish returns the input unchanged. The scene fake plan wraps
    the fake backend with `ZhScriptBackend.wrap`, like `KeyboardBackendFactory`, so the scene exercises the real
    conversion.
- **App:** new streaming fixture `test/fixtures/streaming/bailian_zh_scene.json` (+ `debug_live_fixtures.dart`
  regenerated). `LiveFixturePipeline(chineseOutput:)` gets the stored setting from `mobile_shell`.
- **Scene `ChineseOutputSceneTests`** (in `KeyboardSceneTests.swift`, no project change), keys by identifier (M17):
  1. Keyboard, Taiwan: PHASE `kb-tw-live-clause` (finished clause converted), PHASE `kb-tw-live-pending` (open
     sentence converted as pending), never a Simplified character in the pane. Stop → the field ends with exactly
     the Taiwan text + " " (PHASE `kb-tw-inserted`).
  2. Keyboard, Hong Kong once: PHASE `kb-hk-live-clause`, then `kb-hk-inserted` (exact Hong Kong text + " ").
  3. App Record screen, Taiwan (`bailian_zh_scene`): PHASE `app-tw-live-clause`. Stop → the area equals the Taiwan
     text exactly (PHASE `app-tw-done`).
  4. Teardown resets the fake, the script, the setting and the kill switch.
- **Drift guards:**
  - `zh_script_converter_test.dart` "scene strings in Swift match scene.json" (fake events + scene expectations).
  - `live_fixture_test.dart`: `bailian_zh_scene` equals the scene events. Replayed with tw / hk, it shows every
    `scene.json` step, never a Simplified character, and the final text.

## Evidence (source = this branch at the notes commit)
| Check | Result |
|---|---|
| `flutter analyze`, `review_lint.py`, `gen_zh_hant.py --check` | clean |
| `tool/test_diff.sh` | no new failures (0 known) |
| Swift checks | all pass (Client incl. the new streaming fixture, DocumentId, Keychain, OnDevice, Recovery, Render [en], Resolver, Session, ZhScript) |
| scene `--build-only` (Xcode 27.2) | TEST BUILD SUCCEEDED |

## Risks for the run
- App step: the Record screen reads the stored setting at launch; the scene waits 1 s after "Ready to record". If
  the area shows Simplified, the setting was not loaded yet (the failure message shows the text).
