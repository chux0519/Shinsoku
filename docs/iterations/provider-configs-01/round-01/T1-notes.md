# provider-configs-01 round 01 — T1 implementation notes

Branch `provider-configs`, one PR. Spec: `docs/iterations/provider-configs-01/PLAN.md` (scope 1–4, A1–A4).
Invariants C1–C4 were added to `docs/design/state_invariants.md` first, then the model test, then the code.

## Field set (a configuration's `values`, `providerConfigFields`)
`speechProvider`, `sonioxApiKey`, `sonioxRealtimeUrl`, `sonioxModel`, `bailianApiKey`, `bailianApiBase` (= region),
`bailianAsrMode`, `bailianRealtimeUrl`, `bailianRealtimeModel`, `bailianAsrModel`, `bailianTextModel` (legacy polish
model, still read when `polishModel` is empty), `polishPreset`, `polishApiBase`, `polishApiKey`, `polishModel`
("same key as recognition" = empty `polishApiKey` with a Bailian preset).
Global, never in a configuration: `chineseOutput`, `sonioxLanguageHints`, `bailianLanguageHint`,
`textTransformEnabled`, cloud processing, keyboard settings, and **On this iPhone**: it is the `ondevice` value of
`speechProvider`, so an entry stores the cloud provider instead (`configValuesOf(live, cloud:)`), and switching
keeps `ondevice` when it is on (`applyConfigValues`). A setup link with recognition still switches away from On this
iPhone, as before.

## What changed
- **Service** `lib/services/provider_configs.dart`: `ProviderConfig` (id, name, origin manual/link + label + host,
  values), `ProviderConfigList` (+ `reconcile`), `ProviderConfigStore` (keychain `provider_configs` JSON +
  `provider_configs.active`, shared group: `SharedKeychain.isSharedItem` now includes them), `ProviderConfigs`
  (ChangeNotifier; every operation and the shell's settings store run under one FIFO lock).
  - C1: `storeLive(next, save)` wraps the shell's `LatestWriter` store: live items, then the active entry takes the
    values (list write best effort). Live is the truth: `load()` repairs a lost list write (active matches → keep;
    another entry matches → it becomes active; else the active entry takes the live values).
  - C2: switch / add-and-use / update write the list (new active) first, then the live items; a failed live write
    puts the previous live values and the previous list back and rethrows. Every list-only write (add only,
    rename, delete) restores the previous list if the second item (active id) fails after the first went through.
  - C3: `load()` only after the settings were read (`_loadProviderSettings` calls it); an unreadable list stays
    unloaded (no write) and is retried on resume; every operation throws `ProviderConfigsNotLoaded` until then.
  - C4: no list (or undecodable) → one entry with an **empty name** (shown as "My configuration" in the UI's
    language until renamed), the live values, active. `provider_settings.*` are untouched.
- **Shell** (kept small): `_providerConfigs` + `_ShellLiveSettings` adapter; `_storeProviderSettings` runs inside
  `storeLive` (the old `allOrNothing` field of the writer is gone: imports no longer use the writer); import flow
  now picks Add and use / Add only / Update (`_providerConfigsReady` = S4 + C3); `_switchProviderConfig`;
  `settings/service-configs` deep link (for the scene, no Flutter scrolling, M07); draft source captured at
  recording start.
- **UI**: Settings › Recognition first row "Service configuration" (value = active name, `settings.configs`);
  `features/settings/provider_configs_page.dart` (list, check + fill on the active one, "Provider · host" under
  linked ones, ••• → Rename / Delete; Delete not offered for the active one, with a note; Semantics
  `configs.entry`). Import sheet: primary "Add and use" (`import.confirm`), text button "Add only"
  (`import.add-only`), or primary "Update" when an entry with the same label + host exists. Note text says a new
  configuration is added and what the link doesn't set is copied from the one in use.
- **Drafts**: `DraftEntry.configName` / `recognitionProvider` (optional, default ''). Drafts are memory-only (no
  JSON exists), so nothing to migrate. List row and editor keep ONE caption line (review fix): with a
  configuration "time · configuration · provider" (`draftCaptionDetail`), else "time · profileName" as before.
- **Debug scene hook** `-ShinsokuSceneProviderSettings snapshot|restore|clear` covers `provider_configs*` too.
- **Strings**: 20 keys in all ARBs (+ zh/pt copies, pseudo); removed `providerImportAction`,
  `providerImportOthersKept`, `providerImportDone`. Glossary row "service configuration".

## Evidence (source = PR head)
- A1 `test/model/provider_configs_model_test.dart`: real service + store + `ProviderSettingsStore` over a keychain
  that fails the n-th write / all writes / the list read; events Edit (incl. On this iPhone, a global pref), Import
  add-and-use / add-only, Update, Switch, Rename, Delete, Launch; after every event memory and a fresh load must
  equal the reference model (and the live items). 7 seeds × 60 in CI; 300 seeds pass locally. Mutation check: removing
  the list restore on a failed switch, or removing the load repair, both fail (shrunk sequences printed). 4 named
  regressions.
- A2 `test/app/provider_configs_test.dart` (9, real shell, in-memory keychain): migration + row; Add and use keeps
  My configuration's key, switch back restores the live values and removes the server row, no key in RichText /
  Semantics on sheet and page; Add only; Update (no duplicate); failed switch (previous stays, message); C1 edit in
  Settings updates the active entry; rename / delete rules; deep link; draft source line.
  `test/app/provider_import_test.dart` updated (snackbar text, list items excluded from the "only named fields" check).
- A3 `test/services/provider_configs_test.dart` (7): 1.1.2 settings → exactly one entry, same values, preferences
  excluded, only the two list items added; second launch: zero writes; On this iPhone keeps the cloud provider;
  unreadable list never replaced; undecodable list remade; shared group; no key in `toString`.
- A4 `flutter analyze` clean; `python3 tool/review_lint.py` all ok; `check_arb` 0 problems; `tool/test_diff.sh` no
  new failures (0 known). ProviderLinkSceneTests extended; `--build-only` under Xcode 27.2: TEST BUILD SUCCEEDED,
  0 warnings. No simulator booted.
- Host renders `build/ui-review/provider-configs-01/round-01/` (settings, provider-configs, provider-import,
  provider-import-asr, provider-import-update, drafts-list, draft-editor, settings-paste × iphone, iphone-text200,
  duo-outer, duo-inner-portrait/landscape × light/dark) and `round-01-pseudo` (passes, no overflow). Fixed in the
  round: the ••• button shifted on the active row (check mark after it) → aligned.

## Open / for the coordinator
- Tier B as planned: ProviderLinkSceneTests now does import → page via `settings/service-configs` → switch back →
  server row gone; then Live, Keyboard, InlineDictation. Not run here.
- A failed **autosave** can still leave part of the live items written (pre-existing: `ProviderSettingsStore.save`
  writes items in parallel; Settings retries). With configurations, the next launch then copies that partial state
  into the active entry (C1: live is the truth). The model test therefore injects only "all writes fail" or "list
  write fails" for autosaves; switch/import failures are injected at every write index.
- Review fix (coordinator): the two draft caption lines are now one; host fixture values agree (renders redone).
- DESIGN.md bullet: coordinator (scope 5).

## Fix round (tier B at acb92a5: ProviderLinkSceneTests 'configs-relay: element not found')
- Cause: `Semantics(identifier: 'configs.entry')` wrapped the row, but on iOS it became an unlabeled sibling node
  next to the row's Button, so filtering the identifier by label found nothing.
- Fix: `SkPressable` / `SkListRow` take an optional `semanticsIdentifier` set on the control's own node; the
  configurations row uses it, so identifier, label ("name\nProvider · host") and Selected are one Button. The active
  row now has a no-op tap instead of none (it was exposed as "Disabled"). The ••• button stays its own Button.
- Test: "each row is one semantics node: identifier, label, selected". Scene unchanged (its query now hits the
  Buttons). `--build-only` under Xcode 27.2: TEST BUILD SUCCEEDED, 0 warnings; analyze, review_lint, test_diff clean.
