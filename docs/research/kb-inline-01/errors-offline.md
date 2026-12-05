# kb-inline-01 research #58 — errors, offline, no key, inside the keyboard

Research B, 2026-12-05. No implementation until the user picks (plan.md, research sub-issue 6). Rules in play:
KB1 (one path per tap), KB2 (mic never outlives the session), KB3 (nothing heard is lost), KB4 (insert once), KB5
(a drop keeps the words), KB6 (keys only in the keychain).

## Problem
Today every failure is the app's problem: the keyboard only opens Shinsoku. With recording in the keyboard, the
keyboard itself must say what went wrong, keep what was heard, and offer the one next step — in a 226 pt view,
without a sheet, often while the person is mid-message.

## Failure matrix
"Before" = known before the tap (the keyboard can show it on the Record key); "after" = happens during or after
recording (needs a result surface).

| Case | When | Detected by | Proposed behaviour | Words / journal |
|---|---|---|---|---|
| No Full Access | before | `hasFullAccess` | as today: typing works, Record opens the app (KB1), status "Turn on Full Access…" | — |
| Kill switch off | before | setting | Record opens the app (KB1), no warning (user's choice) | — |
| Provider key missing | before | keychain read (KB6), presence only | Record key becomes **Open Shinsoku · to add a key** (`58a`), status says which key | — |
| Mic permission not granted / denied | before (app's state) or at start (`NotAllowedError`) | App Group flag + page error | KB1 app path; status "Allow the microphone in Shinsoku" | — |
| Low memory | before | `os_proc_available_memory` < start minimum | KB1 app path, status "Not enough memory here · opening Shinsoku" | — |
| Recorder start timeout | at start | no chunk before timeout | KB1 app path (`58f`), once; the status names the reason | nothing recorded |
| Offline at start | before / at start | `NWPathMonitor` (+ first connect fails) | if on-device recognition (K8) is allowed: record on device, no polish, status "Offline · on this iPhone, no polish" (`58d`); else record into the journal and say "Offline — saved; transcribe when online" (open question) | journal kept |
| Connection lost mid-dictation | after | socket close / `drop` | stop the mic (KB2), **card**: "Connection lost" + words heard so far + Try again · Insert (`58b`) | committed + pending kept (KB5), journal kept |
| Key rejected (401/403) | after first connect | provider error | stop, **card**: "<Provider> did not accept the key", recording saved, Open Shinsoku · Dismiss (`58e`) | journal kept |
| Quota / rate limit (429, balance) on recognition | after | provider error | as key rejected, text "no quota left / too many requests" | journal kept |
| Polish fails (network, quota, timeout) | after | polish error / timeout | insert the words as said (KB4), status "Inserted as said · <reason>" + Retry (`58c`); Retry = redo (#57) | inserted |
| Nothing heard | after | empty final | no insert, status "No speech recognized", no card (nothing to keep) | journal discarded |
| Keyboard dismissed / host changed | after | `dismiss`, host bundle | no insert there (KB4); text becomes the latest dictation; journal kept | kept |
| Keyboard killed | any | relaunch | app shows "Recovered … Copy · Insert · Try again" (KB3, K4) | journal |

Failure text reuses the app's classification and strings (`mobile/lib/l10n/failure_text.dart`,
`failureNetwork`, `failureKeyInvalid`, `failureQuota`, …) in short keyboard forms; provider messages are never shown
(M10).

## Constraints
- Height 216 / 226 / 176 pt; a card can cover the key rows but must keep a visible way out (✕ and the globe key).
- The edit row is hidden under a card; Delete must come back with ✕ (a person may want to fix the field first).
- VoiceOver: a card is announced (title + action count) and takes focus; status changes are announced
  (`setStatus(announce:)`).
- Light/dark: warning for "needs setup", danger only for recording and errors that lost the session (DESIGN §2).

## Options
Mockups: `img/sheet-58-dark.png` (all), `img/58b-drop-card-light.png` (recommended card). Source:
`mobile/test/research/rb_keyboard_scenes.dart` (`58a`–`58f`).

| | How | For | Against |
|---|---|---|---|
| **A · Status line only** | every failure is one status line (icon + text) + at most one text action (Retry) | no new component; fits 28 pt | no room for the words heard or two actions; a lost dictation would look like a one-liner |
| **B · Status for "before", card for "after"** (recommended) | known-before cases change the Record key and status (KB1 path is visible before the tap); failures with words or a saved recording get a card over the key rows with the words and ≤ 2 actions; polish failure stays a status (text already in) | the key never lies about what a tap does; words are never hidden; matches Wispr (error instead of text, Retry resends the saved recording) | one new component (card); the card covers Delete until dismissed |
| **C · Always fall back to the app** | any failure → open Shinsoku, which shows the error | one place for errors | breaks the point of the iteration; app switch mid-message; offline the app fails the same way |

## Recommendation
**B**:
1. Before the tap: the Record key itself shows the path (`mic` "Record" vs `↗` "Open Shinsoku" + caption). KB1 stays
   true and is visible.
2. After a failure with words: card with the heard words (committed + pending, KB5), **Insert** (primary) and **Try
   again** (re-sends the journal, not a new recording). ✕ dismisses; the dictation remains the latest (Insert key)
   and in the app.
3. After a failure without usable words but with audio (key rejected, quota): card with **Open Shinsoku** (the fix
   lives there) and Dismiss; the app offers the recovered recording.
4. Polish failure: insert as said + status with Retry (fix row from #57 also applies).
5. Offline: prefer on-device recognition when K8 is available and allowed; otherwise see open question 1.

## Open questions (for the user)
1. Offline with a cloud provider and no on-device fallback: (a) record into the journal and transcribe later in the
   app, (b) open the app (which also can't transcribe), or (c) refuse with "No connection" before recording?
   Recommended: (a) only if K4's recovery UI is in; else (c).
2. Should offline switch to on-device recognition automatically, or only when the user turned on "Use on-device
   recognition when offline" (K8 setting)?
3. Card "Try again" after a drop: resend the whole journal (new full transcript), or only the part after the drop?
4. Should a quota error suggest the other provider (if both keys exist), or only "Check your account"?

## Proposed invariant addition (for the coordinator)
KB1 already lists the app-path conditions. Add: **the Record key shows which path the next tap takes** (visual and
VoiceOver value), so "never both and never neither" is visible before the tap.
