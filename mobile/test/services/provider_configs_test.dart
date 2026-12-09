// provider-configs-01 A3: migration (C4) and the list's storage. Settings
// from 1.1.2 become exactly one "My configuration" with the same values; a
// second launch changes nothing; the old items stay where they are.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shinsoku_mobile/services/provider_configs.dart';
import 'package:shinsoku_mobile/services/provider_settings.dart';
import 'package:shinsoku_mobile/services/region_defaults.dart';
import 'package:shinsoku_mobile/services/shared_keychain.dart';

import '../support/faulty_keychain.dart';

class _Live implements LiveProviderSettings {
  _Live(this.stored);

  @override
  ProviderSettings stored;

  @override
  Future<void> save(ProviderSettings settings) async => stored = settings;
}

/// A 1.1.2 install: Soniox in use with its own key, a Bailian key, the
/// polish-01 post-processing fields and global preferences.
Map<String, String> _settings112() => {
  for (final MapEntry(:key, :value) in {
    'speechProvider': 'soniox',
    'sonioxApiKey': 'example-soniox-key',
    'sonioxModel': 'stt-rt-v4',
    'bailianApiKey': 'example-bailian-key',
    'bailianAsrMode': 'realtime',
    'polishPreset': 'bailian-cn',
    'polishModel': 'qwen-plus',
    'textTransformEnabled': 'true',
    'chineseOutput': 'tw',
    'sonioxLanguageHints': 'zh,en',
  }.entries)
    ProviderSettingsStore.keyFor(key): value,
};

void main() {
  late FaultyKeychain backend;
  late SharedKeychain keychain;
  var ids = 0;

  setUp(() {
    backend = FaultyKeychain();
    keychain = SharedKeychain(backend: backend, loadGroups: () async => null);
    ids = 0;
  });

  Future<ProviderConfigs> launch() async {
    final live = await ProviderSettingsStore(keychain: keychain).load();
    final configs = ProviderConfigs(
      live: _Live(live),
      store: ProviderConfigStore(keychain: keychain),
      newId: () => 'id${ids++}',
    );
    await configs.load();
    return configs;
  }

  test('1.1.2 settings → exactly one "My configuration" with the same '
      'values; the old items are untouched', () async {
    backend.values.addAll(_settings112());
    final before = Map.of(backend.values);
    final configs = await launch();
    final list = configs.list!;
    expect(list.entries, hasLength(1));
    final entry = list.entries.single;
    expect(entry.name, '', reason: 'shown localized as My configuration');
    expect(entry.fromLink, isFalse);
    expect(list.activeId, entry.id);
    final live = await ProviderSettingsStore(keychain: keychain).load();
    expect(entry.values, configValuesOf(live));
    expect(entry.values['sonioxApiKey'], 'example-soniox-key');
    expect(entry.values['bailianApiKey'], 'example-bailian-key');
    expect(entry.values['polishModel'], 'qwen-plus');
    // Preferences are not part of a configuration.
    for (final pref in [
      'chineseOutput',
      'sonioxLanguageHints',
      'textTransformEnabled',
      'bailianLanguageHint',
    ]) {
      expect(entry.values.containsKey(pref), isFalse, reason: pref);
    }
    // Only the two list items were added.
    for (final MapEntry(:key, :value) in before.entries) {
      expect(backend.values[key], value, reason: key);
    }
    expect(backend.values.keys.toSet().difference(before.keys.toSet()), {
      ProviderConfigStore.listKey,
      ProviderConfigStore.activeKey,
    });
  });

  test('running the migration twice is a no-op', () async {
    backend.values.addAll(_settings112());
    await launch();
    final after = Map.of(backend.values);
    final writes = backend.writes;
    final again = await launch();
    expect(backend.writes, writes);
    expect(backend.values, after);
    expect(again.list!.entries, hasLength(1));
    expect(ids, 1);
  });

  test('a fresh install migrates the defaults', () async {
    final configs = await launch();
    expect(
      configs.list!.entries.single.values,
      configValuesOf(ProviderSettings.defaults()),
    );
  });

  test('On this iPhone: the entry keeps the cloud provider', () async {
    backend.values.addAll({
      ..._settings112(),
      ProviderSettingsStore.keyFor('speechProvider'): speechProviderOnDevice,
    });
    final configs = await launch();
    expect(configs.list!.active.values['speechProvider'], speechProviderSoniox);
    // Switching keeps On this iPhone (a global preference).
    final live = (configs.live as _Live).stored;
    expect(
      applyConfigValues(live, configs.list!.active.values).speechProvider,
      speechProviderOnDevice,
    );
  });

  test('C3: an unreadable list is never replaced', () async {
    backend.values.addAll(_settings112());
    await launch();
    final after = Map.of(backend.values);
    backend.listReadFails = true;
    final configs = await launch();
    expect(configs.loaded, isFalse);
    expect(backend.values, after);
    expect(
      () => configs.switchTo('id0'),
      throwsA(isA<ProviderConfigsNotLoaded>()),
    );
  });

  test(
    'a list that cannot be decoded is made again from the live values',
    () async {
      backend.values.addAll({
        ..._settings112(),
        ProviderConfigStore.listKey: 'not json',
      });
      final configs = await launch();
      expect(configs.list!.entries, hasLength(1));
      expect(
        jsonDecode(backend.values[ProviderConfigStore.listKey]!),
        isA<List<Object?>>(),
      );
    },
  );

  test('the list lives in the shared group; no key in toString', () {
    expect(SharedKeychain.isSharedItem(ProviderConfigStore.listKey), isTrue);
    expect(SharedKeychain.isSharedItem(ProviderConfigStore.activeKey), isTrue);
    const entry = ProviderConfig(
      id: 'a',
      name: 'n',
      values: {'sonioxApiKey': 'example-secret'},
    );
    expect(entry.toString(), isNot(contains('example-secret')));
  });
}
