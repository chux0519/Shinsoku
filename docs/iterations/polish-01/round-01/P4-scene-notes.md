# polish-01 P4 — retired-model scene (tier B, for the coordinator)

Run: `SCENE_TEST=KeyboardSceneTests/PolishModelSceneTests tool/ios_keyboard_scene.sh <UDID> <out-dir>`
(under Xcode 27.2 for the iOS 27 simulators, see the script header). Built with `--build-only` (exit 0); not run.

## What it does (PHASE shots)
1. Runner (Debug) with `-ShinsokuSceneKeyboardFake on -ShinsokuSceneKeyboardFakePolish model_unavailable
   -ShinsokuScenePolishModel example-retired-model` → Safari, Shinsoku keyboard, Record → Stop: the fake polish fails
   as a retired model and calls the keyboard's real `KeychainKeys.writeModelUnavailable("example-retired-model")`;
   the spoken words are inserted as said, status "Model unavailable — change it in Shinsoku"
   (`PHASE-…-keyboard-model-unavailable`).
2. Runner relaunched (English) → `<scheme>://settings/post-processing` (new link: selects Settings and scrolls to
   the card, M07: no XCUITest scrolling) → the warning "“example-retired-model” was unavailable in a recent
   dictation…" (`PHASE-…-settings-model-warning`).
3. Browse models → the sheet settles (list / key rejected / network error, all fine) (`PHASE-…-browse-sheet`).
Teardown: fake off, fake polish reset, `polishModel` + the flag removed from the shared group, kill switch reset.

## Hooks (Debug only, R10)
- Keyboard: `KeyboardSceneFake.polishMode` (App Group `scene.keyboardFakePolish`), inside `#if SHINSOKU_SCENE_HOOKS`.
- Runner: `-ShinsokuSceneKeyboardFakePolish model_unavailable|reset`, `-ShinsokuScenePolishModel <id>|reset`
  (writes / deletes `provider_settings.polishModel` and the flag in the shared keychain group, pinned), in `#if DEBUG`.
- App (all builds): `settings/post-processing` deep link; the post-processing card re-reads the flag when the app
  resumes (the keyboard writes it while the app is in the background).

## Watch for
- Step 2 needs the keyboard's keychain write to land: the scene build carries
  `DKSW9646HG.net.potafree.shinsoku.dev.shared`, but signing is ad-hoc ("simulated" entitlements). If the warning is
  missing, check the keyboard log for `scene fake polish: model unavailable, flag written=false`; then run with
  `SCENE_SIGN_ARGS` for real signing.
- `-ShinsokuScenePolishModel reset` removes the dev build's stored post-processing model on that simulator (it then
  reads the migrated default again).
