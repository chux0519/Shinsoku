# K2 — shared keychain group + one-time migration (notes)

Implementer notes, kb-inline-01 round 01. Invariant: KB6. **Data migration: merge only after the device
check below on an upgraded install (coordinator, tier B).**

## What was done
- Entitlements (`keychain-access-groups`):
  - Runner: `$(AppIdentifierPrefix)$(PRODUCT_BUNDLE_IDENTIFIER)` **first**, then
    `$(AppIdentifierPrefix)net.potafree.shinsoku.shared`. The first entry is the default group for writes
    without a group, so listing the app's own group first keeps every other item (Nearby credentials, field
    rules, region marker) exactly where it was.
  - ShinsokuKeyboard: `$(AppIdentifierPrefix)net.potafree.shinsoku.shared`.
- Info.plist `ShinsokuKeychainGroup` (both targets) and `ShinsokuKeychainLegacyGroup` (Runner) carry the full
  team-prefixed names; checked in a signed Release build of the keyboard:
  `DKSW9646HG.net.potafree.shinsoku.shared`, entitlement signed in.
- App channel `net.potafree.shinsoku/keychain` → `groups` (`KeychainGroupChannel`, AppDelegate.swift). Returns
  nil when a name is unexpanded; Dart then leaves everything as before.
- Dart `mobile/lib/services/shared_keychain.dart`:
  - Shared items = every `provider_settings.*` item (both API keys, provider, models, base URL, hints,
    textTransformEnabled) **and** `voice_profiles.v1`. Wider than "the two keys" on purpose: the keyboard
    needs the provider/model/hints and the active profile's prompt to record and polish (K3/K5), and those
    already live in the keychain; no new App Group data. Field rules, Nearby, region marker stay put.
  - `migrate()` on every launch, before region defaults (`mobile_shell.dart`). Per item: no shared copy →
    copy the old value, read back, compare; only with a verified shared copy is the old item deleted, and
    only from the app's own group (an ungrouped delete would remove the copy too); the copy is re-checked
    after the delete and restored from memory if missing. Never throws; failures stay where they were and
    are retried next launch. Idempotent (second run touches nothing). Android / no groups → skipped.
  - Reads: shared group first, then an ungrouped read (finds the pre-K2 item). Writes: shared group; if
    that throws (entitlement missing), ungrouped as before.
  - `ProviderSettingsStore`, `VoiceProfileStore` and region defaults (`SecureSettingsStorage`) go through it.
    `SecureSettingsStorage.readAll` now returns key names only (values were never used).
  - Debug log line `SHINSOKU_KEYCHAIN KeychainMigrationReport(moved:…, alreadyShared:…, failed:…)` — counts
    only.
- Keyboard `ShinsokuKeyboard/KeychainKeys.swift` (added to the keyboard target): read-only;
  `KeychainKeys.key(.sonioxApiKey | .bailianApiKey)` → `ProviderKey` (`isPresent`, `value`; description is
  redacted) and `readString(account)` for non-secret shared items. Nil/missing on any error or unexpanded
  group. Needs Full Access.

## Tests (tier A)
- `mobile/test/services/shared_keychain_test.dart` (17 cases) with a fake keychain that models iOS group
  semantics (ungrouped read finds any group, ungrouped delete deletes every match): upgrade, idempotent, no
  groups, invalid groups, shared write fails, write silently dropped (verify fails), old delete fails, newer
  shared value wins, copy lost by the delete → restored, read/write routing, fallback; **KB6 seeded fault
  model** (seeds 1/7/42 × 50 rounds, random faults on every keychain call, 1–4 launches): no key ever lost or
  changed, and a fault-free launch completes the move.
- `mobile/ios/ShinsokuKeyboard/KeychainChecks/run.sh` (host): group validation, key never in
  `description` / `debugDescription`.

## Exact source tested
`41ef8bf` (K2 commit): `flutter analyze` no issues; `tool/test_diff.sh` no new failures (0 known);
`shared_keychain_test.dart` 17/17; `KeychainChecks/run.sh` all passed; `python3 tool/review_lint.py` all ok;
`flutter build ios --debug` ✓ — signed Runner entitlement `keychain-access-groups` =
[`DKSW9646HG.net.potafree.shinsoku`, `DKSW9646HG.net.potafree.shinsoku.shared`], Info.plist groups expanded;
keyboard appex (Release, iphoneos) entitlement = [`DKSW9646HG.net.potafree.shinsoku.shared`].

## Device check for the coordinator (tier B, upgraded install — required before merge)
1. On a physical iPhone install the **current main** build with the dev bundle id; in Settings enter a Soniox
   key and a Bailian key, pick Soniox, edit a profile prompt; record once to confirm the keys work.
2. Install this branch **over it** (no delete). Launch; in the Xcode console expect
   `SHINSOKU_KEYCHAIN KeychainMigrationReport(moved: N, alreadyShared: 0, failed: 0, skipped: false)`, N ≥ 4.
3. Settings shows both keys (masked) and the same provider; the edited prompt is there; record once → works
   without re-entering anything.
4. Kill and relaunch: `moved: 0, alreadyShared: N, failed: 0`.
5. Change the Soniox key in Settings, relaunch, check it stuck (writes land in the shared group).
6. Keyboard side (with K5 or a debug hook): `KeychainKeys.key(.sonioxApiKey).isPresent == true` with Full
   Access on; `false` with Full Access off.
7. Rollback is **not** clean: a build without the shared-group entitlement cannot see the moved items, so
   installing main over this build shows empty keys/provider settings/profiles (the items still exist and
   reappear when a K2 build is installed again). That is why this is a data migration. If a rollback is ever
   needed, ship a build that keeps the entitlement and copies items back instead of reverting.

## Open questions
- The shared group name is fixed (`net.potafree.shinsoku.shared`) like the App Group. A dev build with
  another bundle id on the same device as the TestFlight build would share both. Today no dev bundle id
  exists in the project; if one is added, derive the shared group from it too.
- Items keep accessibility `unlocked` (as before); the keyboard only runs while unlocked.
