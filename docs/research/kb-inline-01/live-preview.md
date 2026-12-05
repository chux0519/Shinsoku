# Live preview while recording in the keyboard (#53)

kb-inline-01 research A. Status: **proposal, waiting for the user's pick.** Nothing is implemented.
Mockups: tier A Flutter sketches at the real keyboard size (`mobile/test/research/kb_inline_mockups_test.dart`);
Material icons stand in for SF Symbols. Full set: `build/ui-review/kb-inline-01/round-01/research-a/` (not in git).

## Problem
Once K1–K5 land, the keyboard records itself and Soniox / Bailian send partial words while the person speaks.
Today's keyboard has no place for text: a 28 pt status row, the main row Insert · Record · Delete and the edit
row space · return (`KeyboardViewController.buildLayout`, 216 / 226 pt, 176 in landscape). The person needs to
see that they are heard and what was heard (DESIGN §1: the words are the content), without the keyboard
growing so much that the field they type into disappears.

Today, for reference:

![today](img/iphone-00-today-idle-dark.png)

## Options

### A. One line in the status row
The status row shows `● 0:07 …the tail of the live text`; the main row becomes Cancel · **Stop** · Delete.
- + No layout change at all; smallest step from 1.0.
- − ~40 characters, head-truncated: proof of life, not a preview. Can't show committed vs pending clearly.
  Mistakes are noticed only after insert.

![A](img/iphone-53a-status-line-dark.png)

### B. A live-text pane in place of Insert + Record (recommended)
While recording, the main row turns into a pane (raised, radius 14, 1.5 pt danger outline = "mic is live")
with **Stop** (danger, the largest key) and Cancel stacked where Delete was. Committed words in text colour,
pending in text-tertiary (DESIGN §7, same as the app's `SkTranscriptArea`). Committed always comes first and
pending is only the tail (L1 / KB5); dimmed text means pending, nothing else. When the text outgrows the pane, the
pane keeps whole lines from the end behind a leading "…"; no fade, no scrolling (DESIGN §6). Status row: `● Listening · 0:07`;
the profile is shown dimmed (no switching mid-dictation). The edit row stays, so nothing jumps.
After Stop the same pane shows the raw words dimmed with "Polishing…" (as the app does), and the Stop slot
becomes **As spoken** (skip the wait, insert the raw words; see #54 option C).
- + 4 lines at 17 pt on iPhone portrait (pane ≈ 122 pt), 2 lines at 15 pt in landscape; same height as today.
- + The same pane carries polishing, errors (#58) and a review step (#55 B) later.
- − Long dictations show only the last ~4 lines (fine for checking; full text is in the app's history).

| Portrait dark | Portrait light | Long dictation | Polishing |
|---|---|---|---|
| ![B](img/iphone-53b-pane-dark.png) | ![B light](img/iphone-53b-pane-light.png) | ![B long](img/iphone-53b-pane-long-dark.png) | ![B polishing](img/iphone-53b-polishing-dark.png) |

| iPhone landscape (176 pt) | iPhone Duo folded | iPhone Duo unfolded (hinge) |
|---|---|---|
| ![landscape](img/iphone-landscape-53b-pane-dark.png) | ![duo outer](img/duo-outer-53b-pane-dark.png) | ![duo inner](img/duo-inner-landscape-53b-pane-dark.png) |

### C. Live words as marked text in the host field
`textDocumentProxy.setMarkedText(_:selectedRange:)` puts the live words into the field itself, underlined like
an IME composition; Stop → `unmarkText()` or replace with the polished text. The keyboard keeps today's layout
(Cancel · Stop · Delete).
- + Zero keyboard space; the person sees the words exactly where they will land.
- − Hosts differ in how they draw and commit marked text (web views, some chat apps) [unverified, tier B];
  a dismissed keyboard or a host switch may leave marked text behind, which breaks KB4 ("nothing is inserted
  there" if the text is not ready). Polish replaces the whole marked range → visible jump. Every partial is a
  host round trip (performance, undo stack of the host). Hard to make insert-once provable.

![C](img/iphone-53c-marked-text-dark.png)

## Recommendation
**B.** It fits today's height, matches the app's Record screen (one mental model), and the pane is the
container the other research topics need (polishing, review, errors). Keep A's status text as the VoiceOver
announcement only. Reject C for now (KB4 risk, host variance); revisit only if a tier B survey shows hosts
handle marked text well.

## Constraints
- **Height.** Keep 216 / 226 / 176 pt (no height change while recording: a keyboard that grows pushes the
  host's content and reflows the field). Portrait pane ≈ 122 pt → 4 lines at 17 / 1.35; landscape ≈ 72 pt →
  2 lines at 15. Never below 15 pt in the pane.
- **Width.** Keys and pane use the full keyboard width on the iPhone Duo (folded and unfolded). iPhone landscape
  keeps the side safe-area insets (62 pt), as today's keyboard does (`safeAreaLayoutGuide`) and the system keyboard.
- **iPhone Duo.** Folded = iPhone rules. Unfolded: the keyboard spans both panes; nothing text-bearing may cross
  the hinge (M05, DESIGN §6): pane on the leading side, Stop / Cancel / space / return on the trailing side
  (mockup), using the display-feature data, not a width guess. Posture change keeps recording (M05).
- **Light / dark.** Pane on raised, outline danger: contrast checked in both (mockups above / in build/).
- **VoiceOver.** Don't announce partials. The pane is one element, label "Live text", value = committed text,
  trait `updatesFrequently`; announce only state changes ("Listening", "Polishing", "Inserted"). Stop is the
  first focus after Record. Reduce Motion: no animation when lines drop off the top.
- **Dynamic Type.** Keyboard extensions get the host's size category; the pane caps at the size that still
  shows 2 lines (≈ 22 pt), the keys keep today's fixed sizes.
- **Memory.** One `UILabel` / `UITextView` (non-editable), no scroll view, attributed string rebuilt per
  partial (≈ every 100–300 ms); cheap. The extension budget (~48–90 MB, Hisoyaka research) is spent on the web
  view + network client, not here.
- **Privacy.** Today the keyboard never shows dictated text on screen (`updateInsertKey`: "Never shows the text
  itself"). Approved exception: DESIGN.md §6 "Keyboard dictated text" (user 2026-12-05). DESIGN allows the pane to
  scroll its own text; the mockups show the last whole lines only (see open question 5).
- **Invariants.** KB5: committed text only grows in the pane; on `drop` the pane keeps committed + pending.
  KB2: the outline / dot show only while a track is live.

## Open questions for the user
1. B as recommended, or A as a smaller first step for K5?
2. Show the live words at all in landscape (2 lines), or just "Listening · 0:07" there?
3. Profile switch during recording: dimmed (recommended) or allowed (affects polish only)?
4. Is the danger outline on the pane enough "mic is live" signal, or also a level meter (DESIGN §4 allows the
   level meter as the only loop)?
5. Long dictations: last lines behind "…" only (mockups), or let the person scroll back inside the pane (DESIGN
   allows it; costs a scroll view and VoiceOver focus handling)?
