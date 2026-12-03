#!/usr/bin/env python3
"""새 회화(섀도잉 구성)의 구간별 절벽 낱말 커버률: 그 구간 낱말(기본형·남긴 어미) 중 새 회화에 나온 수 ÷ 구간 낱말 수.
  <venv>/bin/python -I tools/freq/shadow_cover_hu.py [폴더…]      (기본: gem_shadow 의 final → 없으면 claude_base + gemini_written)
  --miss L1  그 구간에서 아직 안 나온 낱말을 순위 차례로 보여 준다(다음 편에 넣을 것)."""
import csv, glob, json, os, re, sys
H = os.path.dirname(os.path.abspath(__file__)); R = os.path.dirname(os.path.dirname(H)); sys.path.insert(0, H)
from hu_morph_cliff import split2, WORD  # noqa: E402
G = f'{R}/data/review/gem_shadow'
W = [r['word'] for r in csv.DictReader(open(f'{R}/data/freq/hu_morph_freq.csv', encoding='utf-8'))]
KEEP = set(json.load(open(f'{R}/data/freq/hu_morph_info.json', encoding='utf-8'))['keep'])
Z = [('L0', 1, 93), ('L1', 94, 401), ('L2', 402, 652), ('L3', 653, 1153)]
args = [a for a in sys.argv[1:] if not a.startswith('--') and a not in dict((z[0], 1) for z in Z)]
dirs = args or ([f'{G}/final'] if glob.glob(f'{G}/final/*.md') else [f'{G}/claude_base', f'{G}/gemini_written'])
seen = set(); eps = 0
for d in dirs:
    for f in glob.glob(f'{d}/*.md') + glob.glob(f'{d}/*.txt'):
        if '.try' in f or 'prompt' in f: continue
        t = open(f, encoding='utf-8').read(); eps += len(re.findall(r'^=== ', t, re.M))
        for l in t.split('\n'):
            if not re.match(r'^[AB] \|', l): continue
            for sent in re.split(r'[.!?…:„”"]+', re.sub(r'\b(John|Stella|Anna|Bence|Réka|Máté|Dávid|Zsófi|Péter)\w*', ' ', l.split('|')[1])):   # 문장 첫 낱말의 대문자는 이름이 아님
                for i, w in enumerate(WORD.findall(sent)):
                    if i > 0 and w[0].isupper(): continue
                    seen |= {y for y in split2(w.lower()) if y and (y[:2] not in ('V:', 'N:') or y in KEEP)}
print(f'회화 {eps}편')
cov = {'episodes': eps, 'zones': []}
for n, a, b in Z:
    ws = W[a - 1:b]; hit = [w for w in ws if w in seen]
    cov['zones'].append({'zone': n, 'words': len(ws), 'hit': len(hit)})
    print(f'{n} 낱말 {len(ws)} · 회화에 나옴 {len(hit)} · {len(hit) / len(ws) * 100:.0f}%')
    if '--miss' in sys.argv and n in sys.argv: print('  안 나옴:', ' '.join(w for w in ws if w not in seen))
if not args: json.dump(cov, open(f'{G}/coverage.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)   # 진행률 페이지(progress_hu.py)가 읽는다
