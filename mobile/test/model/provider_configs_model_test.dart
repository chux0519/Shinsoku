// provider-configs-01 A1: seeded model test for service configurations
// (C1–C4, docs/design/state_invariants.md). The system under test is the real
// ProviderConfigs + ProviderConfigStore + ProviderSettingsStore over an
// in-memory keychain that can refuse the n-th write, every write (locked) or
// the list read. Events: autosave edits (configuration fields and global
// preferences), import add-and-use / add-only / update, switch, rename,
// delete, launch (reload). After every event the in-memory state and a fresh
// load from the keychain must equal the reference model.
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shinsoku_mobile/services/provider_configs.dart';
import 'package:shinsoku_mobile/services/provider_link.dart';
import 'package:shinsoku_mobile/services/provider_settings.dart';
import 'package:shinsoku_mobile/services/region_defaults.dart';
import 'package:shinsoku_mobile/services/shared_keychain.dart';

import 'harness.dart';

/// In-memory keychain (no access groups). [failWriteAt]: that write (counted
/// from 0) throws and stores nothing; [locked]: every write throws;
/// [listReadFails]: reading the configuration list throws.
class FaultyKeychain implements KeychainBackend {
  final values = <String, String>{};
  int writes = 0;
  int? failWriteAt;
  bool locked = false;
  bool listReadFails = false;

  @override
  Future<String?> read(String key, {String? group}) async {
    if (listReadFails && ProviderConfigStore.isConfigKey(key)) {
      throw StateError('locked');
    }
    return values[key];
  }

  @override
  Future<void> write(String key, String value, {String? group}) async {
    final n = writes++;
    if (locked || n == failWriteAt) throw StateError('write failed');
    values[key] = value;
  }

  @override
  Future<void> delete(String key, {String? group}) async => values.remove(key);

  @override
  Future<Set<String>> keys() async => values.keys.toSet();
}

class _Live implements LiveProviderSettings {
  _Live(this._store, this.stored);

  final ProviderSettingsStore _store;

  @override
  ProviderSettings stored;

  @override
  Future<void> save(ProviderSettings settings) async {
    await _store.save(settings);
    stored = settings;
  }
}

sealed class ConfigEvent {
  const ConfigEvent();
}

/// How a step's keychain writes fail: none, the n-th, or all (locked).
class Fault {
  const Fault.none() : at = null, locked = false;
  const Fault.at(this.at) : locked = false;
  const Fault.locked() : at = null, locked = true;

  final int? at;
  final bool locked;

  @override
  String toString() => locked
      ? 'Fault.locked()'
      : at == null
      ? 'Fault.none()'
      : 'Fault.at($at)';
}

/// Settings autosave of one field (`chineseOutput` is a global preference).
class Edit extends ConfigEvent {
  const Edit(this.field, this.value, [this.fault = const Fault.none()]);
  final String field;
  final String value;
  final Fault fault;

  @override
  String toString() => "Edit('$field', '$value', $fault)";
}

class Import extends ConfigEvent {
  const Import(this.link, {required this.use, this.fault = const Fault.none()});
  final int link;
  final bool use;
  final Fault fault;

  @override
  String toString() => 'Import($link, use: $use, fault: $fault)';
}

/// "Update" of the entry with the link's origin (no-op when there is none).
class Update extends ConfigEvent {
  const Update(this.link, [this.fault = const Fault.none()]);
  final int link;
  final Fault fault;

  @override
  String toString() => 'Update($link, $fault)';
}

class Switch extends ConfigEvent {
  const Switch(this.index, [this.fault = const Fault.none()]);
  final int index;
  final Fault fault;

  @override
  String toString() => 'Switch($index, $fault)';
}

class Rename extends ConfigEvent {
  const Rename(this.index, this.name, [this.fault = const Fault.none()]);
  final int index;
  final String name;
  final Fault fault;

  @override
  String toString() => "Rename($index, '$name', $fault)";
}

class Delete extends ConfigEvent {
  const Delete(this.index, [this.fault = const Fault.none()]);
  final int index;
  final Fault fault;

  @override
  String toString() => 'Delete($index, $fault)';
}

/// App launch: settings read, then the list ([listReadFails]: unreadable).
class Launch extends ConfigEvent {
  const Launch({this.listReadFails = false});
  final bool listReadFails;

  @override
  String toString() => 'Launch(listReadFails: $listReadFails)';
}

final links = [
  const ProviderLink(
    label: 'Relay A',
    asr: ProviderLinkAsr(
      provider: speechProviderSoniox,
      url: 'wss://example-relay.net/soniox',
      key: 'example-relay-a-key',
    ),
    polish: ProviderLinkPolish(
      base: 'https://example-relay.net/v1',
      key: 'example-relay-a-key',
      model: 'qwen-flash',
    ),
  ),
  const ProviderLink(
    label: 'Relay B',
    asr: ProviderLinkAsr(
      provider: speechProviderBailian,
      url: 'wss://example-b.net/ws',
      key: 'example-relay-b-key',
    ),
  ),
  const ProviderLink(
    polish: ProviderLinkPolish(
      base: 'https://example-c.net/v1',
      key: 'example-c-key',
    ),
  ),
];

const _fields = [
  'sonioxApiKey',
  'bailianApiKey',
  'polishModel',
  'polishApiKey',
  'speechProvider',
  'chineseOutput',
];

Fault _fault(Random rng) => switch (rng.nextInt(10)) {
  0 => const Fault.locked(),
  1 || 2 => Fault.at(rng.nextInt(24)),
  _ => const Fault.none(),
};

ConfigEvent genEvent(Random rng, List<ConfigEvent> sofar) {
  final i = sofar.length;
  return switch (rng.nextInt(16)) {
    < 5 => () {
      final field = _fields[rng.nextInt(_fields.length)];
      final value = field == 'speechProvider'
          ? const ['soniox', 'bailian', 'ondevice'][rng.nextInt(3)]
          : field == 'chineseOutput'
          ? const ['', 'hans', 'tw'][rng.nextInt(3)]
          : 'example-$field-$i';
      // A failed autosave: the keychain refuses every write (locked), or
      // only the list write after the 19 live items (C1 repair). A partial
      // live write is the S layer's (Settings retries).
      final fault = switch (rng.nextInt(8)) {
        0 => const Fault.locked(),
        1 => Fault.at(19 + rng.nextInt(2)),
        _ => const Fault.none(),
      };
      return Edit(field, value, fault);
    }(),
    < 8 => Import(
      rng.nextInt(links.length),
      use: rng.nextBool(),
      fault: _fault(rng),
    ),
    8 => Update(rng.nextInt(links.length), _fault(rng)),
    < 12 => Switch(rng.nextInt(4), _fault(rng)),
    12 => Rename(rng.nextInt(4), 'Name $i', _fault(rng)),
    13 => Delete(rng.nextInt(4), _fault(rng)),
    _ => Launch(listReadFails: rng.nextInt(4) == 0),
  };
}

ProviderSettings _edit(ProviderSettings s, String field, String value) =>
    switch (field) {
      'sonioxApiKey' => s.copyWith(sonioxApiKey: value),
      'bailianApiKey' => s.copyWith(bailianApiKey: value),
      'polishModel' => s.copyWith(polishModel: value),
      'polishApiKey' => s.copyWith(polishApiKey: value),
      'speechProvider' => s.copyWith(speechProvider: value),
      'chineseOutput' => s.copyWith(chineseOutput: value),
      _ => throw ArgumentError(field),
    };

class _Entry {
  _Entry(this.id, this.name, this.values, {this.origin});
  final String id;
  String name;
  Map<String, String> values;
  final ({String label, String host})? origin;
}

String _describe(ProviderConfigList? list) => list == null
    ? 'unloaded'
    : '[${list.entries.map((e) => '${e.id}:${e.name}').join(', ')}] active ${list.activeId}';

Future<ModelFailure?> runConfigSequence(List<ConfigEvent> seq) async {
  final backend = FaultyKeychain();
  final keychain = SharedKeychain(
    backend: backend,
    loadGroups: () async => null,
  );
  final settingsStore = ProviderSettingsStore(keychain: keychain);
  final configStore = ProviderConfigStore(keychain: keychain);
  // 1.1.2 install: own Bailian key, nothing else.
  final before = ProviderSettings.defaults().copyWith(
    bailianApiKey: 'example-own-key',
    chineseOutput: 'hans',
  );
  await settingsStore.save(before);
  var ids = 0;
  String newId() => 'c${ids++}';

  Future<ProviderConfigs> launch() async {
    final live = _Live(settingsStore, await settingsStore.load());
    final configs = ProviderConfigs(
      live: live,
      store: configStore,
      newId: newId,
    );
    await configs.load();
    return configs;
  }

  var sut = await launch();
  var listUnreadable = false;

  // Reference model (C4: one migrated entry, active, the live values).
  var live = before;
  final entries = [_Entry('c0', '', configValuesOf(before))];
  var activeId = 'c0';
  var modelIds = 1;

  _Entry? at(int index) => index < entries.length ? entries[index] : null;
  _Entry active() => entries.firstWhere((e) => e.id == activeId);

  ModelFailure? compare(int i, ProviderConfigList? list, String where) {
    if (list == null) return ModelFailure(i, 'C3', '$where: list not loaded');
    final got = _describe(list);
    final want =
        '[${entries.map((e) => '${e.id}:${e.name}').join(', ')}] active $activeId';
    if (got != want) return ModelFailure(i, 'C2', '$where: $got, model $want');
    for (final (k, e) in entries.indexed) {
      final g = list.entries[k];
      for (final f in providerConfigFields) {
        if (g.values[f] != e.values[f]) {
          return ModelFailure(
            i,
            'C1',
            '$where: ${e.id}.$f is "${g.values[f]}", model "${e.values[f]}"',
          );
        }
      }
      if ((e.origin != null) != g.fromLink) {
        return ModelFailure(i, 'C2', '$where: ${e.id} origin differs');
      }
    }
    return null;
  }

  Future<bool> attempt(Fault fault, Future<void> Function() op) async {
    backend
      ..failWriteAt = fault.at == null ? null : backend.writes + fault.at!
      ..locked = fault.locked;
    try {
      await op();
      return true;
    } on ProviderConfigsNotLoaded {
      return false;
    } on StateError {
      return false;
    } finally {
      backend
        ..failWriteAt = null
        ..locked = false;
    }
  }

  for (var i = 0; i < seq.length; i++) {
    final event = seq[i];
    final loaded = sut.loaded;
    switch (event) {
      case Edit(:final field, :final value, :final fault):
        final next = _edit(live, field, value);
        // The shell's store (S1): live items, then C1 inside the lock.
        final ok = await attempt(
          fault,
          () => sut.storeLive(next, () => sut.live.save(next)),
        );
        if (ok) {
          live = next;
          final a = active();
          a.values = configValuesOf(next, cloud: a.values['speechProvider']);
        }
      case Import(:final link, :final use, :final fault):
        final l = links[link];
        final ok = await attempt(fault, () => sut.addFromLink(l, use: use));
        if (ok) {
          final applied = l.applyTo(live);
          final entry = _Entry(
            'c${modelIds++}',
            l.label.isNotEmpty ? l.label : providerLinkOriginHost(l),
            configValuesOf(applied),
            origin: (label: l.label, host: providerLinkOriginHost(l)),
          );
          entries.add(entry);
          if (use) {
            activeId = entry.id;
            live = applied;
          }
        } else if (loaded) {
          // A refused import still used an id.
          modelIds++;
        }
      case Update(:final link, :final fault):
        final l = links[link];
        final target = sut.sameOrigin(l);
        if (target == null) break;
        final ok = await attempt(fault, () => sut.updateFromLink(target.id, l));
        if (ok) {
          final e = entries.firstWhere((e) => e.id == target.id);
          final applied = l.applyTo(applyConfigValues(live, e.values));
          e.values = configValuesOf(applied, cloud: e.values['speechProvider']);
          activeId = e.id;
          live = applied;
        }
      case Switch(:final index, :final fault):
        final e = at(index);
        if (e == null) break;
        final ok = await attempt(fault, () => sut.switchTo(e.id));
        if (ok) {
          live = applyConfigValues(live, e.values);
          activeId = e.id;
        }
      case Rename(:final index, :final name, :final fault):
        final e = at(index);
        if (e == null) break;
        if (await attempt(fault, () => sut.rename(e.id, name))) e.name = name;
      case Delete(:final index, :final fault):
        final e = at(index);
        if (e == null) break;
        if (await attempt(fault, () => sut.delete(e.id)) &&
            e.id != activeId &&
            entries.length > 1) {
          entries.remove(e);
        }
      case Launch(:final listReadFails):
        backend.listReadFails = listReadFails;
        sut = await launch();
        backend.listReadFails = false;
        listUnreadable = listReadFails;
    }

    // The live items are what the model says (the keyboard reads them).
    final storedLive = await settingsStore.load();
    if (!storedLive.sameStoredValues(live)) {
      return ModelFailure(i, 'C2', 'live settings differ from the model');
    }
    // C1 in memory: the active entry equals the live settings.
    final list = sut.list;
    if (list != null) {
      if (!configMatchesLive(list.active, sut.live.stored)) {
        return ModelFailure(i, 'C1', 'active entry differs from live');
      }
      final f = compare(i, list, 'memory');
      if (f != null) return f;
    } else if (!listUnreadable) {
      return ModelFailure(i, 'C3', 'list not loaded after $event');
    }
    // A fresh launch (C1 repair, C4 no second migration) sees the model.
    final idsBefore = ids;
    final fresh = ProviderConfigs(
      live: _Live(settingsStore, storedLive),
      store: configStore,
      newId: newId,
    );
    await fresh.load();
    if (ids != idsBefore) {
      return ModelFailure(i, 'C4', 'a second launch migrated again');
    }
    final f = compare(i, fresh.list, 'reload');
    if (f != null) return f;
  }
  return null;
}

String configCaseToDart(String name, List<ConfigEvent> seq) =>
    "test('$name', () async {\n"
    '  expect(await runConfigSequence(const [\n'
    '${seq.map((e) => '    $e,').join('\n')}\n'
    '  ]), isNull);\n'
    '});';

Iterable<int> _seeds() {
  final n = int.tryParse(Platform.environment['SHINSOKU_MODEL_SEEDS'] ?? '');
  return n == null
      ? const [1, 7, 42, 99, 123, 2026, 31337]
      : [for (var i = 0; i < n; i++) i];
}

void main() {
  test('C1–C4 hold for seeded random event sequences', () async {
    await check<ConfigEvent>(
      gen: genEvent,
      run: runConfigSequence,
      toDart: configCaseToDart,
      seeds: _seeds(),
      length: 60,
    );
  });

  // Named regressions.
  test(
    'import add-and-use keeps "My configuration" and switches back',
    () async {
      expect(
        await runConfigSequence(const [
          Import(0, use: true),
          Switch(0),
          Launch(),
        ]),
        isNull,
      );
    },
  );

  test('a failed switch leaves the previous configuration active', () async {
    expect(
      await runConfigSequence(const [
        Import(1, use: false),
        Switch(1, Fault.at(5)),
        Switch(1, Fault.at(0)),
        Switch(1, Fault.at(1)),
        Switch(1, Fault.locked()),
        Launch(),
      ]),
      isNull,
    );
  });

  test('a lost list write after an autosave is repaired on launch', () async {
    expect(
      await runConfigSequence(const [
        Edit('sonioxApiKey', 'example-typed', Fault.at(19)),
        Launch(),
      ]),
      isNull,
    );
  });

  test('nothing changes while the list is unreadable (C3)', () async {
    expect(
      await runConfigSequence(const [
        Launch(listReadFails: true),
        Import(0, use: true),
        Switch(0),
        Edit('bailianApiKey', 'example-typed'),
        Launch(),
      ]),
      isNull,
    );
  });
}
