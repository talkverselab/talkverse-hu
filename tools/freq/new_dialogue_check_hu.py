#!/usr/bin/env python3
"""Gemini 가 쓴 새 회화(L1 8턴·L2 12턴) 검토용 측정: 편마다 턴 수, 그 레벨까지 낱말 비율, 레벨 밖 낱말.
  <venv>/bin/python tools/freq/new_dialogue_check_hu.py <답.md> <L1|L2>
통과 = 턴 수·형식이 맞고 {name} 자리표시가 없음. 낱말 비율·레벨 밖 낱말은 참고 값(자연스러움이 먼저, 사용자 12-02). 문장이 자연스러운지는 사람이(Claude) 읽고 본다."""
import csv, json, os, re, sys
H = os.path.dirname(os.path.abspath(__file__)); R = os.path.dirname(os.path.dirname(H)); sys.path.insert(0, H)
from hu_morph_cliff import split2, WORD  # noqa: E402
W = [r['word'] for r in csv.DictReader(open(f'{R}/data/freq/hu_morph_freq.csv', encoding='utf-8'))]; rank = {w: i + 1 for i, w in enumerate(W)}
KEEP = set(json.load(open(f'{R}/data/freq/hu_morph_info.json', encoding='utf-8'))['keep'])
END = {'L1': 401, 'L2': 652}[sys.argv[2]]; TURNS = {'L1': 8, 'L2': 12}[sys.argv[2]]
for blk in re.split(r'^=== ', open(sys.argv[1], encoding='utf-8').read(), flags=re.M)[1:]:
    lines = blk.strip().split('\n'); eid = lines[0].strip(); turns = [l.split('|') for l in lines if re.match(r'^[AB] \|', l)]
    tk = []
    for t in turns:
        for i, w in enumerate(WORD.findall(re.sub(r'\{[^}]*\}|\b(John|Stella|Jun|Anna|Bence|Réka|Máté|Dávid|Zsófi)\w*', ' ', t[1]))):   # 이름은 세지 않는다
            if i > 0 and w[0].isupper(): continue
            x = [y for y in split2(w.lower()) if y and (y[:2] not in ('V:', 'N:') or y in KEEP)]
            tk += x or ['?' + w.lower()]
    rk = [rank.get(x, 10 ** 9) for x in tk]; out = sorted({x for x, r in zip(tk, rk) if r > END})
    pct = sum(r <= END for r in rk) / len(rk) * 100
    # 통과 = 형식만 본다(턴 수·칸·자리표시 없음). 낱말 비율은 참고 값 — 사용자 12-02 「L1 낱말폭을 벗어나는건 괜찮아 자연스러움이 더 중요해」
    ok = len(turns) == TURNS and all(len(t) >= 4 for t in turns) and '{' not in blk   # {name} 자리표시 금지(사용자 12-02)
    print(f"{'통과' if ok else '미달'} {eid} 턴 {len(turns)} · {pct:.0f}% · 밖 {len(out)}종 {out}")
