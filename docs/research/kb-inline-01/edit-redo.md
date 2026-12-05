# kb-inline-01 research #57 — edit, redo, continue speaking

Research B, 2026-12-05. No implementation until the user picks (plan.md, research sub-issue 5). Related: research A
covers live preview, polished vs raw ("As said"), and auto-insert vs review (sub-issues 1–3); this doc assumes
KB4's default — **insert once, right after the dictation finishes** — and asks what can be done with the text after.

## Problem
Once the keyboard records and polishes in place, three needs come up right after an insert:
1. **Undo** — wrong profile, wrong field, or simply "not that".
2. **Redo with another profile** — the same spoken words, polished differently (Chat instead of Dictation,
   translated), without speaking again.
3. **Continue speaking** — "…and bring the slides": add to the same text. Either *append* a second dictation after
   the first, or *merge*: polish both parts together and replace the first insert with one coherent text.

What the keyboard can and cannot do (UIKit `UITextDocumentProxy`):
- It can delete backward and insert at the cursor. It cannot read the whole field, select, or replace a range.
- `documentContextBeforeInput` returns some text before the cursor; hosts may cut it (Hisoyaka found this; K9 relies
  on checking it, not trusting it).
- So the keyboard can safely change **only text it inserted itself, while the cursor is right after it and nothing
  is selected** (Hisoyaka rule K9, `KeyboardQuickFix.applies`). Anything else must not delete a character.

## Constraints
- Height 216 / 226 / 176 pt; actions must fit the existing rows (status row 28 pt) or replace a key temporarily.
- KB3: the journal of a dictation stays until its text is inserted or discarded; redo / merge reuse that dictation's
  raw text (no new recording, nothing new sent to the recognition provider; polish is sent again).
- KB4: insert once into the field it was made for; redo / merge are *replacements* of the keyboard's own text, not
  second inserts — they need their own rule (proposed KB7 below).
- iPhone + iPhone Duo (wide keyboard: the fix row has room for labels + profile name), light/dark, VoiceOver
  (announcements after each replacement; actions are buttons, not gestures).

## Options
Mockups: `img/sheet-57-dark.png` (all), `img/57a-fix-row-light.png` (recommended). Source:
`mobile/test/research/rb_keyboard_scenes.dart` (`57a`–`57f`).

| | How | For | Against |
|---|---|---|---|
| **A · Fix row after insert** (recommended) | after an insert the status row shows "Inserted" + **Undo · Redo · Add** (text buttons, accent). Redo opens the profile tray titled "Redo with" (incl. "As said"); Add records more and, on Stop, polishes old + new raw together and replaces the inserted text ("Updated"). The row disappears when the cursor moves, text is typed, or the field changes | one tap each, no extra height, the text is already in the field (fast path stays fast), proven in Hisoyaka (K9) | three small text buttons in a 28 pt row (hit area extended to 44 pt like the globe key); the status text shortens to "Inserted" |
| **B · Review before insert** | after Stop the text shows inside the keyboard with ✕ · Redo · Add · Insert | nothing reaches the field until approved; easy to explain | every dictation costs one more tap; contradicts the KB4 default and research A's insert-flow topic; the 226 pt keyboard shows only ~3 lines |
| **C · Minimal undo** | the Insert key turns into Undo until the cursor moves | smallest change | no redo / continue; Insert's meaning flips (confusing for the "insert latest" habit) |

### Add: append vs merge
- *Append* = just tap Record again; a second dictation is inserted after the first. Already works, no new UI.
- *Merge* (`57e` → `57f`) = Add: the listening hint says "Polished together with the text above"; on Stop the
  keyboard polishes `raw1 + raw2` with the same profile and replaces the inserted text when K9 still applies. If it
  no longer applies (cursor moved), it **falls back to append** with only the new part, and says so.
- Recommendation: offer Add as merge (the reason to have the button); Record stays plain append.

## Recommendation
**A**, with these rules:
1. The fix row shows only after an insert by this keyboard and only while K9 applies; otherwise the normal status
   row (status + profile pill + globe) is back.
2. Undo deletes exactly the inserted text; the dictation stays the latest one (Insert puts it back), journal kept
   until the next dictation or a discard (KB3 unchanged).
3. Redo → tray (same component as #56 C) titled "Redo with", entries: "As said" + profiles except the one shown.
   Result replaces the inserted text; failure leaves the text as it is and says why (#58).
4. Add → records into the same dictation id (journal appends segments), merges, replaces; announces "Updated".
5. Long-press is not used (VoiceOver: three buttons with labels "Undo dictation", "Redo with another profile",
   "Add to this dictation").

### Proposed invariant (for the coordinator, K0 owner)
**KB7 The keyboard changes only its own text.** A fix (undo, redo, merge) deletes characters only while the text
before the cursor ends with exactly the text this keyboard last inserted and nothing is selected; otherwise it
deletes nothing, the fixes disappear, and a merge falls back to append. Model test: random sequences of insert /
type / move cursor / truncated context / fix never delete a character the keyboard did not insert.

## Open questions (for the user)
1. Is merge-on-Add worth it, or is append (tap Record again) enough for the first version?
2. Should "As said" live in the fix row (research A's polished/raw swap) or only inside "Redo with"?
3. How long should the fix row stay — until the cursor moves (K9), or also time out (e.g. 30 s)?
4. Redo with a translation profile changes the language of text already sent? (Only in fields not yet sent —
   the keyboard cannot know; same as today's Insert.)

## Design conflicts
| DESIGN.md | This proposal | Note |
|---|---|---|
| §6 keyboard: "top row status + mode" | after an insert the top row is status + fixes; the profile pill returns when the fixes go | temporary; to confirm |
| §4 haptics: "success notification on insert; none elsewhere" | replacements (Redo, Add) — haptic or not? | suggest the same success haptic, as they are inserts |
