# kb-visual-01 — lighter idle keyboard (direction A "Pill")

Issue #95. Research: [docs/research/kb-visual-01/keyboard-visual.md](../../research/kb-visual-01/keyboard-visual.md).
User decision 2026-12-07: direction **A**. Base branch: `kb-inline-01-int` (ships with kb-inline-01).

## Scope
Only the **idle** contents of the keyboard and key styling change. Unchanged: fixed heights (226/216/176), status row,
profile tray, live pane + side column for every K5a/K5b state, Record path label, strings, VoiceOver labels, state
machine (KB1–KB7).

## Units
- **V2 — implement A** (one worker, default model Opus: keyboard extension, native layout).
  - Idle slot: Record = accent capsule 52 pt tall, ~half width, mic 17 pt regular + "Record" 15/600 side by side,
    centred in the 122 pt slot. Insert (→ Undo) and Delete = 48 pt round icon-only keys on raised colour.
  - Bottom row 44 pt (today 48); space/return as capsules. Side-column keys: corner radius capped at 24.
  - SF Symbols regular weight, 16–18 pt (today medium 20–22).
  - Port from prototype `kb-visual-proto@566546d`, but as the real layout: no `SHINSOKU_RENDER_VARIANT` switch, no B/C
    code, no dead key styles.
  - Landscape (176) and Duo outer use the same rules; nothing truncated, nothing overlapping.

## Acceptance
1. RenderChecks (Mac Catalyst, tier A): iPhone, Duo outer, landscape × light/dark × idle, listening, polishing,
   review, held, retrying, inserted (Undo + What I said), Redo, tray, recovered card, Record-path (Open Shinsoku).
   Every scene renders; 0 truncated labels (en + zh-Hans + ja); matches the A mockup.
2. Touch targets: Record ≥ 52 tall, round keys 48 × 48, bottom row 44; nothing below 44 hit area.
3. VoiceOver labels and traits unchanged (Insert stays "Insert latest text").
4. All existing Swift checks (Session/Client/Recovery/Keychain/OnDevice/DocumentId/Render) pass;
   `python3 tool/review_lint.py` passes; `tool/test_diff.sh` shows no new failures.
5. Coordinator tier B: one simulator run (iPhone 17) of idle → record → insert with the dev keyboard; screenshots under
   `build/ui-review/kb-visual-01/round-01/iphone17/`.

## DESIGN changes (coordinator, after user OK)
| Rule | Change |
|---|---|
| §3 Radii | "Keyboard keys may be capsules (Record, space, return); round icon keys are circles." |
| §6 "Record (largest key)" | Read as "most prominent key": the only accent-filled key. |
| §6 primary row | Insert/Undo and Delete may be icon-only in the keyboard; VoiceOver labels required. |

## Rounds
At most 3 implement → accept → review rounds, then ask the user. STATE in `round-NN/STATE.md`.
