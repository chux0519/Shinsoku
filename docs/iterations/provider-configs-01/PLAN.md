# provider-configs-01 — service configurations: keep several, switch as a set (plan, 2026-12-09)

User decisions 2026-12-09:
- A configuration is one set: recognition and post-processing together.
- Switching happens in App Settings only; keyboard switching comes later.
- Free for everyone.
- Ships in 1.1.3.

Today a setup link overwrites the user's own keys; after this change it adds a configuration instead.
Worker model: default (Opus) — keychain storage, migration, an invariant across autosave / import / switch.

## Model
- `ProviderConfig {id, name, origin (manual | link: label + host), values}`. `values` holds the provider fields of
  `ProviderSettings`:
  - which recognition provider is active;
  - Soniox: key, realtime URL, model;
  - Bailian: key, realtime / ASR URLs and models, region, mode;
  - post-processing: preset, base URL, key, model, "same key as recognition".
- The worker lists the exact field set in its notes.
- Preferences stay global and are not part of a configuration:
  - Chinese output, language hints, on-device recognition;
  - post-processing on/off, cloud processing;
  - keyboard settings.
- Storage:
  - one keychain item `provider_configs` (JSON list) plus `provider_configs.active` (id), in the same shared group
    as the other provider settings;
  - keys stay in the keychain only.

## Invariants (add to docs/design/state_invariants.md as C1–C4)
- **C1** The active configuration always equals the live provider settings.
  - Every provider-field store (autosave, import, Reset to default) also updates the active entry.
  - The keyboard keeps reading the live settings unchanged.
- **C2** Switching writes the chosen configuration's values into the live settings all-or-nothing, the same way import
  does. If the write fails, the previous configuration stays active and the user sees a message.
- **C3** Configurations are never created, changed or migrated before the stored settings have been read (extends S4).
- **C4** Migration on first launch after the update: if `provider_configs` is missing, create one entry named "My
  configuration" from the live settings and make it active. The old keys stay where they are, so a revert of the app
  loses nothing.

## Scope
1. **Settings › Recognition, first row "Service configuration".**
   - The row shows the active name and opens a page listing the configurations, with a checkmark on the active one
     and the host under linked ones.
   - Tapping an entry switches to it (C2).
   - Rename and Delete per entry. Deleting the active entry is not offered. There is always at least one entry.
2. **Import.**
   - A setup link (deep link or paste) no longer overwrites. It creates a new configuration named after the link's
     label (or the host).
   - The confirm sheet's primary action becomes "Add and use"; a secondary "Add only" adds without switching.
   - If an entry with the same origin (label + host) exists, the sheet offers "Update" (replace its values; switch to
     it) instead of adding a duplicate.
3. **History.** Each new draft records the configuration name and the recognition provider. Drafts and the editor
   show it as one small secondary line (e.g. "Shinsoku test service · Soniox"). Old drafts show nothing.
4. Strings in all ARBs.
5. DESIGN.md bullet (coordinator).

## Acceptance
- A1 Unit tests: C1–C4 as a model test in the `tool/model_check.py` pattern, or a Dart model test with random
  operation sequences: autosave edits, import add / add-only / update, switch, rename, delete, failed store, load
  failure.
- A2 Widget tests:
  - list page;
  - switching updates the live settings;
  - import adds instead of overwriting: "My configuration" keeps its keys;
  - Update path;
  - no key in any rendered text or Semantics.
- A3 Migration test: settings from 1.1.2 produce exactly one "My configuration" with the same values; running
  migration twice is a no-op.
- A4 `flutter analyze`, `python3 tool/review_lint.py`, `tool/test_diff.sh`; host renders (light/dark, iPhone + Duo).
- Tier B (coordinator):
  - ProviderLinkSceneTests extended: import → new configuration active → switch back to "My configuration" → server
    row gone → state restored;
  - Live, Keyboard and InlineDictation scene suites.
