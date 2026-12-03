#!/usr/bin/env python3
"""젬마 바꿔쓰기 학습셋 — 밑글·젬마 변형·고른 것·확정본을 한 턴 한 줄 JSONL 로.

  python3 tools/paraphrase_trainset.py   → data/train/paraphrase/hu.jsonl (+ ~/talkverse/train/paraphrase/hu.jsonl)

규격: ~/talkverse/NOTICES.md 12-03 「젬마 바꿔쓰기를 학습셋으로」. source g=젬마 그대로 · gc=젬마를 Claude 가 고침 · d=밑글 그대로.
버린 까닭은 고를 때 적어 두지 않았다 — why 는 「고르지 않음」「Claude 가 고쳐 씀」 둘뿐이다.
"""
import glob, json, os, re, shutil, subprocess
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); G = f'{R}/data/review/gem_shadow'
P = json.load(open(f'{G}/picks.json', encoding='utf-8'))
PRE = json.load(open(f'{R}/data/train/paraphrase/pre_review_hu.json', encoding='utf-8'))  # 깃 기록에서 되살린 「Gemini 검수로 고치기 전」 문장(되살릴 수 있던 것만)
rows = []; cnt = {'g': 0, 'gc': 0, 'd': 0}; drop = 0; rev = 0
for f in sorted(glob.glob(f'{G}/claude_base/*.txt')):
    for blk in re.split(r'^=== ', open(f, encoding='utf-8').read(), flags=re.M)[1:]:
        ls = blk.strip().split('\n'); eid = ls[0].strip(); fin = f'{G}/final/{eid}.md'
        if eid not in P or not os.path.exists(fin): continue
        var = json.load(open(f'{G}/gemma/{eid}.json', encoding='utf-8'))['var']
        fl = [[x.strip() for x in l.split('|')] for l in open(fin, encoding='utf-8').read().split('\n') if re.match(r'^[AB] \|', l)]
        date = subprocess.run(['git', 'log', '-1', '--format=%ad', '--date=short', '--', f'{G}/gemma/{eid}.json'], cwd=R, capture_output=True, text=True).stdout.strip()
        n = 0
        for l in ls[1:]:
            if not re.match(r'^[AB] \|', l): continue
            n += 1; c = [x.strip() for x in l.split('|')]; pk = P[eid].get(str(n), [0]); ch = pk[0]; vs = var.get(str(n), [])
            pre, s = (c[1], 'd') if ch == 0 else (vs[ch - 1], 'g') if ch in (1, 2) else (ch, 'gc')
            final = fl[n - 1][1]; ko = fl[n - 1][2]
            row = {'lang': 'hu', 'dialogue': eid, 'turn': n, 'level': eid[:2].upper(), 'speaker': c[0], 'base': c[1], 'ko': ko, 'variants': vs or None, 'final': final, 'source': s,
                   'dropped': [{'text': v, 'why': 'Claude 가 고쳐 씀' if s == 'gc' else '고르지 않음'} for v in vs if v != pre]}
            if f'{eid}:{n}' in PRE: row['review'] = PRE[f'{eid}:{n}']; rev += 1
            elif final != pre:
                row['review'] = pre; rev += 1
                if s == 'g': row['source'] = s = 'gc'
            row['model'] = 'gemma4:31b-it-qat'; row['date'] = date or '2026-12-03'
            cnt[s] += 1; drop += len(row['dropped']); rows.append(row)
out = f'{R}/data/train/paraphrase/hu.jsonl'
open(out, 'w', encoding='utf-8').write(''.join(json.dumps(r, ensure_ascii=False) + '\n' for r in rows))
dst = os.path.expanduser('~/talkverse/train/paraphrase'); os.makedirs(dst, exist_ok=True); shutil.copy(out, dst)
print(f'바꿔쓰기 학습셋 — {len(rows)}줄(g {cnt["g"]}·gc {cnt["gc"]}·d {cnt["d"]}·버린 변형 {drop}) · 검수 전 문장이 남은 줄 {rev}')
