#!/usr/bin/env python3
"""옛 회화 150편을 절벽구간으로 분류(소수언어 계획 12-02: 거의 다 L3 로, L1·L2 에는 쓸 만한 편만).
  <venv>/bin/python tools/freq/cliff_classify_hu.py [모집단=3000]   → data/review/cliff_classify_hu.csv
남길 기준(베트남어와 같음): 그 레벨까지 낱말을 90% 이상 알고, 레벨 밖 낱말이 4종 이하. L2 는 L2 구간 낱말을 3종 이상 써야 한다. 나머지는 L3.
낱말 나누기는 빈도표와 같은 도구. 편 파일은 건드리지 않는다(앱 화면·서버 원고 그대로)."""
import csv, glob, json, os, re, sys
H = os.path.dirname(os.path.abspath(__file__)); R = os.path.dirname(os.path.dirname(H)); sys.path.insert(0, H)
from hu_morph_cliff import split2, WORD  # noqa: E402
POP = int(sys.argv[1]) if len(sys.argv) > 1 else 3000
rows = list(csv.DictReader(open(f'{R}/data/freq/hu_morph_freq.csv', encoding='utf-8')))
WORDS = [r['word'] for r in rows]; F = [int(r['freq']) for r in rows][:POP]; rank = {w: i + 1 for i, w in enumerate(WORDS)}
KEEP = set(json.load(open(f'{R}/data/freq/hu_morph_info.json', encoding='utf-8'))['keep'])


def ends(f, start, targets):
    base, acc, out, ti = sum(f[start:]), 0, [], 0
    for i in range(start, len(f)):
        acc += f[i]
        while ti < len(targets) and acc / base * 100 >= targets[ti]:
            out.append(i); ti += 1
    return out


A, B = ends(F, 0, [55, 60]); (E1,) = ends(F, B, [55]); E2, E3 = ends(F, E1, [30, 60])
DOM = {'travel': '여행', 'survival': '여행', 'life': '생활', 'love': '연애', 'friends': '친구·문화', 'culture': '친구·문화', 'work': '일·공부', 'study': '일·공부'}


def toks(s):
    out = []
    for i, w in enumerate(WORD.findall(re.sub(r'\{[^}]*\}', ' ', s))):
        if i > 0 and w[0].isupper(): continue
        t = [x for x in split2(w.lower()) if x and (x[:2] not in ('V:', 'N:') or x in KEEP)]
        out += t or ['?' + w.lower()]
    return out


out = []
for p in sorted(glob.glob(f'{R}/assets/data/dialogues/R[0-4]/*/*.json')):
    d = json.load(open(p, encoding='utf-8')); tk = [x for t in d['turns'] for x in toks(t['hu'])]; rk = [rank.get(x, 10 ** 9) for x in tk]
    pct = lambda e: sum(r <= e for r in rk) / len(rk) * 100
    types = lambda lo, hi: len({x for x, r in zip(tk, rk) if lo < r <= hi})
    o1, o2 = types(E1, 10 ** 10), types(E2, 10 ** 10)
    lv = 'L1' if pct(E1) >= 90 and o1 <= 4 else 'L2' if pct(E2) >= 90 and o2 <= 4 and types(E1, E2) >= 3 else 'L3'
    out.append({'id': d['id'], 'title': d['title'], 'old': d['region'], 'kind': d.get('kind', ''), 'turns': len(d['turns']), 'words': len(rk), 'cliff': lv, 'domain': DOM.get(d['island'], d['island']),
                'L0%': round(pct(B), 1), 'L1%': round(pct(E1), 1), 'L2%': round(pct(E2), 1), 'L3%': round(pct(E3), 1), 'out_L1': o1, 'out_L2': o2, 'out_L3': types(E3, 10 ** 10)})
w = csv.DictWriter(open(f'{R}/data/review/cliff_classify_hu.csv', 'w', newline='', encoding='utf-8-sig'), fieldnames=list(out[0])); w.writeheader(); w.writerows(out)
import collections
print(POP, (A, B, E1, E2, E3), collections.Counter(o['cliff'] for o in out), collections.Counter((o['old'], o['cliff']) for o in out))
print('L3 주제', collections.Counter(o['domain'] for o in out if o['cliff'] == 'L3'))
s = sorted(o['L1%'] for o in out); print('L1% 분포 최소·중앙·최대', s[0], s[len(s) // 2], s[-1], '| out_L1 중앙', sorted(o['out_L1'] for o in out)[75], '| 90% 이상 편', sum(x >= 90 for x in s))
s = sorted(o['L2%'] for o in out); print('L2%', s[0], s[75], s[-1], sum(x >= 90 for x in s), 'out_L2 중앙', sorted(o['out_L2'] for o in out)[75])
