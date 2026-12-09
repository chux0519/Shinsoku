# settings-autosave T1 — implementation notes

Branch `settings-autosave`. Tested source: the commit this file lands in (code at `4003f6d` + these notes).

## What changed
- **No Save Settings button.** `SettingsView` stores what the form shows through one callback,
  `onProviderSettingsChanged` (replaces `onProviderSettingsSaved` + `onChineseOutputChanged`; `providerSettingsSaving`
  removed).
  - Picks (speech provider segment, On this iPhone, Chinese output, text post-processing, Bailian mode; in the
    post-processing card: preset, "same key", a model picked in Browse via `PolishForm.onPicked`/`pickModel`) store at
    once (`_pick`).
  - Text fields (Bailian base/key/batch model/realtime URL/streaming model, Soniox key/model, polish base/key/model)
    store `SettingsView.storeDelay` (1 s) after the last keystroke; caret-only moves don't store. Flushed at once on
    focus change (`FocusManager` listener), leaving Settings (`TickerMode` of the IndexedStack page turns off), app
    `inactive/hidden/paused`, and dispose. Trimmed as before (`_formSettings` = the old `_save` body).
  - The form is the source of truth: incoming settings equal (`sameStoredValues`) to what Settings last sent are not
    applied (caret/selection/focus kept). Other incoming values (launch load, a profile turning post-processing on)
    are applied and cancel a pending text store.
  - Failure: the existing save-failed snackbar; the fields keep the typed text; the next change/flush retries.
    (Chinese output no longer reverts on failure — same rule as every other control.)
- **One write path** in the shell: `LatestWriter<ProviderSettings>` (`lib/services/latest_writer.dart`), serialized,
  last value wins; `_ensurePostProcessingForProfile` uses it too. Each store still runs `ProviderSettingsStore.save`
  (clears a stale model-unavailable flag) and sets `_cloudProcessingEnabled = activeProviderConfigured`; the shell
  publishes a value only when nothing newer is queued, and waits for the launch load first.
- Removed (generalised): `ProviderSettingsStore.saveChineseOutput`, `ProviderSettings.sameExceptChineseOutput` (→
  `sameStoredValues`), `_saveChineseOutput`, `_providerSettingsSaving`.
- l10n: `settingsSave`, `settingsSaving`, `settingsSaved` deleted from all 13 ARB files, regenerated (+ `dart format`).
  `settingsSaveFailed` kept. Keyboard storage key names unchanged (`ProviderSettings.storageValues` untouched).
- Docs: invariants **S1–S3** (`docs/design/state_invariants.md`), Z6 updated; **R14** generalised
  (`docs/review_rules.md`); lint R14 now flags any bare-`setState` `onChanged` and `settingsSave` / `onPressed: _save` /
  `onProviderSettingsSaved` in `settings_view.dart` (mutation-checked: catches both one-line and wrapped forms).
- Scenes: none tapped Save (ChineseOutputSceneTests already leaves Settings without it). No Swift change, so no
  `--build-only` run was needed.

## Evidence (tier A)
- `flutter analyze`: no issues. `python3 tool/review_lint.py`: all ok. `tool/test_diff.sh`: no new failures (0 known).
- Tests:
  - `test/features/settings_autosave_test.dart` (replaces `settings_save_test.dart`): no button / nothing stored on
    open; a pick stores at once (keeps language hints, I3); typing stores once after it stops, trimmed; the stored
    value coming back keeps caret/selection/focus; focus loss, tab hidden, background, dispose each flush before the
    delay; a failed store keeps the text, shows the snackbar, the next flush retries.
  - `test/app/settings_autosave_app_test.dart` (was `chinese_output_autosave_test.dart`): real shell + in-memory
    keychain: type key (past debounce) + pick Taiwan + toggle post-processing → next pipeline uses them → a new shell
    on the same storage shows them; tab switch and background flush before the debounce.
  - `test/services/latest_writer_test.dart`: ordering/coalescing, failure, and a 200-seed model test.
  - Mutation check: removing the `sameStoredValues(_lastSent)` guard fails 2 tests.
  - `post_processing_section_test.dart` "Settings stores the post-processing card once typing stops" (was a Save tap).
- Renders: `build/ui-review/settings-autosave/round-01/t1{,-zh-Hant}/iphone/` — `settings` and new scene
  `settings-autosave` (scrolled to the post-processing card: Profiles follows directly), dark + light, en + zh-Hant.
  The renderer printed one CLIPPED note for the sample draft text on the (offstage) Drafts page in
  `settings-autosave-light` en; not part of Settings.

## Review fix (S4, from t2pd)
- A failed launch load left defaults in Settings; the first autosave would have written them over the stored keys.
  Now `_saveProviderSettings` tags each change with `onLoaded`; `_storeProviderSettings` refuses an untagged change
  after reading again (`ProviderSettingsNotLoaded`, existing save-failed snackbar): still unreadable → form keeps its
  values; readable → Settings shows the stored values, that change dropped. Also covers a change made while the
  launch load is still running (the old "known edge" below is gone). Resume retries a failed load.
- Tests: two shell tests with a keychain that throws on provider reads, then works. Mutation: disabling the guard
  fails the first one.
- Found, not fixed (out of scope): `VoiceProfileStore.load` throws unhandled when the keychain is unreadable at launch
  (`_loadVoiceProfiles`, seen in the test log). Same class of risk for profile writes; worth its own task.

## Open / for the coordinator
- Tier B: on a simulator, change the key in Settings, leave, record in the keyboard (planned by the coordinator).
