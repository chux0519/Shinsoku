# State invariants

Timing bugs (pushes vs snapshots vs taps vs the clock, retries, trials, notifications) are checked by
model-based tests: a small reference model plus seeded random event sequences, every invariant asserted
after every event. A new timing bug gets a new rule id here first, then a test.

## Event alphabet
`<event>(<args>)`, … — e.g. `launch`, `resume`, `clock(+Δ)`, `clock_back(Δ)`, `network_fail`,
`purchase_ok`, `reinstall`.

## <Group letter>. <Area>
- **X1 <Short name>.** <One sentence that a test can check after any event.>
- **X2 …**

## D. iPhone Duo posture (capture vs layout)
Events: `resize(window)` (iPhone, Duo outer, inner landscape / portrait, with or without a fold region),
`pick(page)` (tab bar or pane switcher), `toggle` (record button). Tests: `mobile/test/app/posture_test.dart`
(seeded model test, seeds 1 / 7 / 42, plus named cases).
- **D1 Posture never changes capture.** A size, posture or fold change never changes capture state, never
  stops the recorder, and never clears the current transcript; only `toggle` does. Stateful pages (Desktop,
  Settings) keep their State across compact ↔ regular switches.
- **D2 Folding mid-capture lands on Record.** A regular → compact switch while capture is not idle shows
  Record (with Stop), whichever page was picked before. Regression: seed 7, "tab away on the phone, unfold,
  fold".

- **D3 Stacked + keyboard: Record gets the window.** In a stacked split (tabletop, or portrait when flat), while
  a field in Record has focus and the software keyboard is up, the switchable pane steps aside (kept offstage,
  its state intact) and Record fills the window, so its text, status and bottom row (Copy · Record · Done) stay
  above the keyboard; when the keyboard goes down or focus leaves Record, the split returns. A field in the
  switchable pane never collapses it (live-01 decision 2026-11-19). Tests: `mobile/test/model/record_model_test.dart`,
  `mobile/test/app/live_wiring_test.dart` ("D3: …").

## L. Live transcript and the Record area (live-01)
Events: `new_recording(post)` (Record tap), `keyboard_record(post)` (`shinsoku://dictation`), `partial(words)`,
`final(words)` (provider), `drop` (connection lost or provider error, while listening or after Stop), `stop`,
`process` (provider result; a post-processing profile takes two: raw text, then the processed text), `edit(text)`,
`compose(text)` (IME marked text), `done`, `open_draft_elsewhere(text)` (Drafts edits the Record draft),
`keyboard_up` / `keyboard_down` (iPhone Duo, stacked). The shell (`mobile/lib/app/mobile_shell.dart`) creates
one `RecordingPipeline` per recording and mirrors its `LiveTranscript` into the Record area. Seeded model test:
`mobile/test/model/record_model_test.dart` (seeds 1 / 7 / 42 / 99 / 2026; `SHINSOKU_MODEL_SEEDS=<n>`), real
MobileShell on the Duo inner display with a scripted pipeline (`test/model/scripted_pipeline.dart`); named cases
in `mobile/test/model/record_regressions_test.dart`; provider replay for L1/L2 in
`mobile/test/services/live_transcript_replay_test.dart` (T1).
- **L1 Committed only grows.** During listening (and finishing), committed text only grows: each value extends
  the previous one, nothing in it changes or disappears; pending text (the provider's interim words, drawn in
  text-tertiary) may change. The Record area shows exactly committed + pending.
- **L2 Nothing heard is lost or doubled.** On stop, the final text equals committed + the provider's final
  segments (no word lost, none duplicated); a post-processing profile replaces it once with the processed text.
  If the connection drops or the provider fails (while listening or after Stop), the recording stops and
  committed + pending become this recording's draft, shown editable in the area; the status line says
  "Recording stopped" and offers "Record again".
- **L3 One recording, one draft.** A recording's text never lands in a different draft, and editing never
  creates a second one: Done, Copy, a new recording over unsaved edits, and Drafts editing the Record draft all
  update the same entry in place. Record and Drafts show one source: after Drafts edits the Record draft, the
  Record area shows that text. Done after an edit also republishes it (keyboard's latest + clipboard).
- **L4 No composition crosses a record start.** Before a recording starts (Record tap, keyboard, Shortcuts),
  unsaved Record edits are saved with any IME composition committed first; the new recording never starts over
  marked text.

## PR. Active profile (profile-01)
Events: `automation_set(id, at)` (App Intent), `manual_pick(id, at)` (keyboard or app Record selector),
`field_change(kind)` (keyboard), `keyboard_appear(at)`, `app_record_start`, `app_relaunch`, `profile_delete(id)`,
`profile_rename(id)`. The selection `{profileId, source: manual|automation|fieldRule|default, at}` lives in the
App Group (`group.net.potafree.shinsoku`, key `activeProfile.v1`; list of ids and names in `profiles.v1`). Pure
resolver: `resolveActive` in `mobile/lib/services/active_profile.dart` (unit tests:
`mobile/test/services/active_profile_test.dart`). Seeded model test: `mobile/test/model/profile_model_test.dart`
(seeds 1 / 7 / 42 / 99 / 123 / 2026 / 31337; `SHINSOKU_MODEL_SEEDS=<n>` runs seeds 0..n-1), events also
`keyboard_disappear`, `record_stop`, `profile_add`, `full_access(on|off)`, `clock_skew(writer, ±2 s)`; named
cases in `mobile/test/model/regressions_test.dart`.
- **PR1 Record uses what the keyboard shows.** Recording uses exactly the profile that the keyboard shows at the
  moment Record is tapped; the app resolves the selection once at record start and keeps that profile until
  the transcript is done. A keyboard tap passes the shown profile (`shinsoku://dictation?profile=<id>`,
  `profileForRecordStart`); the app can't see field rules or a read-only keyboard's stale profile. Only a
  shown profile that was deleted meanwhile falls back to the selection (PR3 wins). Regression: "PR1: keyboard
  Record tap records what the keyboard shows".
- **PR2 Strict precedence: manual > automation > field rule > default** (user decision 2026-11-19, replaces
  the "made after the keyboard appeared" rule). Between a manual pick and an automation set, the newest write
  is the selection (last writer wins in `activeProfile.v1`; timestamps aren't compared). A field rule applies
  only while no explicit selection is in effect: the stored selection is missing, has source `default`, or
  points at a deleted profile (PR3). It never overrides a manual or automation selection, whatever the
  timestamps, clock skew or when the keyboard appeared. An automation stays in effect across apps; to return
  to the default profile after an app, the user adds a "When <app> is closed → Set Shinsoku Profile:
  <default>" automation (P4 guide). That write has source `automation`, so field rules stay off until a
  selection with source `default` is written (open: a reset intent, see P3-implementation.md). Regressions: "PR2: an automation before appear beats a field rule",
  "PR2: a field rule applies again once the picked profile is deleted".
- **PR3 No dangling selection.** Deleting or renaming a profile never leaves the active selection pointing at a
  missing id: the resolver falls back to the default (first) profile and the app rewrites the stored selection
  to `default`, so the keyboard shows it.
- **PR4 Read-only without Full Access.** Without Full Access the keyboard still shows the last known profile
  read-only and says why it can't switch.

## R. Region defaults (i18n-01 I3)
Events: `launch(device locales)` (may crash after n storage writes, or find storage unreadable), `user_write(key)`
(Settings save, profile edit, or a build from before I3). Storage: secure storage keys `provider_settings.*`,
`voice_profiles.v1`, marker `region_defaults.v1` (`kept` | `applied`). Pure parts: `regionDefaultsFor`
(`mobile/lib/services/region_defaults.dart`), `planRegionSetup` (`mobile/lib/services/region_defaults_store.dart`);
unit tests `mobile/test/services/region_defaults_test.dart`; seeded model test
`mobile/test/model/region_model_test.dart` (same seeds and `SHINSOKU_MODEL_SEEDS` as PR) with named regressions.
- **R1 User settings always win.** A value the user (or an older build) stored is never overwritten by region
  defaults, including after a crash in the middle of applying them; Settings save keeps the language hints it
  does not edit.
- **R2 Defaults are applied once.** Region values are written on at most one launch; once the marker exists, no
  launch writes anything, whatever the device language is now. The marker is written last; unreadable storage
  writes nothing (retried next launch).
- **R3 An upgrade never changes the provider.** An install that has any `provider_settings.*` key or stored
  profiles before region defaults run keeps its values (an absent provider still reads as `bailian`) and only
  gets the marker (`kept`). Absent language hints read as empty = auto-detect, i.e. today's requests.

## E. Shinsoku Pro entitlement (pricing-01)
Events: `buy` (purchased | pending | cancelled | StoreKit error), `approve` (a pending purchase approved later,
delivered by `Transaction.updates`), `refund` (refund or Family Sharing removed: the transaction is revoked;
delivered now, or once back online), `offline` / `online`, `restore` (`AppStore.sync`), `relaunch`. Writer: the
app's StoreKit service `mobile/ios/Runner/ProStore.swift` (`ownedAfter`: a verified live entitlement → owned, a
verified revoked transaction without another live one → not owned, anything else keeps the mirror). Readers: Dart
`ChannelProEntitlement` (`mobile/lib/services/pro_entitlement.dart`), the keyboard
(`KeyboardProfileResolver.readApplicableFieldRules`), the App Intents (`SetShinsokuProfileIntent`). Seeded model
test `mobile/test/model/pro_model_test.dart` (Dart entitlement over the store channels + a port of `ProStore`;
same seeds and `SHINSOKU_MODEL_SEEDS` as PR) with named regressions; mirror reader checks in
`mobile/ios/ShinsokuKeyboard/ResolverChecks`.
- **E1 A purchase is never lost.** Pro comes from StoreKit's verified transactions; offline, on a StoreKit error,
  or when StoreKit knows no transaction, the last known state (App Group mirror `pro.v1`) holds. Errors,
  cancelled or failed purchases and restores never downgrade (Dart applies `purchase`/`restore` answers only
  upwards).
- **E2 Revocation removes Pro** at the next transaction update (refund, revoked Family Sharing): the mirror is
  written `owned=false` and the running app is told over `store/updates`.
- **E3 Downgrade never deletes or rewrites user data.** Profiles, field rules (`fieldRules.v1` stays stored;
  the keyboard just stops applying it), drafts and the active selection are untouched.
- **E4 One source of truth.** The app, keyboard and App Intents read the same mirror `pro.v1`
  (`{owned, updatedAt}`), written only by `ProStore` (and, in Debug builds, by the scene fixture
  `-ShinsokuSceneProFixture` through `ProStore`). A missing or malformed mirror is not Pro.

## KB. Recording inside the keyboard (kb-inline-01)
Events: `tap_record`, `tap_stop`, `chunk` (≈ 85 ms PCM from the web view), `partial(words)`, `final(words)`,
`mic_stopped` (page confirmed its tracks stopped after a flushing stop), `recognition_done` (provider closed the stream after finish; the last final has arrived), `polish_ok(text)`, `polish_fail`, `drop` (network / provider error), `no_audio(3 s)`, `no_ping(3 s)`,
`start_timeout`, `mic_denied`, `low_memory`, `dismiss` (keyboard hidden / host switched), `kill` (extension
process ends), `relaunch`, `toggle_kill_switch`, `app_recover(action)`. Conditions: Full Access, kill switch,
provider (Soniox / Bailian / Apple on-device), key present. Seeded model test: pure Swift state machine in the
keyboard target, checked by a host-run Swift check (`mobile/ios/ShinsokuKeyboard/<Name>Checks/run.sh`, seeds
1 / 7 / 42), named regressions next to it.
- **KB1 One path per tap.** A Record tap either starts recording inside the keyboard or opens the app (today's
  `openDictationApp`), never both and never neither. The app path is taken when the kill switch is off, Full
  Access is missing, the provider's key is missing, memory is below the start minimum, the mic is denied, or the
  recorder has not delivered audio before the start timeout. Before the tap, the Record key shows which of the two
  the next tap takes (record here / open the app, with the reason).
- **KB2 The mic never outlives the session.** After `tap_stop`, any failure, `dismiss`, or `kill`, the page has
  stopped its tracks within 3 s (dead-man: no native ping for 3 s → page stops; no audio for 3 s → native stops).
  No state shows "recording" while no track is live, and none is live while the state is not recording.
- **KB3 Nothing heard is lost.** Every chunk is in the App Group recovery journal before it is sent to the
  provider. The journal of a dictation is deleted only after its text was inserted, or the user discarded it in
  the app. After `kill`, the app offers the journal as "Recovered … Copy · Insert · Try again". An interrupted dictation
  (`drop`) keeps its journal even though committed + pending were delivered, and the app labels it as partly
  inserted.
- **KB4 Insert once, into the field it was made for.** A finished dictation inserts exactly once: the polished
  text when polishing succeeds, otherwise the raw text with a status saying polishing failed. If the keyboard
  was dismissed or the host changed before the text is ready (a document id that changes, including to or from
  unknown), nothing is inserted there; the text becomes the
  latest dictation (Insert key, app) and the journal is kept per KB3. A dictation that failed after start (`drop`, key
  rejected, offline without on-device) is held in the pane: nothing is inserted until the user taps Insert, and
  its journal is kept until Insert or Dismiss (Retry replays the journal).
- **KB5 Committed text only grows; a drop keeps it.** Inside the keyboard, L1 holds for the live preview, and on
  `drop` the dictation ends with committed + pending as its text (L2), never empty while words were shown.
- **KB6 Keys stay in the keychain.** The keyboard reads provider keys only from the shared keychain access
  group; no key value is written to the App Group, UserDefaults, logs, or the journal. The one-time migration
  into the shared group keeps every existing key (an upgraded install records with the same keys, no re-entry).

- **KB7 Undo only removes what the keyboard inserted.** Undo (and the polished ↔ raw swap, and Redo with
  another profile) deletes exactly
  the text + suffix the keyboard inserted, and only while the host's context before the caret ends with exactly
  that text, the text after the caret is unchanged since the insert, and nothing is selected; if the host reports less context than that text, Undo is not offered (never
  a blind delete count). Undo never deletes the dictation itself (Insert puts it back; the journal follows KB3).
  A different host or field never offers Undo for it; "same field" means the same **known** document id
  (an unknown id never offers Undo, swap, Redo or Retry).

- **KB8 A rejected post-processing model is reported, never replaced (polish-01).** When the polish provider
  answers model-unavailable (`model_not_found` / `resource_not_found*`, or a 400/404/422 whose message names
  the model; any other 404 is a wrong base URL: "check the base URL", no flag), the
  dictation delivers the raw text exactly as for any polish failure (KB4 in the keyboard, L2 in the app), the
  status names the cause ("Model unavailable — change it in Shinsoku"), and `provider_settings.polishModelUnavailable`
  holds that model id until a different model is saved. No request goes to another model; at most one retry, and
  only without an optional field the server named (`enable_thinking`, `temperature`). A local-network polish
  server is never contacted from the keyboard (status "not available in the keyboard", raw text).
  Tests: `polish.json` fixture cases (Dart `provider_fixtures_test.dart`, Swift `ClientChecks`), named cases
  `model_not_found_404`, `not_found_html_page`, `retry_only_once`, `lan_host_unavailable_in_keyboard`.

## Z. Chinese output (zh-hant-01)
Setting `chineseOutput` ('' = As recognized, `hans`, `tw`, `hk`), stored with the provider settings, read-only in
the keyboard. Converter: `zh_script_converter.dart` = `ZhScriptConverter.swift`, data from `tool/gen_zh_hant.py`.

- **Z1 Live conversion never rewrites shown text.** The live preview converts finished clauses only (text up to the
  last clause separator); the shown committed text only grows (L1). The delivered text is the mapper's final text
  (`ZhLiveMapper.finalText`), so what was shown is what is inserted. On a dropped recording the shown committed +
  pending text stays as shown. Tests: `live.json` (Dart `zh_script_converter_test.dart`, `zh_pipeline_test.dart`
  "live updates … follow live.json"; Swift `ZhScriptChecks` mapper + `ZhScriptBackend` simulation).
- **Z2 As recognized is 1.1.0.** With the default, no conversion, no prompt line, no guarded pass, no locale
  change: every live update and the text are the provider's. Tests: `zh_pipeline_test.dart` "As recognized",
  `polish.json` (no line without the setting), `ondevice_locale.json` (unchanged locale).
- **Z3 After polish only a guarded pass.** Polished text is converted only clause by clause where a clause holds a
  wrong-script character; correct text is left alone (idempotent). Tests: "guarded idempotent" (all Taiwan golds
  unchanged), `pipeline.json` guarded cases, `ClientChecks` chinese_output cases.
- **Z4 Never converts Japanese or Korean.** Text with kana or hangul, or without Han characters, is returned as
  is. Tests: `pipeline.json` gate cases, "gate" test.
- **Z5 App = keyboard.** Both ports pass the same fixtures (`parity.json`, `pipeline.json`, `live.json`,
  `prompt_lines.json`, `ondevice_locale.json`) byte for byte.
- **Z6 Picked = stored (zh-hant-02; generalised by S1–S3).** A pick in Settings › Chinese output is stored at
  once, like every other setting (S2). The app's next pipeline and the keyboard's next recording use it. Tests:
  `settings_autosave_app_test.dart` (real shell, in-memory keychain), `settings_autosave_test.dart` "a pick stores
  at once"; scene `ChineseOutputSceneTests` step 1 picks in the UI.

## S. Settings apply on change (settings-autosave, user 2026-12-09)
No Save button: Settings stores what the form shows. Events: pick (switch, segment, picker, preset, "same key",
Browse model), keystroke, focus change, tab leaves Settings (TickerMode off), app inactive/hidden/paused, Settings
disposed, store succeeds/fails, settings arrive from the shell.

- **S1 One write path, last value wins.** Every provider-settings store (Settings, a profile turning
  post-processing on) goes through the shell's `LatestWriter`: writes never interleave, a value queued behind a
  running write replaces older queued values, the store ends with the last value given. The shell publishes a
  stored value only when nothing newer is queued. Each store also runs `activeProviderConfigured` → cloud flag and
  clears a stale "model unavailable" flag (`ProviderSettingsStore.save`). Tests: `latest_writer_test.dart` (incl.
  "model: random writes, delays and failures", 200 seeds).
- **S2 Typed before suspended.** A pick stores at once. Typing stores `SettingsView.storeDelay` (1 s) after the
  last keystroke, and at once on focus loss, leaving Settings, the app going inactive/hidden/paused, or dispose —
  so a value typed in Settings is stored before the app can be suspended. Caret moves alone never store. Tests:
  `settings_autosave_test.dart` "typing stores once…", "focus loss…", "leaving Settings…", "the app going to the
  background…", "dispose…"; `settings_autosave_app_test.dart` tab switch and background cases.
- **S3 The form is the truth while Settings is open.** Settings arriving from the shell with the values Settings
  last sent are never applied (caret, selection and focus stay); other values (launch load, a profile turning
  post-processing on) are applied and cancel a pending text store. A failed store keeps the form as typed, shows
  the save-failed snackbar, and the next change or flush retries. Tests: "the stored value coming back keeps the
  caret and the typing", "a failed store keeps the typed text and says so".
- **S4 Nothing is stored on unread settings.** Until the stored settings were read once (launch still loading, or
  the keychain unreadable, e.g. launched in the background before first unlock) Settings shows defaults; a change
  made then is never written (it would replace the stored keys). The shell tags each change with whether it was
  made on loaded settings; an untagged one reads again first: still unreadable → refused (save-failed snackbar, the
  form keeps its values); readable → Settings shows the stored values and that one change is dropped (snackbar).
  A failed load is retried on every resume. Tests: `settings_autosave_app_test.dart` "load failed: no store until
  read; a retry shows the stored values and drops that change", "load failed: resume reads again…" (keychain that
  throws on provider reads, then works).

## C. Service configurations (provider-configs-01, user 2026-12-09)
A configuration is one set of provider fields (recognition + post-processing, `providerConfigFields` in
`lib/services/provider_configs.dart`); preferences (Chinese output, language hints, On this iPhone, post-processing
on/off, cloud processing, keyboard) stay global. Storage: keychain items `provider_configs` (JSON list) and
`provider_configs.active` (id), shared group. Events: autosave store, Reset to default, import add-and-use /
add-only / update, switch, rename, delete, a failed keychain write (live or list), launch load (readable or not).

- **C1 Active = live.** The active configuration's values always equal the live provider settings' fields
  (`configValuesOf(live)`; On this iPhone is global, so the entry keeps its cloud provider). Every provider-field store
  (autosave, Reset, import) also updates the active entry, in the same serialized step (one lock for the shell's
  writer and every configuration operation). The keyboard keeps reading the live settings unchanged. The live
  settings are the truth: if a list write was lost (crash, failed write), the next load repairs the list — an entry
  equal to the live values becomes active, else the active entry takes the live values.
- **C2 Switch is all-or-nothing.** Switching (and import add-and-use / update) writes the list with the new active
  entry first, then the live settings with the all-or-nothing rollback of an import. A failed live write restores
  the previous live values and the previous list; the previous configuration stays active and the user sees a
  message. A failed list write changes nothing. Rename / delete / add-only change only the list; a failed write
  leaves it as it was (message).
- **C3 Nothing before the read (extends S4).** The list is read only after the stored provider settings were read;
  until both were read, no configuration is created, changed, migrated or switched (operations are refused with
  the not-loaded message). An unreadable list is retried with the settings (resume), never replaced.
- **C4 Migration once, nothing lost.** First load with no `provider_configs` item: one entry "My configuration"
  (stored with an empty name, shown localized) with the live values, active. The old `provider_settings.*` items
  stay where they are (the keyboard and an older build read them). A second load finds the list and does nothing.
- Always at least one entry; the active entry can't be deleted. Tests: `test/model/provider_configs_model_test.dart`
  (random sequences, failing writes, reload after every event), `test/services/provider_configs_test.dart`
  (migration A3), `test/app/provider_configs_test.dart` (shell + Settings).

## Process
- Seeds are fixed in CI. A failing seed prints its shrunk sequence and is kept as a named regression case.
- Three layers: pure model test → real UI driven with fakes (clock, network, payments) → device scenario
  script with PHASE marks for recording.
