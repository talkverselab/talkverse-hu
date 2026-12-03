#!/usr/bin/env python3
"""밑글 + 젬마 변형 + Claude 가 고른 것(picks.json) → 확정본 data/review/gem_shadow/final/<id>.md
  python3 tools/shadow_final.py [편 id…]
picks.json: {편 id: {"줄 번호": [고른 것, 덩어리 표현 메모(바꿀 때), 한국어 번역(바꿀 때)]}}
  고른 것 = 1·2(젬마 변형 그대로) / 0(밑글) / "문장"(젬마 문장을 Claude 가 고친 것). 줄이 없으면 밑글.
확정본에는 줄마다 출처를 적는다(src: G = 젬마 그대로, C = 젬마를 Claude 가 고침, B = 밑글). dict 는 같은 줄 번호의 확정 문장으로 바뀐다.
핵심 표현(key)·줄 메모가 확정 문장에 없으면 알려 준다(고칠 것)."""
import glob, json, os, re, sys
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); G = f'{R}/data/review/gem_shadow'; os.makedirs(f'{G}/final', exist_ok=True)
P = json.load(open(f'{G}/picks.json', encoding='utf-8')); tot = {'G': 0, 'C': 0, 'B': 0}
for f in sorted(glob.glob(f'{G}/claude_base/*.txt')):
    for blk in re.split(r'^=== ', open(f, encoding='utf-8').read(), flags=re.M)[1:]:
        ls = blk.strip().split('\n'); eid = ls[0].strip()
        if eid not in P or (sys.argv[1:] and eid not in sys.argv[1:]): continue
        var = json.load(open(f'{G}/gemma/{eid}.json', encoding='utf-8'))['var']; out = [f'=== {eid}']; src = []; n = 0; m = {}; warn = []
        for l in ls[1:]:
            if re.match(r'^[AB] \|', l):
                n += 1; c = [x.strip() for x in l.split('|')]; pk = P[eid].get(str(n), [0]); ch = pk[0]
                hu, s = (c[1], 'B') if ch == 0 else (var[str(n)][ch - 1], 'G') if ch in (1, 2) else (ch, 'C')
                if len(pk) > 1 and pk[1]: c[3] = pk[1]
                if len(pk) > 2 and pk[2]: c[2] = pk[2]
                m[c[1]] = hu; src.append(s); tot[s] += 1
                chunk = c[3].split('=')[0].strip()
                if chunk != '—' and chunk.lower() not in hu.lower(): warn.append(f'{n}줄 메모 「{chunk}」')
                out.append(f'{c[0]} | {hu} | {c[2]} | {c[3]}')
            elif l.startswith('dict:'): out.append('dict: ' + m[l[5:].strip()])
            else: out.append(l)
        body = ' '.join(m.values()).lower()
        warn += [f'key 「{l[4:].split("|")[0].strip()}」' for l in ls if l.startswith('key:') and l[4:].split('|')[0].strip().lower() not in body]
        out.append('src: ' + ' '.join(src))
        open(f'{G}/final/{eid}.md', 'w', encoding='utf-8').write('\n'.join(out) + '\n')
        print(eid, ''.join(src), '· 고칠 것:' if warn else '', ' / '.join(warn))
print('줄 출처 — 젬마 그대로', tot['G'], '· 젬마를 Claude 가 고침', tot['C'], '· 밑글', tot['B'])
