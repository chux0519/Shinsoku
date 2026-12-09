# zh-hant-01 round 01 — STATE (2026-12-09)
- Done: research #118; plan self-approved (user pre-approval for 1.1.1); Z2 converter core (#120); Z3 setting +
  app/keyboard pipeline (#121); Z4 eval (`Z4-results.md`, #122); Z5 scene (#123); 1.1.1 text (#124); scene fixes
  from the matrix run (#125); site FAQ (potafree.net #12, deployed 2026-12-09, version 65c6fbcc).
- Tier C (source cbdf5c9 = main after #125): 7 scene suites × iPhone 17 + iPhone Duo, light + dark, all green
  (`build/ui-review/release-111/<device>/<Suite>`). Two wrong assertions in the Z5 scene were fixed: the
  pane's VoiceOver value leaves out the live tail while listening (by design), and the Hong Kong insert can land
  before leftover text when the delete hold does not clear the field.
- TestFlight 1.1.1 (26) uploaded 2026-12-09 (delivery 255e10f2), version bump #126.
- Submitted: 1.1.0 was approved and released (READY_FOR_DISTRIBUTION, 2026-12-09); user chose to wait for it.
  ASC version 1.1.1 created (436f6efb, AFTER_APPROVAL), what's new pushed (10 locales), build 26 submitted
  2026-12-09 (review submission 48916a30), state WAITING_FOR_REVIEW.
- Next: watch App Review; it releases itself after approval.
- Open: no acknowledgements screen in the app (licence ships in `zh_hant/LICENSE`); gate-flip edge (Z3-notes).
- Verify: `flutter test test/services/zh_script_converter_test.dart test/services/zh_pipeline_test.dart
  test/features/settings_save_test.dart`, `mobile/ios/ShinsokuKeyboard/ZhScriptChecks/run.sh`, `ClientChecks`,
  `OnDeviceChecks`, `gen_zh_hant.py --check` (venv with opencc==1.4.2); host scene `chinese-output`;
  `test/app/live_fixture_test.dart`; `SCENE_TEST=KeyboardSceneTests/ChineseOutputSceneTests tool/ios_keyboard_scene.sh`.
