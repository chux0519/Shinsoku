// zh-hant-01 Z3: the app's recording pipeline with the Chinese output setting. Live updates follow the shared
// live.json (state invariant Z1: shown committed only grows), the delivered text is the mapper's final text, and
// "As recognized" (the default) leaves every update and the text exactly as the provider sent them (1.1.0).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shinsoku_mobile/services/capture_types.dart';
import 'package:shinsoku_mobile/services/live_transcript.dart';
import 'package:shinsoku_mobile/services/provider_settings.dart';
import 'package:shinsoku_mobile/services/transcription_service.dart';
import 'package:shinsoku_mobile/services/voice_profiles.dart';

/// Replays provider states through `onUpdate` when finished, then returns the last committed text.
class _ScriptedSession implements LiveAsrSession {
  _ScriptedSession(this.steps);

  final List<Map<String, dynamic>> steps;

  @override
  String get provider => 'Example';
  @override
  LiveTranscript get current =>
      const LiveTranscript(phase: LivePhase.listening);
  @override
  void Function(LiveTranscript)? onUpdate;
  @override
  void addPcm(Uint8List chunk) {}
  @override
  Future<RealTranscriptionResult> finish() async {
    for (final s in steps) {
      onUpdate?.call(
        LiveTranscript(
          committed: s['committed'] as String,
          pending: s['pending'] as String,
          phase: LivePhase.finishing,
        ),
      );
    }
    return RealTranscriptionResult(
      text: steps.last['committed'] as String,
      provider: provider,
      detail: '',
    );
  }

  @override
  Future<void> close() async {}
}

ProviderSettings _settings(String chineseOutput) =>
    ProviderSettings.defaults().copyWith(
      bailianApiKey: 'example-key',
      textTransformEnabled: false,
      chineseOutput: chineseOutput,
    );

const _profile = VoiceProfile(
  id: 'example-profile',
  name: 'Example',
  intent: 'Example.',
  commitSuffix: CommitSuffix.none,
  autoCommit: false,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final live =
      (jsonDecode(
                File('test/fixtures/zh_hant/live.json').readAsStringSync(),
              )['cases']
              as List)
          .cast<Map<String, dynamic>>();

  test('live updates and the delivered text follow live.json (Z1)', () async {
    for (final k in live) {
      final steps = (k['steps'] as List).cast<Map<String, dynamic>>();
      final service = RealTranscriptionService(
        settings: _settings(k['target'] as String),
      );
      final seen = <LiveTranscript>[];
      service.live.addListener(() => seen.add(service.live.value));
      final result = await service.finishLiveSession(
        session: _ScriptedSession(steps),
        profile: _profile,
      );
      final shown = seen.where((t) => t.phase == LivePhase.finishing).toList();
      // The first notification is the session's current state; then one per step (equal values don't notify).
      final expected = [
        for (final s in steps)
          (s['shown_committed'] as String, s['shown_pending'] as String),
      ];
      final distinct = <(String, String)>[];
      for (final e in expected) {
        if (distinct.isEmpty || distinct.last != e) distinct.add(e);
      }
      expect(
        [
          for (final t in shown) (t.committed, t.pending),
        ].where((e) => e != ('', '')).toList(),
        distinct.where((e) => e != ('', '')).toList(),
      );
      var previous = '';
      for (final t in shown) {
        expect(
          t.committed.startsWith(previous),
          isTrue,
          reason: 'L1 ${t.committed}',
        );
        previous = t.committed;
      }
      expect(result.text, (k['final'] as String).trim());
      service.dispose();
    }
  });

  test(
    'As recognized: updates and text are exactly the provider\'s (1.1.0 behaviour)',
    () async {
      for (final k in live.take(20)) {
        final steps = (k['steps'] as List).cast<Map<String, dynamic>>();
        final service = RealTranscriptionService(settings: _settings(''));
        final seen = <(String, String)>[];
        service.live.addListener(() {
          final v = service.live.value;
          if (v.phase == LivePhase.finishing) {
            seen.add((v.committed, v.pending));
          }
        });
        final result = await service.finishLiveSession(
          session: _ScriptedSession(steps),
          profile: _profile,
        );
        for (final s in steps) {
          expect(
            seen,
            contains((s['committed'] as String, s['pending'] as String)),
          );
        }
        expect(result.text, (steps.last['committed'] as String).trim());
        service.dispose();
      }
    },
  );
}
