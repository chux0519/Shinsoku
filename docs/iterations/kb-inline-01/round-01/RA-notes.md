# RA — research A: keyboard interaction (#53, #54, #55) — implementation notes

## Done
- `docs/research/kb-inline-01/live-preview.md` (#53): A status-line ticker · **B live-text pane in place of
  Insert + Record (recommended)** · C marked text in the host field.
- `docs/research/kb-inline-01/polished-vs-raw.md` (#54): **A insert polished + "What I said" swap chip** · B
  review card with a toggle · C "As spoken" key while polishing; recommended A + C.
- `docs/research/kb-inline-01/insert-flow-undo.md` (#55): A insert on Stop + Undo on the Insert key · B review
  then insert · C raw first, replaced by polished; recommended: follow the profile's existing **Auto commit**
  flag (on → A, off → B), reject C. Proposes invariant KB7 (delete only what the keyboard inserted, only
  while the context before the caret ends with it) for the coordinator.
- Mockups: `mobile/test/research/kb_inline_mockups_test.dart`, opt-in (`SHINSOKU_RESEARCH_RENDER=1`), Flutter
  sketches at the real keyboard size (iPhone 17 402 × 226, landscape 874 × 176 with 62 pt insets, iPhone Duo
  outer 466 and unfolded 951 with a fake centre hinge), light + dark, 32 renders. 17 key images (≤ 70 KB each)
  committed under `docs/research/kb-inline-01/img/`.
- Nothing implemented in the keyboard; DESIGN.md untouched.

## Tested source
Commit 4738d9f (branch `kb-research-a`) plus this notes file.
- `python3 tool/review_lint.py`: all ok.
- `cd mobile && flutter analyze --no-pub`: no issues.
- `tool/test_diff.sh`: no new failures (0 known); the mockup test is skipped by default.

## How to verify
```
cd mobile && SHINSOKU_RESEARCH_RENDER=1 flutter test --no-pub test/research/kb_inline_mockups_test.dart
open ../build/ui-review/kb-inline-01/round-01/research-a/iphone
```

## Limits of the evidence
- Tier A sketches, not the UIKit keyboard: Material icons instead of SF Symbols, host app is a drawn strip.
- Duo hinge position is the host review's fake centre line; real display-feature data is tier B.
- Host behaviour (marked text, `documentContextBeforeInput` length, "\n" as send) is [unverified] → tier B list
  in insert-flow-undo.md.

## Open questions (for the user, also in each doc)
1. #53: pane (B) vs status line (A) as the first step; live words in landscape; profile switch while recording.
2. #54: A + C; wording "What I said" / "As spoken"; keep raw in the app's history too (app scope).
3. #55: tie to the profile's Auto commit; Undo on the Insert key vs a chip; Undo lifetime; Chat's newline suffix.
4. ~~DESIGN exception~~ and KB7: approved by the user 2026-12-05 (PR #66); docs reference them. Still open: pane
   scrolling (DESIGN allows it, mockups show last lines only).

## Round 2 (coordinator review of #64)
- Pane: the top fade made committed text look dimmed (read as pending before committed). Removed; dimmed = pending
  only, committed always first; long text keeps whole lines from the end behind a leading "…".
- iPhone Duo renders (folded, unfolded): keys and pane now use the full keyboard width. iPhone landscape keeps the
  62 pt side safe-area insets on purpose (today's keyboard pins to `safeAreaLayoutGuide`, as the system keyboard).
- All 32 renders regenerated, images in `docs/research/kb-inline-01/img/` refreshed; flutter analyze clean, lint ok.
