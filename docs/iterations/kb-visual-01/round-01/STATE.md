# kb-visual-01 round-01 STATE (2026-12-07)

- Done: research V1 (#96); user chose A; plan + DESIGN changes (#97, user OK); V2 implementation (#98) merged into
  `kb-inline-01-int`. Tier A by worker on 34ee1af: RenderChecks en/zh-Hans/ja, 0 truncated; Swift checks, lint,
  test_diff clean.
- Tier B (coordinator, int @ b4e86f3, iPhone 17 iOS 27.2, zh-Hans simulator): InlineDictationSceneTests light + dark,
  13/13 PHASEs each (idle, listening, inserted, as-said, undo, reinsert, cancel, kill switch off → app recording).
  Evidence: `build/ui-review/kb-visual-01/round-01/iphone17/` (main checkout, not in git).
- Review: capsule Record + round icon keys read well in both themes; dark round keys low contrast but visible
  (as mockup) — accepted; revisit after user's device impression.
- Next: ships with the kb-inline-01 TestFlight / merge to main after the user's device check.
- Open: none. Not covered: Duo unfolded (no hinge split yet, K5a/K5b item).
