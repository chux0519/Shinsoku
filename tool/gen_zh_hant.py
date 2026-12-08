#!/usr/bin/env python3
"""Generate the Chinese script conversion data and its shared fixtures (zh-hant-01 Z2).

Run with a Python that has the pinned OpenCC package (its dictionaries are the source):
    python3 -m venv /tmp/opencc-venv && /tmp/opencc-venv/bin/pip install opencc==1.4.2
    /tmp/opencc-venv/bin/python tool/gen_zh_hant.py           # write data + fixtures
    /tmp/opencc-venv/bin/python tool/gen_zh_hant.py --check   # fail if anything would change

Writes
  mobile/assets/zh_hant/*.tsv   "key<TAB>value" (first OpenCC candidate), sorted by key UTF-8 bytes; one file per
                                dictionary. Read by Dart (app, maps) and Swift (keyboard, memory-mapped binary search).
  mobile/assets/zh_hant/*_only.txt  one character per line: Simplified-only / Traditional-only characters (guard).
  mobile/assets/zh_hant/LICENSE, NOTICE  OpenCC is Apache-2.0; the data is derived from it.
  mobile/test/fixtures/zh_hant/parity.json    stage output of OpenCC itself (configs below) on fixture sentences and
                                              seeded random text: both ports must match byte for byte.
  mobile/test/fixtures/zh_hant/pipeline.json  full / guarded conversion incl. the Chinese gate, from the reference
                                              implementation below (`full`, `guarded`): both ports must match.

Variants (see docs/research/zh-hant-01/traditional-chinese.md):
  tw = OpenCC s2twp minus DENY_TW (TWPhrases entries that rewrite words Taiwan really uses) + 臺→台 (plan: 台);
  hk = OpenCC s2hk unchanged;  hans = OpenCC t2s without TSCharactersExt (it may output characters without glyphs).
Never tune these lists on mobile/test/fixtures/zh_hant/held_out.json.
"""
import argparse, importlib.metadata, json, os, pathlib, random, re, subprocess, sys, tempfile

OPENCC_VERSION = '1.4.2'
ROOT = pathlib.Path(__file__).resolve().parent.parent
ASSETS = ROOT / 'mobile/assets/zh_hant'
FIXTURES = ROOT / 'mobile/test/fixtures/zh_hant'

# TWPhrases entries dropped (research zh-hant-01 §2). Rule-based: several candidates, the key itself is a Taiwan
# candidate but not the first. Manual: found on tw_cases.json (never on held_out.json).
DENY_TW_MANUAL = {'腳本', '連接', '點擊', '文件', '審覈', '菜單', '社區', '對象', '循環'}

# Files: name -> (OpenCC dictionaries merged in order; on a duplicate key the first wins).
FILES = {
    'norm': ['CJK_Compatibility_Ideographs'],
    'st_phrases': ['STPhrases', 'STPhrases_GeneratedFromRegionalPhrases'],
    'st_chars': ['STCharacters'],
    'tw_phrases': ['TWPhrases'],            # minus the deny list
    'tw_variant_phrases': ['TWVariantsPhrases'],
    'tw_variants': ['TWVariants'],
    'tw_tai': [],                           # 臺→台
    'hk_variant_phrases': ['HKVariantsPhrases'],
    'hk_variants': ['HKVariants'],
    'ts_phrases': ['TSPhrases'],
    'ts_chars': ['TSCharacters'],
}
# Pipelines, mirrored in Dart (zh_script_converter.dart) and Swift (ZhScriptConverter.swift):
# normalise with `norm`, segment by longest match on `segment` (none: one segment), then per segment each stage is
# an ordered dictionary list; the first dictionary with any prefix match wins (its longest match), else the
# character is copied.
PIPELINES = {
    'tw': {'segment': 'st_phrases', 'stages': [['st_phrases', 'st_chars'],
                                               ['tw_phrases', 'tw_variant_phrases', 'tw_variants'], ['tw_tai']]},
    'hk': {'segment': 'st_phrases', 'stages': [['st_phrases', 'st_chars'], ['hk_variant_phrases', 'hk_variants']]},
    'hans': {'segment': None, 'stages': [['ts_phrases', 'ts_chars']]},
}
CLAUSE_SEPARATORS = '，。！？；：、,.!?;:\n'


def opencc_paths():
    import opencc
    version = importlib.metadata.version('OpenCC')
    if version != OPENCC_VERSION:
        sys.exit(f'need opencc=={OPENCC_VERSION}, found {version}')
    clib = pathlib.Path(opencc.__file__).parent / 'clib'
    return clib / 'bin/opencc_dict', clib / 'share/opencc'


def dump(tool, share, name, tmp):
    out = pathlib.Path(tmp) / f'{name}.txt'
    subprocess.run([str(tool), '-i', str(share / f'{name}.ocd2'), '-o', str(out), '-f', 'ocd2', '-t', 'text'],
                   check=True, capture_output=True)
    rows = []
    for line in out.read_text(encoding='utf-8').splitlines():
        if line:
            key, values = line.split('\t')
            rows.append((key, values.split(' ')))
    return rows


def deny_tw(rows):
    return {k for k, c in rows if k in DENY_TW_MANUAL or (len(c) > 1 and k in c and c[0] != k)}


def tsv(entries):
    items = sorted(entries.items(), key=lambda kv: kv[0].encode('utf-8'))
    return ''.join(f'{k}\t{v}\n' for k, v in items)


def build(tool, share, tmp):
    raw = {n: dump(tool, share, n, tmp) for names in FILES.values() for n in names}
    denied = deny_tw(raw['TWPhrases'])
    files = {}
    for name, sources in FILES.items():
        entries = {}
        for src in sources:
            for k, c in raw[src]:
                if name == 'tw_phrases' and k in denied:
                    continue
                entries.setdefault(k, c[0])
        if name == 'tw_tai':
            entries = {'臺': '台'}
        files[f'{name}.tsv'] = tsv(entries)
    st_only = sorted({k for k, c in raw['STCharacters'] if k not in c})
    ts_only = sorted({k for k, c in raw['TSCharacters'] if k not in c})
    files['st_only.txt'] = ''.join(f'{ch}\n' for ch in st_only)
    files['ts_only.txt'] = ''.join(f'{ch}\n' for ch in ts_only)
    return files, raw, denied


def opencc_configs(share, tmp, raw, denied):
    """OpenCC configs equal to PIPELINES, used only to produce the parity fixture."""
    d = pathlib.Path(tmp) / 'cfg'
    d.mkdir()
    for f in share.glob('*.ocd2'):
        (d / f.name).symlink_to(f)
    (d / 'TWPhrasesSafe.txt').write_text(
        ''.join(f'{k}\t{" ".join(c)}\n' for k, c in raw['TWPhrases'] if k not in denied), encoding='utf-8')
    (d / 'TaiPolicy.txt').write_text('臺\t台\n', encoding='utf-8')
    ocd = lambda n: {'type': 'ocd2', 'file': f'{n}.ocd2'}
    norm = [{'dict': ocd('CJK_Compatibility_Ideographs')}]
    st = {'type': 'group', 'match_policy': 'union', 'dicts': [ocd('STPhrases'),
                                                              ocd('STPhrases_GeneratedFromRegionalPhrases')]}
    st_stage = {'dict': {'type': 'group', 'match_policy': 'short_circuit', 'dicts': [st, ocd('STCharacters')]}}
    group = lambda *ds: {'dict': {'type': 'group', 'match_policy': 'short_circuit', 'dicts': list(ds)}}
    cfgs = {
        'tw': {'normalization': norm, 'segmentation': {'type': 'mmseg', 'dict': st}, 'conversion_chain': [
            st_stage, group({'type': 'text', 'file': 'TWPhrasesSafe.txt'}, ocd('TWVariantsPhrases'),
                            ocd('TWVariants')), {'dict': {'type': 'text', 'file': 'TaiPolicy.txt'}}]},
        'hk': {'normalization': norm, 'segmentation': {'type': 'mmseg', 'dict': st}, 'conversion_chain': [
            st_stage, group(ocd('HKVariantsPhrases'), ocd('HKVariants'))]},
        'hans': {'normalization': norm, 'conversion_chain': [group(ocd('TSPhrases'), ocd('TSCharacters'))]},
    }
    import opencc
    out = {}
    for name, cfg in cfgs.items():
        path = d / f'{name}.json'
        path.write_text(json.dumps({'name': name, **cfg}, ensure_ascii=False), encoding='utf-8')
        out[name] = opencc.OpenCC(str(path))
    return out


# ---- reference pipeline (mirrored by both ports) --------------------------------------------------------------
def is_han(cp):
    return (0x3400 <= cp <= 0x4DBF or 0x4E00 <= cp <= 0x9FFF or 0xF900 <= cp <= 0xFAFF
            or 0x20000 <= cp <= 0x3134F)


def is_kana_or_hangul(cp):
    return (0x3040 <= cp <= 0x30FF or 0x31F0 <= cp <= 0x31FF or 0xFF66 <= cp <= 0xFF9F
            or 0xAC00 <= cp <= 0xD7AF or 0x1100 <= cp <= 0x11FF or 0x3130 <= cp <= 0x318F)


def is_chinese(text):
    """Chinese gate: at least one Han character and no kana or hangul (Japanese / Korean stay untouched)."""
    cps = [ord(c) for c in text]
    return any(is_han(c) for c in cps) and not any(is_kana_or_hangul(c) for c in cps)


class Reference:
    def __init__(self, conv, st_only, ts_only):
        self.conv, self.st_only, self.ts_only = conv, set(st_only), set(ts_only)

    def _clause(self, s, target):
        """One clause, no gate. tw/hk: Traditional-only characters present (e.g. on-device zh-TW output) → hans
        first. hans: only when Traditional-only characters are present."""
        has_trad = any(c in self.ts_only for c in s)
        if target == 'hans':
            return self.conv['hans'].convert(s) if has_trad else s
        return self.conv[target].convert(self.conv['hans'].convert(s) if has_trad else s)

    def _clauses(self, text, keep):
        """Applies `keep(clause)` → converted or not, clause by clause; separators are copied. Clause-local, so
        full(a + sep + b) == full(a + sep) + full(b) once the gate passes (the live preview relies on it, L1/Z1)."""
        out, clause = [], []
        def flush():
            if clause:
                out.append(keep(''.join(clause))); clause.clear()
        for ch in text:
            if ch in CLAUSE_SEPARATORS:
                flush(); out.append(ch)
            else:
                clause.append(ch)
        flush()
        return ''.join(out)

    def full(self, text, target):
        """Full conversion of recognizer text: Chinese gate on the whole text, then clause by clause."""
        if not is_chinese(text):
            return text
        return self._clauses(text, lambda s: self._clause(s, target))

    def guarded(self, text, target):
        """After polish: convert only clauses that still contain a character of the wrong script; others are kept
        exactly (the model's Taiwan wording survives). Idempotent on correct text."""
        if not is_chinese(text):
            return text
        wrong = self.ts_only if target == 'hans' else self.st_only
        return self._clauses(text, lambda s: self._clause(s, target) if any(c in wrong for c in s) else s)


class LiveMapper:
    """Live preview (Z1): finished clauses of the committed text are converted once and only appended to (L1); the
    open clause and the provider's pending words are shown converted as pending. Mirrored in Dart (`ZhLiveMapper`)
    and Swift (`ZhLiveMapper`)."""

    def __init__(self, ref, target):
        self.ref, self.target, self.raw_head, self.shown_head = ref, target, '', ''

    def map(self, committed, pending):
        k = max((i for i, ch in enumerate(committed) if ch in CLAUSE_SEPARATORS), default=-1)
        head, tail = committed[:k + 1], committed[k + 1:]
        if head != self.raw_head:
            if head.startswith(self.raw_head):
                self.shown_head += self.ref.full(head[len(self.raw_head):], self.target)
            else:  # not an extension (a new recording): start over
                self.shown_head = self.ref.full(head, self.target)
            self.raw_head = head
        return self.shown_head, self.ref.full(tail + pending, self.target)


def live_cases(ref, texts):
    rng = random.Random(1117)
    cases = []
    extra = ['我用 iPhone 录了一段视频，后来发给你。会議の資料を送ります。', '理發 ，順便把頭發染一下，好吗？',
             '头发', '后来，我们去吃面。然后呢', '你好\n后来的事\n面条']
    for i, text in enumerate(texts[:60] + extra):
        target = ['tw', 'hk', 'hans'][i % 3] if i % 5 == 0 else 'tw'
        cuts = sorted(rng.sample(range(1, len(text)), min(len(text) - 1, rng.randint(1, 6)))) if len(text) > 1 else []
        chunks = [text[a:b] for a, b in zip([0] + cuts, cuts + [len(text)])]
        m = LiveMapper(ref, target)
        committed, steps = '', []
        for ch in chunks:
            for pend in ([ch[:len(ch) // 2]] if len(ch) > 1 else []) + ['']:
                if pend == '':
                    committed += ch
                c, p = m.map(committed, pend)
                steps.append({'committed': committed, 'pending': pend, 'shown_committed': c, 'shown_pending': p})
        c, p = m.map(committed, '')
        cases.append({'target': target, 'steps': steps, 'final': c + p})
    return cases


# zh-hant-01 Z5 tier-B scene: what the fake recognizer "hears" (keyboard `KeyboardSceneFake.zhEvents`, app streaming
# fixture `bailian_zh_scene.json`), as provider events in order: ('partial', words) = the open sentence,
# ('final', words) = a finished sentence appended to the committed text.
SCENE_EVENTS = [('partial', '这个软件'), ('partial', '这个软件可以剪'), ('final', '这个软件可以剪视频。'),
                ('partial', '我昨天去剪了头发，感觉'), ('final', '我昨天去剪了头发，感觉很好。')]


def scene_case(ref):
    raw = ''.join(w for k, w in SCENE_EVENTS if k == 'final')
    out = {'events': [{'kind': k, 'words': w} for k, w in SCENE_EVENTS], 'spoken': raw, 'targets': {}}
    for target in ['tw', 'hk']:
        m, committed, steps = LiveMapper(ref, target), '', []
        for kind, words in SCENE_EVENTS:
            pending = words if kind == 'partial' else ''
            if kind == 'final':
                committed += words
            c, p = m.map(committed, pending)
            steps.append({'shown_committed': c, 'shown_pending': p})
        c, p = m.map(committed, '')
        assert c + p == ref.full(raw, target), target
        out['targets'][target] = {'steps': steps, 'final': c + p}
    return out


def fixture_texts():
    texts = []
    for name in ['tw_cases.json', 'held_out.json']:
        for c in json.loads((FIXTURES / name).read_text(encoding='utf-8'))['cases']:
            texts += [c['zh_hans'], c['zh_tw']]
    return texts


def random_texts(files):
    rng = random.Random(117)
    keys = [l.split('\t')[0] for l in files['st_phrases.tsv'].splitlines()]
    tkeys = [l.split('\t')[0] for l in files['ts_phrases.tsv'].splitlines()]
    chars = [l.split('\t')[0] for l in files['st_chars.tsv'].splitlines() + files['ts_chars.tsv'].splitlines()]
    filler = list('的了是在我你他們们这這那，。') * 20
    out = []
    for _ in range(400):
        pool = rng.choice([keys, tkeys, chars + filler])
        out.append(''.join(rng.choice(pool if rng.random() < .6 else filler + chars) for _ in range(rng.randint(2, 10))))
    return out


GATE_AND_EDGE = [
    '', 'Hello, world.', 'Meeting at 10:30, room 3.', '会議の資料を送ります。', '这是日文：会議の資料。',
    '회의 자료를 보내 드립니다.', '我用 iPhone 录了一段 4K 视频。', '𠀀𠀁 rare', '后来\n头发\n面条',
    '這個軟體的界面很简洁，我把视频上傳到網站了。', '我們週末去台北看展覽。', '理發 ，順便把頭發染一下',
]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--check', action='store_true', help='fail if any generated file differs')
    args = ap.parse_args()
    tool, share = opencc_paths()
    with tempfile.TemporaryDirectory() as tmp:
        files, raw, denied = build(tool, share, tmp)
        conv = opencc_configs(share, tmp, raw, denied)
        ref = Reference(conv, files['st_only.txt'].split(), files['ts_only.txt'].split())
        texts = fixture_texts()
        rand = random_texts(files)
        parity = {'description': f'Stage output of OpenCC {OPENCC_VERSION} itself with the configs of '
                                 'tool/gen_zh_hant.py (tw, hk, hans). Dart and Swift ports must match byte for byte. '
                                 'Generated; do not edit.',
                  'cases': [{'variant': v, 'input': t, 'expected': conv[v].convert(t)}
                            for v in ['tw', 'hk', 'hans'] for t in texts + rand]}
        pipeline = {'description': 'Full and guarded conversion (Chinese gate on the whole text, then clause by clause: '
                                   'hans-first for Traditional input; guarded = only clauses with wrong-script characters) from the reference in tool/gen_zh_hant.py. Generated; do not edit.',
                    'clause_separators': CLAUSE_SEPARATORS,
                    'cases': [{'target': v, 'mode': m, 'input': t,
                               'expected': (ref.full if m == 'full' else ref.guarded)(t, v)}
                              for v in ['tw', 'hk', 'hans'] for m in ['full', 'guarded']
                              for t in GATE_AND_EDGE + texts]}
        lic = (ROOT / 'tool/opencc_LICENSE').read_text(encoding='utf-8')
        files['LICENSE'] = lic
        files['NOTICE'] = (f'Chinese conversion data in this folder is derived from OpenCC {OPENCC_VERSION} '
                           '(https://github.com/BYVoid/OpenCC), Copyright BYVoid and contributors, licensed under '
                           'the Apache License 2.0 (LICENSE). Changes: first candidate only, a Taiwan phrase deny '
                           'list and 臺→台, see tool/gen_zh_hant.py.\n')
        outputs = {ASSETS / n: body for n, body in files.items()}
        outputs[FIXTURES / 'parity.json'] = json.dumps(parity, ensure_ascii=False, indent=0) + '\n'
        outputs[FIXTURES / 'pipeline.json'] = json.dumps(pipeline, ensure_ascii=False, indent=0) + '\n'
        live = {'description': 'Live preview (state invariant Z1): provider states (committed, pending) in order and '
                               'the converted preview (shown_committed, shown_pending) from the reference LiveMapper in '
                               'tool/gen_zh_hant.py; `final` = shown committed + pending after map(all committed, \'\'): the text '
                               'a recording delivers (app and keyboard alike). Generated; do not edit.',
                'cases': live_cases(ref, texts)}
        outputs[FIXTURES / 'live.json'] = json.dumps(live, ensure_ascii=False, indent=0) + '\n'
        scene = {'description': 'Tier-B scene (zh-hant-01 Z5, KeyboardSceneTests/ChineseOutputSceneTests): the fake '
                                 'recognizer\'s events (keyboard KeyboardSceneFake, app streaming fixture '
                                 'bailian_zh_scene) and the converted live preview / delivered text per target, from '
                                 'the reference LiveMapper. Generated; do not edit.',
                  **scene_case(ref)}
        outputs[FIXTURES / 'scene.json'] = json.dumps(scene, ensure_ascii=False, indent=1) + '\n'
        changed = [p for p, body in outputs.items() if not p.exists() or p.read_text(encoding='utf-8') != body]
        if args.check:
            for p in changed:
                print('would change:', p.relative_to(ROOT))
            sys.exit(1 if changed else 0)
        ASSETS.mkdir(parents=True, exist_ok=True)
        for p, body in outputs.items():
            p.write_text(body, encoding='utf-8')
        print(f'denied {len(denied)} TWPhrases entries; {len(parity["cases"])} parity, '
              f'{len(pipeline["cases"])} pipeline cases; changed {len(changed)} files')


if __name__ == '__main__':
    main()
