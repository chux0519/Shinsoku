import 'dart:convert';
import 'dart:io';
// Prototype Dart port of the same pipeline and data files (zh-hant-01 research).
class Dict {
  final Map<String, String> map = {};
  int maxLen = 1;
  Dict(String path) {
    for (final line in File(path).readAsLinesSync()) {
      final t = line.indexOf('\t');
      if (t < 0) continue;
      final k = line.substring(0, t);
      map[k] = line.substring(t + 1);
      final n = k.runes.length;
      if (n > maxLen) maxLen = n;
    }
  }
  (int, String)? match(List<int> s, int i) {
    for (var n = maxLen < s.length - i ? maxLen : s.length - i; n > 0; n--) {
      final v = map[String.fromCharCodes(s, i, i + n)];
      if (v != null) return (n, v);
    }
    return null;
  }
}
class ZhConverter {
  late final Dict norm, seg;
  late final List<List<Dict>> stages;
  ZhConverter(String dir) {
    Dict d(String n) => Dict('$dir/$n.tsv');
    norm = d('norm'); seg = d('st_phrases');
    stages = [[seg, d('st_chars')], [d('tw_phrases'), d('twv_phrases'), d('tw_chars')], [d('tai')]];
  }
  String _apply(List<Dict> dicts, String text) {
    final s = text.runes.toList(); final out = StringBuffer(); var i = 0;
    while (i < s.length) {
      (int, String)? hit;
      for (final d in dicts) { hit = d.match(s, i); if (hit != null) break; }
      if (hit != null) { out.write(hit.$2); i += hit.$1; } else { out.writeCharCode(s[i]); i++; }
    }
    return out.toString();
  }
  String convert(String text) {
    final s = _apply([norm], text).runes.toList(); final segs = <String>[]; var i = 0; var pending = <int>[];
    while (i < s.length) {
      final m = seg.match(s, i);
      if (m != null) {
        if (pending.isNotEmpty) { segs.add(String.fromCharCodes(pending)); pending = []; }
        segs.add(String.fromCharCodes(s, i, i + m.$1)); i += m.$1;
      } else { pending.add(s[i]); i++; }
    }
    if (pending.isNotEmpty) segs.add(String.fromCharCodes(pending));
    return segs.map((g) => stages.fold(g, (t, st) => _apply(st, t))).join();
  }
}
void main(List<String> a) {
  final sw = Stopwatch()..start(); final c = ZhConverter(a[0]); final load = sw.elapsedMilliseconds;
  final lines = File(a[1]).readAsLinesSync(); sw.reset();
  final out = lines.map(c.convert).toList();
  stderr.writeln('dart load $load ms, convert ${lines.length} lines ${sw.elapsedMilliseconds} ms, rss ${ProcessInfo.currentRss ~/ 1048576} MB');
  stdout.write(utf8.decode(utf8.encode('${out.join('\n')}\n')));
}
