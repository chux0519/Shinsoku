# Polished vs raw text in the keyboard (#54)

kb-inline-01 research A. Status: **proposal, waiting for the user's pick.** Nothing is implemented.
Mockups: `mobile/test/research/kb_inline_mockups_test.dart` (tier A sketches, Material icons for SF Symbols).

## Problem
The keyboard will insert the polished text (`/chat/completions`, the profile's intent). Polishing sometimes
changes meaning, drops a name, or translates when the person didn't want it; sometimes the person wants their
exact words (a quote, a command, code). Today neither the app nor the keyboard keeps the raw words once the
polished text exists (`DraftEntry` has only `text`; `postProcess` replaces `text`). The question: when does the
person see raw vs polished, and how do they switch with one tap?

Facts that shape the answer:
- Polishing is optional (`textTransformEnabled` + a Bailian key) and has an 8 s timeout that falls back to raw
  (`_postProcessTimeout`). KB4 already says: polish fails → insert raw + a status saying so.
- Profiles add a suffix (`commitSuffix`: space / newline / none), part of what gets inserted.
- Hisoyaka ships "What I said" as a quick fix after insert (DESIGN F1/K9) and "Back to <profile>".

## Options

### A. Insert polished; "What I said" swaps it in place afterwards (recommended)
After insert, the status row says `✓ Inserted` with a chip **What I said**. Tapping it replaces the inserted
text with the raw words; the chip becomes **Back to Dictation** (the profile name). Works only while the caret
is right after the inserted text and nothing is selected (`documentContextBeforeInput` ends with exactly what
we inserted; else the chip disappears: never delete what the person typed; Hisoyaka `KeyboardQuickFix`).
- + Zero extra taps for the common case; one tap to fix; reversible.
- + Same pattern as Hisoyaka (shared design language across our two keyboards).
- − The person sees the raw words only on request (or while polishing, see below).

| Inserted (dark) | Inserted (light) | After "What I said" |
|---|---|---|
| ![A](img/iphone-54a-inserted-dark.png) | ![A light](img/iphone-54a-inserted-light.png) | ![A spoken](img/iphone-54a-as-spoken-dark.png) |

### B. Review card with a Polished / As spoken toggle before inserting
After Stop the pane shows the polished text with a segmented control; Insert (accent) and Discard on the right.
- + The person compares before anything reaches the field.
- − An extra tap on every dictation; the 122 pt pane holds ~3 lines at 15 pt under the toggle (long text is
  cut, mockup), so comparison is weak anyway. Fits only a "review" profile (#55 B).

![B](img/iphone-54b-review-toggle-dark.png)

### C. Choose before polishing: "As spoken" while polishing
While "Polishing…" the pane shows the raw words dimmed (as the app does) and the Stop slot becomes
**As spoken**: insert the raw words now, cancel the polish. Complements A (it is not a full alternative).
- + Uses the polish wait (often 1–3 s) instead of adding a step; also an escape when polishing hangs.
- − Only useful if the person reads during the wait.

![C](img/iphone-53b-polishing-dark.png)

## Recommendation
**A + C.** Insert the polished text; show the raw words dimmed while polishing with an "As spoken" key; after
insert, one chip "What I said" ↔ "Back to <profile>". B only inside a review profile (see #55).
Needs: the keyboard keeps `spoken` and `result` for the last dictation (in memory + the extension's own
defaults, like Hisoyaka `Inserted`), and `LatestTextStore` gains the raw words so the app's Insert / history can
offer the same swap later (App Group already holds `latestText`; raw is the same class of data).
Polish failed → raw is inserted, status "Polishing failed — inserted as spoken" (KB4), no chip.

## Constraints
- **Height / layout.** The chip lives in the 28 pt status row (26 pt pill, hit area extended to 44 like the
  globe key); the status text truncates first, the profile name second (today's rule). No row added.
- **iPhone Duo.** Folded: as iPhone (the 466 pt outer width fits status + chip + profile). Unfolded: the status
  row is on the leading side of the hinge, the chip with it.
- **Light / dark.** Chip on raised; success tint only with the check icon (DESIGN §2).
- **VoiceOver.** Chip label "What I said", hint "Replaces the inserted text with your exact words"; after the
  swap announce "Replaced with what you said". Also a custom action on the status row.
- **Memory.** Two strings; negligible.
- **Correctness.** Swap = `deleteBackward` × inserted length (+ suffix) then `insertText`; only when the context
  check passes. Hosts may cut `documentContextBeforeInput` (long text) → no chip rather than a guess. Grapheme
  count must match what `deleteBackward` removes (emoji / CJK: test on device, tier B).
- **Invariants.** KB4 insert-once holds: a swap replaces, it does not insert again. New invariant proposal for
  the coordinator: "KB7 The keyboard only deletes text it inserted itself, and only while the text before the
  caret ends with exactly that text."

## Open questions for the user
1. A + C as recommended? Or should a profile be able to insert raw by default ("As spoken" profile)?
2. Wording: "What I said" / "As spoken" (Hisoyaka's words) or "Original" / "Raw"?
3. Keep the raw words in the app's history too (a "What I said" toggle on the Record screen and drafts)? That
   is an app change, separate scope.
4. How long does the chip stay: until the caret moves / typing (recommended), plus a 10 min cap as Hisoyaka?
