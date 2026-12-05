# Insert flow and undo in the keyboard (#55)

kb-inline-01 research A. Status: **proposal, waiting for the user's pick.** Nothing is implemented.
Mockups: `mobile/test/research/kb_inline_mockups_test.dart` (tier A sketches, Material icons for SF Symbols).

## Problem
With recording inside the keyboard, what happens on Stop? Insert right away (fast, but a wrong result lands in
the field) or show it first (safe, but one more tap every time)? And once inserted, how does the person take it
back? Today: the app records, the keyboard's Insert key pastes the latest text, and the person deletes with
Delete (word mode on hold). There is no undo, and `UITextDocumentProxy` has no undo API: the keyboard can only
`deleteBackward()` and `insertText()`.

Facts that shape the answer:
- Profiles already have **Auto commit** ("Insert without a review step", `VoiceProfile.autoCommit`); the
  built-in **Review** profile has it off. The mobile app doesn't use the flag yet (only the profile editor).
- KB4: a dictation inserts exactly once, into the field it was made for; if the keyboard was dismissed or the
  host changed, nothing is inserted and the text becomes the latest dictation (Insert key, app).
- `commitSuffix` (space / newline / none) is part of the inserted text.
- Hisoyaka: "Done inserts right away", then quick fixes Undo · What I said · another profile while the caret is
  right after the inserted text (DESIGN F3 / K9).

## Options

### A. Insert on Stop (after polishing), then Undo (recommended as the default)
Stop → Polishing… → the text is inserted, success haptic, status `✓ Inserted`. While the caret is right after
the inserted text, the **Insert key turns into Undo** (same place, same size: the person's thumb is already
there). Undo deletes exactly what was inserted; the key turns back into **Insert**, status "Removed — Insert puts
it back" (the dictation stays the latest, KB3 journal kept until inserted or discarded). Typing, moving the
caret, or 10 min → Undo goes away (Insert key returns to today's "Already inserted").
- + One tap per dictation (Record → Stop), like the system dictation; mistakes are one tap away.
- − A wrong polish lands in the field (mitigated by #54 "What I said" and Undo).

| Inserted | After Undo |
|---|---|
| ![A](img/iphone-54a-inserted-dark.png) | ![A undo](img/iphone-55a-undone-dark.png) |

### B. Review, then insert
Stop → the pane shows the result; **Insert** (accent) and **Discard**. Nothing reaches the field until Insert.
- + Nothing wrong ever lands; good for sensitive messages (send-on-return chat fields).
- − Two taps every time; the pane shows ~4 lines (long text can't really be reviewed in a keyboard).

![B](img/iphone-55b-review-dark.png)

### C. Insert the spoken words at once, replace with the polished text when ready
Stop → raw words inserted immediately; status "Inserted as spoken · polishing…"; when polish returns, the text
is replaced in place (only if the caret is still right after it; else it stays raw and the chip offers the
polished version).
- + Fastest perceived latency.
- − The field changes under the person's eyes (they may already be typing or have tapped send); two writes to
  the host per dictation; harder to keep KB4's "insert once" readable. Messages with send-on-return could send
  the raw text.

![C](img/iphone-55c-raw-then-replace-dark.png)

## Recommendation
**Follow the profile's Auto commit:** on → A (insert on Stop + Undo), off → B (review then insert). Default
profiles: Dictation / Chat / translation = A, Review = B. This reuses an existing, already-explained setting
instead of a new one. Reject C (moving text under the caret, send-on-return risk).
Undo rules (now invariant **KB7** in `docs/design/state_invariants.md`, user 2026-12-05; shared with #54):
1. Undo / swap deletes only what the keyboard itself inserted (text + suffix), and only while
   `documentContextBeforeInput` ends with exactly that text and `selectedText` is empty.
2. If the host reports less context than the inserted text (iOS may cut it for long text), no Undo: never a
   blind `deleteBackward` count.
3. Undo does not delete the dictation: Insert puts it back; the journal (KB3) follows today's rules.
4. A dismissed keyboard / new host forgets Undo (the record lives in the extension's own defaults with a
   timestamp, so a reloaded keyboard in the same field still has it, as Hisoyaka does).

## Constraints
- **Height / layout.** No new row: Undo reuses the Insert key; review reuses the #53 pane (Insert in the Stop
  slot, Discard in the Cancel slot). Landscape: same keys, the pane is 2 lines.
- **iPhone Duo.** Folded: iPhone rules. Unfolded: the review pane on the leading side of the hinge, Insert /
  Discard on the trailing side (as the #53 hinge mockup).
- **Light / dark.** Insert in review = accent (the one primary action); Undo = raised like Insert today.
- **VoiceOver.** The key's label changes Insert ↔ Undo; announce "Inserted. Undo available." once; Undo hint
  "Removes the text just inserted". Review: focus moves to the pane, then Insert.
- **Haptics.** Success notification on insert only (DESIGN §4); none on Undo.
- **Memory.** Negligible (one record).
- **Host differences.** Some fields return a short `documentContextBeforeInput` (search bars, some web views,
  secure fields return nothing). Undo then simply isn't offered. Tier B check list: Notes, Messages, Safari
  address bar, a WKWebView field, WeChat.
- **Send-on-return fields.** With A the text lands but is not sent (we insert text, never "\n" unless the
  profile's suffix is newline: the Chat profile ends with a newline; whether a host treats an inserted "\n" as
  send is [unverified]: check on device, tier B).

## Open questions for the user
1. Tie the flow to the profile's Auto commit (recommended), or one global keyboard setting?
2. Undo on the Insert key (recommended), or a separate "Undo" chip in the status row next to "What I said"?
3. Undo lifetime: until the caret moves / typing, capped at 10 min (Hisoyaka) — OK?
4. Chat profile's newline suffix in chat apps: keep, or strip the trailing newline when inserting from the
   keyboard (risk of an accidental send in some apps)?
