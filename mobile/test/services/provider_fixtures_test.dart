// kb-inline-01 K3: the app's request shapes and polish handling, checked
// against the fixtures the keyboard's Swift port is checked against too
// (mobile/test/fixtures/providers/, Swift: ios/ShinsokuKeyboard/ClientChecks).
// A change on either side that breaks parity fails one of the two.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shinsoku_mobile/services/capture_types.dart';
import 'package:shinsoku_mobile/services/live_transcript.dart';
import 'package:shinsoku_mobile/services/provider_settings.dart';
import 'package:shinsoku_mobile/services/transcription_service.dart';
import 'package:shinsoku_mobile/services/voice_profiles.dart';

import 'replay_live_socket.dart';

Map<String, dynamic> _fixture(String name) =>
    jsonDecode(File('test/fixtures/providers/$name.json').readAsStringSync())
        as Map<String, dynamic>;

List<Map<String, dynamic>> _cases(String name) =>
    (_fixture(name)['cases'] as List).cast<Map<String, dynamic>>();

/// Fixture `settings` (ProviderSettings field names, stored string values)
/// over the defaults, read the way `ProviderSettingsStore.load` reads them.
ProviderSettings _settings(Map<String, dynamic> raw) {
  String s(String name, String fallback) => raw[name] as String? ?? fallback;
  final d = ProviderSettings.defaults();
  return ProviderSettings(
    speechProvider: s('speechProvider', d.speechProvider),
    textTransformEnabled: raw.containsKey('textTransformEnabled')
        ? raw['textTransformEnabled'] == 'true'
        : d.textTransformEnabled,
    bailianAsrMode: s('bailianAsrMode', d.bailianAsrMode),
    bailianApiBase: s('bailianApiBase', d.bailianApiBase),
    bailianApiKey: s('bailianApiKey', d.bailianApiKey),
    bailianTextModel: s('bailianTextModel', d.bailianTextModel),
    bailianAsrModel: s('bailianAsrModel', d.bailianAsrModel),
    bailianRealtimeUrl: s('bailianRealtimeUrl', d.bailianRealtimeUrl),
    bailianRealtimeModel: s('bailianRealtimeModel', d.bailianRealtimeModel),
    sonioxApiKey: s('sonioxApiKey', d.sonioxApiKey),
    sonioxModel: s('sonioxModel', d.sonioxModel),
    sonioxLanguageHints: ProviderSettingsStore.decodeHints(
      raw['sonioxLanguageHints'] as String?,
    ),
    bailianLanguageHint: s('bailianLanguageHint', d.bailianLanguageHint),
  );
}

/// Replaces the generated task id so frames compare with the fixture.
Object? _withTaskIdPlaceholder(Object? frame, String taskId) {
  if (frame is Map) {
    return {
      for (final e in frame.entries)
        e.key: e.key == 'task_id' && e.value == taskId
            ? '<task_id>'
            : _withTaskIdPlaceholder(e.value, taskId),
    };
  }
  if (frame is List) {
    return [for (final v in frame) _withTaskIdPlaceholder(v, taskId)];
  }
  return frame;
}

/// A session that already has its raw text (the polish step is under test).
class _DoneSession implements LiveAsrSession {
  _DoneSession(this.text);

  final String text;

  @override
  String get provider => 'Example';
  @override
  LiveTranscript get current =>
      LiveTranscript(committed: text, phase: LivePhase.finishing);
  @override
  void Function(LiveTranscript)? onUpdate;
  @override
  void addPcm(Uint8List chunk) {}
  @override
  Future<RealTranscriptionResult> finish() async =>
      RealTranscriptionResult(text: text, provider: provider, detail: '');
  @override
  Future<void> close() async {}
}

void main() {
  for (final c in _cases('soniox_config')) {
    test('soniox_config/${c['name']}', () async {
      final socket = ReplayLiveSocket(StreamingFixture('none', const {}));
      final session = await SonioxLiveSession.start(
        _settings(c['settings'] as Map<String, dynamic>),
        connect: socket.connect,
      );
      expect(socket.uri.toString(), c['expected_url']);
      expect(jsonDecode(socket.sent.first as String), c['expected_frame']);
      session.addPcm(Uint8List(320));
      // finish() waits for the provider; only the frame it sends matters here.
      session.finish().ignore();
      await ReplayLiveSocket.pump();
      expect(socket.sent.last, c['expected_finish_frame']);
      await session.close();
    });
  }

  for (final c in _cases('bailian_run_task')) {
    test('bailian_run_task/${c['name']}', () async {
      final socket = ReplayLiveSocket(
        StreamingFixture('started', {
          'on_start': [
            {
              'header': {'task_id': 'example-task', 'event': 'task-started'},
              'payload': <String, dynamic>{},
            },
          ],
          'on_finish': [
            {
              'header': {'task_id': 'example-task', 'event': 'task-finished'},
              'payload': <String, dynamic>{},
            },
          ],
        }),
      );
      final session = await BailianRealtimeLiveSession.start(
        _settings(c['settings'] as Map<String, dynamic>),
        connect: socket.connect,
      );
      expect(socket.uri.toString(), c['expected_url']);
      expect(socket.headers, c['expected_headers']);
      expect(
        _withTaskIdPlaceholder(
          jsonDecode(socket.sent.first as String),
          session.taskId,
        ),
        c['expected_run_task'],
      );
      await session.finish();
      expect(
        _withTaskIdPlaceholder(
          jsonDecode(socket.sent.last as String),
          session.taskId,
        ),
        c['expected_finish_task'],
      );
    });
  }

  for (final c in _cases('polish')) {
    test('polish/${c['name']}', () async {
      http.Request? sent;
      final response = c['response'] as Map<String, dynamic>;
      final service = RealTranscriptionService(
        settings: _settings(c['settings'] as Map<String, dynamic>),
        httpClient: () => MockClient((request) async {
          sent = request;
          return http.Response.bytes(
            utf8.encode(jsonEncode(response['body'])),
            response['status'] as int,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );
      final profile = VoiceProfile(
        id: 'example-profile',
        name: 'Example',
        intent: c['intent'] as String,
        commitSuffix: CommitSuffix.none,
        autoCommit: false,
      );
      final expected = c['expected'] as Map<String, dynamic>;
      final future = service.finishLiveSession(
        session: _DoneSession(c['transcript'] as String),
        profile: profile,
      );
      if (expected.containsKey('error')) {
        await expectLater(
          future,
          throwsA(
            isA<StateError>().having(
              (e) => e.message,
              'message',
              expected['error'],
            ),
          ),
        );
      } else {
        expect((await future).text, expected['text']);
      }
      final request = c['expected_request'] as Map<String, dynamic>;
      expect(sent!.method, 'POST');
      expect(sent!.url.toString(), request['url']);
      final headers = request['headers'] as Map<String, dynamic>;
      for (final h in headers.entries) {
        expect(sent!.headers[h.key]?.split(';').first, h.value, reason: h.key);
      }
      expect(jsonDecode(sent!.body), request['body']);
    });
  }
}
