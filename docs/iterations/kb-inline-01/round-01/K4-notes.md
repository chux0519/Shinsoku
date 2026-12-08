# K4 — recovery journal (KB3): implementation notes

Branch `kb-k4-journal`. Part of #60. Model: Opus. Tested source: see "Tested" below.

## What was done
**Keyboard (Swift, `mobile/ios/ShinsokuKeyboard/`)**
- `RecoveryJournal.swift` (new; adapted from Hisoyaka `packages/hisoyaka_engine/darwin/hisoyaka_engine/Sources/
  HisoyakaKeyboardIPC/RecoveryJournal.swift`). Store in the App Group container
  (this flavor's group via `ProfileGroup.appGroup`, `Library/Application Support/Shinsoku/Recovery/`), excluded from backup,
  protection *until first unlock*. One journal per dictation id: `<id>.json` + `<id>-<n>.wav` segments (16 kHz mono
  PCM16). WAV header + entry flushed every 1 s by a timer; a killed keyboard leaves a readable file; `repair` fixes a
  torn tail. Entry metadata: id, startedAt, updatedAt, seconds, sampleRate, provider name, profile id, source, state,
  segment names, owner token, heardSpeech, capped. **No text, no keys** (checked by RecoveryChecks "metadata").
- Session (`KeyboardDictationSession.swift`): two new effects. `openJournal` comes first in an accepted tap
  (before `startMic`). `closeJournal(keep:)` is appended **after** the delivery effect when the dictation ends:
  - `keep: false` (delete) — inserted, kept as latest, nothing heard (`recognitionDone` with no words), polish
    failed (raw inserted), and any end before audio (start failure → app path, cancel, dismiss while starting).
  - `keep: true` — every `.interrupted` delivery (drop while recording or finishing), including a drop with no
    words yet (the audio may hold speech the provider never returned: "airplane mode → nothing lost").
  - `kill` / `relaunch`: no effect at all — the journal stays on disk for the app.
- Controller (`KeyboardDictationController.swift`): `journal.append(pcm16:)` runs **before**
  `backend.sendAudio` for each live chunk. `recordTapped(_, polish:, provider:, profileId:)` takes the names for
  the entry (K5 passes them; defaults keep today's call sites compiling). `init(…, journalStore:)` defaults to the
  App Group store; no App Group / unwritable → logged `journal: unavailable`, dictation unaffected.
  `closeJournal` runs after `insert` / `keepAsLatest` callbacks in the same effect list, so **K5's
  `keepAsLatest` callback must publish synchronously** (App Group write) before returning.

**Caps and cleanup (my choice; please confirm)**
| What | Value | Why |
|---|---|---|
| Segment length | 5 min (9.6 MB) | bounded files, like Hisoyaka |
| Per journal | 30 min of audio (≈ 57.6 MB); past it audio goes to the provider only, entry `capped` | a runaway dictation can't fill the disk |
| Whole store | 200 MB; before a new journal opens, oldest non-live journals are deleted first | protects tight disks |
| Age | 72 h, deleted by any listing (app launch/resume, keyboard tap) | Hisoyaka uses 24 h; a keyboard user may not open the app for a day or two |
| Stray files | segments without a readable entry, older than 1 h | killed before the first save |
| Not offered | < 0.3 s and no speech-level sample (−38 dBFS) → deleted | a tap-and-kill with silence |
| Live | owned by this process, or another process touched it < 5 s ago while `recording` | never offer a running dictation |

**App (Runner + Dart)**
- Reader choice: a **Swift method channel** (`mobile/ios/Runner/RecoveryJournalChannel.swift`,
  `net.potafree.shinsoku/recovery`: `list`, `remove {id}`), registered in `AppDelegate.registerChannels`. Why: Dart
  can't resolve the App Group container path without a channel anyway, and this way liveness, header repair,
  cleanup and the caps have exactly one implementation (the one RecoveryChecks tests). Ids from Dart are validated
  (`[A-Za-z0-9-]`, ≤ 64) so `remove` can't escape the store.
- `mobile/lib/services/recovered_dictations.dart`: `RecoveredDictations` controller + `RecoveryJournalChannel`
  source (MissingPlugin / PlatformException → nothing to recover) + `joinWavPcm16` (segments → one WAV).
- `mobile/lib/features/record/recovered_card.dart`: the "Recovered dictation" card, above the transcript, only
  while idle and not editing (RecordView gets an optional `recovered` slot). Refreshed after the launch profile
  load and on every resume.
- Actions (the journal has no words, so Copy/Insert must transcribe first):
  - **Insert** — transcribe the joined WAV with the current provider settings and the journal's profile (else the
    active one) through the existing batch path `RealTranscriptionService.transcribe`; add a draft; publish it as
    the keyboard's latest + clipboard (`KeyboardBridge.publishText`); **then** delete the journal. Any failure
    (transcription, empty text, publish) keeps it.
  - **Copy** — transcribe (once) and copy to the clipboard; the journal stays, the card shows the text with
    Insert · Copy · Discard.
  - **Try again** — shown after a failure (Try again · Discard); a fresh transcription.
  - **Discard** — delete.
  - One card (newest); "· N more" when others wait. Actions disabled while recording.
- Strings: `recovered*` keys in every ARB (+ pseudo regenerated, gen-l10n run). `check_arb.py` clean.

## Round 2 (coordinator review of #71; rebased onto `kb-inline-01-int` at 1a84356, #72 #73 #79)
- **(a) Card never pushes the picker / record button.** The card now lives in the transcript slot (the slot reports
  the transcript's 72 pt intrinsic height, so the page lays out as without the card); it scrolls inside the slot and,
  when even the compact card doesn't fit (Duo folded portrait: Record is half a screen), shrinks to one row
  "Recovered dictation · 0:35 ›" that opens the full card in a sheet. Compact card: title + time/duration on one
  line, explanation behind an info button, text / errors ≤ 2 lines. The transcript hint is hidden while the card is
  up. The slot layout is only used while a journal exists (the shell passes the card only then); a GlobalKey keeps
  the transcript field across both layouts (an always-on column broke D3; caught by test_diff, fixed).
  Guard: `mobile/test/features/record_recovered_layout_test.dart` — record button + picker on screen and actions
  unclipped (or the sheet has them) on the folded pane, outer display and iPhone, 1× and 2× text, 4 card states
  (24 cases; the old layout fails 12, removing the one-row fallback fails 4) + tap-the-field regression.
- **(1) Interrupted = keep, said on the card.** The controller marks the kept journal `partial: inserted|latest`
  when the drop delivered words; the card shows "Connection lost · part of this was already inserted" (or "…is
  already your latest dictation") and offers **Try again** (transcribes the whole audio) before Insert.
  K5a's `tapCancel` → `keepAsLatest`: the journal is deleted right after the keep, as for any keepAsLatest; if
  K5a ends it with `.interrupted` status the journal is kept and marked `latest`.
- **(b) App Group** = `ProfileGroup.appGroup` (Info.plist `ShinsokuAppGroup`, Flavor.xcconfig); none → no store
  (fail closed; RecoveryChecks case). R09 passes.
- **(c) Targets:** Runner.xcodeproj now has `ShinsokuKeyboard/RecoveryJournal.swift` in ShinsokuKeyboard + Runner and
  `Runner/RecoveryJournalChannel.swift` in Runner. `flutter build ios --simulator --debug` builds Runner + keyboard
  (the build's own edits to AppFrameworkInfo.plist / Podfile.lock / Runner.xcscheme were reverted, not committed).
- Checks on the rebased head: SessionChecks OK, RecoveryChecks 200 seeds 0 failures, flutter analyze clean,
  review_lint ok (R09 incl.), check_arb ok, test_diff no new failures. Renders:
  `build/ui-review/kb-inline-01/round-02/k4/` (96, all devices incl. folds and 200 %) + `…/k4-pseudo/`.

## Files that must join Xcode targets (done in round 2, see above)
| File | Targets |
|---|---|
| `mobile/ios/ShinsokuKeyboard/RecoveryJournal.swift` | **ShinsokuKeyboard and Runner** |
| `mobile/ios/Runner/RecoveryJournalChannel.swift` | Runner |

Until both are in, the Runner target will not compile (AppDelegate calls `RecoveryJournalChannel.register`). The
RecoveryChecks / SessionChecks folders stay out of every target (host-only, like ResolverChecks).
Entitlements: none new (App Group already on both targets).

## Tested (commit 14d7b95 + this notes commit)
- `mobile/ios/ShinsokuKeyboard/SessionChecks/run.sh` → `SessionChecks OK (seeds 1/7/42)`. New: named R25–R30
  (journal opens before the mic; deleted after insert / keep-as-latest / polish-fail; kept on drop, also with no
  words; untouched by kill) and model-test invariants: a forwarded chunk always has an open journal, never two
  journals, journal open ⇔ phase ≠ idle, delete only after a non-interrupted delivery or before any audio,
  interrupted ⇒ kept, delivery effect before the close. Mutation check: forcing `keep: false` on drops fails R28
  and the model test (seed 1).
- `mobile/ios/ShinsokuKeyboard/RecoveryChecks/run.sh` → `200 kill seeds, 0 failures` (kill at random points incl.
  torn odd tails: every segment readable by AVAudioFile, ≥ flushed audio; header patch; live-not-offered;
  delivered → no files; kept → offered at once; quiet → dropped; 72 h + stray cleanup; 5-min rollover; per-journal
  cap; store cap with a live journal surviving; metadata keys whitelist; id validation; unwritable folder).
- Keyboard sources typecheck for iOS: `xcrun --sdk iphonesimulator swiftc -typecheck -application-extension
  ShinsokuKeyboard/*.swift Runner/ProfileGroup.swift` — no errors.
- Runner channel typechecks against Flutter.xcframework (Swift 5 mode) with RecoveryJournal.swift.
- `flutter analyze` — no issues. `python3 tool/review_lint.py` — all ok. `tool/test_diff.sh` — no new failures.
  New tests: `mobile/test/services/recovered_dictations_test.dart` (14: Insert order transcribe → latest → delete;
  failure / publish failure / empty text keep it; Copy keeps; Discard; refresh; double tap; channel shape; WAV
  join; card states).
- Host renders (tier A): `tool/host_review.sh kb-inline-01/round-01/k4 record-recovered,record-recovered-working,
  record-recovered-copied,record-recovered-failed,record-idle dark,light` on iphone, iphone-text200, duo-outer,
  duo-inner-portrait/landscape (+ fold) → `build/ui-review/kb-inline-01/round-01/k4/` (52 images) and pseudo
  `…/k4-pseudo/`. Reviewed: card on raised, one primary (the record button) kept, nothing on the fold, wraps at
  200 %.

## How to verify
```sh
mobile/ios/ShinsokuKeyboard/SessionChecks/run.sh
mobile/ios/ShinsokuKeyboard/RecoveryChecks/run.sh
cd mobile && flutter analyze && flutter test test/services/recovered_dictations_test.dart
tool/host_review.sh kb-inline-01/round-01/k4 record-recovered,record-recovered-failed,record-recovered-copied
```
Tier B (coordinator, after the files join their targets and K5 wires the controller): record in Notes, kill the
keyboard mid-recording (switch to a heavy app / Xcode stop), open Shinsoku → card shows; Insert → Drafts + keyboard
Insert key has it, journal gone; airplane mode drop → text inserted *and* card offered.

## Open questions / for the coordinator
1. **Interrupted = keep.** A drop inserts committed + pending (KB5) *and* keeps the audio, so the card may offer a
   dictation whose partial text is already in the field. I chose this for "nothing lost"; the alternative is to
   delete when the interrupted text is non-empty. KB3's wording allows both; maybe add "an interrupted dictation's
   journal is kept" to KB3.
2. **Design:** the Recovered card is a new element on Record (not in DESIGN §7). It uses `SkCard`, a secondary
   Insert, text Copy/Discard; no new primary. Please add it to DESIGN §7 if accepted.
3. Caps above (30 min / 200 MB / 72 h) — confirm or change.
4. Insert does not load the text into the Record area (only Drafts + latest + snack bar), so a user's unsaved edit
   in the area is never replaced. Say if you want it shown there.
5. Hisoyaka's keyboard also offers recovered entries inside the keyboard; not done here (app only, per the task).
