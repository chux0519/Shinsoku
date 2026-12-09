# zh-hant-02 T1 — "Chinese output" saves on pick

Branch `zh-hant-02-autosave`. Exact commits: see "Source state" at the end.

## Problem
TF 1.1.1 (26): a user picked Traditional (Taiwan) and got Simplified. `ChineseOutputRow.onChanged` only did
`setState`; nothing was stored until Save at the bottom of Settings, while the app (`MobileShell._providerSettings`)
and the keyboard (shared keychain) read only stored settings. The Z5 scene set the value with
`-ShinsokuSceneChineseOutput` and never went through the row.

## What changed
- `ProviderSettingsStore.saveChineseOutput(value)` writes only `provider_settings.chineseOutput`.
  Deviation from the suggested `save(_providerSettings.copyWith(...))`: if the launch load failed,
  `_providerSettings` is the defaults, and a full save would overwrite the stored keys with empty ones. Writing one
  key cannot touch anything else.
- `MobileShell._saveChineseOutput`: waits for the settings load, stores the field, then
  `_providerSettings = _providerSettings.copyWith(chineseOutput: v)` → the next app pipeline uses it; the keyboard
  reads the keychain at each Record.
- `SettingsView.onChineseOutputChanged` (required, so no caller can forget it). `_pickChineseOutput` sets the row,
  stores, and on failure reverts the row and shows the existing save-failed snackbar. No success snackbar.
- Keeping unsaved edits: `didUpdateWidget` used to re-apply every field when `providerSettings` changed, which
  would have wiped an unsaved key the moment the pick was stored. Now when old and new differ only in
  `chineseOutput` (`ProviderSettings.sameExceptChineseOutput`), only `_chineseOutput` is updated. The comparison uses
  the new `ProviderSettings.storageValues` map, which `save()` now also writes from (one field list for both).
- Save still carries `_chineseOutput`, which now always equals the stored value.
- `MobileShell.pipelineFactory` (test-only) now gets the settings the microphone pipeline would use; the two test
  call sites take `(_)`.
- `ChineseOutputRow` and the sheet's choices get semantics identifiers `settings.chinese-output` and
  `chinese-output.<as-recognized|hans|tw|hk>` for the scene (M17).
- Scene `ChineseOutputSceneTests` step 1: launches with `-ShinsokuSceneChineseOutput reset` (As recognized), then
  `pickChineseOutput("tw", …)`: Settings tab → row (must be hittable on the first screen, M07, no scrolling) → sheet
  → `chinese-output.tw` → the row shows "Traditional Chinese (Taiwan)" → Record tab (no Save) → terminate. New
  PHASE shots: `settings-chinese-output`, `chinese-output-sheet`, `settings-chinese-output-picked`. The keyboard
  steps that follow are unchanged; steps 2 (Hong Kong) and 3 (app Record) still use the launch argument.
- Rules: R14 in `docs/review_rules.md` + `tool/review_lint.py` (apply-on-pick rows must not use a bare `setState`
  `onChanged`; listed scene classes must call their UI helper). Invariant Z6 in
  `docs/design/state_invariants.md`.

## Evidence (tier A)
- `test/app/chinese_output_autosave_test.dart` (new; real `MobileShell`, in-memory secure-storage channel, stored
  `example-stored-key`): the row is hittable on the first Settings screen at 402×874 (bottom 579 pt) and carries
  its identifier; edit the key to `example-unsaved-key`, pick Taiwan, no Save → keychain `chineseOutput == 'tw'`,
  `bailianApiKey` still `example-stored-key`, the form still shows the unsaved key, no snackbar; Record → the new
  pipeline gets `chineseOutput == 'tw'` and the stored key.
- `test/features/settings_save_test.dart`: "pick Taiwan stores tw without Save" (callback called with `tw`,
  `onProviderSettingsSaved` not called, then Save carries `tw`); "a failed store reverts the row" (stays Hong Kong,
  save-failed snackbar). The old "pick Taiwan, Save stores tw" is replaced by the first.
- Mutation checks (run by hand, reverted): bare `setState` onChanged → the shell test fails (`chineseOutput` null)
  and R14 reports it; `didUpdateWidget` re-applying everything → the shell test fails (unsaved key gone).
- `flutter analyze`: no issues. `python3 tool/review_lint.py`: all ok (R01–R14). `tool/test_diff.sh`: no new
  failures (0 known).
- Scene: `with-xcode.sh 27.2 tool/ios_keyboard_scene.sh --build-only` → TEST BUILD SUCCEEDED. Not run on a
  simulator (coordinator runs `SCENE_TEST=KeyboardSceneTests/ChineseOutputSceneTests`).

## For the coordinator's scene run
- Watch `chinese-output-row-on-screen`: on iPhone Duo unfolded the Settings tab may be in the second pane; the row
  should still be on screen there, but it was only checked on the phone size in tier A.
- The Settings tab is found by the button label "Settings" and Record by "Record" (English UI forced by
  `launchRunner`).

## Source state
- `50cff41` app change + tests; the next commit on this branch adds the identifiers, scene, R14, Z6 and these notes
  (see the PR for its hash).
