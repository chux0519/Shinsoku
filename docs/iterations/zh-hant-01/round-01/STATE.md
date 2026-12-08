# zh-hant-01 round 01 — STATE (2026-12-09)
- Done: research #118; plan self-approved (user pre-approval for 1.1.1); Z2 converter core (#120, merged);
  Z3 setting + app/keyboard pipeline (#121, merged); Z4 eval (`Z4-results.md`); Z5 tier-B scene
  `KeyboardSceneTests/ChineseOutputSceneTests` (PR from `zh-hant-01-scene`, notes `Z5-notes.md`, build-only).
- Next: coordinator runs the Z5 scene (tier B), TF 1.1.1, submit.
- Open: no acknowledgements screen in the app (licence ships in `zh_hant/LICENSE`); gate-flip edge (Z3-notes).
- Verify: `flutter test test/services/zh_script_converter_test.dart test/services/zh_pipeline_test.dart
  test/features/settings_save_test.dart`, `mobile/ios/ShinsokuKeyboard/ZhScriptChecks/run.sh`, `ClientChecks`,
  `OnDeviceChecks`, `gen_zh_hant.py --check` (venv with opencc==1.4.2); host scene `chinese-output`; `test/app/live_fixture_test.dart`.
