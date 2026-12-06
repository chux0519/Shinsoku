# K5a notes — new keyboard UI part 1, wiring K1–K4

Unit K5a of kb-inline-01 (issue #60). Branch `kb-k5a-ui`, PR into `kb-inline-01-int`. Implementer: Opus.
Tier A done here; tier B items for the coordinator are listed at the end.

## What was done
**Wiring (KB1–KB5).** `KeyboardViewController` owns one `KeyboardDictationController` (created lazily, one per
keyboard instance, so the hidden web view is never duplicated). At each Record tap it reads
`KeyboardProviderConfig.loadShared()` + `KeyboardPolishProfile.loadShared(id: shownProfile)` and puts a fresh
`ProviderDictationBackend` into a `KeyboardBackendSlot` (no key / batch mode → nil → `keyPresent = false` → app
path). Gate inputs: `KeyboardDictationController.conditions(... SharedKeychainKeyPresence(), ProfileGroup.defaults)`.
`openApp` → today's `openDictationApp`. Provider name + profile id go to `recordTapped` for K4's journal. The
`onAudio` hook and all journal code are untouched. `viewWillDisappear` and a different `documentIdentifier` in
`textDidChange` send `dismissed()` (KB4); `didReceiveMemoryWarning` → `memoryWarning()`.

**Session (coordinator-approved additions).** `tapCancel` (starting … polishing: hard `stopMic("cancelled")` +
`cancelRecognition`, insert nothing; words → `keepAsLatest(text, .cancelled)`, none → `nothingHeard`; K4's
`closeJournal(keep: false)` follows the keep) and `tapAsSpoken` (polishing → `insert(rawText, .raw)`; a late
`polishOk` is ignored because the session is idle / the generation moved). `rawText` is now `private(set)` so the UI
has the spoken words for "What I said". Controller: `cancelTapped()`, `asSpokenTapped()` (one line each).

**UI (#53 B, #54 A+C, #55 by Auto commit).**
- Main row slot holds two rows: today's Insert · Record · Delete, and the active row = `KeyboardLivePane` + side
  column. Same height (no jump), edit row unchanged.
- Pane: committed text-primary, pending text-tertiary; long text = last whole lines behind a leading "…"
  (`KeyboardTailLines.fit`, TextKit line fragments; no scroll view); 17 pt portrait, 15 pt landscape; danger
  outline 1.5 pt only while starting/recording (KB2); VoiceOver: one element "Live text", value = committed, trait
  `updatesFrequently`; announcements on state changes only.
- Side column: Stop (new `KeyboardKey.Style.danger`) + Cancel while listening; Stop dimmed while finishing;
  As spoken + Cancel while polishing; Insert (accent) + Discard in review. Portrait stacked (primary 1.5×), landscape
  side by side (both 72 pt tall; titles only).
- Status row: `Listening · 0:07` (danger dot), Finishing…, Polishing…; the profile button is dimmed and locked while
  a dictation or review is open (decision 9). New statuses: polish failed / connection lost (warning tint),
  removed, replaced, back to <profile>, cancelled, not inserted, nothing heard.
- Auto commit on: insert on Stop with the profile's commit suffix (`KeyboardCommitSuffix.apply`), success haptic;
  Insert key becomes **Undo** while KB7 allows. Off: review in the pane, Insert / Discard (Discard keeps it as the
  latest). `KeyboardPolishProfile.autoCommit` is read from `voice_profiles.v1` (absent → true, as Dart).
- "What I said" ↔ "Back to <profile>" chip in the status row after a polished insert (and in review, swapping the
  shown text). Insert after Undo / Cancel / Discard puts the same dictation back, with Undo again.
- Every keyboard dictation becomes the latest text (`LatestTextStore.publish`: same App Group keys as the app's
  `publishLatestText`, suffix included as the app does; not on the pasteboard, never logged).

**KB7 (`KeyboardInsertFlow.swift`, pure).** `KeyboardInsertion` + `KeyboardInsertRules.canTakeBack / insert / undo /
swap / reinsert` returning host edits (`deleteBackward(n)` per Character, `insert`). Rule: in the field, same
`documentIdentifier`, < 10 min, nothing selected, context before the caret available, at least as long as the
text and ending with exactly text + suffix, **and the context after the caret equal to what it was at the insert**.
The last clause is stricter than KB7's wording: the seeded model found (seeds 1 and 7) that with the same
dictation inserted twice and the caret moved back behind the first copy, the context-before check alone deletes
the wrong copy (named regression U17). Suggest adding that clause to KB7 in state_invariants.md.
Record kept in memory only; a hidden keyboard forgets it (no Undo rather than a guess).

**App.** Settings › Keyboard › "Record inside the keyboard" (`SkListRow.toggle`, default on), localized row
names exactly as K6-notes; subtitle "When off, the keyboard opens Shinsoku to record." in 12 ARBs (+ pseudo).
`KeyboardRecordSetting` over `keyboard_bridge` (`recordInKeyboard` / `setRecordInKeyboard`, bool only) →
`AppDelegate` writes `kb.recordInKeyboard` in the App Group. The section is a widget (`SettingsKeyboardSection`)
so the host render shows the real thing.

**Strings.** 25 new keyboard strings in `Localizable.xcstrings`, translations in `tool/i18n/native.json`
(i18n_native.py). "Polishing" has no glossary term yet (app says "Processing…"); I used ja 整えています / zh 润色 /
ko 다듬는 / de Überarbeitung / es pulir / fr retouche / pt polir / it rifinitura — please have them read.
"Opens Shinsoku to record" (old Record hint) is now unused in the catalog.

**Project.** `KeyboardInsertFlow.swift`, `KeyboardLivePane.swift` added to the ShinsokuKeyboard target (8 lines).

## Files
- New: `ShinsokuKeyboard/KeyboardInsertFlow.swift`, `KeyboardLivePane.swift`, `RenderChecks/{main.swift,run.sh}`,
  `lib/services/keyboard_record_setting.dart`, `lib/features/settings/record_in_keyboard_row.dart`,
  `test/features/record_in_keyboard_test.dart`.
- Changed: `KeyboardViewController.swift`, `KeyboardDictationSession.swift`, `KeyboardDictationController.swift`
  (two methods), `KeyboardProviderConfig.swift` (autoCommit), `KeyboardKey.swift` / `KeyboardTheme.swift` (danger),
  `SessionChecks` (R31–R36, KB7 U1–U18 + seeded host model), `ClientChecks` (autoCommit expectation),
  `Runner/AppDelegate.swift`, `settings_view.dart`, ARBs + gen, `test/host_review/scenes.dart`, `native.json`,
  `Localizable.xcstrings`, `project.pbxproj`.
- Note: the first commit's message says R25–R30; after the rebase on K4 (which took those names) they are R31–R36.

## Tests (tier A) — exact source tested: `989d00d` (code); notes commit follows
- `SessionChecks/run.sh`: gate, R1–R36 (R31–R36 = cancel while starting / recording / finishing / polishing, as
  spoken + late polish, as spoken after dismiss), KB7 U1–U18, seeded session model (cancel / as spoken in the
  alphabet; KB4 "never inserted after cancel", cancelled text = what was shown or sent to polish, as spoken =
  the polished input), **seeded KB7 host model** (fake `UITextDocumentProxy` with per-character authorship:
  every keyboard delete must remove exactly the record's own characters, never with a selection / short context /
  other field; also "Undo is offered for an untouched insert at the caret"). Seeds 1/7/42 and 3/5/99/1234 pass.
  Mutations checked by hand: cancel → insert (R32 + all seeds fail), drop the `hasSuffix` check (4 failures),
  drop the selection check (U7 fails).
- `ClientChecks`, `RecoveryChecks` (200 kill seeds), `ResolverChecks`, `KeychainChecks`: pass.
- `xcrun swiftc -typecheck` iOS 15, Swift 5 and 6: no diagnostics in K5a code (only the pre-existing KeyRepeater
  Swift 6 warnings). `xcodebuild -target ShinsokuKeyboard -sdk iphoneos -configuration Release`: BUILD SUCCEEDED.
- `flutter test test/features/record_in_keyboard_test.dart`: 5 pass. `flutter analyze`: no issues.
  `review_lint.py`: all ok. `tool/test_diff.sh`: no new failures (0 known). `flutter build ios --simulator
  --debug` (Runner + keyboard, compiles the AppDelegate channel): built (its own Podfile.lock / scheme /
  AppFrameworkInfo edits reverted).

## Evidence (tier A, simulator-free)
- `mobile/ios/ShinsokuKeyboard/RenderChecks/run.sh` builds the **real** `KeyboardViewController` for Mac Catalyst
  with `-D SHINSOKU_HOST_RENDER` (a scene hook and a theme style override exist only under that flag) and renders
  9 scenes × iPhone portrait (402×226) / landscape (750×176) / iPhone Duo outer (466×226) × dark/light = 54 PNGs →
  `build/ui-review/kb-inline-01/round-01/k5a-host/`. Scenes: idle, listening, listening-long, polishing, inserted,
  as-said, polish-failed, undone, review.
- App row: `tool/host_review.sh kb-inline-01/round-01/k5a-settings settings-keyboard,settings-keyboard-off` (en and
  pseudo) → `build/ui-review/kb-inline-01/round-01/k5a-settings[-pseudo]/`.
- Defects found in these renders and fixed in the same round: hidden side keys' ratio constraints squashed Cancel;
  the chip stretched (KeyboardKey has no intrinsic width); landscape side keys were 38/26 pt (now side by side, 72).

## Needs tier B (coordinator)
1. End to end in Notes / Messages: Record → live text → Stop → polished insert + suffix; Undo; What I said ↔ Back;
   As spoken while polishing; Cancel in each phase; review profile (Insert / Discard); kill switch off → app.
2. Whether `documentContextBefore/AfterInput` update synchronously after our `insertText` (else Undo appears only
   after the next `textDidChange`), and `deleteBackward` per Character for emoji / CJK / combining marks.
3. `documentIdentifier` stability across `textDidChange` in the same field (a change dismisses the dictation).
4. iPhone Duo unfolded: the pane and side column are not yet split at the hinge (no display-feature data in the
   keyboard today); renders cover folded only. Proposal: K5b with the tray.
5. VoiceOver order (Stop first after Record), Dynamic Type sizes in the pane, peak memory with the pane live.

## Open questions
1. KB7 wording: add "and the text after the caret is unchanged since the insert" (see U17)?
2. Cancel after words were heard shows "Cancelled — Insert puts it back" — OK, or silent?
3. The Chat profile's newline suffix is applied on auto insert (research #55 Q4 still open for send-on-return apps).

## Round 1 review follow-up (coordinator, 2026-12-06)
1. **Profile control missing in the renders:** the fixture's fault, not the code's (Catalyst has no App Group, so
   `refreshProfile` found no profiles). The render hook now seeds three profiles and Full Access
   (`override var hasFullAccess` under `SHINSOKU_HOST_RENDER` only); all 54 scenes re-rendered — the control shows
   next to the chip, dimmed while listening/polishing/review. Tap-to-cycle unchanged.
2. **"Polishing…":** already U+2026 in the source and in all 10 catalog languages (checked byte-wise, and no
   literal "..." in the PR's added lines); the Catalyst system font draws the ellipsis much like three dots.
3. **Decisions:** Q1 KB7 gets the after-caret clause (coordinator edits the doc); Q2 Cancel status kept; Q3 done:
   `KeyboardInsertRules.autoInsertSuffix` drops a newline suffix on **auto** insert when
   `textDocumentProxy.returnKeyType == .send` (nothing appended instead); review Insert (an explicit tap) keeps the
   profile's suffix. Named regression U19 (+ chat profile in a send field inserts no newline).
