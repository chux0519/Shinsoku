# zh-hant-01 round 01 — STATE (2026-12-09)
- Done: research #118; plan self-approved (user pre-approval for 1.1.1); Z2 converter core (PR, branch
  `zh-hant-01-z2`, notes `Z2-notes.md`).
- In progress: Z3 setting + pipeline (branch `zh-hant-01-z3` from Z2).
- Next: Z4 eval (coordinator runs `tool/zh_hant_eval.py`), tier B, TF 1.1.1, submit.
- Open: no acknowledgements screen in the app (licence ships in `zh_hant/LICENSE`).
- Verify Z2: `flutter test test/services/zh_script_converter_test.dart`,
  `mobile/ios/ShinsokuKeyboard/ZhScriptChecks/run.sh`, `gen_zh_hant.py --check` (venv with opencc==1.4.2).
