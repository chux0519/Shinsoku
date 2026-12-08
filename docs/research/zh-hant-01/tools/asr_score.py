import json, re, sys, opencc
cases = {c['id']: c for c in json.load(open('cases.json'))['cases']}
def load(p):
    d = {}
    for line in open(p, encoding='utf-8'):
        loc, f, *t = line.rstrip('\n').split(' ', 2); d[f.replace('.aiff', '')] = (t[0] if t else '')
    return d
tw, cn = load('swift/tr_tw.txt'), load('swift/tr_cn.txt')
t2s, s2twp, s2tw = opencc.OpenCC('t2s'), opencc.OpenCC('s2twp'), opencc.OpenCC('s2tw')
safe = opencc.OpenCC('/tmp/zh-hant-z1/cfg/tw_safe_tai.json')
strip = lambda s: re.sub(r'[\s，。、？！,.?!：:；;]', '', s)
def lev(a, b):
    p = list(range(len(b)+1))
    for i, x in enumerate(a, 1):
        q = [i]
        for j, y in enumerate(b, 1): q.append(min(p[j]+1, q[j-1]+1, p[j-1]+(x != y)))
        p = q
    return p[-1]
def norm(o, c):
    for a in c['accept']: o = o.replace(a['alt'], a['gold'])
    return o
P = {
 'zh-TW raw': lambda i: tw[i],
 'zh-TW -> t2s -> s2twp': lambda i: s2twp.convert(t2s.convert(tw[i])),
 'zh-TW -> s2twp': lambda i: s2twp.convert(tw[i]),
 'zh-CN raw (Simplified)': lambda i: cn[i],
 'zh-CN -> s2tw': lambda i: s2tw.convert(cn[i]),
 'zh-CN -> s2twp': lambda i: s2twp.convert(cn[i]),
 'zh-CN -> tw_safe_tai': lambda i: safe.convert(cn[i]),
 'zh-TW -> t2s -> tw_safe_tai': lambda i: safe.convert(t2s.convert(tw[i])),
}
N = sum(len(strip(c['zh_tw'])) for c in cases.values()); T = sum(len(c['terms']) for c in cases.values())
# recognition-only CER: compare in Simplified space (script-neutral)
rec = {k: sum(lev(strip(t2s.convert(d[i])), strip(t2s.convert(cases[i]['zh_tw']))) for i in cases) for k, d in [('zh-TW', tw), ('zh-CN', cn)]}
print(f"recognition CER in Simplified space (script-neutral): zh-TW {rec['zh-TW']}/{N} = {rec['zh-TW']/N:.1%}, zh-CN {rec['zh-CN']}/{N} = {rec['zh-CN']/N:.1%}")
print("| pipeline | CER vs Taiwan gold | term errors |"); print("|---|---|---|")
for k, f in P.items():
    ce = te = 0
    for i, c in cases.items():
        o = norm(f(i), c); ce += lev(strip(o), strip(c['zh_tw'])); te += sum(t not in o for t in c['terms'])
    print(f"| {k} | {ce}/{N} = {ce/N:.1%} | {te}/{T} |")
