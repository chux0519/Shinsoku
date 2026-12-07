// polish-01 P2: model list fetch (paging, cap, errors), the chat filter, and
// the app-only cache.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shinsoku_mobile/services/polish_models.dart';
import 'package:shinsoku_mobile/services/polish_provider.dart';

const _target = PolishTarget(
  preset: 'openai',
  base: 'https://example-llm.invalid/v1',
  apiKey: 'example-key',
  model: 'm',
);

http.Client Function() _client(
  http.Response Function(http.Request r) answer, [
  List<http.Request>? sent,
]) =>
    () => MockClient((r) async {
      sent?.add(r);
      return answer(r);
    });

http.Response _json(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status);

void main() {
  test('one page, sorted, inactive skipped, hints kept', () async {
    final sent = <http.Request>[];
    final models = await fetchPolishModels(
      _target,
      httpClient: _client(
        (_) => _json({
          'object': 'list',
          'data': [
            {'id': 'zeta', 'context_window': 8192},
            {'id': 'alpha', 'context_length': 131072},
            {'id': 'gone', 'active': false},
            {'id': 'kimi-thinking', 'supports_reasoning': true},
            {'object': 'model'},
          ],
        }),
        sent,
      ),
    );
    expect(models.map((m) => m.id), ['alpha', 'kimi-thinking', 'zeta']);
    expect(models.first.contextLength, 131072);
    expect(models[1].reasoning, isTrue);
    expect(sent.single.url.toString(), 'https://example-llm.invalid/v1/models');
    expect(sent.single.headers['Authorization'], 'Bearer example-key');
  });

  test('follows has_more with after=last_id', () async {
    final sent = <http.Request>[];
    final models = await fetchPolishModels(
      _target,
      httpClient: _client((r) {
        final after = r.url.queryParameters['after'];
        return after == null
            ? _json({
                'data': [
                  {'id': 'a'},
                  {'id': 'b'},
                ],
                'has_more': true,
                'last_id': 'b',
              })
            : _json({
                'data': [
                  {'id': 'c'},
                ],
                'has_more': false,
              });
      }, sent),
    );
    expect(models.map((m) => m.id), ['a', 'b', 'c']);
    expect(sent.last.url.queryParameters['after'], 'b');
  });

  test('stops at the page cap', () async {
    var page = 0;
    final models = await fetchPolishModels(
      _target,
      httpClient: _client((_) {
        page++;
        return _json({
          'data': [
            {'id': 'm$page'},
          ],
          'has_more': true,
          'last_id': 'm$page',
        });
      }),
    );
    expect(page, polishModelsMaxPages);
    expect(models, hasLength(polishModelsMaxPages));
  });

  for (final (status, body, kind) in [
    (
      401,
      {
        'error': {'message': 'bad key'},
      },
      PolishModelsFailureKind.keyRejected,
    ),
    (404, {'error': 'no'}, PolishModelsFailureKind.noList),
    (500, <String, Object>{}, PolishModelsFailureKind.other),
  ]) {
    test('HTTP $status → $kind', () async {
      await expectLater(
        fetchPolishModels(
          _target,
          httpClient: _client((_) => _json(body, status)),
        ),
        throwsA(isA<PolishModelsFailure>().having((e) => e.kind, 'kind', kind)),
      );
    });
  }

  test('HTML 200 → no list', () async {
    await expectLater(
      fetchPolishModels(
        _target,
        httpClient: _client((_) => http.Response('<html></html>', 200)),
      ),
      throwsA(
        isA<PolishModelsFailure>().having(
          (e) => e.kind,
          'kind',
          PolishModelsFailureKind.noList,
        ),
      ),
    );
  });

  test('network error → network', () async {
    await expectLater(
      fetchPolishModels(
        _target,
        httpClient: () =>
            MockClient((_) async => throw http.ClientException('offline')),
      ),
      throwsA(
        isA<PolishModelsFailure>().having(
          (e) => e.kind,
          'kind',
          PolishModelsFailureKind.network,
        ),
      ),
    );
  });

  test('deny list hides speech, image and embedding ids', () {
    for (final id in [
      'fun-asr-flash-2025',
      'qwen-audio-turbo-realtime-latest',
      'MiniMax/speech-02',
      'text-embedding-v4',
      'whisper-large-v3',
      'dall-e-3',
      'llama-guard-4',
      'gpt-4o-mini-tts',
    ]) {
      expect(isLikelyChatModel(id), isFalse, reason: id);
    }
    for (final id in [
      'qwen-flash',
      'gpt-4o-mini',
      'deepseek/deepseek-r1:free',
    ]) {
      expect(isLikelyChatModel(id), isTrue, reason: id);
    }
  });

  test('cache round trip per preset + base', () async {
    final dir = await Directory.systemTemp.createTemp('example-polish-cache');
    addTearDown(() => dir.delete(recursive: true));
    final cache = PolishModelCache(
      file: () async => File('${dir.path}/cache.json'),
    );
    final at = DateTime.utc(2026, 12, 7, 9);
    await cache.write(
      'openai',
      'https://example-llm.invalid/v1/',
      PolishModelList([const PolishModelInfo('a', contextLength: 10)], at),
    );
    final read = await cache.read('openai', 'https://example-llm.invalid/v1');
    expect(read!.models.single.id, 'a');
    expect(read.models.single.contextLength, 10);
    expect(read.fetchedAt, at);
    expect(read.contains('a'), isTrue);
    expect(await cache.read('groq', 'https://example-llm.invalid/v1'), isNull);
  });
}
