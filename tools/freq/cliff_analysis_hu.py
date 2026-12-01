#!/usr/bin/env python3
"""절벽구간 분석(2026-12-01 확정 방식 — 끊는 법은 ~/talkverse/vi/tools/freq/cliff_levels.py 와 같음).
  <venv>/bin/python tools/freq/cliff_analysis_hu.py <out.json>
입력: data/freq/hu_morph_freq.csv(word,freq — 형태소 토큰 빈도 내림차순, tools/freq/hu_morph_cliff.py 가 만듦)
      + 단어표(순위·독음·뜻) + 회화 150편. 회화도 빈도표와 같은 쪼개기(split)로 형태소 토큰을 만든다.
분석만 한다 — 앱의 구간·단원·기록 키는 건드리지 않는다."""
import csv, glob, json, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hu_morph_cliff import split2 as split, WORD  # noqa: E402

R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
KEEPSET = set()
NAMES = ['L0A', 'L0B', 'L1', 'L2', 'L3', 'L4']


def ends(f, start, targets):
    base, s, out, ti = sum(f[start:]), 0, [], 0
    for i in range(start, len(f)):
        s += f[i]
        while ti < len(targets) and s / base * 100 >= targets[ti]:
            out.append(i); ti += 1
    return out


def main(out):
    rows = list(csv.DictReader(open(f'{R}/data/freq/hu_morph_freq.csv', encoding='utf-8')))
    words = [r['word'] for r in rows]; f = [int(r['freq']) for r in rows]; tot = sum(f)
    a, b = ends(f, 0, [55, 60]); (l1,) = ends(f, b, [55]); l2, l3, l4 = ends(f, l1, [60, 70, 80])
    E = [a, b, l1, l2, l3, l4]
    rank = {w: i + 1 for i, w in enumerate(words)}
    global KEEPSET
    info = json.load(open(f'{R}/data/freq/hu_morph_info.json', encoding='utf-8')); KEEPSET = set(info['keep'])
    zone = lambda r: next((k for k, e in enumerate(E) if r <= e), 6)
    # 회화: 편·턴별 형태소 토큰
    turns = []
    for p in sorted(glob.glob(f'{R}/assets/data/dialogues/R[0-4]/*/*.json')):
        d = json.load(open(p, encoding='utf-8'))
        for t in d['turns']:
            ws = WORD.findall(re.sub(r'\{[^}]*\}', ' ', t['hu']))
            toks = []
            for i, w in enumerate(ws):
                if i > 0 and w[0].isupper():
                    continue  # 이름·지명 추정(빈도표와 같은 규칙)
                tk = [x for x in split(w.lower()) if x and (x[:2] not in ('V:', 'N:') or x in KEEPSET)]
                toks += tk or ['?' + w.lower()]  # 사전에 없는 낱말 = 모르는 낱말 1개
            if toks:
                turns.append((d['region'], [rank.get(x, 10 ** 9) for x in toks]))
    nt = sum(len(t) for _, t in turns)
    seen = {r for _, t in turns for r in t}
    levels, prev = [], 0
    for k, e in enumerate(E):
        share = sum(f[prev:e]) / tot * 100
        levels.append({'level': NAMES[k], 'from': prev + 1, 'to': e, 'words': e - prev, 'share': round(share, 2),
                       'cum': round(sum(f[:e]) / tot * 100, 2), 'per100': round(share / (e - prev) * 100, 2),
                       'known': round(sum(r <= e for _, t in turns for r in t) / nt * 100, 1),
                       'lines': round(sum(all(r <= e for r in t) for _, t in turns) / len(turns) * 100, 1),
                       'held': round(sum(r in seen for r in range(prev + 1, e + 1)) / (e - prev) * 100, 1)})
        prev = e
    by = {}
    for reg in sorted({r for r, _ in turns}):
        tt = [t for r, t in turns if r == reg]; n = sum(len(t) for t in tt)
        by[reg] = {'turns': len(tt), 'tokens': n, 'known': [round(sum(r <= e for t in tt for r in t) / n * 100, 1) for e in E],
                   'lines': [round(sum(all(r <= e for r in t) for t in tt) / len(tt) * 100, 1) for e in E]}
    # 그래프용 누적(%): 전체 / L0 제외 / L0·L1 제외 — 순위는 그 구간 안에서 1부터
    def curve(start, n):
        base, s, pts = sum(f[start:]), 0, []
        for i in range(start, min(len(f), start + n)):
            s += f[i]
            pts.append(round(s / base * 100, 2))
        return pts
    old = [r['word'] for r in csv.DictReader(open(f'{R}/data/freq/hu_morph_freq_v1.csv', encoding='utf-8'))][:1500]
    tab = list(csv.DictReader(open(sys.argv[2], encoding='utf-8')))[:1500] if len(sys.argv) > 2 else []
    lab = {o: t for o, t in zip(old, tab)}  # 옛 순위로 맞춘 단어표(독음·뜻)
    lst = []
    for i in range(E[-1]):
        w = words[i]; m = lab.get(w) or {}
        lst.append([i + 1, m.get('word') or w, m.get('reading', ''), m.get('ko', ''), zone(i + 1), int((i + 1) in seen)])
    json.dump({'ends': E, 'total': tot, 'types': len(f), 'levels': levels, 'by_region': by, 'turns': len(turns), 'tokens': nt,
               'dropped_pct': round(info['dropped_words'] / info['words'] * 100, 1), 'dropped_types': info['dropped_types'], 'merged_tokens': info['merged_tail_tokens'], 'kept_endings': info['kept_endings'],
               'out_known': round(sum(r > E[-1] for _, t in turns for r in t) / nt * 100, 1),
               'curves': {'all': curve(0, 2000), 'noL0': curve(b, 2000), 'noL01': curve(l1, 2000)}, 'words': lst},
              open(out, 'w', encoding='utf-8'), ensure_ascii=False)
    for L in levels:
        print(L)
    print(by)


if __name__ == '__main__':
    main(sys.argv[1])
