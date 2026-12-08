# Builds the research "tw_safe" data from a pip `opencc` 1.4.2 install (dicts dumped to text with opencc_dict):
#   1. OpenCC config files cfg/{tw_safe,tw_safe_tai,s2twp_tai}.json (for score.py / asr_score.py), and
#   2. first-candidate TSV files port/*.tsv (sort with LC_ALL=C for Mapped.swift), the proposed shared format.
# Paths assume the scratch layout used in the research (/tmp/zh-hant-z1: txt/ = dumped dicts, venv/ = opencc).
import json
DENY_MANUAL = {'腳本', '連接', '點擊', '文件', '審覈', '菜單', '社區', '對象', '循環'}
keep = []
for line in open('txt/TWPhrases.txt', encoding='utf-8'):
    k, v = line.rstrip('\n').split('\t'); c = v.split(' ')
    # drop: manual list, and multi-candidate entries whose key is itself a Taiwan candidate but not the first one
    if k in DENY_MANUAL or (len(c) > 1 and k in c and c[0] != k): continue
    keep.append(line)
open('cfg/TWPhrasesSafe.txt', 'w', encoding='utf-8').writelines(keep)
open('cfg/TaiPolicy.txt', 'w', encoding='utf-8').write('臺\t台\n')
base = json.load(open('venv/lib/python3.14/site-packages/opencc/clib/share/opencc/s2twp.json'))
def cfg(name, tw, tai):
    c = {"name": name, "normalization": base['normalization'], "segmentation": base['segmentation'],
         "conversion_chain": [base['conversion_chain'][0], {"dict": {"type": "group", "match_policy": "short_circuit", "dicts": [
             {"type": "text", "file": tw} if tw.endswith('.txt') else {"type": "ocd2", "file": tw},
             {"type": "ocd2", "file": "TWVariantsPhrases.ocd2"}, {"type": "ocd2", "file": "TWVariants.ocd2"}]}}]}
    if tai: c['conversion_chain'].append({"dict": {"type": "text", "file": "TaiPolicy.txt"}})
    json.dump(c, open(f'cfg/{name}.json', 'w'), ensure_ascii=False, indent=1)
cfg('s2twp_tai', 'TWPhrases.ocd2', True); cfg('tw_safe', 'TWPhrasesSafe.txt', False); cfg('tw_safe_tai', 'TWPhrasesSafe.txt', True)
def first(src, dst):
    open(dst, 'w', encoding='utf-8').writelines(
        f"{l.split(chr(9))[0]}\t{l.rstrip(chr(10)).split(chr(9))[1].split(' ')[0]}\n" for l in open(src, encoding='utf-8'))
first('txt/CJK_Compatibility_Ideographs.txt', 'port/norm.tsv'); first('txt/STCharacters.txt', 'port/st_chars.tsv')
first('cfg/TWPhrasesSafe.txt', 'port/tw_phrases.tsv'); first('txt/TWVariantsPhrases.txt', 'port/twv_phrases.tsv')
first('txt/TWVariants.txt', 'port/tw_chars.tsv'); open('port/tai.tsv', 'w', encoding='utf-8').write('臺\t台\n')
seen = {}
for f in ['txt/STPhrases.txt', 'txt/STPhrases_GeneratedFromRegionalPhrases.txt']:
    for l in open(f, encoding='utf-8'):
        k, v = l.rstrip('\n').split('\t'); seen.setdefault(k, v.split(' ')[0])
open('port/st_phrases.tsv', 'w', encoding='utf-8').writelines(f"{k}\t{v}\n" for k, v in seen.items())
