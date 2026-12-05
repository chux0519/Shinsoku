# kb-inline-01 research #56 — switching profile (mode) in the keyboard

Research B, 2026-12-05; aligned with research A (PR #64: profile shown as name + chevron, dimmed while
listening) and the DESIGN.md exception of 2026-12-05 (PR #66). No implementation until the user picks (plan.md, research sub-issue 4).

## Problem
Profiles are Shinsoku's modes: Dictation, Chat, Review, a translation profile (e.g. ZH → EN), plus custom ones
(Pro). Today (profile-01 P3) the status row shows the active profile; **tap cycles** to the next one,
**long-press** opens a `UIMenu` list (`KeyboardViewController.updateProfileButton`). Field rules (Pro) pick a
profile per field kind; a manual pick is the newest explicit event and wins (PR2).

With recording inside the keyboard the profile matters more: polish runs right after Stop, inside the keyboard, so
the chosen profile decides what is inserted. Problems with today's control:
- Tap-to-cycle is blind with 4+ profiles: you tap until the name is right, and a stray tap changes the result.
- Long-press is undiscoverable and not obvious to VoiceOver users (custom actions exist, good).
- `UIMenu` from a 28 pt row in a 226 pt keyboard opens over the host app; it works today, but it is the one place
  where the keyboard draws outside itself.
- Nothing says when a field rule chose the profile (shown only in the app's reason line).

## Constraints
- Height: 216 / 226 pt portrait, 176 landscape (current `preferredHeight`); no scrolling, no settings beyond mode
  switching (DESIGN §6). Main row ≥ 56 pt, keys ≥ 40 pt (≥ 44 where height allows).
- iPhone 17 (402 pt), iPhone Duo outer (466) and unfolded (669 / 951 pt, same 226 pt height); light + dark.
- VoiceOver: one element per choice, selected state, custom actions on the profile control remain.
- Without Full Access: read-only profile (PR4), no switching.
- Switching while listening must be safe: recognition does not depend on the profile, polish runs after Stop.

## Options
Mockups: `img/sheet-56-dark.png` (all; the listening scene uses research A's live-text pane), `img/56c-tray-light.png` (recommended). Source:
`mobile/test/research/rb_keyboard_scenes.dart` (`56a`–`56f`).

| | How | For | Against |
|---|---|---|---|
| **A · Today** | profile in the status row: tap cycles, hold lists (`UIMenu`) | built, no new space | blind cycling; hidden list; menu draws over the host |
| **B · Chip strip** | the status row becomes 3 chips + More; status moves into the Record key caption | one tap, always visible | status text loses its row; > 3 profiles still need More; long names (custom, other languages) truncate; conflicts with DESIGN §6 "top row status + mode" |
| **C · Tray** (recommended) | tap the profile control → a tray inside the keyboard covers the key rows: 2 columns (3 on Duo unfolded), selected = accent-subtle fill + check, a note says when a field rule applies; pick or ✕ closes it | every profile visible, big targets (36 pt rows), no drawing outside the keyboard, VoiceOver reads a plain list; same tray serves #57 "Redo with" right after an insert | one extra tap vs. cycling; tray hides Record while open (closes on pick) |
| **D · Hold Record** | hold Record, slide to a profile, release to start | fastest for experts; Typeless does "hold + swipe up = Translate" | undiscoverable; conflicts with a possible hold-to-talk; hard with VoiceOver; Record's hold must stay simple |

## Recommendation
**C**, keeping the profile control where it is (research A's style: name + up/down chevron, no fill):
1. Tap it → tray. Drop tap-to-cycle (it is the main source of wrong-profile results). Long-press does the same
   as tap, so nobody's habit breaks.
2. 2 columns on phones (up to 6 profiles in 3 rows at 226 pt), 3 columns from 600 pt (Duo unfolded, landscape
   phones get 176 pt: 3 columns × 2 rows); more than 6 (or 9) → the tray's last cell is "All profiles in Shinsoku"
   (opens the app's profile list). No scrolling.
3. While listening the control is dimmed and does not switch (`56e`, as research A #53 recommends): one rule, and
   the pane needs the attention. (Allowing a switch until Stop is possible — polish runs after Stop — see open
   question 5.)
4. Right after an insert the same tray is "Redo with" (#57).
5. Field rule note in the tray: "Rule for this app: Chat. A pick here wins over the rule." (wording to the
   coordinator; follows PR2.)
6. Locked custom profiles (no Pro) show a lock and open the app's Pro sheet, as today in the app.

## VoiceOver
Profile control: label "Profile", value = name, hint "Shows the profiles". Tray: header "Profile" (after an insert "Redo with"), each cell a button with
`.selected` trait on the current one, ✕ "Close". Keep the custom actions "Use <name>" on the control (quick switch
without opening the tray).

## Open questions (for the user)
1. Drop tap-to-cycle? (Recommended: yes; hold and tap both open the tray.)
2. Should a manual pick expire (Wispr resets its style override after 15 min idle), or stay until the next pick /
   field rule event as today (PR2)?
3. Tray title "Profile" (the app's word) — or "Polish with", which says what it changes?
4. Fifth+ profiles on small phones (216 pt): 3 rows of 2 fit; is a 7th profile realistic enough to need the
   "All profiles" cell?
5. While listening: dimmed (research A, recommended) or switchable until Stop?

## Design conflicts
| DESIGN.md | This proposal | Note |
|---|---|---|
| §6 "No scrolling, no settings inside the keyboard beyond mode switching" | tray is mode switching, no scrolling | consistent |
| §6 "top row status + mode" | unchanged (C); B would break it | B not recommended |
