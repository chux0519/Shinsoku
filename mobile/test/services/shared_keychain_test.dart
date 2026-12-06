// kb-inline-01 K2: migration of provider settings and profiles into the
// keychain group shared with the keyboard (invariant KB6).
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shinsoku_mobile/services/shared_keychain.dart';

// Example ids only (review_lint R09): real ones come from Info.plist.
const _shared = 'EXAMPLE123.example.app.shared';
const _legacy = 'EXAMPLE123.example.app';
const _groups = KeychainGroups(shared: _shared, legacy: _legacy);

/// Models iOS keychain group semantics as used by flutter_secure_storage:
/// - grouped calls touch only that group;
/// - an ungrouped read finds the item in any group (the legacy group first:
///   the worst case for code that should prefer the shared copy);
/// - an ungrouped write updates every match, or adds to the default group;
/// - an ungrouped delete deletes every match (why migration must never use it).
class FakeKeychain implements KeychainBackend {
  final items = <String, Map<String, String>>{_legacy: {}, _shared: {}};

  /// `op@group` (group `*` = ungrouped) → throw on that call.
  final failing = <String>{};

  /// Grouped writes to these groups succeed but store nothing.
  final silentlyDropping = <String>{};

  /// Called after every operation (fault injection by the seeded test).
  void Function(String op, String? group)? onCall;

  void _maybeFail(String op, String? group) {
    onCall?.call(op, group);
    if (failing.contains('$op@${group ?? '*'}')) {
      throw StateError('injected $op failure');
    }
  }

  @override
  Future<String?> read(String key, {String? group}) async {
    _maybeFail('read', group);
    if (group != null) return items[group]![key];
    return items[_legacy]![key] ?? items[_shared]![key];
  }

  @override
  Future<void> write(String key, String value, {String? group}) async {
    _maybeFail('write', group);
    if (group != null) {
      if (silentlyDropping.contains(group)) return;
      items[group]![key] = value;
      return;
    }
    final matches = items.values.where((g) => g.containsKey(key)).toList();
    if (matches.isEmpty) {
      items[_legacy]![key] = value;
    } else {
      for (final g in matches) {
        g[key] = value;
      }
    }
  }

  @override
  Future<void> delete(String key, {String? group}) async {
    _maybeFail('delete', group);
    if (group != null) {
      items[group]!.remove(key);
    } else {
      for (final g in items.values) {
        g.remove(key);
      }
    }
  }

  @override
  Future<Set<String>> keys() async {
    _maybeFail('keys', null);
    return {for (final g in items.values) ...g.keys};
  }
}

const _before = {
  'provider_settings.sonioxApiKey': 'example-soniox-key',
  'provider_settings.bailianApiKey': 'example-bailian-key',
  'provider_settings.speechProvider': 'soniox',
  'voice_profiles.v1': '[{"id":"example"}]',
  'nearby.client_id': 'example-client',
};

FakeKeychain _upgradedInstall() {
  final fake = FakeKeychain();
  fake.items[_legacy]!.addAll(_before);
  return fake;
}

SharedKeychain _keychain(
  FakeKeychain fake, {
  KeychainGroups? groups = _groups,
}) => SharedKeychain(backend: fake, loadGroups: () async => groups);

Future<void> _expectAllReadable(SharedKeychain keychain) async {
  for (final entry in _before.entries) {
    expect(
      await keychain.read(entry.key),
      entry.value,
      reason: 'KB6: ${entry.key} must stay readable',
    );
  }
}

void main() {
  test('shared items: provider settings and profiles only', () {
    expect(
      SharedKeychain.isSharedItem('provider_settings.sonioxApiKey'),
      isTrue,
    );
    expect(SharedKeychain.isSharedItem('voice_profiles.v1'), isTrue);
    expect(SharedKeychain.isSharedItem('nearby.client_id'), isFalse);
    expect(SharedKeychain.isSharedItem('region_defaults.v1'), isFalse);
  });

  test('group names: team prefix, shared = legacy.shared', () {
    expect(_groups.valid, isTrue);
    for (final (shared, legacy, why) in [
      ('example.app.shared', 'example.app', 'unexpanded AppIdentifierPrefix'),
      (
        r'$(AppIdentifierPrefix)example.app.shared',
        r'$(AppIdentifierPrefix)example.app',
        'literal variable',
      ),
      ('EXAMPLE123.example.app.dev.shared', _legacy, 'other flavor'),
      (_legacy, _legacy, 'same group'),
      ('EXAMPLE123.other.shared', _legacy, 'other app'),
    ]) {
      expect(
        KeychainGroups(shared: shared, legacy: legacy).valid,
        isFalse,
        reason: why,
      );
    }
  });

  test('upgrade: shared items move, others stay, values unchanged', () async {
    final fake = _upgradedInstall();
    final keychain = _keychain(fake);
    final report = await keychain.migrate();
    expect(report.moved, 4);
    expect(report.failed, 0);
    expect(fake.items[_shared]!.keys.toSet(), {
      'provider_settings.sonioxApiKey',
      'provider_settings.bailianApiKey',
      'provider_settings.speechProvider',
      'voice_profiles.v1',
    });
    expect(fake.items[_legacy]!.keys.toSet(), {'nearby.client_id'});
    await _expectAllReadable(keychain);
    expect(report.toString(), isNot(contains('example-')));
  });

  test('idempotent: a second run changes nothing', () async {
    final fake = _upgradedInstall();
    final keychain = _keychain(fake);
    await keychain.migrate();
    final snapshot = {
      for (final g in fake.items.entries) g.key: Map.of(g.value),
    };
    final again = await keychain.migrate();
    expect(again.moved, 0);
    expect(again.alreadyShared, 4);
    expect(again.failed, 0);
    expect(fake.items, snapshot);
  });

  test('no groups (Android, unsigned build): nothing touched', () async {
    final fake = _upgradedInstall();
    final keychain = _keychain(fake, groups: null);
    final report = await keychain.migrate();
    expect(report.skipped, isTrue);
    expect(fake.items[_legacy], _before);
    await _expectAllReadable(keychain);
    await keychain.write('provider_settings.sonioxApiKey', 'example-new');
    expect(fake.items[_shared], isEmpty);
    expect(
      fake.items[_legacy]!['provider_settings.sonioxApiKey'],
      'example-new',
    );
  });

  test('invalid groups from the platform are ignored', () async {
    final fake = _upgradedInstall();
    final keychain = _keychain(
      fake,
      groups: const KeychainGroups(shared: _legacy, legacy: _legacy),
    );
    expect((await keychain.migrate()).skipped, isTrue);
    expect(fake.items[_legacy], _before);
  });

  test('shared write fails: old items kept, retried next launch', () async {
    final fake = _upgradedInstall()..failing.add('write@$_shared');
    final keychain = _keychain(fake);
    final report = await keychain.migrate();
    expect(report.failed, 4);
    expect(fake.items[_legacy], _before);
    await _expectAllReadable(keychain);

    fake.failing.clear();
    final retry = await keychain.migrate();
    expect(retry.moved, 4);
    await _expectAllReadable(keychain);
  });

  test('copy not verified (write dropped): old item never deleted', () async {
    final fake = _upgradedInstall()..silentlyDropping.add(_shared);
    final keychain = _keychain(fake);
    final report = await keychain.migrate();
    expect(report.failed, 4);
    expect(fake.items[_legacy], _before);
    await _expectAllReadable(keychain);
  });

  test('old delete fails: shared copy used, old removed next launch', () async {
    final fake = _upgradedInstall()..failing.add('delete@$_legacy');
    final keychain = _keychain(fake);
    final report = await keychain.migrate();
    expect(report.failed, 4);
    expect(fake.items[_shared]!.length, 4);
    await _expectAllReadable(keychain);

    fake.failing.clear();
    final retry = await keychain.migrate();
    expect(retry.failed, 0);
    expect(fake.items[_legacy]!.keys.toSet(), {'nearby.client_id'});
  });

  test('a newer shared value wins over a stale old item', () async {
    final fake = _upgradedInstall();
    fake.items[_shared]!['provider_settings.sonioxApiKey'] = 'example-newer';
    final keychain = _keychain(fake);
    await keychain.migrate();
    expect(
      fake.items[_shared]!['provider_settings.sonioxApiKey'],
      'example-newer',
    );
    expect(
      fake.items[_legacy]!.containsKey('provider_settings.sonioxApiKey'),
      isFalse,
    );
  });

  test(
    'shared copy lost by the delete (misconfigured groups): restored',
    () async {
      final fake = _upgradedInstall();
      // A build where deleting from the "legacy" group also removes the copy.
      final keychain = SharedKeychain(
        backend: _AliasingDelete(fake),
        loadGroups: () async => _groups,
      );
      final report = await keychain.migrate();
      expect(report.failed, 4);
      await _expectAllReadable(keychain);
    },
  );

  test('reads prefer the shared copy, writes go to the shared group', () async {
    final fake = _upgradedInstall();
    final keychain = _keychain(fake);
    await keychain.migrate();
    await keychain.write('provider_settings.sonioxApiKey', 'example-edited');
    expect(
      fake.items[_shared]!['provider_settings.sonioxApiKey'],
      'example-edited',
    );
    expect(
      await keychain.read('provider_settings.sonioxApiKey'),
      'example-edited',
    );
    // Non-shared items are written exactly as before.
    await keychain.write('nearby.client_id', 'example-client-2');
    expect(fake.items[_legacy]!['nearby.client_id'], 'example-client-2');
    expect(fake.items[_shared]!.containsKey('nearby.client_id'), isFalse);
  });

  test('before migration, reads find the old item', () async {
    final keychain = _keychain(_upgradedInstall());
    await _expectAllReadable(keychain);
  });

  test('shared group unusable: write falls back, read finds it', () async {
    final fake = _upgradedInstall()
      ..failing.addAll({'write@$_shared', 'read@$_shared'});
    final keychain = _keychain(fake);
    await keychain.write('provider_settings.sonioxApiKey', 'example-fallback');
    expect(
      await keychain.read('provider_settings.sonioxApiKey'),
      'example-fallback',
    );
  });

  // KB6 model test: random faults on every keychain call, migration run several
  // times (each run = a launch); no key is ever lost or changed.
  for (final seed in [1, 7, 42]) {
    test('KB6 seeded faults never lose a key (seed $seed)', () async {
      final random = Random(seed);
      for (var round = 0; round < 50; round++) {
        final fake = _upgradedInstall();
        final trace = <String>[];
        var faultRate = random.nextDouble() * 0.5;
        fake.onCall = (op, group) {
          if (random.nextDouble() < faultRate) {
            trace.add('fault $op@${group ?? '*'}');
            throw StateError('injected');
          }
        };
        final keychain = _keychain(fake);
        final launches = 1 + random.nextInt(4);
        for (var i = 0; i < launches; i++) {
          final report = await keychain.migrate();
          trace.add('launch $i: $report');
        }
        fake.onCall = null;
        faultRate = 0;
        for (final entry in _before.entries) {
          expect(
            await keychain.read(entry.key),
            entry.value,
            reason:
                'seed $seed round $round: ${entry.key}\n${trace.join('\n')}',
          );
        }
        // Fault-free launch completes the move.
        final finalReport = await keychain.migrate();
        expect(finalReport.failed, 0, reason: trace.join('\n'));
        expect(fake.items[_legacy]!.keys.toSet(), {'nearby.client_id'});
        await _expectAllReadable(keychain);
      }
    });
  }
}

/// Deleting from the legacy group also deletes the shared copy (as if both
/// names pointed at the same group).
class _AliasingDelete implements KeychainBackend {
  _AliasingDelete(this.inner);

  final FakeKeychain inner;

  @override
  Future<String?> read(String key, {String? group}) =>
      inner.read(key, group: group);

  @override
  Future<void> write(String key, String value, {String? group}) =>
      inner.write(key, value, group: group);

  @override
  Future<void> delete(String key, {String? group}) async {
    await inner.delete(key, group: group);
    if (group == _legacy) await inner.delete(key, group: _shared);
  }

  @override
  Future<Set<String>> keys() => inner.keys();
}
