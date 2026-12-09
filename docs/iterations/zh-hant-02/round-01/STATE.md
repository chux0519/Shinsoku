# zh-hant-02 round 01 — STATE (2026-12-09)
- Cause (user report, TF 26): Settings › Chinese output was stored only by the Save button; the user picked
  Traditional (Taiwan) without saving and got Simplified. Confirmed by the user (works after Save).
- Done: #129 the pick stores only `chineseOutput` (unsaved form edits stay unsaved), R14 + Z6; scene
  `ChineseOutputSceneTests` now picks in the Settings UI without Save — green on iPhone 17 and iPhone Duo, light +
  dark (`build/ui-review/zh-hant-02/round-01`, source = PR head dd9cf97). Store text #130 (version 1.1.2).
  TestFlight 1.1.2 (27) uploaded 2026-12-09 (delivery 0da8b968), bump #131.
- User decisions: no new profile, no visible prompt line in the profile editor.
- Next: after 1.1.1 is approved: create ASC 1.1.2, `store_metadata.py push --apply`, `asc_submit.py --build 27`
  (submission needs the user's OK).
