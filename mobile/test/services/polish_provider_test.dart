// polish-01 P1: the pure post-processing rules, against the fixture the
// keyboard's Swift port is checked with too (ClientChecks).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shinsoku_mobile/services/polish_provider.dart';
import 'package:shinsoku_mobile/services/provider_settings.dart';
import 'package:shinsoku_mobile/services/shared_keychain.dart';

final _rules =
    jsonDecode(
          File('test/fixtures/providers/polish_rules.json').readAsStringSync(),
        )
        as Map<String, dynamic>;

List<List<dynamic>> _pairs(String name) =>
    (_rules[name] as List).cast<List<dynamic>>();

const _issueNames = {
  PolishBaseIssue.invalid: 'invalid',
  PolishBaseIssue.insecure: 'insecure',
  PolishBaseIssue.noVersion: 'no_version',
  PolishBaseIssue.localNetwork: 'local_network',
};

class _MemoryBackend implements KeychainBackend {
  final values = <String, String>{};
  @override
  Future<String?> read(String key, {String? group}) async => values[key];
  @override
  Future<void> write(String key, String value, {String? group}) async =>
      values[key] = value;
  @override
  Future<void> delete(String key, {String? group}) async => values.remove(key);
  @override
  Future<Set<String>> keys() async => values.keys.toSet();
}

void main() {
  for (final p in _pairs('normalize')) {
    test('normalize "${p[0]}"', () {
      expect(normalizePolishBase(p[0] as String), p[1]);
    });
  }
  for (final p in _pairs('issues')) {
    test('issues "${p[0]}"', () {
      expect(
        polishBaseIssues(p[0] as String).map((i) => _issueNames[i]).toSet(),
        (p[1] as List).toSet(),
      );
    });
  }
  for (final p in _pairs('local_hosts')) {
    test('local host ${p[0]}', () {
      expect(isLocalNetworkHost(p[0] as String), p[1]);
    });
  }
  for (final p in _pairs('reasoning')) {
    test('reasoning ${p[0]}', () {
      expect(isReasoningModel(p[0] as String), p[1]);
    });
  }

  group('migration (no re-entry)', () {
    for (final c in (_rules['migration'] as List).cast<Map>()) {
      test(c['name'] as String, () async {
        final backend = _MemoryBackend();
        for (final e in (c['settings'] as Map).entries) {
          backend.values['$providerSettingsPrefix${e.key}'] = e.value as String;
        }
        final store = ProviderSettingsStore(
          keychain: SharedKeychain(
            backend: backend,
            loadGroups: () async => null,
          ),
        );
        final s = await store.load();
        final expected = c['expected'] as Map;
        expect(s.effectivePolishPreset, expected['preset']);
        expect(s.effectivePolishBase, expected['base']);
        expect(s.effectivePolishModel, expected['model']);
        expect(s.effectivePolishKey, expected['key']);
        // Saving and loading again keeps the same effective values.
        await store.save(s);
        final again = await store.load();
        expect(again.polishTarget.toString(), s.polishTarget.toString());
        expect(again.effectivePolishKey, s.effectivePolishKey);
      });
    }
  });

  test('saving another model clears the unavailable flag', () async {
    final backend = _MemoryBackend();
    final store = ProviderSettingsStore(
      keychain: SharedKeychain(backend: backend, loadGroups: () async => null),
    );
    await store.writeModelUnavailable('example-retired');
    final s = (await store.load()).copyWith(polishModel: 'example-retired');
    await store.save(s);
    expect(await store.readModelUnavailable(), 'example-retired');
    await store.save(s.copyWith(polishModel: 'example-new'));
    expect(await store.readModelUnavailable(), isEmpty);
  });

  test('polishConfigured: key or a LAN server; off when switched off', () {
    final d = ProviderSettings.defaults();
    expect(d.polishConfigured, isFalse);
    expect(d.copyWith(bailianApiKey: 'example-key').polishConfigured, isTrue);
    final lan = d.copyWith(
      polishPreset: polishPresetCustom,
      polishApiBase: 'http://192.168.1.20:11434/v1',
      polishModel: 'example-local',
    );
    expect(lan.polishConfigured, isTrue);
    expect(lan.copyWith(textTransformEnabled: false).polishConfigured, isFalse);
    expect(
      d.copyWith(polishPreset: 'openai', bailianApiKey: 'k').polishConfigured,
      isFalse,
      reason: 'the recognition key never goes to another provider',
    );
  });

  test('the key never shows in toString', () {
    const t = PolishTarget(
      preset: 'openai',
      base: 'https://example-openai.invalid/v1',
      apiKey: 'example-secret-key',
      model: 'm',
    );
    expect(t.toString(), isNot(contains('example-secret-key')));
  });

  test('every preset base passes its own rules', () {
    for (final p in polishPresets.where((p) => p.id != polishPresetCustom)) {
      expect(polishBaseIssues(p.base), isEmpty, reason: p.id);
      expect(normalizePolishBase(p.base), p.base, reason: p.id);
    }
  });
}
