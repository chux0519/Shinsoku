import 'dart:async';

import 'package:shinsoku_mobile/services/polish_provider.dart';
import 'package:shinsoku_mobile/services/shared_keychain.dart';

import 'package:shinsoku_mobile/services/transcription_service.dart';
import 'package:shinsoku_mobile/services/zh_script_converter.dart';

class ProviderSettings {
  const ProviderSettings({
    required this.speechProvider,
    required this.textTransformEnabled,
    required this.bailianAsrMode,
    required this.bailianApiBase,
    required this.bailianApiKey,
    required this.bailianTextModel,
    required this.bailianAsrModel,
    required this.bailianRealtimeUrl,
    required this.bailianRealtimeModel,
    required this.sonioxApiKey,
    required this.sonioxModel,
    required this.sonioxLanguageHints,
    this.sonioxRealtimeUrl = defaultSonioxRealtimeUrl,
    required this.bailianLanguageHint,
    this.polishPreset = '',
    this.polishApiBase = '',
    this.polishApiKey = '',
    this.polishModel = '',
    this.chineseOutput = '',
  });

  factory ProviderSettings.defaults() {
    return const ProviderSettings(
      speechProvider: 'bailian',
      textTransformEnabled: true,
      bailianAsrMode: String.fromEnvironment(
        'BAILIAN_ASR_MODE',
        defaultValue: bailianAsrModeRealtime,
      ),
      bailianApiBase: String.fromEnvironment(
        'BAILIAN_API_BASE',
        defaultValue: 'https://dashscope.aliyuncs.com/compatible-mode/v1',
      ),
      bailianApiKey: '',
      bailianTextModel: String.fromEnvironment(
        'BAILIAN_OPENAI_MODEL',
        defaultValue: 'qwen-flash',
      ),
      bailianAsrModel: String.fromEnvironment(
        'BAILIAN_OPENAI_ASR_MODEL',
        defaultValue: 'qwen3-asr-flash',
      ),
      bailianRealtimeUrl: String.fromEnvironment(
        'BAILIAN_REALTIME_URL',
        defaultValue: defaultBailianRealtimeUrl,
      ),
      bailianRealtimeModel: String.fromEnvironment(
        'BAILIAN_REALTIME_MODEL',
        defaultValue: 'fun-asr-realtime',
      ),
      sonioxApiKey: '',
      sonioxModel: String.fromEnvironment(
        'SONIOX_MODEL',
        defaultValue: 'stt-rt-v4',
      ),
      sonioxLanguageHints: [],
      bailianLanguageHint: '',
    );
  }

  final String speechProvider;
  final bool textTransformEnabled;
  final String bailianAsrMode;
  final String bailianApiBase;
  final String bailianApiKey;
  final String bailianTextModel;
  final String bailianAsrModel;
  final String bailianRealtimeUrl;
  final String bailianRealtimeModel;
  final String sonioxApiKey;
  final String sonioxModel;

  /// provider-import-01: Soniox realtime WebSocket URL (a relay may mirror
  /// the official route on its own host). Absent = [defaultSonioxRealtimeUrl].
  final String sonioxRealtimeUrl;

  /// Soniox `language_hints` (ISO 639-1, bias only). Empty = auto. Set once
  /// on first launch from the device languages (i18n-01 I3); an absent key
  /// (installs from before I3) reads as empty, i.e. today's behaviour.
  final List<String> sonioxLanguageHints;

  /// Fun-ASR realtime `language_hints` (one value). Empty = auto-detect.
  final String bailianLanguageHint;

  /// polish-01: post-processing provider (`polish_provider.dart`), separate
  /// from recognition. Stored as typed; empty = not set yet, which reads as
  /// the pre-polish-01 values (migration without re-entry, same rule in the
  /// keyboard's `KeyboardProviderConfig`): preset from [bailianApiBase], base
  /// = [bailianApiBase], model = [bailianTextModel].
  final String polishPreset;
  final String polishApiBase;

  /// Own key for post-processing. Empty with a Bailian preset = "same as
  /// recognition" ([bailianApiKey]).
  final String polishApiKey;
  final String polishModel;

  /// zh-hant-01: Chinese output script — '' As recognized (default; absent key = 1.1.0 behaviour), `hans`
  /// Simplified, `tw` Traditional (Taiwan), `hk` Traditional (Hong Kong). The keyboard reads the same item
  /// (`KeyboardProviderConfig.chineseOutput`).
  final String chineseOutput;

  /// [chineseOutput] as a target script; null = As recognized (no conversion, no prompt line).
  ZhScript? get chineseScript => zhScriptFromSetting(chineseOutput);

  String get effectivePolishPreset => polishPreset.isEmpty
      ? legacyPolishPreset(bailianApiBase)
      : polishPresetFor(polishPreset).id;

  String get effectivePolishBase => normalizePolishBase(
    polishApiBase.isEmpty ? bailianApiBase : polishApiBase,
  );

  String get effectivePolishModel =>
      (polishModel.isEmpty ? bailianTextModel : polishModel).trim();

  /// The key post-processing sends (may be the recognition key, see
  /// [polishApiKey]).
  String get effectivePolishKey {
    if (polishApiKey.trim().isNotEmpty) return polishApiKey.trim();
    return polishPresetFor(effectivePolishPreset).usesBailianKey
        ? bailianApiKey.trim()
        : '';
  }

  PolishTarget get polishTarget => PolishTarget(
    preset: effectivePolishPreset,
    base: effectivePolishBase,
    apiKey: effectivePolishKey,
    model: effectivePolishModel,
  );

  /// Post-processing runs in the app: switched on, a model, and a key (a LAN
  /// server such as Ollama may need none).
  bool get polishConfigured {
    if (!textTransformEnabled || effectivePolishModel.isEmpty) return false;
    if (effectivePolishKey.isNotEmpty) return true;
    return polishBaseIssues(
      effectivePolishBase,
    ).contains(PolishBaseIssue.localNetwork);
  }

  /// What [ProviderSettingsStore.save] writes, by storage key (without the
  /// prefix). One list for saving and for comparing settings.
  Map<String, String> get storageValues => {
    'speechProvider': speechProvider,
    'textTransformEnabled': textTransformEnabled.toString(),
    'bailianAsrMode': bailianAsrMode,
    'bailianApiBase': bailianApiBase,
    'bailianApiKey': bailianApiKey,
    'bailianTextModel': bailianTextModel,
    'bailianAsrModel': bailianAsrModel,
    'bailianRealtimeUrl': bailianRealtimeUrl,
    'bailianRealtimeModel': bailianRealtimeModel,
    'sonioxApiKey': sonioxApiKey,
    'sonioxModel': sonioxModel,
    'sonioxRealtimeUrl': sonioxRealtimeUrl,
    'sonioxLanguageHints': ProviderSettingsStore.encodeHints(
      sonioxLanguageHints,
    ),
    'bailianLanguageHint': bailianLanguageHint,
    'polishPreset': polishPreset,
    'polishApiBase': normalizePolishBase(polishApiBase),
    'polishApiKey': polishApiKey.trim(),
    'polishModel': polishModel.trim(),
    'chineseOutput': chineseOutput,
  };

  /// Whether [other] stores the same values (settings-autosave: Settings
  /// ignores incoming settings equal to what it just stored).
  bool sameStoredValues(ProviderSettings other) {
    final a = storageValues;
    final b = other.storageValues;
    return a.length == b.length && a.entries.every((e) => b[e.key] == e.value);
  }

  ProviderSettings copyWith({
    String? speechProvider,
    bool? textTransformEnabled,
    String? bailianAsrMode,
    String? bailianApiBase,
    String? bailianApiKey,
    String? bailianTextModel,
    String? bailianAsrModel,
    String? bailianRealtimeUrl,
    String? bailianRealtimeModel,
    String? sonioxApiKey,
    String? sonioxModel,
    String? sonioxRealtimeUrl,
    List<String>? sonioxLanguageHints,
    String? bailianLanguageHint,
    String? polishPreset,
    String? polishApiBase,
    String? polishApiKey,
    String? polishModel,
    String? chineseOutput,
  }) {
    return ProviderSettings(
      speechProvider: speechProvider ?? this.speechProvider,
      textTransformEnabled: textTransformEnabled ?? this.textTransformEnabled,
      bailianAsrMode: bailianAsrMode ?? this.bailianAsrMode,
      bailianApiBase: bailianApiBase ?? this.bailianApiBase,
      bailianApiKey: bailianApiKey ?? this.bailianApiKey,
      bailianTextModel: bailianTextModel ?? this.bailianTextModel,
      bailianAsrModel: bailianAsrModel ?? this.bailianAsrModel,
      bailianRealtimeUrl: bailianRealtimeUrl ?? this.bailianRealtimeUrl,
      bailianRealtimeModel: bailianRealtimeModel ?? this.bailianRealtimeModel,
      sonioxApiKey: sonioxApiKey ?? this.sonioxApiKey,
      sonioxModel: sonioxModel ?? this.sonioxModel,
      sonioxRealtimeUrl: sonioxRealtimeUrl ?? this.sonioxRealtimeUrl,
      sonioxLanguageHints: sonioxLanguageHints ?? this.sonioxLanguageHints,
      bailianLanguageHint: bailianLanguageHint ?? this.bailianLanguageHint,
      polishPreset: polishPreset ?? this.polishPreset,
      polishApiBase: polishApiBase ?? this.polishApiBase,
      polishApiKey: polishApiKey ?? this.polishApiKey,
      polishModel: polishModel ?? this.polishModel,
      chineseOutput: chineseOutput ?? this.chineseOutput,
    );
  }

  bool get activeProviderConfigured {
    return switch (speechProvider) {
      'soniox' => sonioxApiKey.trim().isNotEmpty,
      // K8: no key needed (availability is checked when recording starts).
      'ondevice' => true,
      _ => bailianApiKey.trim().isNotEmpty,
    };
  }
}

/// polish-01: records a model the provider rejected so Settings warns about
/// it. Never throws (a storage error only loses the warning).
void flagPolishModelUnavailable(String model) {
  unawaited(
    ProviderSettingsStore()
        .writeModelUnavailable(model)
        .catchError((Object _) {}),
  );
}

/// S4: a store was refused because the stored settings could not be read yet
/// ([reloaded]: a retry read them now; Settings shows them, the change made on
/// the defaults was dropped).
class ProviderSettingsNotLoaded implements Exception {
  const ProviderSettingsNotLoaded({required this.reloaded});

  final bool reloaded;

  @override
  String toString() => 'ProviderSettingsNotLoaded(reloaded: $reloaded)';
}

class ProviderSettingsStore {
  ProviderSettingsStore({SharedKeychain? keychain})
    : _storage = _KeychainAdapter(keychain ?? SharedKeychain.instance);

  /// K2: in the keychain group shared with the keyboard (KB6).
  final _KeychainAdapter _storage;

  static const _prefix = providerSettingsPrefix;

  /// Storage key (without prefix) → full key, for code that writes single
  /// settings (first-launch region defaults).
  static String keyFor(String name) => '$_prefix$name';

  /// Whether [key] (a full storage key) belongs to the provider settings.
  static bool isProviderKey(String key) => key.startsWith(_prefix);

  static String encodeHints(List<String> hints) => hints.join(',');

  static List<String> decodeHints(String? raw) => [
    for (final part in (raw ?? '').split(','))
      if (part.trim().isNotEmpty) part.trim(),
  ];

  Future<ProviderSettings> load() async {
    final defaults = ProviderSettings.defaults();

    Future<String> readString(String key, String fallback) async {
      return await _storage.read(key: '$_prefix$key') ?? fallback;
    }

    Future<bool> readBool(String key, bool fallback) async {
      final value = await _storage.read(key: '$_prefix$key');
      if (value == null) {
        return fallback;
      }
      return value == 'true';
    }

    return ProviderSettings(
      speechProvider: await readString(
        'speechProvider',
        defaults.speechProvider,
      ),
      textTransformEnabled: await readBool(
        'textTransformEnabled',
        defaults.textTransformEnabled,
      ),
      bailianAsrMode: await readString(
        'bailianAsrMode',
        defaults.bailianAsrMode,
      ),
      bailianApiBase: await readString(
        'bailianApiBase',
        defaults.bailianApiBase,
      ),
      bailianApiKey: await readString('bailianApiKey', defaults.bailianApiKey),
      bailianTextModel: await readString(
        'bailianTextModel',
        defaults.bailianTextModel,
      ),
      bailianAsrModel: await readString(
        'bailianAsrModel',
        defaults.bailianAsrModel,
      ),
      bailianRealtimeUrl: await readString(
        'bailianRealtimeUrl',
        defaults.bailianRealtimeUrl,
      ),
      bailianRealtimeModel: await readString(
        'bailianRealtimeModel',
        defaults.bailianRealtimeModel,
      ),
      sonioxApiKey: await readString('sonioxApiKey', defaults.sonioxApiKey),
      sonioxModel: await readString('sonioxModel', defaults.sonioxModel),
      sonioxRealtimeUrl: await readString(
        'sonioxRealtimeUrl',
        defaults.sonioxRealtimeUrl,
      ),
      sonioxLanguageHints: decodeHints(
        await _storage.read(key: '${_prefix}sonioxLanguageHints'),
      ),
      bailianLanguageHint: await readString(
        'bailianLanguageHint',
        defaults.bailianLanguageHint,
      ),
      polishPreset: await readString('polishPreset', ''),
      polishApiBase: await readString('polishApiBase', ''),
      polishApiKey: await readString('polishApiKey', ''),
      polishModel: await readString('polishModel', ''),
      chineseOutput: await readString('chineseOutput', ''),
    );
  }

  /// polish-01: the model id the keyboard (or the app) found unavailable
  /// (`provider_settings.polishModelUnavailable`, written by the keyboard
  /// into the shared group). Empty = none.
  Future<String> readModelUnavailable() async =>
      (await _storage.read(key: '${_prefix}polishModelUnavailable'))?.trim() ??
      '';

  Future<void> writeModelUnavailable(String model) => _storage.write(
    key: '${_prefix}polishModelUnavailable',
    value: model.trim(),
  );

  Future<void> save(ProviderSettings settings) async {
    await Future.wait([
      for (final MapEntry(:key, :value) in settings.storageValues.entries)
        _storage.write(key: '$_prefix$key', value: value),
    ]);
    // A flag for another model than the saved one is stale.
    final flagged = await readModelUnavailable();
    if (flagged.isNotEmpty && flagged != settings.effectivePolishModel) {
      await writeModelUnavailable('');
    }
  }
}

class _KeychainAdapter {
  const _KeychainAdapter(this._keychain);

  final SharedKeychain _keychain;

  Future<String?> read({required String key}) => _keychain.read(key);

  Future<void> write({required String key, required String value}) =>
      _keychain.write(key, value);
}
