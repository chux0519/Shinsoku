import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shinsoku_mobile/services/live_transcript.dart';
import 'package:shinsoku_mobile/services/provider_settings.dart';
import 'package:shinsoku_mobile/services/zh_script_converter.dart';
import 'package:shinsoku_mobile/services/region_defaults.dart';
import 'package:shinsoku_mobile/services/transcription_service.dart';

/// kb-inline-01 K8: iOS on-device recognition ("On this iPhone", iOS 26+).
/// Native side: `ios/Runner/OnDeviceSpeechChannel.swift` over the shared
/// `OnDeviceRecognizer` (also used inside the keyboard). No key needed;
/// polishing still uses the Bailian key when there is one.
/// Research: docs/research/kb-inline-01/on-device-recognition.md.

/// What the device can do for one locale.
enum OnDeviceState {
  /// Older than iOS 26 (or not iOS): the option shows "Needs iOS 26".
  needsIos26,

  /// iOS 26, but no on-device transcriber on this hardware.
  unavailable,
  unsupportedLocale,
  notInstalled,
  downloading,
  installed;

  static OnDeviceState parse(Object? raw) => switch (raw) {
    'unsupported_locale' => unsupportedLocale,
    'not_installed' => notInstalled,
    'downloading' => downloading,
    'installed' => installed,
    _ => unavailable,
  };
}

/// K8 decision (4): the first language hint of the active provider, else
/// the first device language. For the on-device provider itself: the Soniox
/// hints, then the Bailian hint, then the device. Mirrors
/// `OnDeviceSpeech.preferredLocaleId` in Swift (the keyboard uses that one).
String onDeviceLocaleId(ProviderSettings settings, List<String> deviceLocales) {
  String? firstNonEmpty(Iterable<String> values) {
    for (final v in values) {
      if (v.trim().isNotEmpty) return v.trim();
    }
    return null;
  }

  final soniox = firstNonEmpty(settings.sonioxLanguageHints);
  final bailian = firstNonEmpty([settings.bailianLanguageHint]);
  final hint = switch (settings.speechProvider) {
    speechProviderSoniox => soniox,
    speechProviderBailian => bailian,
    _ => soniox ?? bailian,
  };
  return zhOnDeviceLocale(
    normalizeLocaleId(
      hint ?? (deviceLocales.isEmpty ? 'en-US' : deviceLocales.first),
    ),
    settings.chineseScript,
  );
}

/// zh-hant-01: a Chinese locale follows the Chinese output setting (Taiwan → `zh-TW`, Hong Kong → `zh-HK`,
/// Simplified → `zh-CN`); others and As recognized are unchanged. Swift: `OnDeviceSpeech.chineseOutputLocale`.
String zhOnDeviceLocale(String locale, ZhScript? script) {
  if (script == null || locale.split('-').first != 'zh') return locale;
  return switch (script) {
    ZhScript.tw => 'zh-TW',
    ZhScript.hk => 'zh-HK',
    ZhScript.hans => 'zh-CN',
  };
}

/// The device's preferred languages (BCP 47), first = most preferred.
List<String> deviceLocaleIds() => [
  for (final l in PlatformDispatcher.instance.locales) l.toLanguageTag(),
];

/// `zh_Hans_CN` / `en_us` → `zh-Hans-CN` / `en-US` (as `OnDeviceSpeech.normalize`).
String normalizeLocaleId(String id) {
  final parts = id
      .trim()
      .replaceAll('_', '-')
      .split('-')
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '';
  return [
    parts.first.toLowerCase(),
    for (final p in parts.skip(1))
      p.length == 2
          ? p.toUpperCase()
          : '${p[0].toUpperCase()}${p.substring(1).toLowerCase()}',
  ].join('-');
}

/// Which recognizer a recording in the app uses (same rule as the keyboard's
/// `KeyboardBackendFactory.route`, decision 2 of 2026-12-06): the person's
/// choice, or on-device when a cloud provider is chosen but the phone is
/// offline and the language is on the phone — then never polished.
enum LiveRoute { cloud, onDevice, onDeviceOffline }

LiveRoute liveRoute({
  required String provider,
  required bool offline,
  required bool onDeviceReady,
}) {
  if (provider == speechProviderOnDevice) return LiveRoute.onDevice;
  if (offline && onDeviceReady) return LiveRoute.onDeviceOffline;
  return LiveRoute.cloud;
}

/// The platform channel. Replace [instance] in tests.
class OnDeviceSpeech {
  OnDeviceSpeech({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(channelName) {
    _channel.setMethodCallHandler(_onCall);
  }

  static const channelName = 'net.potafree.shinsoku/ondevice';
  static OnDeviceSpeech? _instance;
  static OnDeviceSpeech get instance => _instance ??= OnDeviceSpeech();
  @visibleForTesting
  static set instance(OnDeviceSpeech value) => _instance = value;

  final MethodChannel _channel;
  final _sessions = <int, OnDeviceLiveSession>{};
  final _progress = <String, ValueChanged<double>>{};
  var _nextSession = 1;

  Future<OnDeviceState> status(String locale) async {
    try {
      final raw = await _channel.invokeMapMethod<String, Object?>('status', {
        'locale': locale,
      });
      if (raw == null || raw['supported'] != true) {
        return OnDeviceState.needsIos26;
      }
      return OnDeviceState.parse(raw['status']);
    } on MissingPluginException {
      return OnDeviceState.needsIos26;
    } on PlatformException {
      return OnDeviceState.unavailable;
    }
  }

  /// No network path right now (NWPathMonitor in the app). Unknown → false.
  Future<bool> isOffline() async {
    try {
      return await _channel.invokeMethod<bool>('offline') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// The route for a recording that starts now (asks the platform only when
  /// a cloud provider is chosen).
  Future<LiveRoute> routeFor(ProviderSettings settings) async {
    if (settings.speechProvider == speechProviderOnDevice) {
      return LiveRoute.onDevice;
    }
    if (!await isOffline()) return LiveRoute.cloud;
    final locale = onDeviceLocaleId(settings, deviceLocaleIds());
    return liveRoute(
      provider: settings.speechProvider,
      offline: true,
      onDeviceReady: await status(locale) == OnDeviceState.installed,
    );
  }

  /// Whether a recording may start with [settings]: the saved key matters
  /// only on the cloud route; offline with the language on the phone the
  /// recording runs on the device without one (coordinator, 2026-12-06: the
  /// app matches the keyboard).
  Future<bool> canStart(ProviderSettings settings) async =>
      settings.activeProviderConfigured ||
      await routeFor(settings) == LiveRoute.onDeviceOffline;

  /// The locale's name for people ("English (US)"); [locale] when unknown.
  Future<String> displayName(String locale) async {
    try {
      final name = await _channel.invokeMethod<String>('name', {
        'locale': locale,
      });
      return name == null || name.isEmpty ? locale : name;
    } on MissingPluginException {
      return locale;
    } on PlatformException {
      return locale;
    }
  }

  /// Downloads the locale's model (once; shared with other apps). Throws on
  /// failure.
  Future<OnDeviceState> install(
    String locale, {
    ValueChanged<double>? onProgress,
  }) async {
    if (onProgress != null) _progress[locale] = onProgress;
    try {
      final raw = await _channel.invokeMethod<String>('install', {
        'locale': locale,
      });
      return OnDeviceState.parse(raw);
    } finally {
      _progress.remove(locale);
    }
  }

  /// Starts a live recognition; feed it 16 kHz mono PCM16.
  Future<OnDeviceLiveSession> startLive(
    String locale, {
    ValueChanged<LiveTranscript>? onUpdate,
  }) async {
    final id = _nextSession++;
    final session = OnDeviceLiveSession._(this, id, onUpdate: onUpdate);
    _sessions[id] = session;
    try {
      await _channel.invokeMethod<void>('start', {
        'session': id,
        'locale': locale,
      });
    } catch (_) {
      _sessions.remove(id);
      rethrow;
    }
    return session;
  }

  Future<void> _send(String method, Map<String, Object?> args) async {
    try {
      await _channel.invokeMethod<void>(method, args);
    } on PlatformException {
      // The session's own events report failures.
    }
  }

  /// Tests: a call as if from the platform (`progress`, `event`).
  @visibleForTesting
  Future<dynamic> receive(MethodCall call) => _onCall(call);

  Future<dynamic> _onCall(MethodCall call) async {
    final args = (call.arguments as Map?)?.cast<String, Object?>() ?? {};
    switch (call.method) {
      case 'progress':
        final fraction = args['fraction'];
        if (fraction is num) {
          _progress[args['locale']]?.call(fraction.toDouble());
        }
      case 'event':
        final id = args['session'];
        final session = _sessions[id];
        if (session == null) return;
        session._event(
          args['type'] as String? ?? '',
          args['text'] as String? ?? '',
          args['failure'] as String?,
        );
        if (session._ended) _sessions.remove(id);
    }
  }
}

/// [LiveAsrSession] over the on-device recognizer: volatile words replace
/// the pending text, final words append to the committed text.
class OnDeviceLiveSession implements LiveAsrSession {
  OnDeviceLiveSession._(this._owner, this._id, {this.onUpdate});

  final OnDeviceSpeech _owner;
  final int _id;
  final _finished = Completer<void>();
  final _watch = Stopwatch()..start();
  var _committed = '';
  var _pending = '';
  var _ended = false;
  var _closed = false;
  var _bytes = 0;
  String? _failure;
  LiveTranscript _current = const LiveTranscript(phase: LivePhase.listening);

  @override
  String get provider => speechProviderOnDevice;

  @override
  LiveTranscript get current => _current;

  @override
  ValueChanged<LiveTranscript>? onUpdate;

  @override
  void addPcm(Uint8List chunk) {
    if (_ended || _closed || chunk.isEmpty) return;
    _bytes += chunk.length;
    unawaited(_owner._send('audio', {'session': _id, 'pcm': chunk}));
  }

  void _emit(LivePhase phase, {String? error}) {
    _current = LiveTranscript(
      committed: _committed,
      pending: _pending,
      phase: phase,
      error: error,
    );
    onUpdate?.call(_current);
  }

  void _event(String type, String text, String? failure) {
    if (_ended) return;
    switch (type) {
      case 'partial':
        _pending = text;
        _emit(_current.phase);
      case 'final':
        _committed += text;
        _pending = '';
        _emit(_current.phase);
      case 'done':
        _ended = true;
        _finished.complete();
      case 'failed':
        _ended = true;
        _failure = failure ?? 'failed';
        _emit(
          LivePhase.failed,
          error: 'On-device recognition failed ($_failure).',
        );
        _finished.complete();
    }
  }

  @override
  Future<RealTranscriptionResult> finish() async {
    if (!_ended) {
      _emit(LivePhase.finishing);
      await _owner._send('finish', {'session': _id});
    }
    final finishWatch = Stopwatch()..start();
    await _finished.future;
    final failure = _failure;
    if (failure != null) {
      throw StateError('On-device recognition failed ($failure).');
    }
    return RealTranscriptionResult(
      text: (_committed + _pending).trim(),
      provider: speechProviderOnDevice,
      detail:
          'On device: $_bytes bytes '
          '(finish=${finishWatch.elapsedMilliseconds}ms, '
          'total=${_watch.elapsedMilliseconds}ms).',
    );
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    if (!_ended) {
      _ended = true;
      await _owner._send('cancel', {'session': _id});
      if (!_finished.isCompleted) _finished.complete();
    }
    _owner._sessions.remove(_id);
  }
}
