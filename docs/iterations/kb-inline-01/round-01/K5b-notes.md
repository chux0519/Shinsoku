# K5b notes — new keyboard UI part 2 (tray, Redo, Record path, errors / offline, kb.micDenied)

Unit K5b of kb-inline-01 (issue #60; #56, #57, #58). Branch `kb-k5b-ui`, PR into `kb-inline-01-int`. Implementer:
Opus. Based on `kb-inline-01-int` 8dae915 (K8 #70 merged); uses K8's `KeyboardBackendFactory` /
`AppGroupOnDeviceAvailability` as agreed (no stub).

## What was done
**1. Profile tray (#56 C).** `KeyboardProfileTray` covers the key rows (status row stays): header "Profile", ✕,
grid of 36 pt cells (`KeyboardTrayLayout`: 2 columns below 600 pt, 3 from 600 pt — landscape phones and Duo
unfolded; rows = what fits), current profile accent-subtle + check, overflow → last cell "All profiles in Shinsoku"
(opens the app via `<scheme>://open`). Tap-to-cycle and the `UIMenu` are gone; long-press opens the same tray;
VoiceOver custom actions "Use <name>" stay. Locked (dimmed, no tray) while starting … polishing, in review, while a
failure is held or retrying. Field-rule note when `shownSource == fieldRule`:
"Field rule here: Chat. A pick here wins over the rule." (see open question 1).
**Pro locks:** none drawn. pricing-01 makes selecting any profile free ("manual switching stays free", custom
profiles "stay selectable but not editable"); no existing rule locks a profile for selection, so the tray has no
lock state. If you want the mockup's lock on custom profiles, that is a new pricing rule (open question 2).

**2. Redo + continue (#57).** Right after an insert, while KB7 allows replacing it and polishing is set up
(`config.polishes`), the tray is titled "Redo with" (current = the profile that polished it). A pick polishes the
same spoken words with that profile (`ProviderDictationBackend.polish`, no recording, the selection is unchanged)
and, when the answer arrives, `KeyboardInsertRules.redo` replaces exactly the inserted text — re-checked against the
host at that moment (typed / Undo / caret moved meanwhile → "Not replaced — the text changed"). Status "Polishing
with Chat…" → "Replaced with Chat" + success haptic; "What I said" then swaps against the new text. Polish failure
(`58c`): inserted as said + a **Retry** chip = Redo with the same profile. Continue speaking = Record again →
appends (U25).

**3. Errors / offline / no key (#58 B).**
- Record key shows its path before the tap (`KeyboardRecordPath.decide`, same gate order as KB1): "Record",
  "Record · on this iPhone" (offline, K8 on-device), "Record · saved for later" (offline, no on-device), or "Open
  Shinsoku" + caption (to add a key / Full Access is off / records there [kill switch, batch provider] / low memory
  here / to allow the mic). The idle status row says what the next tap needs ("Add a recognition key in Shinsoku",
  "Offline · on this iPhone, no polish", …). The tap hands the session conditions for exactly the shown path (P13
  model: 5000 random combinations, the session's gate never disagrees with the key, logged reason = shown reason).
- Offline: `KeyboardNetworkMonitor` (NWPathMonitor, unknown = online) → `KeyboardBackendFactory.make(config:,
  offline:, onDevice: AppGroupOnDeviceAvailability, profile:)`; polish = `route.polishes(config)`, journal
  provider = `route.providerName(config)`. Route `onDeviceOffline`: listening status "Listening · 0:07 · on this
  iPhone", after insert "Offline · on this iPhone, no polish". No route while offline with a key →
  `KeyboardOfflineJournalBackend`: records into the journal only, reports `rejected(.offline)` once the flush ended
  (all audio is in the journal), the session ends it as interrupted with the journal kept (R37).
- After-start failures are **held** (`KeyboardHeldDictation`): pane keeps the words, warning outline, a title
  ("Connection lost", "Key not accepted", "No quota left", "Offline — recording saved"), status row "Stopped".
  Words → Insert (accent) · Retry/Open app + "Dismiss" chip; no words → Retry/Open app · Dismiss with a one-line
  explanation. Retry (connection / offline, journal present) = `KeyboardJournalReplay`: reads the kept WAV
  segments lazily (85 ms chunks, 4× real time), new recognition + polish, then inserts like a finished dictation
  (KB4: other field → kept as latest) and deletes the journal; Cancel during Retry returns to the held words; still
  offline → "Still offline — try again when connected". Key rejected / quota → Open app (`<scheme>://open`, no
  recording starts; the app has the recovered recording). Classification: `KeyboardProviderFailure.classify`
  (mirror of Dart `describeFailure`'s key / quota branches) → new `KeyboardRecognitionEvent.rejected(_)`; the
  controller remembers `lastFailure` and sends the session its usual `drop`.
- Behaviour change vs K5a: an interrupted dictation is no longer inserted on the drop; it is held (decided in #58 B).
  The journal's `partial` marker for it is now `latest` (was `inserted`).

**4. kb.micDenied (app).** `MicPermissionMirror` in `AppDelegate.swift`: denied → `true`, granted → `false`, not
asked → key removed; written at launch and on every `didBecomeActive` (a permission prompt or a Settings change
ends that way). iOS has no separate "restricted" record permission; it reports `denied`.

## Files
- New (added to the ShinsokuKeyboard target in `Runner.xcodeproj`, 8 lines):
  `ShinsokuKeyboard/KeyboardDictationPlan.swift` (pure: Record path, tray layout, held dictation),
  `ShinsokuKeyboard/KeyboardProfileTray.swift` (tray, cell, network monitor).
- Changed: `KeyboardViewController.swift`, `KeyboardDictationController.swift` (lastFailure, journal ids, offline
  backend, journal replay), `KeyboardDictationBackend.swift` (`rejected`, `KeyboardProviderFailure`),
  `ProviderClients.swift` (forward classifies), `KeyboardInsertFlow.swift` (`redo`), `KeyboardLivePane.swift`
  (warning look, title line), `KeyboardProfileResolver.swift` (`appURL`), `Runner/AppDelegate.swift`,
  `Localizable.xcstrings` + `tool/i18n/native.json` (39 strings × 10 languages, 2 stale keys removed),
  SessionChecks / ClientChecks / RenderChecks, OnDeviceChecks (handles the new `rejected` event).

## Tests (tier A)
- `SessionChecks/run.sh` (seeds 1/7/42 and 3/5/99/1234): all K1–K5a checks + U20–U25 (Redo replaces exactly the
  insert, keeps the spoken words, refused after typing / Undo / caret move; continue = append), P1–P13 (Record
  path; P13 seeded KB1-visible model), T1–T7 (tray grid), F1–F7 (failure classes, held actions), R37–R38 (offline
  journal / drop with words), **Redo added to the seeded KB7 host model** (every redo deletes only the keyboard's
  own characters, the new text sits at the caret). Mutation checked by hand: `redo` without its `canTakeBack` guard →
  6 failures (U22–U24 and all three model seeds).
- `ClientChecks` (+ failure classes through `forward`), `RecoveryChecks` (200 kill seeds), `ResolverChecks`,
  `KeychainChecks`, K8's `OnDeviceChecks` (incl. real en-US / zh-CN clips): pass.
- `xcodebuild -target ShinsokuKeyboard -sdk iphoneos -configuration Release`: BUILD SUCCEEDED. `flutter build ios
  --simulator --debug` (Runner + keyboard, compiles AppDelegate's `MicPermissionMirror`): built (its own
  Podfile.lock / scheme / AppFrameworkInfo edits reverted).
- `swiftc -typecheck` iOS 15, Swift 5 and 6: no diagnostics in K5b code (pre-existing ones in
  ProviderClients / KeyRepeater / KeyboardProfileButton only).
- `review_lint.py`: all ok (R06/R07 strings). `flutter analyze`: no issues. No Dart changed in K5b, so
  `tool/test_diff.sh` was not run.
- Renders: `RenderChecks/run.sh` → `build/ui-review/kb-inline-01/round-01/k5b-host/`: 24 scenes (9 K5a + 15 K5b:
  tray-pick, tray-rule, tray-many, tray-redo, redoing, replaced, path-no-key, path-kill-switch,
  path-offline-ondevice, path-offline-saves, listening-ondevice, held-connection, held-key, held-offline, retrying)
  × iPhone / iPhone landscape / Duo outer / Duo unfolded portrait (669) / Duo unfolded landscape (951) × dark/light
  = 240 PNGs. Defects found and fixed in the same round: empty pane under "Key not accepted" (now explains where the
  recording is), status + pane title said the same thing (status is "Stopped"), ✕ drawn as a filled key.

## Needs tier B (coordinator)
1. Tray: open / pick / close by tap and long-press; VoiceOver order (header, cells with Selected, Close; escape
   gesture closes); Dynamic Type in cells.
2. Redo in Notes / Messages: Dictation → Redo with Chat → replaced; typing during the polish → "Not replaced".
3. Airplane mode: Record key label flips within a second; with K8 locale installed → on-device; without → saved,
   then Retry once online (pace 4× real time accepted by Soniox and Bailian realtime?).
4. Key rejected (wrong key) and quota: pane + Open app → app shows the recovered recording.
5. Mic denied in Settings → back to the host: Record key shows "to allow the mic" (needs the app to have been
   active once after the change — the keyboard cannot read the app's permission itself).
6. Memory with a long Retry (journal read lazily; check peak).

## Open questions
1. Tray note wording: the task said "Rule for this app", but field rules are per **field kind** (search, URL, email,
   message), not per app; I wrote "Field rule here: Chat. A pick here wins over the rule." OK?
2. Pro lock in the tray: none under current pricing rules (selection is free). Keep it that way?
3. Redo does not change the selected profile (it is about this text). Should a Redo pick also become the profile
   for the next dictation?
4. iPhone Duo unfolded: the tray's 3 columns and the pane are not split at the hinge (no display-feature data in the
   extension; a width guess is against DESIGN §6). Same as K5a open item 4.
5. Invariants (coordinator edits the doc): KB4 "a finished dictation inserts exactly once" — an interrupted one is
   now held and inserts only on Insert (or Retry's result); KB3 last sentence: the app labels it "latest", not
   "partly inserted". Suggest adding both.
6. Retry pace (4× real time) and resending the whole journal (not only the part after the drop): research #58 Q3.

## Round 1 review follow-up (coordinator, 2026-12-06)
- **Truncation:** `RenderChecks/run.sh` now renders any catalog language (`SHINSOKU_RENDER_LANGS="en ja zh-Hant ko de
  es zh-Hans fr pt-BR it"`, strings written from `Localizable.xcstrings` next to the binary) and lists every one-line
  label that would draw "…" after its allowed shrinking. Before the fixes: 16 (en) … 34 (de) per language, also in
  K5a strings; after: **0 in all 2400 renders** (10 languages × 24 scenes × 5 canvases × 2 themes). Outputs:
  `build/ui-review/kb-inline-01/round-01/k5b-host[-<lang>]/`.
- Fixes: "All profiles" (+ ↗ icon), "Offline · saved for later", "As said" (was "Replaced with what you said"),
  "Not polished · as said", "Check, then insert"; shorter de / pt-BR ("Repetir") / it / es / fr / ko / ja / zh
  where needed. Status text shrinks to 85 % before anything else; with a chip in the row (What I said / Back to /
  Retry / Dismiss) a status that still does not fit hides its text (alpha; icon stays, the text was announced, the
  chip names the state) — e.g. de "Zurück zu Dictation". Key titles shrink to 70 %, Record-key captions to 80 %;
  landscape held keys show titles only.
- **Text 200 %:** the keyboard uses fixed point sizes (KeyboardTheme; no Dynamic Type API, like the system keyboard),
  so larger text settings do not change these renders; nothing to re-render.
- Decisions applied: tray note "Field rule: <profile>"; no Pro lock; Redo stays one-off (selection unchanged);
  KB4 wording for held dictations and the Duo hinge are with the coordinator / tier B.

## Exact source tested
`48de020` (code; this notes commit follows). All checks, the Release keyboard build and the 2400 renders ran on it.
