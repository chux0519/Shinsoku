#!/usr/bin/env python3
"""zh-hant-01 Z4: the Taiwan polish prompt over the fixture sentences, through Bailian (coordinator runs this).

    python3 tool/zh_hant_eval.py                 # tw_cases + held_out, model qwen-flash
    python3 tool/zh_hant_eval.py --no-line       # baseline: same, without the Taiwan prompt line
    python3 tool/zh_hant_eval.py --limit 10 --out build/zh-hant-eval.json

Reads BAILIAN_API_KEY (and optional BAILIAN_API_BASE) from the repo's .env inside this script; never prints them.
Per sentence, like the app (`RealTranscriptionService`): Simplified input → full Taiwan conversion → polish with the
dictation intent (zh-Hant) + the Taiwan line (`test/fixtures/zh_hant/prompt_lines.json`) → guarded pass.
Reports CER and term errors against the Taiwan gold for: converted input (no polish), polished, polished + guarded,
and how many sentences the guarded pass changed. Polishing may rephrase (cleanup), so polished CER includes
edits that are not script errors; term errors are the script/vocabulary signal.

The converter here is a small Python port over the shipped data (`mobile/assets/zh_hant`), checked against
`pipeline.json` before any request.
"""
import argparse, json, pathlib, sys, time, urllib.error, urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
DATA = ROOT / 'mobile/assets/zh_hant'
FIX = ROOT / 'mobile/test/fixtures/zh_hant'
SEPARATORS = '，。！？；：、,.!?;:\n'


class Dict:
    def __init__(self, name):
        self.map, self.max = {}, 1
        for line in (DATA / f'{name}.tsv').read_text(encoding='utf-8').splitlines():
            if '\t' in line:
                k, v = line.split('\t', 1)
                self.map[k] = v
                self.max = max(self.max, len(k))

    def match(self, s, i):
        for n in range(min(self.max, len(s) - i), 0, -1):
            v = self.map.get(s[i:i + n])
            if v is not None:
                return n, v
        return None


class Converter:
    def __init__(self):
        d = {n: Dict(n) for n in ['norm', 'st_phrases', 'st_chars', 'tw_phrases', 'tw_variant_phrases', 'tw_variants',
                                  'tw_tai', 'hk_variant_phrases', 'hk_variants', 'ts_phrases', 'ts_chars']}
        self.norm = d['norm']
        self.pipes = {
            'tw': (d['st_phrases'], [[d['st_phrases'], d['st_chars']],
                                     [d['tw_phrases'], d['tw_variant_phrases'], d['tw_variants']], [d['tw_tai']]]),
            'hk': (d['st_phrases'], [[d['st_phrases'], d['st_chars']], [d['hk_variant_phrases'], d['hk_variants']]]),
            'hans': (None, [[d['ts_phrases'], d['ts_chars']]]),
        }
        self.st_only = set((DATA / 'st_only.txt').read_text(encoding='utf-8').split())
        self.ts_only = set((DATA / 'ts_only.txt').read_text(encoding='utf-8').split())

    @staticmethod
    def _apply(dicts, s):
        out, i = [], 0
        while i < len(s):
            hit = next((m for m in (d.match(s, i) for d in dicts) if m), None)
            if hit:
                out.append(hit[1]); i += hit[0]
            else:
                out.append(s[i]); i += 1
        return ''.join(out)

    def stage(self, text, target):
        seg, stages = self.pipes[target]
        s = self._apply([self.norm], text)
        segs = []
        if seg is None:
            segs = [s]
        else:
            i, pend = 0, ''
            while i < len(s):
                m = seg.match(s, i)
                if m:
                    if pend:
                        segs.append(pend); pend = ''
                    segs.append(s[i:i + m[0]]); i += m[0]
                else:
                    pend += s[i]; i += 1
            if pend:
                segs.append(pend)
        out = []
        for g in segs:
            for st in stages:
                g = self._apply(st, g)
            out.append(g)
        return ''.join(out)

    @staticmethod
    def chinese(text):
        cps = [ord(c) for c in text]
        han = any(0x3400 <= c <= 0x4DBF or 0x4E00 <= c <= 0x9FFF or 0xF900 <= c <= 0xFAFF or 0x20000 <= c <= 0x3134F
                  for c in cps)
        kana = any(0x3040 <= c <= 0x30FF or 0x31F0 <= c <= 0x31FF or 0xFF66 <= c <= 0xFF9F or 0xAC00 <= c <= 0xD7AF
                   or 0x1100 <= c <= 0x11FF or 0x3130 <= c <= 0x318F for c in cps)
        return han and not kana

    def _clause(self, s, t):
        trad = any(c in self.ts_only for c in s)
        if t == 'hans':
            return self.stage(s, 'hans') if trad else s
        return self.stage(self.stage(s, 'hans') if trad else s, t)

    def _clauses(self, text, f):
        out, cl = [], ''
        for ch in text:
            if ch in SEPARATORS:
                if cl:
                    out.append(f(cl)); cl = ''
                out.append(ch)
            else:
                cl += ch
        if cl:
            out.append(f(cl))
        return ''.join(out)

    def full(self, text, t):
        return self._clauses(text, lambda s: self._clause(s, t)) if self.chinese(text) else text

    def guarded(self, text, t):
        if not self.chinese(text):
            return text
        wrong = self.ts_only if t == 'hans' else self.st_only
        return self._clauses(text, lambda s: self._clause(s, t) if any(c in wrong for c in s) else s)


def lev(a, b):
    p = list(range(len(b) + 1))
    for i, x in enumerate(a, 1):
        q = [i]
        for j, y in enumerate(b, 1):
            q.append(min(p[j] + 1, q[j - 1] + 1, p[j - 1] + (x != y)))
        p = q
    return p[-1]


def read_env():
    env = {}
    path = ROOT / '.env'
    if path.exists():
        for line in path.read_text(encoding='utf-8').splitlines():
            if '=' in line and not line.lstrip().startswith('#'):
                k, v = line.split('=', 1)
                k = k.strip().removeprefix('export ').strip()
                env[k] = v.strip().strip('"').strip("'")
    return env


def polish(base, key, model, system, user):
    body = json.dumps({'model': model, 'messages': [{'role': 'system', 'content': system},
                                                    {'role': 'user', 'content': user}],
                       'enable_thinking': False, 'temperature': 0}).encode('utf-8')
    req = urllib.request.Request(base.rstrip('/') + '/chat/completions', data=body, method='POST',
                                 headers={'Authorization': f'Bearer {key}', 'Content-Type': 'application/json'})
    for attempt in range(3):
        try:
            with urllib.request.urlopen(req, timeout=30) as r:
                return json.loads(r.read())['choices'][0]['message']['content'].strip()
        except urllib.error.HTTPError as e:  # status only, never the request (it carries the key)
            if attempt == 2:
                raise SystemExit(f'polish failed: HTTP {e.code}')
        except (urllib.error.URLError, TimeoutError):
            if attempt == 2:
                raise SystemExit('polish failed: network')
        time.sleep(2 * (attempt + 1))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--model', default='qwen-flash')
    ap.add_argument('--no-line', action='store_true', help='baseline without the Taiwan prompt line')
    ap.add_argument('--limit', type=int, default=0)
    ap.add_argument('--out', help='write per-sentence results (JSON) here')
    args = ap.parse_args()

    conv = Converter()
    pipeline = json.loads((FIX / 'pipeline.json').read_text(encoding='utf-8'))['cases']
    bad = [c for c in pipeline if (conv.full if c['mode'] == 'full' else conv.guarded)(c['input'], c['target'])
           != c['expected']]
    if bad:
        sys.exit(f'converter port disagrees with pipeline.json on {len(bad)} cases')

    env = read_env()
    key = env.get('BAILIAN_API_KEY', '')
    base = env.get('BAILIAN_API_BASE') or 'https://dashscope.aliyuncs.com/compatible-mode/v1'
    if not key:
        sys.exit('BAILIAN_API_KEY missing in .env')
    line = json.loads((FIX / 'prompt_lines.json').read_text(encoding='utf-8'))['lines']['tw']
    intent = json.loads((ROOT / 'mobile/lib/l10n/app_zh_Hant.arb').read_text(encoding='utf-8'))['profileDictationIntent']
    system = f'{intent}\n{line}\nReturn only the final text.' if not args.no_line else f'{intent}\nReturn only the final text.'

    results, totals = [], {}
    for fixture in ['tw_cases.json', 'held_out.json']:
        cases = json.loads((FIX / fixture).read_text(encoding='utf-8'))['cases']
        if args.limit:
            cases = cases[:args.limit]
        t = totals.setdefault(fixture, dict(n=0, chars=0, terms=0, converted=[0, 0], polished=[0, 0],
                                            guarded=[0, 0], changed=0))
        for c in cases:
            gold = c['zh_tw']
            converted = conv.full(c['zh_hans'], 'tw')
            polished = polish(base, key, args.model, system, converted)
            guarded = conv.guarded(polished, 'tw')
            row = {'id': c['id'], 'gold': gold, 'converted': converted, 'polished': polished, 'guarded': guarded}
            t['n'] += 1; t['chars'] += len(gold); t['terms'] += len(c['terms'])
            t['changed'] += guarded != polished
            for name, text in [('converted', converted), ('polished', polished), ('guarded', guarded)]:
                for a in c['accept']:
                    text = text.replace(a['alt'], a['gold'])
                missing = [w for w in c['terms'] if w not in text]
                t[name][0] += lev(text.rstrip('。'), gold.rstrip('。')); t[name][1] += len(missing)
                row[f'{name}_missing'] = missing
            results.append(row)
            print(f"{c['id']}: {guarded}" + ('' if guarded == polished else f'   (guarded from: {polished})'))
    print(f"\nmodel {args.model}, Taiwan line {'off' if args.no_line else 'on'}")
    print('| set | sentences | converted CER / terms | polished CER / terms | polished+guarded CER / terms | guarded changed |')
    print('|---|---|---|---|---|---|')
    for f, t in totals.items():
        cell = lambda k: f"{t[k][0] / t['chars']:.1%} / {t[k][1]}/{t['terms']}"
        print(f"| {f} | {t['n']} | {cell('converted')} | {cell('polished')} | {cell('guarded')} | {t['changed']} |")
    if args.out:
        pathlib.Path(args.out).write_text(json.dumps({'totals': totals, 'results': results}, ensure_ascii=False,
                                                     indent=1), encoding='utf-8')


if __name__ == '__main__':
    main()
