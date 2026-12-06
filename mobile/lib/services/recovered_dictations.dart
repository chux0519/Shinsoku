import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shinsoku_mobile/services/wav.dart';

/// kb-inline-01 K4 (KB3): a dictation the keyboard recorded but never
/// delivered (the keyboard was killed, or the network dropped). Only audio and
/// names are kept on disk, never words or keys: the app transcribes it again.
@immutable
class RecoveredDictation {
  const RecoveredDictation({
    required this.id,
    required this.startedAt,
    required this.seconds,
    required this.provider,
    required this.paths,
    this.profileId,
    this.partial,
  });

  /// One entry of the native `list` call; null when malformed.
  static RecoveredDictation? fromChannel(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final startedAt = raw['startedAt'];
    final seconds = raw['seconds'];
    final paths = raw['paths'];
    if (id is! String || startedAt is! int || seconds is! num) return null;
    if (paths is! List || paths.isEmpty) return null;
    final profileId = raw['profileId'];
    final provider = raw['provider'];
    final partial = raw['partial'];
    return RecoveredDictation(
      id: id,
      startedAt: DateTime.fromMillisecondsSinceEpoch(startedAt),
      seconds: seconds.toDouble(),
      provider: provider is String ? provider : '',
      profileId: profileId is String ? profileId : null,
      partial: switch (partial) {
        'inserted' => RecoveredPartial.inserted,
        'latest' => RecoveredPartial.latest,
        _ => null,
      },
      paths: [for (final p in paths) p as String],
    );
  }

  final String id;
  final DateTime startedAt;
  final double seconds;

  /// Recognition provider at the time (`soniox`, `bailian`); a name only.
  final String provider;

  /// The keyboard's profile at the tap; the app uses it when it still exists.
  final String? profileId;

  /// WAV segments in order (16 kHz mono PCM16).
  final List<String> paths;

  /// The connection dropped after part of the text was delivered (KB3): the
  /// card says so and offers Try again (the whole audio) before Insert.
  final RecoveredPartial? partial;
}

/// Where a dropped dictation's partial text already went.
enum RecoveredPartial {
  /// Into the field it was dictated for.
  inserted,

  /// Kept as the latest dictation (the keyboard was dismissed).
  latest,
}

/// The App Group journals, through `RecoveryJournalChannel` (Runner). A build
/// without the channel (tests, older hosts) has nothing to recover.
abstract interface class RecoveryJournalSource {
  Future<List<RecoveredDictation>> list();
  Future<void> remove(String id);

  /// One WAV (16 kHz mono PCM16) of all segments, in order.
  Future<Uint8List> audio(RecoveredDictation dictation);
}

class RecoveryJournalChannel implements RecoveryJournalSource {
  const RecoveryJournalChannel();

  static const MethodChannel channel = MethodChannel(
    'net.potafree.shinsoku/recovery',
  );

  @override
  Future<List<RecoveredDictation>> list() async {
    try {
      final raw = await channel.invokeListMethod<Object?>('list') ?? const [];
      return [
        for (final item in raw)
          if (RecoveredDictation.fromChannel(item) case final d?) d,
      ];
    } on MissingPluginException {
      return const [];
    } on PlatformException {
      return const [];
    }
  }

  @override
  Future<void> remove(String id) =>
      channel.invokeMethod<void>('remove', {'id': id});

  @override
  Future<Uint8List> audio(RecoveredDictation dictation) async => joinWavPcm16([
    for (final path in dictation.paths) await File(path).readAsBytes(),
  ]);
}

/// Joins WAV segments into one WAV (their PCM in order, the first's rate).
Uint8List joinWavPcm16(List<Uint8List> segments) {
  if (segments.isEmpty) throw StateError('No recovered audio.');
  final parts = [
    for (final s in segments) parseWavPcm16Bytes(s, source: 'Recovered audio'),
  ];
  final rate = parts.first.sampleRate;
  final pcm = BytesBuilder(copy: false);
  for (final p in parts) {
    if (p.sampleRate != rate) {
      throw StateError('Recovered audio segments differ in sample rate.');
    }
    pcm.add(p.pcm);
  }
  return wavPcm16Mono(pcm.takeBytes(), sampleRate: rate);
}

/// A 44-byte header + mono PCM16 samples.
Uint8List wavPcm16Mono(Uint8List pcm, {required int sampleRate}) {
  final out = Uint8List(44 + pcm.length);
  final d = ByteData.sublistView(out);
  void ascii4(int at, String s) {
    for (var i = 0; i < 4; i++) {
      out[at + i] = s.codeUnitAt(i);
    }
  }

  ascii4(0, 'RIFF');
  d.setUint32(4, 36 + pcm.length, Endian.little);
  ascii4(8, 'WAVE');
  ascii4(12, 'fmt ');
  d.setUint32(16, 16, Endian.little);
  d.setUint16(20, 1, Endian.little); // PCM
  d.setUint16(22, 1, Endian.little); // mono
  d.setUint32(24, sampleRate, Endian.little);
  d.setUint32(28, sampleRate * 2, Endian.little);
  d.setUint16(32, 2, Endian.little);
  d.setUint16(34, 16, Endian.little);
  ascii4(36, 'data');
  d.setUint32(40, pcm.length, Endian.little);
  out.setRange(44, out.length, pcm);
  return out;
}

/// What the Recovered card shows for the newest journal.
enum RecoveredPhase {
  /// Audio only: Insert · Copy · Discard.
  ready,

  /// Transcribing (Insert or Copy tapped).
  working,

  /// Transcribed and copied; still here until Insert or Discard (KB3).
  transcribed,

  /// The provider failed: Try again · Discard. Nothing is deleted.
  failed,
}

/// The Record screen's "Recovered" card (KB3): the newest journal no live
/// keyboard owns, and what the user did with it. A journal is deleted only
/// after its text became the latest dictation (Insert) or on Discard.
class RecoveredDictations extends ChangeNotifier {
  RecoveredDictations({
    required this.source,
    required this.transcribe,
    required this.makeLatest,
    required this.copy,
  });

  final RecoveryJournalSource source;

  /// WAV → final text (the current provider and the profile's polishing).
  final Future<String> Function(Uint8List wav, RecoveredDictation dictation)
  transcribe;

  /// Insert: the text becomes the latest dictation (a draft, published to the
  /// keyboard's Insert key and the clipboard). Must complete before the
  /// journal is deleted.
  final Future<void> Function(String text, RecoveredDictation dictation)
  makeLatest;

  /// Copy: the clipboard only.
  final Future<void> Function(String text) copy;

  List<RecoveredDictation> _items = const [];
  RecoveredPhase _phase = RecoveredPhase.ready;
  String? _text;
  Object? _error;
  var _busy = false;
  var _disposed = false;

  /// The journal the card shows (newest); null = no card.
  RecoveredDictation? get current => _items.isEmpty ? null : _items.first;

  /// Journals behind [current].
  int get more => _items.length < 2 ? 0 : _items.length - 1;
  RecoveredPhase get phase => _phase;

  /// The transcription, once there is one ([RecoveredPhase.transcribed]).
  String? get text => _text;
  Object? get error => _error;

  /// Launch / resume: the journals now on disk. Keeps the card's state when
  /// the same journal is still first.
  Future<void> refresh() async {
    if (_busy) return;
    final items = await source.list();
    if (_disposed) return;
    final same = items.isNotEmpty && items.first.id == current?.id;
    _items = items;
    if (!same) _reset();
    notifyListeners();
  }

  /// Transcribes (unless already done), makes the text the latest, then
  /// deletes the journal.
  Future<void> insert() => _act((d) async {
    final text = _text ?? await _transcribe(d);
    if (text == null) return;
    await makeLatest(text, d);
    await source.remove(d.id); // KB3: only after the text is placed
    _items = _items.where((e) => e.id != d.id).toList();
    _reset();
  });

  /// Transcribes (unless already done) and copies; the journal stays.
  Future<void> copyText() => _act((d) async {
    final text = _text ?? await _transcribe(d);
    if (text == null) return;
    await copy(text);
    _phase = RecoveredPhase.transcribed;
  });

  /// After a failure (or to transcribe again): a fresh transcription.
  Future<void> retry() => _act((d) async {
    _text = null;
    final text = await _transcribe(d);
    if (text != null) _phase = RecoveredPhase.transcribed;
  });

  Future<void> discard() => _act((d) async {
    await source.remove(d.id);
    _items = _items.where((e) => e.id != d.id).toList();
    _reset();
  });

  Future<String?> _transcribe(RecoveredDictation d) async {
    _phase = RecoveredPhase.working;
    _error = null;
    notifyListeners();
    try {
      final text = (await transcribe(await source.audio(d), d)).trim();
      if (text.isEmpty) throw StateError('No words were recognized.');
      _text = text;
      _phase = RecoveredPhase.transcribed;
      return text;
    } catch (error) {
      _error = error;
      _phase = RecoveredPhase.failed;
      return null;
    }
  }

  Future<void> _act(Future<void> Function(RecoveredDictation d) body) async {
    final d = current;
    if (d == null || _busy) return;
    _busy = true;
    try {
      await body(d);
    } catch (error) {
      _error = error;
      _phase = RecoveredPhase.failed;
    } finally {
      _busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  /// Host renders: shows [items] in [phase] without touching disk or network.
  @visibleForTesting
  void debugShow(
    List<RecoveredDictation> items, {
    RecoveredPhase phase = RecoveredPhase.ready,
    String? text,
    Object? error,
  }) {
    _items = items;
    _phase = phase;
    _text = text;
    _error = error;
    notifyListeners();
  }

  void _reset() {
    _phase = RecoveredPhase.ready;
    _text = null;
    _error = null;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
