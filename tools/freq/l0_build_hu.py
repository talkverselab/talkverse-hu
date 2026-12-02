#!/usr/bin/env python3
"""L0 「자주 쓰는 문장」 초안 → 묶음·독음·L0 낱말 커버 값(2026-12-02).
  <venv>/bin/python tools/freq/l0_build_hu.py
입력 data/l0/l0_draft.txt(헝가리어 | 한국어) · 빈도표 data/freq/hu_morph_freq.csv(원형 기준, L0 = 1~116위).
출력 data/l0/hu_l0_sentences.json — sets[0] = L0 낱말만으로 된 문장, sets[1] = 높은 낱말이 든 문장. 낱말 나누기는 빈도표와 같은 도구."""
import csv, json, os, re, sys
H = os.path.dirname(os.path.abspath(__file__)); R = os.path.dirname(os.path.dirname(H))
sys.path.insert(0, H); sys.path.insert(0, os.path.dirname(H))
from hu_morph_cliff import split2, WORD  # noqa: E402
import rd_hu  # noqa: E402

L0_END = 116
words = [r['word'] for r in csv.DictReader(open(f'{R}/data/freq/hu_morph_freq.csv', encoding='utf-8'))]
rank = {w: i + 1 for i, w in enumerate(words)}
keep = set(json.load(open(f'{R}/data/freq/hu_morph_info.json', encoding='utf-8'))['keep'])


def toks(s):
    out = []
    for w in WORD.findall(s):
        t = [x for x in split2(w.lower()) if x and (x[:2] not in ('V:', 'N:') or x in keep)]
        out += t or ['?' + w.lower()]
    return out


sets = [[], [], []]; seen = {}; sup = False; n = -1
for line in open(f'{R}/data/l0/l0_draft.txt', encoding='utf-8'):
    if line.startswith('# [보충]'):
        sup = True
    if not line.strip() or line.startswith('#'):
        continue
    n += 1
    hu, ko = [x.strip() for x in line.split('|', 1)]
    t = toks(hu); rk = [rank.get(x, 10 ** 9) for x in t]
    for x, r in zip(t, rk):
        if r <= L0_END:
            seen[x] = seen.get(x, 0) + 1
    hi = [x for x, r in zip(t, rk) if r > L0_END]
    sets[2 if sup else 1 if hi else 0].append({'id': f's{n + 1:03d}', 'hu': hu, 'rd': rd_hu.rd(hu), 'ko': ko,
                                 'l0': sum(r <= L0_END for r in rk), 'n': len(rk), 'hi': hi})
miss = [(i + 1, w) for i, w in enumerate(words[:L0_END]) if w not in seen]
out = {'_meta': '헝가리어 L0 「자주 쓰는 문장」 Claude 초안(2026-12-02) — 확정(Gemini·Grok 검수) 전. tools/freq/l0_build_hu.py 가 만든다.',
       'l0_words': L0_END, 'covered': L0_END - len(miss), 'missing': miss, 'uses': {w: seen.get(w, 0) for w in words[:L0_END]},
       'sets': [{'id': 'l0', 'title': '자주 쓰는 문장 1 — L0 낱말만', 'sentences': sets[0]},
                {'id': 'l0b', 'title': '자주 쓰는 문장 2 — 조금 높은 낱말이 든 것', 'sentences': sets[1]},
                {'id': 'l0c', 'title': '보충 — 앞에 안 나온 L0 낱말(접미사·어미)을 채움', 'sentences': sets[2]}]}
json.dump(out, open(f'{R}/data/l0/hu_l0_sentences.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
# 앱 자산: 문장 번호(id)·헝가리어·독음·뜻만. id 는 원고 줄 순서라 문장을 빼거나 끼우면 뒤 번호가 밀린다 — 게시 뒤에는 끝에만 더할 것.
app = {'_meta': '헝가리어 L0 「자주 쓰는 문장」(2026-12-02 게시 — Claude 작성, 원어민 검수 전). tools/freq/l0_build_hu.py 가 만든다(손으로 고치지 말 것).',
       'sets': [{'id': s['id'], 'title': s['title'], 'sentences': [{k: x[k] for k in ('id', 'hu', 'rd', 'ko')} for x in s['sentences']]} for s in out['sets']]}
os.makedirs(f'{R}/assets/data/sentences', exist_ok=True)
json.dump(app, open(f'{R}/assets/data/sentences/hu_l0_sentences.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=0)
print(len(sets[0]), len(sets[1]), len(sets[2]), '커버', L0_END - len(miss), '/', L0_END, '없음', miss)
