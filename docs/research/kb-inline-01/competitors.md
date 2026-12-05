# kb-inline-01 research #59 — how other voice keyboards do it

Research B, 2026-12-05. Public pages only (App Store listings, help centres, changelogs, press, forum posts); no
apps were installed and no competitor art is copied. "[unverified]" = one secondary source only. Hisoyaka is read
from its own repo (read-only). Our questions: in-keyboard recording or app jump, live preview, polish, insert,
undo / redo, modes, errors.

## Summary table

| | Mic in the keyboard? | Live words | Polish | Insert | Undo / fix after insert | Modes | Errors / fallback |
|---|---|---|---|---|---|---|---|
| **豆包输入法** (ByteDance) | Was: jump once, then a "keep mic" window (30 min … forever). Now: "default mode", jump only the first time | yes, "边说边出字", revises as it goes | two stages (punctuation/fillers, then LLM reorder), both viewable; toolbar polish / shorten / extract | streams into the field | "一键恢复原文" after a tidy | hold space to talk; toolbar AI functions; 4 punctuation styles | offline speech needs a download |
| **微信输入法** (Tencent) | 4.0.2 (Nov 2026): "语音免跳转" mode, reported as a hidden WKWebView, iPhone 15 Pro+ only; inside WeChat chats, hold space uses WeChat's own speech | yes (panel, "说话即可实时转写") | "整理文字" one tap; filler removal; optional "语音智能整理" | auto after speaking ("说完就能直接发") | not documented | voice panel from the toolbar; long-form mode with auto sentence breaks | no-jump mode is slower to start and has no offline speech |
| **Typeless** | Speak button in the keyboard (records in place per the help page) [mechanism unverified]; keeps listening if the keyboard closes | not documented | always polished ("Your polished writing appears") | at the cursor when Speak is tapped again | not documented; Help me write rewrites a selection by voice | hold Speak + swipe up = Translate; Help me write; swipe left/right switches to typing keyboards | 6-min cap; reviews: keyboard "blank", hard to keep voice active |
| **Wispr Flow** | Now records in place (docs, late 2026); Start button → app session is the fallback (Lockdown Mode, sign-in, setting off) | not documented | styles; a Quick Style Switcher pill above the keyboard, resets to default after 15 min idle | when ✓ is tapped; if the keyboard was hidden, inserted only if it returns within ~3 s in the same app, else History | Backspace right after a text replacement restores the abbreviation (typing only) | styles (pill); Command mode not on iPhone | error instead of text; Retry resends the saved recording; 60 s stall → error + History; "We didn't catch anything" (no Retry); calls stop recording |
| **Hisoyaka keyboard** | yes, hidden WKWebView (F3-0), kill switch, app session as fallback | yes, 19 pt live words in the pad | on device, per profile; failure → spoken words + plain reason | Done inserts at once | quick fixes while the cursor is right after the text: Undo · What I said · re-do with another profile (rule K9) | "<language> · <profile> ⌄" tray inside the pad | status with the fix; Recovered … Copy · Insert · Try again · Dismiss |

## Per product

### 豆包输入法 (Doubao IME)
- iOS launch 2025-11-27; voice needed one jump to the app, then a "免跳转保持时间" window up to "常驻" — with the
  mic held the whole time ([IT之家](https://www.ithome.com/0/900/614.htm),
  [知乎 深度体验](https://zhuanlan.zhihu.com/p/1978174162708222358)). Users guessed it keeps a process holding the mic
  ([V2EX](https://global.v2ex.com/t/1175776)). Reviews: mic always on, battery ([新浪](https://finance.sina.com.cn/tech/roll/2025-11-24/doc-infynmfh5210026.shtml)).
- Then: floating-window mode → hidden at the edge → renamed "默认模式": after the first mic grant, voice starts
  without leaving the app and the mic is only held while speaking
  ([知乎 弹窗跳转](https://zhuanlan.zhihu.com/p/2077437957301089666), [爱范儿](https://www.ifanr.com/1682232)).
- Phone: hold the space bar to talk, release to end; can be turned off so the space bar moves the cursor
  (Settings › 语音转文字 › 按住空格启用语音) ([新浪 iOS 上线](https://finance.sina.com.cn/tech/digi/2025-11-27/doc-infyvhsn8441133.shtml)).
- Words appear while speaking (~1 s first word) and are revised in place
  ([搜狐](https://m.sohu.com/a/1023215421_115978)). Polish: >20 characters → punctuation/fillers/repeats, then an LLM
  reorders; "两个阶段的结果都可以查看"; "一键恢复原文" ([爱范儿](https://www.ifanr.com/1682232)). Toolbar: 润色, 精简,
  逻辑梳理, 提取重点; four punctuation styles ([今日头条](https://www.toutiao.com/article/7693103840035471900/)).

### 微信输入法 (WeChat IME)
- March 2026: inside a WeChat chat, holding space hands off to WeChat's own speech-to-text, no jump; elsewhere still a
  jump ([腾讯新闻](https://news.qq.com/rain/a/20260307A06JOE00)).
- 4.0.2 (TestFlight 11-29, then App Store): "语音免跳转" mode, iPhone 15 Pro and later; users report a WKWebView
  approach; "该模式唤起稍慢", no offline speech in this mode; Control Center may name the mic user "unknown"
  ([17173](https://news.17173.com/content/11292026/133155549.shtml),
  [新浪](https://k.sina.com.cn/article_7879848900_1d5acf3c402703dty7.html)).
- Voice panel from the toolbar, live transcript, "整理文字" to tidy, long-form mode with auto sentence breaks
  ([知乎 测评](https://zhuanlan.zhihu.com/p/2049834752249685067)). Earlier review notes: users disliked AI buttons taking
  over the space bar (Hisoyaka app-store-reviews-20261122, row 14).

### Typeless
- Speak button: tap, talk, tap again; "Your polished writing appears where you began dictating"
  ([help: dictate](https://www.typeless.com/help/quickstart/dictate)). Hold Speak + swipe up = Translate; Help me write
  rewrites a selection by voice; keeps listening if the keyboard closes (secondary summaries of the help centre
  [unverified in the primary page]).
- v1.5.0 (2026-05-08): the voice keyboard is the start keyboard, swipe left/right to cycle to typing keyboards
  ([release note](https://www.typeless.com/help/release-notes/ios/swipe-to-type)).
- Reviews: hard to keep the voice interface active, blank keyboard, asks for a lower-profile layout / collapse
  button; AI sometimes rewrites intent; 6-min cap
  ([App Store reviews](https://apps.apple.com/us/app/typeless-ai-voice-keyboard/id6749257650?see-all=reviews),
  [speakon comparison](https://www.speakon.app/blogs/newsroom/speakon-vs-typeless)).

### Wispr Flow
- Old model: Start Flow → app opens, starts a "Flow Session" with background audio → swipe back; iOS 26.4 broke
  auto-return ([adapting to iOS 26.4](https://docs.wisprflow.ai/articles/6269634092-adapting-to-ios-26-4)); users found
  it fiddly ([9to5Mac](https://9to5mac.com/2025/06/30/wispr-flow-is-an-ai-that-transcribes-what-you-say-right-from-the-iphone-keyboard/),
  [App Store reviews](https://apps.apple.com/us/app/wispr-flow-ai-voice-keyboard/id6497229487?see-all=reviews&platform=iphone)).
- Now: "The keyboard records and transcribes on its own"; mic → speak → ✓; 5-min limit; Full Access, mic permission,
  sign-in, network required. "When the keyboard can't record on its own, a Start button replaces the mic and opens
  Flow" ([set up the keyboard](https://docs.wisprflow.ai/articles/7453988911-set-up-the-flow-keyboard-on-iphone)).
- Errors: shows an error, never inserts it; Retry resends the saved recording; 60 s stall → error + History; silence
  → "We didn't catch anything" without Retry; mic busy → Dismiss / Retry (same page).
- Keyboard hidden mid-dictation: recording continues; a finished transcript is inserted if the keyboard returns
  within about 3 s, a different app → History only, "so it never lands in the wrong field"
  ([hands-free](https://docs.wisprflow.ai/articles/6391241694-use-flow-hands-free)).
- Styles: default style + Quick Style Switcher pill above the keyboard, a temporary override resets after 15 min idle
  ([what's new](https://wisprflow.ai/whats-new)). Changelog also: notification "transcript saved" after an interruption,
  failed transcripts in orange with Retry (v1.62).
- Reviews: the keyboard has no letters, so fixing a word means switching keyboards; long dictations lost with
  AirPods (App Store reviews above).

### Hisoyaka keyboard (our sibling, read-only)
- Direction B "one big pad" (~262 pt): tap anywhere to speak; live words 19 pt; side column ⌫ · space · ⏎; listening →
  ✕ · tall Done (`HisoyakaKeyboard/KeyboardView.swift`, Hisoyaka DESIGN §7).
- Done inserts at once; then quick fixes while the cursor is right after the inserted text: Undo · What I said ·
  another profile; the keyboard deletes only what it inserted, else the fixes disappear — never a guess
  (`KeyboardText.swift` `KeyboardQuickFix`, rule K9).
- Status says why in plain words ("Inserted as spoken" + reason), Recovered … with Insert / Dismiss
  (`KeyboardStatus.swift`). Kill switch "Record inside the keyboard", app session as fallback (DESIGN §8 F3).
- Its own research: Hex keyboard memory kills, stuck keyboard after hand-off, "Paste dictation" chip
  (`docs/iterations/proto-07/keyboard-research.md`).

## What to borrow
1. **Record in place, app as the visible fallback** — Wispr's "Start button replaces the mic" is exactly KB1: the key
   itself says which path the tap takes (→ #58 mockup `58a`).
2. **Never insert into the wrong field** — Wispr's ~3 s / same-app rule matches KB4; adopt a short return window plus
   "same host" check, otherwise latest dictation + journal.
3. **Error shows instead of text, Retry resends the saved audio** — Wispr; we have the journal (KB3), so Retry is
   cheap and offline-safe (→ #58 pane `58b`).
4. **Fix the text just inserted, only while the cursor is right after it** — Hisoyaka K9; 豆包's one-tap
   "恢复原文" is the same idea for raw vs polished (→ now KB7 + DESIGN: Undo on the Insert key, "What I said" chip; Redo in #57).
5. **A visible mode pill with a short-lived override** — Wispr's pill; our profile pill already exists; consider
   whether a manual pick should expire (→ #56 open question).
6. **Live words while speaking** — 豆包 / 微信 / Hisoyaka all show them; research A covers placement.

## What to avoid
1. **Mic held for minutes or "forever"** (豆包 early, Wispr sessions): battery, orange dot, trust. KB2 already forbids
   it.
2. **Taking over keys people rely on** — 微信's space-bar AI, 豆包 needs an off switch for hold-space. Our space bar
   stays a space bar.
3. **Blank or stuck keyboards** (Typeless, Hex): every state must show keys and a way out.
4. **Silent rewrites that change intent** (Typeless, 豆包 complaints): raw is always one tap away (#57, research A).
5. **No way to correct a word** (Wispr keyboard without letters): we keep the globe key prominent and Delete; a typing
   layout is out of scope.
6. **Device-gated features without saying so** (微信 15 Pro+): our memory gate falls back with a reason, never a
   missing button.
