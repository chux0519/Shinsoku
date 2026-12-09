# profile-templates-01 round 01 — STATE (2026-12-09)
- Done: #138 merged (source b92475e): Add profile → Blank / Translate to… (9 targets, one 中文 = Simplified Chinese;
  script comes from the global Chinese output setting), prefilled new-profile editor (fresh id at Save), Duplicate
  (Pro-gated). Tier A by T1 (analyze, lint, test_diff, 10 new tests, host renders); coordinator reviewed renders.
- Tier B (coordinator, b92475e): ProfileKeyboardSceneTests + ProfileIntentSceneTests on iPhone 17, PASS
  (`build/ui-review/profile-templates-01/round-01/tierB-iphone17`).
- Next: ships in 1.1.3 (tier C before submission); CJK glyphs only checked on device/simulator, host renders show tofu.
- Open: non-English strings are worker translations, not reviewed by native speakers.
