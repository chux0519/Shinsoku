import json, sys, time, opencc # usage: score.py cases.json icu.json outputs.json fails.json (cases.json = mobile/test/fixtures/zh_hant/tw_cases.json)
cases = json.load(open(sys.argv[1]))['cases']
icu = {r['id']: r for r in json.load(open(sys.argv[2]))}
CFG = ['s2t', 's2tw', 's2twp', 's2hk', '/tmp/zh-hant-z1/cfg/s2twp_tai.json', '/tmp/zh-hant-z1/cfg/tw_safe.json', '/tmp/zh-hant-z1/cfg/tw_safe_tai.json']
conv = {c: opencc.OpenCC(c) for c in CFG}
def lev(a, b):
    p = list(range(len(b)+1))
    for i, x in enumerate(a, 1):
        q = [i]
        for j, y in enumerate(b, 1): q.append(min(p[j]+1, q[j-1]+1, p[j-1]+(x != y)))
        p = q
    return p[-1]
def norm(out, c):
    for a in c['accept']: out = out.replace(a['alt'], a['gold'])
    return out
methods = ['icu'] + CFG
res = {m: dict(char=0, term=0, exact=0, idem=0, fails=[]) for m in methods}
cat_res = {}
rows = []
for c in cases:
    outs = {'icu': icu[c['id']]['icu']}
    gold_again = {'icu': icu[c['id']]['icu_on_gold']}
    for m in CFG:
        outs[m] = conv[m].convert(c['zh_hans']); gold_again[m] = conv[m].convert(c['zh_tw'])
    rows.append({'id': c['id'], **outs})
    for m in methods:
        n = norm(outs[m], c); ce = lev(n, c['zh_tw']); te = [t for t in c['terms'] if t not in n]
        r = res[m]; r['char'] += ce; r['term'] += len(te); r['exact'] += n == c['zh_tw']
        r['idem'] += gold_again[m] == c['zh_tw']
        cr = cat_res.setdefault((m, c['category']), [0, 0, 0]); cr[0] += ce; cr[1] += len(te); cr[2] += 1
        if te or ce: r['fails'].append((c['id'], outs[m], te))
nchar = sum(len(c['zh_tw']) for c in cases); nterm = sum(len(c['terms']) for c in cases)
print(f"cases={len(cases)} gold_chars={nchar} terms={nterm}")
print("| method | char errors (CER) | term errors | sentences exact | unchanged on gold (idempotent) |")
print("|---|---|---|---|---|")
for m in methods:
    r = res[m]
    print(f"| {m} | {r['char']} ({r['char']/nchar:.1%}) | {r['term']}/{nterm} ({r['term']/nterm:.0%}) | {r['exact']}/{len(cases)} | {r['idem']}/{len(cases)} |")
print()
for cat in ['daily', 'tech', 'email']:
    print(cat, ' '.join(f"{m}:{cat_res[(m,cat)][0]}c/{cat_res[(m,cat)][1]}t" for m in methods))
json.dump(rows, open(sys.argv[3], 'w'), ensure_ascii=False, indent=1)
json.dump({m: res[m]['fails'] for m in methods}, open(sys.argv[4], 'w'), ensure_ascii=False, indent=1)
# timing
txt = ''.join(c['zh_hans'] for c in cases)
for m in CFG:
    t0 = time.perf_counter(); o = opencc.OpenCC(m); t1 = time.perf_counter()
    for _ in range(20): o.convert(txt)
    t2 = time.perf_counter()
    print(f"{m}: load {1000*(t1-t0):.1f} ms, convert {len(txt)} chars {1000*(t2-t1)/20:.2f} ms")
