# kb-inline-01 research #57 — edit, redo, continue speaking

Research B, 2026-12-05; aligned with research A (#53–#55, PR #64) and the DESIGN.md exception of 2026-12-05
(PR #66: live-text pane in place of the primary row, "What I said" chip after insert, **Undo reuses the Insert
key**) and invariant **KB7** (undo only removes what the keyboard inserted). No implementation until the user
picks (plan.md, research sub-issue 5).

Already settled elsewhere, not repeated here: insert on Stop when the profile's Auto commit is on, review first
when it is off (research A #55); polished ↔ "What I said" swap chip (#54); Undo on the Insert key (DESIGN).
This doc covers what is left: **redo with another profile** and **continue speaking**.

## Problem
1. **Redo with another profile** — the same spoken words, polished differently (Chat instead of Dictation, a
   translation), without speaking again.
2. **Continue speaking** — "…and bring the slides": *append* a second dictation after the first, or *merge*:
   polish both parts together and replace the first insert with one coherent text.

What the keyboard can do (`UITextDocumentProxy`): delete backward and insert at the cursor; it cannot select or
replace a range, and `documentContextBeforeInput` may be cut by the host. So every replacement goes through KB7:
only the keyboard's own text, only while the context before the caret ends with exactly that text and nothing is
selected; otherwise nothing is deleted.

## Constraints
- Height 216 / 226 / 176 pt; no new row. The after-insert status row is already taken by "Inserted" + "What I said"
  + the profile control (research A, `54a`).
- KB3: redo / merge reuse the dictation's raw words (journal); nothing new goes to the recognition provider; the
  polish request is sent again.
- KB4 / KB7: redo and merge are *replacements* of the keyboard's own text, never a second insert into another field.
- iPhone + iPhone Duo, light/dark, VoiceOver: actions are buttons with labels, announcements after a replacement.

## Options
Mockups: `img/sheet-57-dark.png` (all), `img/57a-inserted-light.png`. Source:
`mobile/test/research/rb_keyboard_scenes.dart` (`57a`–`57f`).

### Redo
| | How | For | Against |
|---|---|---|---|
| **A · Profile control = Redo after an insert** (recommended) | after an insert, tapping the profile control opens the #56 tray titled "Redo with" (`57b`); a pick polishes the same words with that profile and replaces the text (`57c`, "Replaced"); Undo stays on the Insert key | no new control: the place where you choose a profile is where you change it after the fact; same tray component as #56 | the profile control means "next dictation" before an insert and "this text" after one — the tray title must say which |
| **B · A "Redo" chip in the status row** | a second chip next to "What I said" | explicit | the 28 pt row is full on a 402 pt phone (status + chip + profile); worse in German / Japanese |
| **C · Redo in the app only** | Shinsoku's history offers re-run | no keyboard work | app switch for a common fix |

### Continue speaking
| | How | For | Against |
|---|---|---|---|
| **Append** (recommended for v1) | tap Record again; the new dictation is inserted after the first | works today, no UI, no replacement risk | two polishes, no joint context (a sentence split over both can read oddly) |
| **Merge ("Add")** (later) | a dedicated Add action records into the same dictation id; the pane says "Adds to the text above" (`57e`); on Stop, `raw1 + raw2` are polished together and replace the first text (`57f`, "Updated") when KB7 holds, else fall back to append and say so | one coherent text | needs a trigger (where does Add live? Record can't silently change meaning); more KB7 replacements; journal segments per dictation |

## Recommendation
1. **Redo = A**: profile control opens "Redo with" right after an insert (while KB7 holds); afterwards (cursor
   moved, field changed) it is the normal profile tray again. The tray lists the profiles; the one shown is checked.
   Failure leaves the text unchanged and says why (#58).
2. **Continue = append** in this iteration (Record again). Merge stays a later option once the user has lived
   with append; its mockups are here so the decision has a picture.
3. VoiceOver: profile control value "Dictation", hint after an insert "Redo the inserted text with another
   profile"; after a replacement announce "Replaced with <profile>".

### Invariant note (for the coordinator)
KB7 names Undo and the polished ↔ raw swap. Redo (and a later merge) are the same kind of replacement; suggest
widening KB7's first sentence to "Undo, the polished ↔ raw swap, and Redo delete exactly …", and its model test
to random sequences of insert / type / move caret / truncated context / redo.

## Open questions (for the user)
1. Redo via the profile control after an insert (A) — clear enough, or a separate chip (B) despite the space?
2. Merge ("Add") later, or not at all?
3. Redo into a translation profile replaces text in the original language — fine (the user asked for it)?

## Design conflicts
| DESIGN.md | This proposal | Note |
|---|---|---|
| §6 exception (2026-12-05): after insert a status chip swaps polished ↔ "What I said"; Undo reuses Insert | kept as is; Redo uses the existing profile control | no conflict |
| §4 haptics: "success notification on insert; none elsewhere" | replacements (Redo) — haptic or not? | suggest the same success haptic |
