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

## Build flavors (coordinator review, round 1)
Before this change, App Group and keychain group were the same for every build: a dev build on the user's iPhone
(with the App Store build) would have read, overwritten and migrated the production keys.
- `mobile/ios/Flavor.xcconfig` (the only place the ids are named):
  `SHINSOKU_BUNDLE_BASE = net.potafree.shinsoku.dev`, `SHINSOKU_BUNDLE_BASE[config=Release] = net.potafree.shinsoku`,
  `SHINSOKU_APP_GROUP = group.$(SHINSOKU_BUNDLE_BASE)`,
  `SHINSOKU_KEYCHAIN_GROUP = $(AppIdentifierPrefix)$(SHINSOKU_BUNDLE_BASE).shared`. Included by
  `Flutter/Debug.xcconfig`, `Flutter/Release.xcconfig` (Runner; Profile uses Release.xcconfig but the
  `[config=Release]` condition keeps Profile on dev) and `ShinsokuKeyboard/Version.xcconfig`.
- Runner bundle id `$(SHINSOKU_BUNDLE_BASE)`, keyboard `$(SHINSOKU_BUNDLE_BASE).keyboard` (all 3 configs).
  RunnerTests / KeyboardSceneTests bundle ids unchanged (their base configs are the Pods xcconfigs; they hold no
  shared data).
- Entitlements: `$(SHINSOKU_APP_GROUP)`, `$(SHINSOKU_KEYCHAIN_GROUP)`; Info.plists (both): `ShinsokuAppGroup`,
  `ShinsokuKeychainGroup`; Runner also `ShinsokuKeychainLegacyGroup` (`$(AppIdentifierPrefix)$(PRODUCT_BUNDLE_IDENTIFIER)`).
- Code reads Info.plist only: `ProfileGroup.appGroup` (empty → `defaults` nil, fail closed; the keyboard's latest-text
  store uses it too), `KeychainKeys.sharedGroup` (valid only if `<team>.<base>.shared` for this build's
  `group.<base>`), `KeychainGroupChannel.groups` and Dart `KeychainGroups.valid` (team-prefixed, shared = legacy +
  `.shared`). No group id literal left in Swift, Dart or scripts.
- `tool/ios_keyboard_scene.sh` reads app id, keyboard id and App Group from the built products (Debug = dev).
- Lint R09 (`tool/review_lint.py`, rule M15): a group id literal anywhere under `mobile/` or `tool/` except
  `Flavor.xcconfig` fails.

### Release values unchanged
`xcodebuild -showBuildSettings -sdk iphoneos`, Runner and ShinsokuKeyboard, before (`f53de71`) vs after, keys
PRODUCT_BUNDLE_IDENTIFIER, CODE_SIGN_ENTITLEMENTS, INFOPLIST_FILE, DEVELOPMENT_TEAM, PRODUCT_NAME, versions:
**Release identical**; the only Release additions are the new `SHINSOKU_*` settings. Debug/Profile change as
intended:
```
Runner           Debug/Profile  PRODUCT_BUNDLE_IDENTIFIER  net.potafree.shinsoku          -> net.potafree.shinsoku.dev
ShinsokuKeyboard Debug/Profile  PRODUCT_BUNDLE_IDENTIFIER  net.potafree.shinsoku.keyboard -> net.potafree.shinsoku.dev.keyboard
```
Signed `flutter build ios --release` products (same values as the K2 build before flavors):
- Runner.app: `net.potafree.shinsoku`; application-groups [`group.net.potafree.shinsoku`]; keychain-access-groups
  [`DKSW9646HG.net.potafree.shinsoku`, `DKSW9646HG.net.potafree.shinsoku.shared`]; Info.plist
  ShinsokuAppGroup / ShinsokuKeychainGroup / ShinsokuKeychainLegacyGroup = `group.net.potafree.shinsoku` /
  `DKSW9646HG.net.potafree.shinsoku.shared` / `DKSW9646HG.net.potafree.shinsoku`.
- ShinsokuKeyboard.appex: `net.potafree.shinsoku.keyboard`; [`group.net.potafree.shinsoku`];
  [`DKSW9646HG.net.potafree.shinsoku.shared`].
Debug (dev) via `tool/ios_keyboard_scene.sh --build-only`: TEST BUILD SUCCEEDED (Runner, keyboard,
KeyboardSceneTests, RunnerTests); app `net.potafree.shinsoku.dev`, keyboard `net.potafree.shinsoku.dev.keyboard`,
App Group `group.net.potafree.shinsoku.dev` on both bundles.

### For the device check
- The first signed Debug build for a device registers, via automatic signing, the App IDs
  `net.potafree.shinsoku.dev`, `net.potafree.shinsoku.dev.keyboard` and the App Group
  `group.net.potafree.shinsoku.dev` in the team (I did not build for a device).
- The upgrade check runs inside the **dev app only** (the App Store install is never touched): Debug builds
  accept the launch argument `-ShinsokuKeychainPreK2`, which makes the keychain channel return no groups, so the app
  reads and writes exactly as before K2 (ungrouped, app's own group). Launch once with it to seed keys, then
  normally to migrate (steps below). `#if DEBUG` only; Release ignores it.
- Both apps register the `shinsoku://` URL scheme; with the dev and App Store apps installed, which one a
  keyboard link opens is up to iOS. Not changed here (Release must keep `shinsoku`); a dev scheme is a possible
  follow-up.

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
`41ef8bf` (K2 commit) and `b63c8be` (flavors; analyze, test_diff, review_lint incl. R09, all host checks, signed Release build, Debug scene build-for-testing re-run on it): `flutter analyze` no issues; `tool/test_diff.sh` no new failures (0 known);
`shared_keychain_test.dart` 17/17; `KeychainChecks/run.sh` all passed; `python3 tool/review_lint.py` all ok;
`flutter build ios --debug` ✓ — signed Runner entitlement `keychain-access-groups` =
[`DKSW9646HG.net.potafree.shinsoku`, `DKSW9646HG.net.potafree.shinsoku.shared`], Info.plist groups expanded;
keyboard appex (Release, iphoneos) entitlement = [`DKSW9646HG.net.potafree.shinsoku.shared`].

## Device check for the coordinator (tier B, upgraded install — required before merge)
On the user's iPhone, dev flavor only (`net.potafree.shinsoku.dev`; the App Store app stays untouched):
1. Install this branch's Debug build. Launch it with `-ShinsokuKeychainPreK2` (Xcode scheme argument, or
   `xcrun devicectl device process launch --device <id> net.potafree.shinsoku.dev -- -ShinsokuKeychainPreK2`).
   Console: `SHINSOKU_KEYCHAIN KeychainMigrationReport(… skipped: true)`. In Settings enter a Soniox key and a
   Bailian key, pick Soniox, edit a profile prompt; record once to confirm the keys work. Quit.
2. Launch normally (no argument). Expect `KeychainMigrationReport(moved: N, alreadyShared: 0, failed: 0,
   skipped: false)`, N ≥ 4.
3. Settings shows both keys (masked) and the same provider; the edited prompt is there; record once → works
   without re-entering anything.
4. Kill and relaunch: `moved: 0, alreadyShared: N, failed: 0`.
5. Change the Soniox key in Settings, relaunch, check it stuck (writes land in the shared group).
6. The App Store app on the same phone still shows its own keys, unchanged (it never sees the dev groups).
7. Keyboard side (with K5 or a debug hook): `KeychainKeys.key(.sonioxApiKey).isPresent == true` with Full
   Access on; `false` with Full Access off.
8. Rollback is **not** clean: a build without the shared-group entitlement cannot see the moved items, so
   installing a pre-K2 build over this one shows empty keys/provider settings/profiles (the items still exist and
   reappear when a K2 build is installed again). That is why this is a data migration. If a rollback is ever
   needed, ship a build that keeps the entitlement and copies items back instead of reverting.

## Open questions
- Items keep accessibility `unlocked` (as before); the keyboard only runs while unlocked.

## URL scheme per flavor (coordinator follow-up, branch kb-flavor-url-scheme)
With the dev and App Store apps on one phone, both answered `shinsoku://`; a dev keyboard could open the App Store app.
- `Flavor.xcconfig`: `SHINSOKU_URL_SCHEME = shinsoku-dev`, `[config=Release] = shinsoku`. Runner
  `CFBundleURLSchemes` = `$(SHINSOKU_URL_SCHEME)`; both Info.plists get `ShinsokuURLScheme`.
- Swift: `ProfileGroup.urlScheme` (Info.plist, validated; empty → no link). Keyboard
  `KeyboardProfileResolver.dictationURL(profileId:scheme:)` (used by `openDictationApp`) and Runner
  `DeepLinkRouter` use it; the router forwards only its own scheme and answers `scheme` on the deep_link channel.
- Dart: `DeepLinkBridge.isAppLink` checks the host's scheme (cached value, M13); when the host doesn't answer
  (tests) it trusts the host's filter. New widget test: with `shinsoku-dev`, a `shinsoku://` link is ignored and
  `shinsoku-dev://` opens the page.
- Scene tests: `SceneTestCase.appURL(path)` with the scheme from `TEST_RUNNER_SHINSOKU_URL_SCHEME`, exported by
  `tool/ios_keyboard_scene.sh` from the built app's Info.plist (default `shinsoku-dev`, scene builds are Debug).
- ResolverChecks: explicit schemes, dev scheme, empty scheme → nil, Info.plist parsing.
- R09 also rejects `shinsoku://` / `shinsoku-dev://` outside tests, fixtures and `*Checks/` (doc comments now say
  `<scheme>://`; the App Review note in `tool/asc_submit.py` says "its URL scheme").

Release unchanged — signed `flutter build ios --release`, Info.plist before (flavor commit build) → after:
```
Runner.app             + <key>ShinsokuURLScheme</key><string>shinsoku</string>   (only change)
ShinsokuKeyboard.appex + <key>ShinsokuURLScheme</key><string>shinsoku</string>   (only change)
CFBundleURLTypes[0].CFBundleURLSchemes = [shinsoku]  (unchanged); entitlements unchanged
```
Debug (scene build-for-testing, TEST BUILD SUCCEEDED): `CFBundleURLSchemes = [shinsoku-dev]`, `ShinsokuURLScheme =
shinsoku-dev` in app and keyboard.
Tier A on this branch: analyze clean, test_diff no new failures, review_lint all ok, all four host checks pass.
