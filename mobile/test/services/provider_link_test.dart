import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shinsoku_mobile/services/polish_provider.dart';
import 'package:shinsoku_mobile/services/provider_link.dart';
import 'package:shinsoku_mobile/services/provider_settings.dart';
import 'package:shinsoku_mobile/services/transcription_service.dart';

const _key = 'example-secret-key-123';

String _encode(Object json, {bool pad = false}) {
  final b64 = base64Url.encode(utf8.encode(jsonEncode(json)));
  return pad ? b64 : b64.replaceAll('=', '');
}

Uri _link(Object json, {bool pad = false}) =>
    Uri.parse('shinsoku://setup?c=${_encode(json, pad: pad)}');

ProviderLinkProblem? _problem(Uri link) {
  try {
    parseProviderLink(link);
    return null;
  } on ProviderLinkException catch (error) {
    return error.problem;
  }
}

const _full = {
  'v': 1,
  'label': 'Example relay',
  'asr': {
    'provider': 'soniox',
    'url': 'wss://example-relay.net/soniox-rt/transcribe-websocket',
    'key': _key,
    'model': 'stt-rt-v6',
  },
  'polish': {
    'base': 'https://example-relay.net/dashscope/compatible-mode/v1/',
    'key': _key,
    'model': 'qwen-flash',
  },
};

void main() {
  group('parse (A1)', () {
    test('a good link, with or without padding', () {
      for (final pad in [false, true]) {
        final link = parseProviderLink(_link(_full, pad: pad));
        expect(link.label, 'Example relay');
        expect(link.asr!.provider, 'soniox');
        expect(link.asr!.url, contains('example-relay.net'));
        expect(link.asr!.key, _key);
        expect(link.polish!.model, 'qwen-flash');
      }
    });

    test('standard base64 alphabet and a form-decoded + are accepted', () {
      final std = base64.encode(utf8.encode(jsonEncode(_full)));
      expect(
        parseProviderLink(Uri.parse('shinsoku://setup?c=$std')).label,
        'Example relay',
      );
      expect(
        decodeProviderLinkPayload(std.replaceAll('+', ' ')).label,
        'Example relay',
      );
    });

    test('missing blocks: only asr, only polish', () {
      final asrOnly = parseProviderLink(
        _link({
          'v': 1,
          'asr': {'provider': 'bailian'},
        }),
      );
      expect(asrOnly.asr!.provider, 'bailian');
      expect(asrOnly.polish, isNull);
      expect(asrOnly.label, '');
      final polishOnly = parseProviderLink(
        _link({
          'v': 1,
          'polish': {'model': 'example-model'},
        }),
      );
      expect(polishOnly.asr, isNull);
      expect(polishOnly.polish!.model, 'example-model');
    });

    test('unknown fields are ignored', () {
      final link = parseProviderLink(
        _link({
          'v': 1,
          'extra': [1, 2],
          'asr': {'provider': 'soniox', 'future': true},
        }),
      );
      expect(link.asr!.provider, 'soniox');
    });

    test('v2 needs a newer Shinsoku', () {
      expect(
        _problem(_link({..._full, 'v': 2})),
        ProviderLinkProblem.newerVersion,
      );
    });

    test('http://, ws:// or no host refuse the whole link', () {
      for (final asrUrl in [
        'ws://example-relay.net/x',
        'https://example-relay.net/x',
        'wss:///x',
        'wss://user:pw@example-relay.net/x',
      ]) {
        expect(
          _problem(
            _link({
              'v': 1,
              'asr': {'provider': 'soniox', 'url': asrUrl},
            }),
          ),
          ProviderLinkProblem.insecureUrl,
          reason: asrUrl,
        );
      }
      expect(
        _problem(
          _link({
            'v': 1,
            'asr': {'provider': 'soniox'},
            'polish': {'base': 'http://example-relay.net/v1'},
          }),
        ),
        ProviderLinkProblem.insecureUrl,
      );
    });

    test('bad base64, junk JSON, wrong shapes are malformed', () {
      final cases = <Uri>[
        Uri.parse('shinsoku://setup?c=%%%'),
        Uri.parse('shinsoku://setup?c=***'),
        Uri.parse('shinsoku://setup'),
        Uri.parse(
          'shinsoku://setup?c=${base64Url.encode(utf8.encode('{not json'))}',
        ),
        Uri.parse('shinsoku://setup?c=${base64Url.encode(utf8.encode('[1]'))}'),
        _link({
          'asr': {'provider': 'soniox'},
        }), // no v
        _link({'v': 1}), // nothing to set
        _link({
          'v': 1,
          'asr': {'provider': 'example'},
        }),
        _link({'v': 1, 'asr': 'soniox'}),
        _link({
          'v': 1,
          'asr': {'provider': 'soniox', 'key': 42},
        }),
        _link({
          'v': 1,
          'asr': {'provider': 'soniox', 'key': 'a\nb'},
        }),
        _link({'v': 1, 'polish': {}}),
      ];
      for (final uri in cases) {
        expect(
          _problem(uri),
          ProviderLinkProblem.malformed,
          reason: uri.toString(),
        );
      }
    });

    test('oversize links are refused', () {
      final big = _link({..._full, 'label': 'x' * 9000});
      expect(_problem(big), ProviderLinkProblem.tooLong);
    });

    test('label is one plain line, at most 60 characters', () {
      final link = parseProviderLink(
        _link({
          'v': 1,
          'label': 'Line\none\t${'y' * 80}',
          'asr': {'provider': 'soniox'},
        }),
      );
      expect(link.label, startsWith('Line one y'));
      expect(link.label.length, 60);
      expect(link.label, isNot(contains('\n')));
    });

    test('errors and toString never contain the key', () {
      final link = parseProviderLink(_link(_full));
      expect(link.toString(), isNot(contains(_key)));
      try {
        parseProviderLink(
          _link({
            'v': 1,
            'asr': {'provider': 'soniox', 'url': 'ws://x', 'key': _key},
          }),
        );
        fail('should refuse');
      } on ProviderLinkException catch (error) {
        expect(error.toString(), isNot(contains(_key)));
      }
    });
  });

  group('apply', () {
    final current = ProviderSettings.defaults().copyWith(
      speechProvider: 'ondevice',
      bailianApiKey: 'example-old-bailian',
      sonioxApiKey: 'example-old-soniox',
      polishApiKey: 'example-old-polish',
      chineseOutput: 'tw',
    );

    test('a full link sets exactly the named fields', () {
      final next = parseProviderLink(_link(_full)).applyTo(current);
      expect(next.speechProvider, 'soniox');
      expect(
        next.sonioxRealtimeUrl,
        'wss://example-relay.net/soniox-rt/transcribe-websocket',
      );
      expect(next.sonioxApiKey, _key);
      expect(next.sonioxModel, 'stt-rt-v6');
      expect(next.polishPreset, polishPresetCustom);
      expect(
        next.polishApiBase,
        'https://example-relay.net/dashscope/compatible-mode/v1',
      );
      expect(next.polishApiKey, _key);
      expect(next.polishModel, 'qwen-flash');
      final changed = {
        for (final e in next.storageValues.entries)
          if (current.storageValues[e.key] != e.value) e.key,
      };
      expect(changed, {
        'speechProvider',
        'sonioxRealtimeUrl',
        'sonioxApiKey',
        'polishPreset',
        'polishApiBase',
        'polishApiKey',
        'polishModel',
      });
    });

    test('Bailian: realtime URL, key, model, streaming mode', () {
      final next = parseProviderLink(
        _link({
          'v': 1,
          'asr': {
            'provider': 'bailian',
            'url': 'wss://example-relay.net/dashscope/api-ws/v1/inference',
            'key': _key,
          },
        }),
      ).applyTo(current.copyWith(bailianAsrMode: bailianAsrModeQwen));
      expect(next.speechProvider, 'bailian');
      expect(next.bailianAsrMode, bailianAsrModeRealtime);
      expect(next.bailianRealtimeUrl, contains('example-relay.net'));
      expect(next.bailianApiKey, _key);
      expect(next.bailianRealtimeModel, current.bailianRealtimeModel);
      expect(next.polishPreset, current.polishPreset);
      expect(next.sonioxApiKey, current.sonioxApiKey);
    });

    test('absent fields keep the stored values', () {
      final next = parseProviderLink(
        _link({
          'v': 1,
          'asr': {'provider': 'soniox'},
        }),
      ).applyTo(current);
      expect(next.sonioxApiKey, 'example-old-soniox');
      expect(next.sonioxRealtimeUrl, defaultSonioxRealtimeUrl);
      expect(next.polishApiKey, 'example-old-polish');
    });
  });

  test('round trip with tool/provider_link.py (A1)', () async {
    final result = await Process.run(
      'python3',
      [
        '../tool/provider_link.py',
        'test/fixtures/provider_link/relay.json',
        '--scheme',
        'shinsoku-dev',
      ],
      environment: {'EXAMPLE_RELAY_KEY': _key},
    );
    expect(result.exitCode, 0, reason: '${result.stderr}');
    final out = (result.stdout as String).trim();
    expect(out, startsWith('shinsoku-dev://setup?c='));
    final link = parseProviderLink(Uri.parse(out));
    expect(link.label, 'Example relay');
    expect(link.asr!.key, _key);
    expect(
      link.asr!.url,
      'wss://example-relay.net/soniox-rt/transcribe-websocket',
    );
    expect(link.polish!.key, _key);
    expect(
      link.polish!.base,
      'https://example-relay.net/dashscope/compatible-mode/v1',
    );

    // Refusals print no key.
    final bad = await Process.run(
      'python3',
      ['../tool/provider_link.py', 'test/fixtures/provider_link/relay.json'],
      environment: {'EXAMPLE_RELAY_KEY': ''},
    );
    expect(bad.exitCode, isNot(0));
    expect('${bad.stdout}${bad.stderr}', isNot(contains(_key)));
  });

  group('extractSetupLink (r2 A2: pasted text)', () {
    const link = 'shinsoku://setup?c=eyJ2IjoxfQ';
    Uri? extract(String text, {String? scheme = 'shinsoku'}) =>
        extractSetupLink(text, scheme: scheme);

    test('the link alone, with whitespace around it', () {
      expect(extract(link), Uri.parse(link));
      expect(extract('  \n$link\n\t'), Uri.parse(link));
    });

    test('inside a sentence (Latin and CJK punctuation)', () {
      expect(extract('Open this: $link. Thanks!'), Uri.parse(link));
      expect(extract('链接：$link，打开就行。'), Uri.parse(link));
      expect(extract('(「$link」)'), Uri.parse(link));
      expect(extract('<$link>'), Uri.parse(link));
    });

    test('padding, + and /, and other query fields are kept', () {
      expect(
        extract('x shinsoku://setup?c=ab+c/d== y'),
        Uri.parse('shinsoku://setup?c=ab+c/d=='),
      );
      expect(
        extract('shinsoku://setup?v=1&c=abc%3D'),
        Uri.parse('shinsoku://setup?v=1&c=abc%3D'),
      );
    });

    test('wrong scheme or no link → null', () {
      expect(extract('shinsoku-dev://setup?c=abc'), isNull);
      expect(extract('x-shinsoku://setup?c=abc'), isNull);
      expect(extract('otherapp://setup?c=abc'), isNull);
      expect(extract('shinsoku://settings/field-rules'), isNull);
      expect(extract('shinsoku://setup?c='), isNull);
      expect(extract('https://example-relay.net/s/abc#key'), isNull);
      expect(extract(''), isNull);
      expect(
        extract('shinsoku-dev://setup?c=abc', scheme: 'shinsoku-dev'),
        Uri.parse('shinsoku-dev://setup?c=abc'),
      );
    });

    test('two links → the first', () {
      expect(
        extract('shinsoku://setup?c=first then shinsoku://setup?c=second'),
        Uri.parse('shinsoku://setup?c=first'),
      );
    });

    test('no scheme known (tests, other hosts) → any scheme', () {
      expect(
        extract('a otherapp://setup?c=abc b', scheme: null),
        Uri.parse('otherapp://setup?c=abc'),
      );
    });

    test('the extracted link parses like the deep link', () {
      final json = base64Url
          .encode(
            utf8.encode(
              jsonEncode({
                'v': 1,
                'asr': {'provider': 'soniox', 'key': _key},
              }),
            ),
          )
          .replaceAll('=', '');
      final parsed = parseProviderLink(
        extract('Here: shinsoku://setup?c=$json 谢谢')!,
      );
      expect(parsed.asr?.provider, 'soniox');
      expect(parsed.asr?.key, _key);
    });
  });
}
