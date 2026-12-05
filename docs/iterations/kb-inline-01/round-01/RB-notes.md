# RB — research B notes (kb-inline-01 round 01)

Unit RB: issues #56 (profile switching), #57 (edit / redo / continue), #58 (errors / offline / no key), #59
(competitor survey). Research only; nothing in the keyboard was changed.

## Done
- `docs/research/kb-inline-01/mode-switching.md` (#56) — recommend C: the profile pill opens a tray inside the
  keyboard (2 columns, 3 on ≥ 600 pt), drop tap-to-cycle, pill stays live while listening.
- `docs/research/kb-inline-01/edit-redo.md` (#57) — recommend A: fix row after insert (Undo · Redo · Add), Redo via the
  same tray, Add = merge-and-replace; proposed invariant **KB7** (keyboard changes only its own text; Hisoyaka K9).
- `docs/research/kb-inline-01/errors-offline.md` (#58) — failure matrix; recommend B: Record key shows the path
  before the tap (KB1 made visible), a card for failures after recording (words + Insert / Try again), status for
  polish failure; open question on offline without on-device recognition.
- `docs/research/kb-inline-01/competitors.md` (#59) — 豆包, 微信, Typeless, Wispr Flow, Hisoyaka; sources with URLs;
  borrow / avoid lists.
- Mockups: `mobile/test/research/rb_keyboard_{kit,scenes,mockups_test}.dart` (opt-in), 17 scenes × light/dark +
  3 contact sheets per theme in `build/ui-review/kb-inline-01/round-01/research-b/` (not in git); 6 key images in
  `docs/research/kb-inline-01/img/` (each ≤ 215 KB).

## Tested source
Commit b4cf97b (docs + mockup code). Checks on that tree: `flutter analyze test/research` no issues,
`python3 tool/review_lint.py` all ok, `tool/test_diff.sh` no new failures (0 known), mockup test 42/42.

## How to verify
```
cd mobile && SHINSOKU_RESEARCH_RB=1 flutter test test/research/rb_keyboard_mockups_test.dart
open ../build/ui-review/kb-inline-01/round-01/research-b/sheet-56-dark.png
```

## Open questions (collected; details in each doc)
1. #56: drop tap-to-cycle? Should a manual pick expire (Wispr: 15 min)?
2. #57: is merge-on-Add needed in v1 or is append enough? "As said" in the fix row or only in Redo (overlaps
   research A)?
3. #58: offline with a cloud provider and no on-device fallback — journal + transcribe later, or refuse before
   recording? Auto-switch to on-device when offline?
4. Coordinator: adopt KB7 and the "Record key shows its path" addition to KB1 in `state_invariants.md`?

## Caveats
- Mockups are Flutter sketches with the DESIGN tokens and the keyboard's geometry, Material icons in place of SF
  Symbols; not the UIKit keyboard (tier B would be needed for the real thing).
- Competitor behaviour is from public pages; Typeless's in-keyboard mechanism and some details are marked
  [unverified]. 微信 4.0.2's WKWebView approach is user reports, not Tencent's statement.
