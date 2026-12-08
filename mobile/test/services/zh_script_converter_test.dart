// zh-hant-01 Z2: the Dart converter matches OpenCC (parity.json) and the reference pipeline (pipeline.json) byte for
// byte, and meets the quality bar on tw_cases.json (tuning set) and held_out.json (never tuned).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shinsoku_mobile/services/on_device_speech.dart';
import 'package:shinsoku_mobile/services/zh_script_converter.dart';

ZhScriptConverter _converter() => ZhScriptConverter.fromFiles({
  for (final name in ZhScriptConverter.fileNames)
    name: File('assets/zh_hant/$name').readAsStringSync(),
});

List<Map<String, dynamic>> _cases(String name) =>
    (jsonDecode(File('test/fixtures/zh_hant/$name').readAsStringSync())['cases']
            as List)
        .cast<Map<String, dynamic>>();

ZhScript _script(String v) => ZhScript.values.byName(v);

int _levenshtein(String a, String b) {
  final x = a.runes.toList(), y = b.runes.toList();
  var prev = List<int>.generate(y.length + 1, (j) => j);
  for (var i = 1; i <= x.length; i++) {
    final cur = [i];
    for (var j = 1; j <= y.length; j++) {
      final sub = prev[j - 1] + (x[i - 1] == y[j - 1] ? 0 : 1);
      final del = prev[j] + 1, ins = cur[j - 1] + 1;
      cur.add([sub, del, ins].reduce((m, v) => v < m ? v : m));
    }
    prev = cur;
  }
  return prev.last;
}

/// Character error rate of the Taiwan conversion against the gold, with the fixture's accepted alternatives.
double _cer(ZhScriptConverter c, String fixture) {
  var errors = 0, chars = 0;
  for (final k in _cases(fixture)) {
    var out = c.full(k['zh_hans'] as String, ZhScript.tw);
    for (final a in (k['accept'] as List).cast<Map<String, dynamic>>()) {
      out = out.replaceAll(a['alt'] as String, a['gold'] as String);
    }
    errors += _levenshtein(out, k['zh_tw'] as String);
    chars += (k['zh_tw'] as String).runes.length;
  }
  return errors / chars;
}

void main() {
  final c = _converter();

  test('stage output equals OpenCC on every parity case', () {
    final failures = <String>[];
    for (final k in _cases('parity.json')) {
      final got = c.stage(
        k['input'] as String,
        _script(k['variant'] as String),
      );
      if (got != k['expected']) {
        failures.add('${k['variant']} ${k['input']} → $got ≠ ${k['expected']}');
      }
    }
    expect(failures, isEmpty, reason: failures.take(10).join('\n'));
  });

  test('full and guarded conversion equal the reference pipeline', () {
    final failures = <String>[];
    for (final k in _cases('pipeline.json')) {
      final t = _script(k['target'] as String);
      final input = k['input'] as String;
      final got = k['mode'] == 'full' ? c.full(input, t) : c.guarded(input, t);
      if (got != k['expected']) {
        failures.add(
          '${k['target']} ${k['mode']} $input → $got ≠ ${k['expected']}',
        );
      }
    }
    expect(failures, isEmpty, reason: failures.take(10).join('\n'));
  });

  test(
    'Taiwan quality: CER ≤ 3.0 % on tw_cases, ≤ 4.0 % on the held-out set',
    () {
      expect(_cer(c, 'tw_cases.json'), lessThanOrEqualTo(0.030));
      expect(_cer(c, 'held_out.json'), lessThanOrEqualTo(0.040));
    },
  );

  test('guarded pass leaves every Taiwan gold sentence unchanged', () {
    for (final f in ['tw_cases.json', 'held_out.json']) {
      for (final k in _cases(f)) {
        final gold = k['zh_tw'] as String;
        expect(c.guarded(gold, ZhScript.tw), gold, reason: '$f ${k['id']}');
      }
    }
  });

  test('non-Chinese text is never converted', () {
    for (final text in ['会議の資料を送ります。', '회의 자료', 'Hello, world.', '']) {
      for (final t in ZhScript.values) {
        expect(c.full(text, t), text);
        expect(c.guarded(text, t), text);
      }
    }
    expect(isChineseText('后来'), isTrue);
    expect(isChineseText('会議の'), isFalse);
  });

  test(
    'full() is clause-local: converting a prefix of whole clauses never changes later (live preview, Z1)',
    () {
      for (final f in ['tw_cases.json', 'held_out.json']) {
        for (final k in _cases(f)) {
          final text = k['zh_hans'] as String;
          final whole = c.full(text, ZhScript.tw);
          for (var i = 0; i < text.length; i++) {
            if (!zhClauseSeparators.contains(text[i])) continue;
            final head = text.substring(0, i + 1);
            expect(
              whole.startsWith(c.full(head, ZhScript.tw)),
              isTrue,
              reason: '$f ${k['id']} at $i',
            );
          }
        }
      }
    },
  );

  test(
    'live preview equals the reference mapper; shown committed only grows (Z1, L1)',
    () {
      for (final k in _cases('live.json')) {
        final m = ZhLiveMapper(c, _script(k['target'] as String));
        var previous = '';
        for (final s in (k['steps'] as List).cast<Map<String, dynamic>>()) {
          final (shown, pending) = m.map(
            s['committed'] as String,
            s['pending'] as String,
          );
          expect(
            (shown, pending),
            (s['shown_committed'], s['shown_pending']),
            reason: '${s['committed']}',
          );
          expect(shown.startsWith(previous), isTrue);
          previous = shown;
        }
        final last = (k['steps'] as List).last as Map<String, dynamic>;
        expect(m.finalText(last['committed'] as String), k['final']);
      }
    },
  );

  test('prompt lines match the shared fixture', () {
    final lines =
        (jsonDecode(
              File(
                'test/fixtures/zh_hant/prompt_lines.json',
              ).readAsStringSync(),
            )['lines']
            as Map<String, dynamic>);
    for (final t in ZhScript.values) {
      expect(zhPromptLine(t), lines[t.name]);
      expect(zhScriptFromSetting(t.name), t);
    }
    expect(zhScriptFromSetting(''), isNull);
    expect(zhScriptFromSetting('unknown'), isNull);
  });

  test(
    'on-device locale follows the Chinese output setting (shared fixture)',
    () {
      final cases =
          jsonDecode(
                File(
                  'test/fixtures/zh_hant/ondevice_locale.json',
                ).readAsStringSync(),
              )['cases']
              as List;
      for (final k in cases.cast<List<dynamic>>()) {
        expect(
          zhOnDeviceLocale(k[0] as String, zhScriptFromSetting(k[1] as String)),
          k[2],
          reason: '$k',
        );
      }
    },
  );

  test('issue vocabulary converts to Taiwan words', () {
    expect(c.full('软件 视频 信息 网络 打印', ZhScript.tw), '軟體 影片 資訊 網路 列印');
    expect(c.full('我们周末去台北', ZhScript.tw), '我們週末去台北');
  });

  // zh-hant-01 Z5: the tier-B scene (KeyboardSceneTests/ChineseOutputSceneTests) and the Debug keyboard fake carry
  // scene.json's strings; this keeps them in step (regenerate: tool/gen_zh_hant.py).
  test('scene strings in Swift match scene.json', () {
    final scene =
        jsonDecode(File('test/fixtures/zh_hant/scene.json').readAsStringSync())
            as Map<String, dynamic>;
    final fake = File(
      'ios/ShinsokuKeyboard/KeyboardDictationController.swift',
    ).readAsStringSync();
    final events = [
      for (final e in (scene['events'] as List).cast<Map>())
        '.${e['kind']}("${e['words']}")',
    ].join(', ');
    expect(fake.replaceAll(RegExp(r',\s+'), ', '), contains(events));
    final test = File(
      'ios/KeyboardSceneTests/KeyboardSceneTests.swift',
    ).readAsStringSync();
    final targets = scene['targets'] as Map;
    final tw = targets['tw'] as Map;
    final hk = targets['hk'] as Map;
    String step(Map t, int i) {
      final s = (t['steps'] as List)[i] as Map;
      return '${s['shown_committed']}${s['shown_pending']}';
    }

    for (final s in [
      step(tw, 2),
      step(tw, 3),
      tw['final'],
      step(hk, 2),
      hk['final'],
    ]) {
      expect(test, contains('"$s"'));
    }
  });
}
