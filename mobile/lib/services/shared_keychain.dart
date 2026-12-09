// kb-inline-01 K2: provider settings (keys included) and the voice profiles
// live in a keychain access group shared by the app and the keyboard extension
// (invariant KB6, docs/design/state_invariants.md).
//
// Before K2 every item was written without an access group, so iOS put it in
// the app's default group (`<team>.<bundle id>`). The keyboard can only read
// items in a group both targets list in `keychain-access-groups`, so the
// shared items are copied once into that group (`migrate`), verified, and only
// then deleted from the old group. Reads prefer the shared group and fall back
// to an ungrouped read, so a failed or partial migration never hides a key.
//
// Only iOS has access groups: elsewhere (and when the app cannot tell its
// group names) everything stays exactly as before. The group names come from
// Info.plist per build flavor (dev builds have their own), never from code.
import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Storage-key prefix of `ProviderSettingsStore` (kept here to avoid an
/// import cycle; `provider_settings.dart` uses the same value).
const providerSettingsPrefix = 'provider_settings.';

/// Storage key of `ProviderConfigStore` (and `<key>.active`).
const providerConfigsKey = 'provider_configs';

/// Storage key of `VoiceProfileStore`.
const voiceProfilesKey = 'voice_profiles.v1';

/// The full access-group names, as signed into the app (`<team>.` prefix).
class KeychainGroups {
  const KeychainGroups({required this.shared, required this.legacy});

  /// Listed by both the app and the keyboard.
  final String shared;

  /// The app's own group, where items without a group were written before K2.
  final String legacy;

  /// `legacy` is `<team>.<bundle id>` with the team prefix expanded, and
  /// `shared` is `legacy.shared` — true for every build flavor
  /// (mobile/ios/Flavor.xcconfig), false for unexpanded or mixed names.
  bool get valid =>
      RegExp(r'^[A-Z0-9]{10}\.[A-Za-z0-9][A-Za-z0-9.-]*$').hasMatch(legacy) &&
      shared == '$legacy.shared';
}

/// The keychain operations the shared store needs. `group: null` is the
/// plugin's default: a read or delete matches the item in every group the app
/// can access, a write updates every match or adds to the default group.
abstract class KeychainBackend {
  Future<String?> read(String key, {String? group});
  Future<void> write(String key, String value, {String? group});
  Future<void> delete(String key, {String? group});

  /// Names of all items (any group).
  Future<Set<String>> keys();
}

class SecureStorageKeychainBackend implements KeychainBackend {
  const SecureStorageKeychainBackend();

  static const _android = AndroidOptions(encryptedSharedPreferences: true);
  static const _ungrouped = FlutterSecureStorage(aOptions: _android);

  FlutterSecureStorage _storage(String? group) => group == null
      ? _ungrouped
      : FlutterSecureStorage(
          aOptions: _android,
          iOptions: IOSOptions(groupId: group),
        );

  @override
  Future<String?> read(String key, {String? group}) =>
      _storage(group).read(key: key);

  @override
  Future<void> write(String key, String value, {String? group}) =>
      _storage(group).write(key: key, value: value);

  @override
  Future<void> delete(String key, {String? group}) =>
      _storage(group).delete(key: key);

  @override
  Future<Set<String>> keys() async => (await _ungrouped.readAll()).keys.toSet();
}

/// Counts only: a report never carries a key or a value.
class KeychainMigrationReport {
  const KeychainMigrationReport({
    this.moved = 0,
    this.alreadyShared = 0,
    this.failed = 0,
    this.skipped = false,
  });

  final int moved;
  final int alreadyShared;
  final int failed;

  /// No access groups on this platform / build: nothing was touched.
  final bool skipped;

  @override
  String toString() =>
      'KeychainMigrationReport(moved: $moved, alreadyShared: $alreadyShared, '
      'failed: $failed, skipped: $skipped)';
}

/// Reads [KeychainGroups] from the app (iOS only). Null when unavailable.
typedef KeychainGroupsLoader = Future<KeychainGroups?> Function();

const _channel = MethodChannel('net.potafree.shinsoku/keychain');

Future<KeychainGroups?> loadPlatformKeychainGroups() async {
  if (!Platform.isIOS) return null;
  try {
    final groups = await _channel.invokeMapMethod<String, String>('groups');
    final shared = groups?['shared'];
    final legacy = groups?['legacy'];
    if (shared == null || legacy == null) return null;
    final result = KeychainGroups(shared: shared, legacy: legacy);
    return result.valid ? result : null;
  } catch (_) {
    return null;
  }
}

class SharedKeychain {
  SharedKeychain({
    KeychainBackend backend = const SecureStorageKeychainBackend(),
    KeychainGroupsLoader loadGroups = loadPlatformKeychainGroups,
  }) : _backend = backend,
       _loadGroups = loadGroups;

  /// The app's instance; tests build their own.
  static final instance = SharedKeychain();

  final KeychainBackend _backend;
  final KeychainGroupsLoader _loadGroups;
  // The resolved value, not the Future: a Future cached across widget tests
  // belongs to an earlier test's zone and never completes in the next one.
  KeychainGroups? _groups;
  var _groupsLoaded = false;

  /// Items the keyboard reads: every provider setting (keys, provider, models,
  /// hints) and the voice profiles (the active profile's prompt).
  /// provider-configs-01: the configuration list sits next to them.
  static bool isSharedItem(String key) =>
      key.startsWith(providerSettingsPrefix) ||
      key == voiceProfilesKey ||
      key == providerConfigsKey ||
      key.startsWith('$providerConfigsKey.');

  Future<KeychainGroups?> get groups async {
    if (_groupsLoaded) return _groups;
    final groups = await _safeGroups();
    _groups = groups;
    _groupsLoaded = true;
    return groups;
  }

  Future<KeychainGroups?> _safeGroups() async {
    try {
      final groups = await _loadGroups();
      return groups != null && groups.valid ? groups : null;
    } catch (_) {
      return null;
    }
  }

  Future<String?> read(String key) async {
    final groups = await this.groups;
    if (groups != null && isSharedItem(key)) {
      try {
        final shared = await _backend.read(key, group: groups.shared);
        if (shared != null) return shared;
      } catch (_) {
        // Fall through to the ungrouped read (the pre-K2 item).
      }
    }
    return _backend.read(key);
  }

  Future<void> write(String key, String value) async {
    final groups = await this.groups;
    if (groups != null && isSharedItem(key)) {
      try {
        await _backend.write(key, value, group: groups.shared);
        return;
      } catch (_) {
        // The shared group is unusable (entitlement missing): keep the value
        // where it was before K2 rather than losing the change.
      }
    }
    await _backend.write(key, value);
  }

  Future<Set<String>> keys() => _backend.keys();

  /// One-time move of the shared items into the shared group. Idempotent and
  /// safe to run on every launch; never throws (KB6):
  /// 1. no shared copy yet → copy the old value, read it back, compare;
  /// 2. only with a verified shared copy is the old item deleted (from the
  ///    app's own group, never ungrouped: that would delete the copy too);
  /// 3. the shared copy is checked again after the delete and restored from
  ///    memory if it went missing.
  /// An item that fails stays where it was and is retried next launch.
  Future<KeychainMigrationReport> migrate() async {
    final groups = await this.groups;
    if (groups == null) {
      return const KeychainMigrationReport(skipped: true);
    }
    final Set<String> names;
    try {
      names = (await _backend.keys()).where(isSharedItem).toSet();
    } catch (_) {
      return const KeychainMigrationReport(failed: 1);
    }
    var moved = 0;
    var alreadyShared = 0;
    var failed = 0;
    for (final key in names.toList()..sort()) {
      switch (await _migrateOne(key, groups)) {
        case _Outcome.moved:
          moved++;
        case _Outcome.alreadyShared:
          alreadyShared++;
        case _Outcome.failed:
          failed++;
      }
    }
    return KeychainMigrationReport(
      moved: moved,
      alreadyShared: alreadyShared,
      failed: failed,
    );
  }

  Future<_Outcome> _migrateOne(String key, KeychainGroups groups) async {
    try {
      var value = await _backend.read(key, group: groups.shared);
      var outcome = _Outcome.alreadyShared;
      if (value != null &&
          await _backend.read(key, group: groups.legacy) == null) {
        return outcome;
      }
      if (value == null) {
        // No shared copy, so an ungrouped read can only find the old item.
        final legacy = await _backend.read(key);
        if (legacy == null) return _Outcome.alreadyShared;
        await _backend.write(key, legacy, group: groups.shared);
        final copied = await _backend.read(key, group: groups.shared);
        if (copied != legacy) return _Outcome.failed;
        value = legacy;
        outcome = _Outcome.moved;
      }
      // A shared copy exists (just made or from an earlier launch, possibly
      // newer): the old item is now redundant.
      await _backend.delete(key, group: groups.legacy);
      if (await _backend.read(key, group: groups.shared) == null) {
        await _restore(key, value, groups);
        return _Outcome.failed;
      }
      return outcome;
    } catch (_) {
      return _Outcome.failed;
    }
  }

  Future<void> _restore(String key, String value, KeychainGroups groups) async {
    try {
      await _backend.write(key, value, group: groups.shared);
      if (await _backend.read(key, group: groups.shared) == value) return;
    } catch (_) {}
    try {
      await _backend.write(key, value);
    } catch (_) {}
  }
}

enum _Outcome { moved, alreadyShared, failed }
