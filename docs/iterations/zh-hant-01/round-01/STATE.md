# zh-hant-01 round 01 — STATE (2026-12-09)
- Done: research #118; plan self-approved (user pre-approval for 1.1.1); Z2 converter core (#120, merged);
  Z3 setting + app/keyboard pipeline (PR from `zh-hant-01-z3`, notes `Z3-notes.md`).
- Next: Z4 eval (coordinator runs `tool/zh_hant_eval.py`, with and without `--no-line`), tier B, TF 1.1.1, submit.
- Open: no acknowledgements screen in the app (licence ships in `zh_hant/LICENSE`); gate-flip edge (Z3-notes).
- Verify: `flutter test test/services/zh_script_converter_test.dart test/services/zh_pipeline_test.dart
  test/features/settings_save_test.dart`, `mobile/ios/ShinsokuKeyboard/ZhScriptChecks/run.sh`, `ClientChecks`,
  `OnDeviceChecks`, `gen_zh_hant.py --check` (venv with opencc==1.4.2); host scene `chinese-output`.
