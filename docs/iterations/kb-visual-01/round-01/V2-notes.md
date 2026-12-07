# kb-visual-01 V2 — direction A implemented (round 01)

Branch `kb-visual-01-a` (base `kb-inline-01-int` @ 4269626). Code commit 34ee1af. Part of #95.

## What changed
- `KeyboardKey.swift`: `isCapsule` (radius = half the shorter side, capped at 24; a 48 × 48 key is a circle),
  `isIconOnly` (title not drawn, accessibility label unchanged), optional `spacing` in `init`, title + detail in
  one text block (beside the icon on horizontal keys, under it on vertical ones; an empty block is hidden so icon-only
  glyphs stay centred). SF Symbols now **regular** weight for every key (was medium).
- `KeyboardViewController.swift`: idle row = Insert · gap · Record · gap · Delete (equal gaps, centred vertically).
  Record is horizontal (mic + "Record", 8 pt gap; caption under the title on the Open Shinsoku / offline paths).
  Capsule shape on Record, Insert, Delete, space, return, Stop, As spoken, Insert (review/held), Cancel, the status
  chip. Bottom row 44 pt (was 48). Glyph sizes: Record 17, Insert/Undo 18, Delete 18, Stop 18 (were 22/17/20/20).
- `KeyboardTheme.swift`: `recordHeight` 52, `roundKeySize` 48.
- Not ported from the prototype: the `SHINSOKU_RENDER_VARIANT` switch, B/C layouts, `subtle`/`plain` styles,
  `iconTint`, `setAxis`, `setTitleFont`, the render-only globe override (the globe follows
  `needsInputModeSwitchKey` as before).
- Unchanged: fixed heights 226/216/176, status row, tray, live pane and side column, Record path labels, strings,
  VoiceOver labels/hints/values, accessibility ids, state machine.

## Sizes (pt)
| Canvas | Row width | Record | Round keys | Bottom row | Idle slot height |
|---|---|---|---|---|---|
| iPhone 402 × 226 | 386 | 193 × 52 | 48 × 48 | 44 | 126 |
| Duo outer 466 × 226 | 450 | 225 × 52 | 48 × 48 | 44 | 126 |
| Landscape 750 × 176 | 734 | 367 × 52 | 48 × 48 | 44 | 76 |

Nothing below a 44 pt hit area: Record 52 tall, round keys 48, bottom row 44 (globe/status chip keep their hit
outsets).

## Checks (on 34ee1af)
- RenderChecks, en + zh-Hans + ja, all 24 scenes × 5 canvases × light/dark: 240 images per language,
  **0 truncated labels** each. Renders: `build/ui-review/kb-visual-01/round-01/renders/` (not in git).
- SessionChecks OK (seeds 1/7/42), ClientChecks, RecoveryChecks (200 kill seeds, 0 failures), KeychainChecks,
  OnDeviceChecks, DocumentIdChecks, ResolverChecks: all passed.
- `python3 tool/review_lint.py`: all rules ok (exit 0).
- `tool/test_diff.sh`: no new failures (0 known).
- The extension was compiled only through RenderChecks (all keyboard sources, Mac Catalyst); no Xcode/simulator
  build (implementer rule). Tier B is the coordinator's (plan acceptance 5).

## Contact sheets (`img/`, row 1 light, row 2 dark)
- `a-iphone-en.png`: idle, listening, inserted (Undo + What I said), tray, Open Shinsoku.
- `a-duo-outer-en.png`: idle, polishing, review, held (connection), Redo tray.
- `a-iphone-ja.png`: idle, Open Shinsoku, offline saves, retrying, undone.
- `a-landscape-zh-Hans.png`: idle, Open Shinsoku, inserted, held (key).

## Open items
- Dark theme: the round keys are raised (#1D2224) on frame (#161A1B), low contrast as in the mockup; the glyphs carry
  them. Coordinator to judge on device.
- Icon-only Insert (`text.insert`) is the least clear glyph (research §6 A risk); VoiceOver keeps "Insert latest text".
- Duo unfolded canvases render with the same rules (no hinge split; existing K5a/K5b open item).
