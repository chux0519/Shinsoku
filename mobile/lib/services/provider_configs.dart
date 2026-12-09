import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shinsoku_mobile/services/provider_link.dart';
import 'package:shinsoku_mobile/services/provider_settings.dart';
import 'package:shinsoku_mobile/services/region_defaults.dart';
import 'package:shinsoku_mobile/services/shared_keychain.dart';

/// provider-configs-01: several service configurations, switched as a set
/// (invariants C1–C4, docs/design/state_invariants.md). A configuration holds
/// the provider fields of [ProviderSettings]; preferences stay global. The
/// live `provider_settings.*` items stay what the keyboard and the pipeline
/// read; this list only remembers the other sets.

/// The storage keys (of [ProviderSettings.storageValues]) a configuration
/// holds. Everything else (Chinese output, language hints, post-processing
/// on/off) is a global preference. "On this iPhone" is global too: it is the
/// `ondevice` value of `speechProvider`, which a configuration never stores
/// (it keeps the cloud provider instead).
const providerConfigFields = [
  'speechProvider',
  'sonioxApiKey',
  'sonioxRealtimeUrl',
  'sonioxModel',
  'bailianApiKey',
  'bailianApiBase',
  'bailianAsrMode',
  'bailianRealtimeUrl',
  'bailianRealtimeModel',
  'bailianAsrModel',
  'bailianTextModel',
  'polishPreset',
  'polishApiBase',
  'polishApiKey',
  'polishModel',
];

/// The cloud provider shown while "On this iPhone" is on (same rule as
/// Settings).
String _cloudProviderOf(ProviderSettings live) =>
    live.sonioxApiKey.trim().isNotEmpty
    ? speechProviderSoniox
    : speechProviderBailian;

/// The configuration fields of [live]. With "On this iPhone" on, the entry
/// keeps [cloud] (its own cloud provider), or the one Settings would show.
Map<String, String> configValuesOf(ProviderSettings live, {String? cloud}) {
  final all = live.storageValues;
  final values = {for (final f in providerConfigFields) f: all[f]!};
  if (live.speechProvider == speechProviderOnDevice) {
    values['speechProvider'] = cloud ?? _cloudProviderOf(live);
  }
  return values;
}

/// [live] with [values]' fields; global preferences (and "On this iPhone")
/// unchanged.
ProviderSettings applyConfigValues(
  ProviderSettings live,
  Map<String, String> values,
) {
  String? v(String name) => values[name];
  return live.copyWith(
    speechProvider: live.speechProvider == speechProviderOnDevice
        ? null
        : v('speechProvider'),
    sonioxApiKey: v('sonioxApiKey'),
    sonioxRealtimeUrl: v('sonioxRealtimeUrl'),
    sonioxModel: v('sonioxModel'),
    bailianApiKey: v('bailianApiKey'),
    bailianApiBase: v('bailianApiBase'),
    bailianAsrMode: v('bailianAsrMode'),
    bailianRealtimeUrl: v('bailianRealtimeUrl'),
    bailianRealtimeModel: v('bailianRealtimeModel'),
    bailianAsrModel: v('bailianAsrModel'),
    bailianTextModel: v('bailianTextModel'),
    polishPreset: v('polishPreset'),
    polishApiBase: v('polishApiBase'),
    polishApiKey: v('polishApiKey'),
    polishModel: v('polishModel'),
  );
}

bool _sameValues(Map<String, String> a, Map<String, String> b) =>
    providerConfigFields.every((f) => (a[f] ?? '') == (b[f] ?? ''));

/// Whether [entry] holds exactly [live]'s configuration fields.
bool configMatchesLive(ProviderConfig entry, ProviderSettings live) =>
    _sameValues(
      entry.values,
      configValuesOf(live, cloud: entry.values['speechProvider']),
    );

class ProviderConfig {
  const ProviderConfig({
    required this.id,
    required this.name,
    required this.values,
    this.linkLabel = '',
    this.linkHost = '',
    this.fromLink = false,
  });

  factory ProviderConfig.fromJson(Map<String, Object?> json) {
    final raw = json['values'];
    return ProviderConfig(
      id: json['id']! as String,
      name: (json['name'] as String?) ?? '',
      fromLink: json['origin'] == 'link',
      linkLabel: (json['label'] as String?) ?? '',
      linkHost: (json['host'] as String?) ?? '',
      values: {
        if (raw is Map)
          for (final MapEntry(:key, :value) in raw.entries)
            if (key is String &&
                value is String &&
                providerConfigFields.contains(key))
              key: value,
      },
    );
  }

  final String id;

  /// Empty = the migrated entry, shown as "My configuration" in the UI's
  /// language (C4) until renamed.
  final String name;

  /// Origin: typed by the person (manual) or from a setup link (label +
  /// host identify the link's source for "Update").
  final bool fromLink;
  final String linkLabel;
  final String linkHost;

  /// [providerConfigFields] → stored value. Holds keys: never logged.
  final Map<String, String> values;

  /// The recognition provider this set uses (`soniox` / `bailian`).
  String get recognitionProvider =>
      values['speechProvider'] ?? speechProviderBailian;

  bool sameOrigin(ProviderLink link) =>
      fromLink &&
      linkLabel == link.label &&
      linkHost == providerLinkOriginHost(link);

  ProviderConfig copyWith({String? name, Map<String, String>? values}) =>
      ProviderConfig(
        id: id,
        name: name ?? this.name,
        values: values ?? this.values,
        fromLink: fromLink,
        linkLabel: linkLabel,
        linkHost: linkHost,
      );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'origin': fromLink ? 'link' : 'manual',
    if (fromLink) 'label': linkLabel,
    if (fromLink) 'host': linkHost,
    'values': values,
  };

  @override
  String toString() =>
      'ProviderConfig($id, ${fromLink ? 'link' : 'manual'}, values hidden)';
}

/// The host a link's source is known by: recognition URL, else the
/// post-processing base ('' when the link names neither).
String providerLinkOriginHost(ProviderLink link) {
  final asrHost = providerLinkHost(link.asr?.url ?? '');
  if (asrHost.isNotEmpty) return asrHost;
  return providerLinkHost(link.polish?.base ?? '');
}

class ProviderConfigList {
  const ProviderConfigList({required this.entries, required this.activeId});

  final List<ProviderConfig> entries;
  final String activeId;

  ProviderConfig? byId(String id) {
    for (final e in entries) {
      if (e.id == id) return e;
    }
    return null;
  }

  ProviderConfig get active => byId(activeId) ?? entries.first;

  ProviderConfigList copyWith({
    List<ProviderConfig>? entries,
    String? activeId,
  }) => ProviderConfigList(
    entries: entries ?? this.entries,
    activeId: activeId ?? this.activeId,
  );

  ProviderConfigList replace(ProviderConfig entry) => copyWith(
    entries: [for (final e in entries) e.id == entry.id ? entry : e],
  );

  /// C1 repair after a lost list write: [live] is the truth. The active entry
  /// matches → unchanged; another entry matches → it becomes active; else the
  /// active entry takes the live values. Null when nothing changes.
  ProviderConfigList? reconcile(ProviderSettings live) {
    final current = byId(activeId);
    if (current != null && configMatchesLive(current, live)) return null;
    for (final e in entries) {
      if (configMatchesLive(e, live)) return copyWith(activeId: e.id);
    }
    final target = current ?? entries.first;
    return replace(
      target.copyWith(
        values: configValuesOf(live, cloud: target.values['speechProvider']),
      ),
    ).copyWith(activeId: target.id);
  }
}

/// Keychain items of the list (shared group, next to the provider settings).
class ProviderConfigStore {
  ProviderConfigStore({SharedKeychain? keychain})
    : _keychain = keychain ?? SharedKeychain.instance;

  final SharedKeychain _keychain;

  static const listKey = providerConfigsKey;
  static const activeKey = 'provider_configs.active';

  /// Whether [key] is one of this store's items.
  static bool isConfigKey(String key) =>
      key == listKey || key.startsWith('$listKey.');

  /// The stored list; null when there is none (or it can't be decoded: the
  /// live settings then make a new one, C4). Throws when the keychain can't
  /// be read (C3: never replaced then).
  Future<ProviderConfigList?> read() async {
    final raw = await _keychain.read(listKey);
    final active = await _keychain.read(activeKey) ?? '';
    if (raw == null || raw.isEmpty) return null;
    try {
      final json = jsonDecode(raw);
      if (json is! List) return null;
      final entries = [
        for (final item in json)
          if (item is Map<String, Object?> && item['id'] is String)
            ProviderConfig.fromJson(item),
      ];
      if (entries.isEmpty) return null;
      return ProviderConfigList(entries: entries, activeId: active);
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  /// The list, then the active id (a lost second write is repaired by
  /// [ProviderConfigList.reconcile]).
  Future<void> write(ProviderConfigList list) async {
    await _keychain.write(
      listKey,
      jsonEncode([for (final e in list.entries) e.toJson()]),
    );
    await _keychain.write(activeKey, list.activeId);
  }
}

/// A configuration operation was refused: the stored settings or the list
/// were not read yet (C3).
class ProviderConfigsNotLoaded implements Exception {
  const ProviderConfigsNotLoaded();

  @override
  String toString() => 'ProviderConfigsNotLoaded()';
}

/// The live-settings side the configurations need: the last stored settings
/// and a raw store (throws on failure).
abstract class LiveProviderSettings {
  ProviderSettings get stored;
  Future<void> save(ProviderSettings settings);
}

/// The list in memory, its store, and every operation on it. One lock
/// serializes the shell's provider-settings stores ([storeLive]) with the
/// operations here, so the active entry always follows the live settings
/// (C1) and a switch never interleaves with an autosave.
class ProviderConfigs extends ChangeNotifier {
  ProviderConfigs({
    required this.live,
    ProviderConfigStore? store,
    String Function()? newId,
  }) : _store = store ?? ProviderConfigStore(),
       _newId = newId ?? _randomId;

  final LiveProviderSettings live;
  final ProviderConfigStore _store;
  final String Function() _newId;

  ProviderConfigList? _list;
  Future<void> _lock = Future<void>.value();

  /// Null until read (C3).
  ProviderConfigList? get list => _list;
  bool get loaded => _list != null;

  static String _randomId() {
    final rng = Random.secure();
    return List.generate(12, (_) => rng.nextInt(36).toRadixString(36)).join();
  }

  /// Runs [body] after every earlier locked step (FIFO), even a failed one.
  Future<T> _locked<T>(Future<T> Function() body) {
    final previous = _lock;
    final done = Completer<void>();
    _lock = done.future;
    return previous.then((_) => body()).whenComplete(done.complete);
  }

  void _set(ProviderConfigList list) {
    _list = list;
    notifyListeners();
  }

  /// Host renders: show [list] without a keychain.
  @visibleForTesting
  void preview(ProviderConfigList list) => _set(list);

  /// C3/C4: called once the stored provider settings were read ([live]).
  /// No list → "My configuration" from the live values; a list → C1 repair.
  /// Unreadable → stays unloaded (retried with the settings). Never throws.
  Future<void> load() => _locked(() async {
    if (_list != null) return;
    final ProviderConfigList? stored;
    try {
      stored = await _store.read();
    } catch (_) {
      return;
    }
    final settings = live.stored;
    if (stored == null) {
      final id = _newId();
      final migrated = ProviderConfigList(
        entries: [
          ProviderConfig(id: id, name: '', values: configValuesOf(settings)),
        ],
        activeId: id,
      );
      _set(migrated);
      await _writeBestEffort(migrated);
      return;
    }
    final repaired = stored.reconcile(settings);
    if (repaired == null) {
      _set(stored);
      return;
    }
    _set(repaired);
    await _writeBestEffort(repaired);
  });

  Future<void> _writeBestEffort(ProviderConfigList list) async {
    try {
      await _store.write(list);
    } catch (_) {
      // Repaired from the live settings on the next load (C1).
    }
  }

  /// S1 + C1: the shell's store of [next] ([save] writes the live items,
  /// throws on failure), then the active entry takes the same values. A list
  /// write that fails is repaired on the next load (the live store
  /// succeeded; it is the truth).
  Future<void> storeLive(ProviderSettings next, Future<void> Function() save) =>
      _locked(() async {
        await save();
        final list = _list;
        if (list == null) return;
        final active = list.active;
        final values = configValuesOf(
          next,
          cloud: active.values['speechProvider'],
        );
        if (_sameValues(values, active.values) && list.activeId == active.id) {
          return;
        }
        final updated = list
            .replace(active.copyWith(values: values))
            .copyWith(activeId: active.id);
        _set(updated);
        await _writeBestEffort(updated);
      });

  /// Writes [next]; on failure writes [previous] back (best effort: a list
  /// item may have gone through before the active id failed) and rethrows.
  Future<void> _writeOrRestore(
    ProviderConfigList next,
    ProviderConfigList previous,
  ) async {
    try {
      await _store.write(next);
    } catch (_) {
      await _writeBestEffort(previous);
      rethrow;
    }
  }

  ProviderConfigList _requireList() {
    final list = _list;
    if (list == null) throw const ProviderConfigsNotLoaded();
    return list;
  }

  /// C2: [next] list first, then [nextLive]; a failed live store writes the
  /// previous live values and the previous list back (best effort) and
  /// rethrows. Returns the stored live settings.
  Future<ProviderSettings> _switchLocked(
    ProviderConfigList next,
    ProviderSettings nextLive,
  ) async {
    final previousList = _requireList();
    final previousLive = live.stored;
    await _writeOrRestore(next, previousList);
    try {
      await live.save(nextLive);
    } catch (_) {
      try {
        await live.save(previousLive);
      } catch (_) {}
      await _writeBestEffort(previousList);
      rethrow;
    }
    _set(next);
    return nextLive;
  }

  /// Makes [id] active: its values go into the live settings (C2). Returns
  /// the new live settings. Throws when the store failed (nothing changed).
  Future<ProviderSettings> switchTo(String id) => _locked(() async {
    final list = _requireList();
    final entry = list.byId(id);
    if (entry == null) throw ArgumentError.value(id, 'id');
    if (list.activeId == id && configMatchesLive(entry, live.stored)) {
      return live.stored;
    }
    return _switchLocked(
      list.copyWith(activeId: id),
      applyConfigValues(live.stored, entry.values),
    );
  });

  /// The entry a link from the same source (label + host) made, if any.
  ProviderConfig? sameOrigin(ProviderLink link) {
    for (final e in _list?.entries ?? const <ProviderConfig>[]) {
      if (e.sameOrigin(link)) return e;
    }
    return null;
  }

  /// Import: a new entry named after the link (label, else host) with the
  /// link applied over the live values. [use]: it becomes active and live
  /// (C2); else only the list changes. Returns the live settings after.
  Future<ProviderSettings> addFromLink(
    ProviderLink link, {
    required bool use,
  }) => _locked(() async {
    final list = _requireList();
    final current = live.stored;
    final applied = link.applyTo(current);
    final entry = ProviderConfig(
      id: _newId(),
      name: link.label.isNotEmpty ? link.label : providerLinkOriginHost(link),
      fromLink: true,
      linkLabel: link.label,
      linkHost: providerLinkOriginHost(link),
      values: configValuesOf(applied),
    );
    final added = list.copyWith(entries: [...list.entries, entry]);
    if (!use) {
      await _writeOrRestore(added, list);
      _set(added);
      return current;
    }
    return _switchLocked(added.copyWith(activeId: entry.id), applied);
  });

  /// Import "Update": [id] (same source) gets the link applied over its own
  /// values and becomes active (C2).
  Future<ProviderSettings> updateFromLink(String id, ProviderLink link) =>
      _locked(() async {
        final list = _requireList();
        final entry = list.byId(id);
        if (entry == null) throw ArgumentError.value(id, 'id');
        final applied = link.applyTo(
          applyConfigValues(live.stored, entry.values),
        );
        final updated = list
            .replace(
              entry.copyWith(
                values: configValuesOf(
                  applied,
                  cloud: entry.values['speechProvider'],
                ),
              ),
            )
            .copyWith(activeId: id);
        return _switchLocked(updated, applied);
      });

  /// Trimmed; an empty name is refused.
  Future<void> rename(String id, String name) => _locked(() async {
    final list = _requireList();
    final entry = list.byId(id);
    final trimmed = name.trim();
    if (entry == null || trimmed.isEmpty) return;
    final next = list.replace(entry.copyWith(name: trimmed));
    await _writeOrRestore(next, list);
    _set(next);
  });

  /// The active entry (and so the last one) is never deleted.
  Future<void> delete(String id) => _locked(() async {
    final list = _requireList();
    if (list.activeId == id || list.entries.length < 2) return;
    if (list.byId(id) == null) return;
    final next = list.copyWith(
      entries: [
        for (final e in list.entries)
          if (e.id != id) e,
      ],
    );
    await _writeOrRestore(next, list);
    _set(next);
  });
}
