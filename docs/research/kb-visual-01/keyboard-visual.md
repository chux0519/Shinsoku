# kb-visual-01 — keyboard visual research (issue #95)

Unit V1. Research and mockups only; nothing here changes the shipped keyboard. The user picks a direction (or a
mix), then an implementation unit follows.

## 1. The problem, measured

User feedback on TestFlight 1.1.0 (24), 2026-12-07: the idle keyboard looks heavy, with very large keys and icons. The
user loves the in-keyboard profile tray (keep it).

Today's idle layout (iPhone 17 portrait, 402 × 226 pt, from `KeyboardViewController.buildLayout`):

| Part | Size today | Notes |
|---|---|---|
| Status row | 28 pt | status text 13 pt · profile control · globe (only when iOS asks) |
| Main row | **122 pt tall** | Insert ≈ 125 × 122, Record ≈ 155 × 122 (solid accent), Delete ≈ 90 × 122 |
| Glyphs | mic 22 pt, delete 20 pt, insert 17 pt, medium weight | icon above a 15 pt label |
| Edit row | 48 pt | space · return |

The system keyboard's keys are about 42–46 pt tall in four rows (approximate; Apple doesn't publish exact sizes). Ours
are about 122 pt tall, 2.7× that, so the three tiles read like big buttons rather than keys. The solid teal block takes
almost 20 % of the keyboard. The 122 pt slot has to stay, because the live pane needs it while recording (K5a). Only
the **idle** contents of the slot need to get smaller.

![current, iPhone](img/current-iphone.png)
*Current keyboard (render of `main` @ 7fc8548). Columns: idle, listening, inserted, tray. Rows: light, dark.*

## 2. Competitor voice keyboards (App Store pages, public screenshots)

I looked at the public App Store screenshots (US store; CN store for the Chinese apps) through the iTunes lookup API
and ego-browser, plus reviews. Screenshots aren't copied into the repo.

| Product | Idle keyboard | Recording | Key sizes vs system | Where the mode/profile lives |
|---|---|---|---|---|
| **豆包输入法** (Doubao) | A full 26-key keyboard. Voice lives in the space bar ("按住说话", hold to talk) and a small "点击说话" chip in the toolbar. The return key turns blue (发送) | Keys stay. A floating sheet with a waveform, "撤回输入" (undo) and 发送 (send), plus a "智能整理中" (tidying) chip in the toolbar | Same as system | Toolbar chips. A "免跳转" (no-jump) setting with two modes |
| **微信输入法** (WeChat) | A full 26-key keyboard. Mic in the toolbar (small circle, right) | The toolbar shows "语音转文字中…" with a green mic dot, and the keys stay | Same as system | Toolbar icons (文字整理 tidy text, 问AI ask AI) |
| **讯飞输入法** (iFlytek) | 9-key/26-key. A toolbar of small round icon chips (skills) | Skill cards slide over the keys | Same as system | "AI 技能组" (skill groups) panel, like a tray |
| **Typeless** | No letter keys. Header row: logo · waveform · "EN" · settings. A **black capsule mic (~90 × 36 pt)** in the middle with a small "Tap to speak" above it. Small round icon keys (delete, @, magic, globe) along the edges. A small grey "send" pill | A large round waveform button, "Tap again to finish" | Keys smaller than system; lots of empty space | Header chips |
| **Wispr Flow** | A system-like keyboard with a toolbar ("Wispr Flow" pill, mic at right) | Keys disappear. ✕ top-left, ✓ top-right, waveform + "Listening" in the middle, globe bottom-left | Same as system | — |
| **Superwhisper** | A system-like keyboard, red recording pill in the toolbar | Mode chip at the top ("Message ›"). "Cancel" as text, a centred capsule (logo), pause icon | Same as system | A mode menu (list with checkmark) |
| **Aqua Voice** | Number row + mic pill in the toolbar | A big round dial "Hold the dial to stop" | — | — |
| **Willow** | Full QWERTY plus a wide grey **"Speak" bar** and a magic-wand icon above it | The bar turns into ✕ · waveform · ✓ | Same as system | Style chips ("Improve", "Rephrase", "Professional") |
| **Spokenly** | A thin toolbar of small icon chips in two capsules (mic, history… · space, return, delete). One accent capsule **"Start Dictation" (~140 × 36)** in the middle of a mostly empty pad | Waveform + live text, same toolbar | Small (≈ 28 pt chips) | Toolbar. A new "Mini keyboard" in a recent update |
| **VoiceInk** | — | Dark pad: "Default ⌄" mode, orange Pause / red Stop pills, level bars | — | "Default ⌄" in the header |
| **Hisoyaka** (sibling, `/Volumes/ZT/repos/Hisoyaka`) | Direction **B "one big pad"**: a 30 pt line "language · profile ⌄". A pad (radius 20–24) you tap anywhere, with a hero mic 48 / 19 pt glyph and "Tap to speak". Side column 66 pt: ⌫ · space · ⏎ | Pad gets a 1.5–2 pt danger outline with live words 17 pt. Side column ✕ · tall Done | Pad takes most of the area | Header line + profile sheet |
| **Apple dictation** | The mic under the keyboard (Face ID iPhones) or on the keyboard | Keys stay, the mic key becomes a waveform, the caret shows a mic | — | — |

Reviews: Typeless App Store reviewers ask for a **lower-profile layout / collapse button** ("takes up considerable
screen space"). MakeUseOf: "a large mic icon instead of a regular keyboard". Spokenly shipped a "Mini keyboard". So
heavy voice-only keyboards draw complaints elsewhere too.

## 3. Open-source projects (GitHub)

- **OpenWhispr** (`OpenWhispr/openwhispr` PR #2726, "rebuild the iOS keyboard to Apple's iOS 26 layout"): matched
  Apple's key sizes, gaps and corner curves to within ⅓ pt. Its toolbar has the tone control on the left, the **dictation
  pill centred** and the agent button on the right, one row gap above the keys. It notes a ~16 pt glass band that iOS 26
  draws over third-party keyboards. Lessons: users see any difference from the system keyboard's proportions, and a
  centred pill is the accepted dictation control.
- **Dictus** (`getdictus/dictus-ios`, MIT): an AZERTY/QWERTY/QWERTZ keyboard with an "iOS 26 Liquid Glass design" and
  a mic in the toolbar.
- **WhisperBoard**, **WhisperSource**, **localwhisper** (records in the keyboard through a hidden web view, like ours),
  **OpenWhisper**: all are full QWERTY with a small voice bar or pill on top. None use big tiles.
- **FUTO Voice Input / FUTO Keyboard** (Android): the voice screen is one mic in the middle with a pulsing circle that
  follows the voice level. Tap the mic to stop. The keyboard's mic sits in the top-right corner.
- **Sayboard** (Android, Vosk): a voice-only IME with customizable punctuation keys and a user-set keyboard height.
- **KeyboardKit**: dictation goes through the host app. Its layouts follow system key metrics.

Pattern across all of them: **one medium control for voice** (a pill or a round button). Everything else is small,
system-sized or icon-only. Nobody uses 120 pt tiles.

## 4. Apple HIG and system keyboard proportions

- HIG *Virtual keyboards › Custom keyboards*: "Provide an obvious and easy way to switch between keyboards" (the globe).
  "**Avoid duplicating system-provided keyboard features.** On some devices, the Emoji/Globe key and Dictation key
  automatically appear beneath the keyboard … it's likely to be confusing if you repeat them". We already show the globe
  only when `needsInputModeSwitchKey` is true. "Avoid displaying help content within the keyboard itself."
- Touch targets: 44 × 44 pt (HIG). DESIGN §3: keys ≥ 44 high where height allows, never below 40.
- System keyboard (approximate): portrait 216/226 pt; 4 rows of ~42–46 pt keys; ~6 pt gaps between keys and ~11 pt
  between rows; corner radius ~8.5 (iOS 26); one key colour; regular-weight glyphs about 18–20 pt for delete/shift;
  labels 16–17 pt. These are approximations (OpenWhispr #2726 matched them by measurement).
- SF Symbols: at keyboard sizes Apple uses **regular** weight for function glyphs. We draw medium at 20–22 pt, which
  is part of the heaviness.

## 5. Patterns worth borrowing

1. **One medium voice control.** A pill (Typeless, Spokenly, OpenWhispr) or a round mic (FUTO, Hisoyaka). Never a
   tile. Accent colour only on that one control.
2. **System proportions for everything else**: keys ~44 pt, regular-weight glyphs ~18 pt, 15–16 pt labels.
3. **Icon-only secondary keys** where the glyph is universal (delete, undo). Keep a title where it isn't (Insert).
4. **Same place for idle and recording** (Hisoyaka pad → live pane; Wispr ✕/✓): the control you tapped turns into the
   recording surface, so nothing jumps.
5. **Modes as visible chips** (Willow styles, Doubao/讯飞 toolbars): one tap without opening a menu. The tray stays
   for the full list.
6. **Leave space empty.** A quiet frame around fewer, smaller controls reads as polished. Several reviews complain
   about keyboards that feel crowded or bulky.

## 6. Three directions for Shinsoku

All three keep: the fixed height (226/216/176), the status row with status text + profile control, the **profile
tray** unchanged, the live pane and side column for every K5a/K5b state (listening, polishing, review, held, retrying,
Undo, What I said, Redo), the Record path label ("Open Shinsoku" + caption), and the DESIGN tokens. Every mockup is
the **real `KeyboardViewController`** rendered by RenderChecks on Mac Catalyst with a render-only variant switch
(§9). Columns: idle · listening · inserted (Undo + "What I said") · tray. Rows: light · dark. The globe is hidden as
on Face ID iPhones, where iOS draws it under the keyboard.

### A — "Pill": one accent capsule, quiet icon keys

- Idle slot: **Record = accent capsule 52 pt tall, half the width**, mic 17 pt regular + "Record" 15/600 side by side.
  Insert (→ Undo) and Delete are **48 pt round icon-only keys** on raised. The rest is frame colour.
- Bottom row 44 pt (system), space/return as capsules. While listening the pane and side column don't change. Side
  keys get capsule-like corners (radius capped at 24).
- Feels like: Typeless / Spokenly, lightest of the three. Biggest change from today.
- Risks: an icon-only Insert is the least clear glyph (`text.insert`). VoiceOver keeps "Insert latest text". Capsule
  keys aren't in DESIGN (see §8).

![A iPhone](img/a-iphone.png)
![A Duo outer](img/a-duo-outer.png)
![A landscape](img/a-landscape.png)

### B — "Pad + rail": tap anywhere to speak; the pad becomes the live pane

- Idle slot: a **raised pad** (radius 14) where the live pane will appear: 44 pt accent mic circle + "Tap to speak" 12
  pt. A **rail** (27 % width, the same column as Stop/Cancel later) with Insert (icon + title, horizontal) above an
  icon-only Delete. In landscape the rail keys sit side by side, so each stays ≥ 40 pt tall.
- Recording: the pad turns into the live pane in the **same rectangle**, and the rail turns into Stop/Cancel in the
  same column. Nothing moves, which makes this the strongest state continuity of the three. Same family as Hisoyaka's
  keyboard B.
- Risks: the pad is still large, but it is raised (not solid accent), so it reads as a surface rather than a button.
  Needs a new string "Tap to speak" (×10 languages).

![B iPhone](img/b-iphone.png)
![B Duo outer](img/b-duo-outer.png)
![B landscape](img/b-landscape.png)

### C — "System rows + profile chips": system-sized keys, profiles one tap away

- Idle slot: a 48 pt key row like the system keyboard's. Insert (icon + title) · **Record (accent, 48 % width, icon +
  title side by side)** · Delete (icon-only), with 6 pt gaps. Above it, the spare height shows the **first three
  profiles as chips** (selected = accent-subtle fill, the others text only) plus "…" for the tray. The status row then
  doesn't repeat the profile name in portrait. Landscape hides the chips (76 pt slot) and keeps the status-row
  control.
- Builds on what the user loves (switching profiles inside the keyboard) by making it a single tap. The tray stays for
  the full list, Redo and long-press.
- Risks: chips are 32 pt tall and need a 44 pt hit area (hit outset, as the globe and status chip have now). Moving the
  profile name out of the status row changes DESIGN §6 ("top row status + mode"). Redo/locked states need the chips
  dimmed, as the profile control is now.

![C iPhone](img/c-iphone.png)
![C Duo outer](img/c-duo-outer.png)
![C landscape](img/c-landscape.png)

### Comparison

| | Current | A Pill | B Pad + rail | C Rows + chips |
|---|---|---|---|---|
| Idle visual weight | heavy (3 tiles, solid accent block) | lightest | medium (raised pad, small accent) | light |
| Record target | 155 × 122 | ~193 × 52 | ~275 × 122 (whole pad) | ~185 × 48 |
| Idle → recording continuity | slot swaps | slot swaps | **same rectangles** | slot swaps |
| Profile switching | tray | tray | tray | **chips + tray** |
| New strings | — | — | "Tap to speak" | — (chips use profile names) |
| Code size (estimate) | — | small (idle row + key shape) | small (idle row + rail) | medium (chip strip, states, hit areas) |
| DESIGN changes | — | capsule keys | none | mode leaves status row (portrait) |

**Recommendation:** **B** as the base, because it changes the fewest rules and gives the best continuity with the live
pane and the sibling app. Add C's profile chips later if the user wants switching even faster than the tray. A is the
pick if the user wants the lightest look. A mix also works: A's 44 pt bottom row and regular-weight glyphs help in any
direction.

## 7. Small fixes that help whichever direction wins

- SF Symbols **regular** weight, 16–18 pt (today medium 20–22).
- Bottom row 44 pt (today 48).
- Record's mic and title side by side (A, C), or caption-size under a round mic (B), instead of a big glyph stacked
  over a 15/600 label.

## 8. DESIGN conflicts (for the user)

| DESIGN rule | Direction | Conflict | Proposal |
|---|---|---|---|
| §3 Radii: control 10, pill 999 (pills for chips/badges) | A | Keys drawn as capsules (Record, space, return, side keys) | Allow "keyboard keys may be capsules" in §3, or keep radius 10 for all but Record |
| §6 Keyboard: "top row status + mode" | C | In portrait idle the profile name moves from the status row into the chip strip | §6: "mode in the status row, or as chips above the primary row when there's room" |
| §3 Touch targets ≥ 44 | C | Chips are drawn 32 pt tall | Hit outset to 44 pt (as the globe and status chip have); no rule change |
| §6 "Record (largest key)" | A, C | Record is no longer the tallest element, though it is still the widest and the only accent | Read "largest" as "most prominent" |
| §6 "primary row Record and Insert/Paste" | A | Insert is icon-only | None needed (VoiceOver label stays); user taste |

B has no conflicts.

## 9. How the mockups were made (reproducible)

- Prototype commit `566546d` on branch **`kb-visual-proto`** (pushed, not for merge). It adds a render-only switch
  `SHINSOKU_RENDER_VARIANT=a|b|c` under `#if SHINSOKU_HOST_RENDER` in `KeyboardViewController.swift`, plus prototype
  key styles in `KeyboardKey.swift` (capsule, plain, subtle, icon-only). App and extension builds are untouched.
- Run: `git switch kb-visual-proto && SHINSOKU_RENDER_VARIANT=b SHINSOKU_RENDER_SCENES=idle,listening,inserted,tray-pick
  mobile/ios/ShinsokuKeyboard/RenderChecks/run.sh /tmp/v1-b`. Each run: 40 PNGs (5 canvases × 4 scenes × 2 themes), **0
  truncated labels** (en). The sheets here are 0.6× (landscape 0.5×) grids, each ≤ 70 KB.
- Baseline (`current-*`): `main` @ 7fc8548 with the same scenes.
- Not rendered: other languages (A and B add no strings; B's "Tap to speak" would need translations), Duo unfolded
  (same as today: no hinge split, K5a/K5b open item).

## Sources

- App Store (public pages, screenshots via the iTunes lookup API): Doubao 6752316550 (CN), WeChat IME 1618175312
  (CN), iFlytek 1582446193 (CN), Typeless 6749257650, Wispr Flow 6497229487, Superwhisper 6471464415, Aqua Voice
  6759074969, Willow 6753057525, Spokenly 6740315592, VoiceInk 6751431158, Hisoyaka 6837352208, OpenWhispr 6763804420.
- [Apple HIG — Virtual keyboards](https://developer.apple.com/design/human-interface-guidelines/virtual-keyboards)
- [OpenWhispr PR #2726 — iOS 26 keyboard layout](https://github.com/OpenWhispr/openwhispr/pull/2726)
- [Dictus](https://github.com/getdictus/dictus-ios) · [WhisperBoard](https://github.com/fmachta/WhisperBoard) ·
  [WhisperSource](https://github.com/ksaitor/WhisperSource) · [localwhisper](https://github.com/barronlroth/localwhisper) ·
  [FUTO Voice Input](https://github.com/futo-org/voice-input) · [Sayboard](https://github.com/ElishaAz/Sayboard)
- Reviews: [MakeUseOf — Typeless](https://www.makeuseof.com/typeless-ai-voice-typing-android/),
  [ParrotNotes — Typeless review](https://parrotnotes.app/blog/typeless-review),
  [How-To Geek — FUTO Voice Input](https://www.howtogeek.com/i-replaced-androids-voice-typing-with-an-offline-option-that-respects-my-privacy/)
- Hisoyaka DESIGN.md (keyboard B, proto-10), read-only.
