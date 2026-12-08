// Chinese script conversion (zh-hant-01): Simplified ↔ Traditional (Taiwan / Hong Kong).
//
// Data: `assets/zh_hant/*.tsv`, generated from OpenCC 1.4.2 by `tool/gen_zh_hant.py` (Apache-2.0, see
// `assets/zh_hant/NOTICE`). The keyboard has the same algorithm in Swift (`ZhScriptConverter.swift`) over the
// same files; both must match `test/fixtures/zh_hant/{parity,pipeline}.json` byte for byte.
import 'package:flutter/services.dart' show rootBundle;

/// Target script. `tw` = Traditional (Taiwan vocabulary, 台), `hk` = Traditional (Hong Kong), `hans` = Simplified.
enum ZhScript { hans, tw, hk }

/// Characters that end a clause for [ZhScriptConverter.guarded]; kept unchanged.
const zhClauseSeparators = '，。！？；：、,.!?;:\n';

bool _isHan(int cp) =>
    (cp >= 0x3400 && cp <= 0x4DBF) ||
    (cp >= 0x4E00 && cp <= 0x9FFF) ||
    (cp >= 0xF900 && cp <= 0xFAFF) ||
    (cp >= 0x20000 && cp <= 0x3134F);

bool _isKanaOrHangul(int cp) =>
    (cp >= 0x3040 && cp <= 0x30FF) ||
    (cp >= 0x31F0 && cp <= 0x31FF) ||
    (cp >= 0xFF66 && cp <= 0xFF9F) ||
    (cp >= 0xAC00 && cp <= 0xD7AF) ||
    (cp >= 0x1100 && cp <= 0x11FF) ||
    (cp >= 0x3130 && cp <= 0x318F);

/// Chinese gate: at least one Han character and no kana or hangul. Japanese and Korean text is never converted.
bool isChineseText(String text) {
  var han = false;
  for (final cp in text.runes) {
    if (_isKanaOrHangul(cp)) return false;
    if (_isHan(cp)) han = true;
  }
  return han;
}

class _Dict {
  _Dict(String tsv) {
    for (final line in tsv.split('\n')) {
      final tab = line.indexOf('\t');
      if (tab <= 0) continue;
      final key = line.substring(0, tab);
      _map[key] = line.substring(tab + 1);
      final n = key.runes.length;
      if (n > _maxLen) _maxLen = n;
    }
  }

  final Map<String, String> _map = {};
  int _maxLen = 1;

  /// Longest key that is a prefix of `s[i...]`: (length in code points, value).
  (int, String)? match(List<int> s, int i) {
    final rest = s.length - i;
    for (var n = _maxLen < rest ? _maxLen : rest; n > 0; n--) {
      final v = _map[String.fromCharCodes(s, i, i + n)];
      if (v != null) return (n, v);
    }
    return null;
  }
}

class _Pipeline {
  _Pipeline(this.segment, this.stages);
  final _Dict? segment;
  final List<List<_Dict>> stages;
}

class ZhScriptConverter {
  /// [files]: file name (e.g. `st_phrases.tsv`) → contents, for every file in [fileNames].
  ZhScriptConverter.fromFiles(Map<String, String> files) {
    _Dict d(String name) => _Dict(files['$name.tsv'] ?? (throw ArgumentError('missing $name.tsv')));
    Set<int> chars(String name) =>
        {for (final l in (files[name] ?? (throw ArgumentError('missing $name'))).split('\n')) ...l.runes};
    _norm = d('norm');
    final stPhrases = d('st_phrases');
    final stStage = [stPhrases, d('st_chars')];
    _pipelines = {
      ZhScript.tw: _Pipeline(stPhrases, [
        stStage,
        [d('tw_phrases'), d('tw_variant_phrases'), d('tw_variants')],
        [d('tw_tai')],
      ]),
      ZhScript.hk: _Pipeline(stPhrases, [
        stStage,
        [d('hk_variant_phrases'), d('hk_variants')],
      ]),
      ZhScript.hans: _Pipeline(null, [
        [d('ts_phrases'), d('ts_chars')],
      ]),
    };
    _simplifiedOnly = chars('st_only.txt');
    _traditionalOnly = chars('ts_only.txt');
  }

  static const fileNames = [
    'norm.tsv', 'st_phrases.tsv', 'st_chars.tsv', 'tw_phrases.tsv', 'tw_variant_phrases.tsv', //
    'tw_variants.tsv', 'tw_tai.tsv', 'hk_variant_phrases.tsv', 'hk_variants.tsv', 'ts_phrases.tsv',
    'ts_chars.tsv', 'st_only.txt', 'ts_only.txt',
  ];

  late final _Dict _norm;
  late final Map<ZhScript, _Pipeline> _pipelines;
  late final Set<int> _simplifiedOnly;
  late final Set<int> _traditionalOnly;

  static ZhScriptConverter? _loaded;

  /// The app's converter from the bundled assets. Caches the resolved converter, never the Future (M13).
  static Future<ZhScriptConverter> load() async {
    final cached = _loaded;
    if (cached != null) return cached;
    final files = <String, String>{};
    for (final name in fileNames) {
      files[name] = await rootBundle.loadString('assets/zh_hant/$name', cache: false);
    }
    return _loaded ??= ZhScriptConverter.fromFiles(files);
  }

  String _apply(List<_Dict> dicts, String text) {
    final s = text.runes.toList();
    final out = StringBuffer();
    var i = 0;
    while (i < s.length) {
      (int, String)? hit;
      for (final d in dicts) {
        hit = d.match(s, i);
        if (hit != null) break;
      }
      if (hit != null) {
        out.write(hit.$2);
        i += hit.$1;
      } else {
        out.writeCharCode(s[i]);
        i++;
      }
    }
    return out.toString();
  }

  /// One OpenCC-equivalent pass (no gate). Exposed for the parity fixture.
  String stage(String text, ZhScript target) {
    final p = _pipelines[target]!;
    final s = _apply([_norm], text).runes.toList();
    final segments = <String>[];
    final seg = p.segment;
    if (seg == null) {
      segments.add(String.fromCharCodes(s));
    } else {
      var pending = <int>[];
      var i = 0;
      while (i < s.length) {
        final m = seg.match(s, i);
        if (m != null) {
          if (pending.isNotEmpty) {
            segments.add(String.fromCharCodes(pending));
            pending = [];
          }
          segments.add(String.fromCharCodes(s, i, i + m.$1));
          i += m.$1;
        } else {
          pending.add(s[i]);
          i++;
        }
      }
      if (pending.isNotEmpty) segments.add(String.fromCharCodes(pending));
    }
    return segments.map((g) => p.stages.fold(g, (t, st) => _apply(st, t))).join();
  }

  bool _hasAny(String text, Set<int> set) => text.runes.any(set.contains);

  /// One clause, no gate. tw/hk: Traditional-only characters present (e.g. on-device zh-TW output) → hans
  /// first. hans: converts only when Traditional-only characters occur.
  String _clause(String s, ZhScript target) {
    final hasTraditional = _hasAny(s, _traditionalOnly);
    if (target == ZhScript.hans) return hasTraditional ? stage(s, ZhScript.hans) : s;
    return stage(hasTraditional ? stage(s, ZhScript.hans) : s, target);
  }

  /// Applies [convert] clause by clause (split at [zhClauseSeparators], which are copied). Clause-local, so
  /// `full(a + sep + b) == full(a + sep) + full(b)` once the gate passes; the live preview relies on it (Z1).
  String _clauses(String text, String Function(String clause) convert) {
    final out = StringBuffer();
    final clause = StringBuffer();
    void flush() {
      if (clause.isEmpty) return;
      out.write(convert(clause.toString()));
      clause.clear();
    }

    for (final cp in text.runes) {
      final ch = String.fromCharCode(cp);
      if (zhClauseSeparators.contains(ch)) {
        flush();
        out.write(ch);
      } else {
        clause.write(ch);
      }
    }
    flush();
    return out.toString();
  }

  /// Full conversion of recognizer text: Chinese gate on the whole text ([isChineseText]), then clause by clause.
  String full(String text, ZhScript target) =>
      isChineseText(text) ? _clauses(text, (s) => _clause(s, target)) : text;

  /// After polish: converts only clauses that still contain a character of the wrong script, keeps the others
  /// exactly. Idempotent on text already in [target].
  String guarded(String text, ZhScript target) {
    if (!isChineseText(text)) return text;
    final wrong = target == ZhScript.hans ? _traditionalOnly : _simplifiedOnly;
    return _clauses(text, (s) => _hasAny(s, wrong) ? _clause(s, target) : s);
  }
}
