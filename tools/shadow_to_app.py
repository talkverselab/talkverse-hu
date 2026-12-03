#!/usr/bin/env python3
"""확정한 새 회화(data/review/gem_shadow/final/<id>.md) → 앱 편 JSON(assets/data/dialogues/R<레벨>/<주제>/<id>.json).

  <simplemma 가 있는 venv>/bin/python tools/shadow_to_app.py

· l1_chat_* → R1/chat(문자 말풍선), l2_love_* → R2/love. 학습자 A 는 John(이름 자리표를 쓰지 않는다 — 사용자 결정).
· 독음·레마·표현 태그는 옛 회화와 같은 함수(hu_dialogue.to_json)로. 감정 열은 없다(음성 만들 때 붙인다).
· key: 줄(덩어리 표현)은 expressions 와 keys 로, dict: 줄(받아쓰기 문장)은 dict 로 싣는다.
· 무료 = FREE 의 편(1단계 절반을 맞춤). 정규과정 단계 목록(assets/curriculum_hu.json)에 새 편을 더하고 rev 를 올린다.
"""
import glob, json, os, re, sys
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, f'{R}/tools')
import hu_dialogue as H
PK = json.load(open(f'{R}/data/review/gem_shadow/picks.json', encoding='utf-8'))
FREE = {'l1_chat_01', 'l1_chat_02', 'l1_chat_03', 'l1_chat_04', 'l1_chat_05', 'l1_chat_10', 'l1_chat_12', 'l1_chat_13', 'l1_chat_14', 'l1_chat_15'}
MALE = {'Bence', 'Máté', 'Dávid'}
lex = json.load(open(H.LEX, encoding='utf-8'))['words']; lem = H.lemmas_of(lex); new = {1: [], 2: []}
for f in sorted(glob.glob(f'{R}/data/review/gem_shadow/final/*.md')):
    ls = open(f, encoding='utf-8').read().strip().split('\n'); eid = ls[0][3:].strip(); lv = int(eid[1]); isl = eid.split('_')[1]
    e = {'id': f'r{lv}_{isl}_x', 'turns': [], 'kind': 'chat' if isl == 'chat' else 'short', 'register': 'casual'}; keys = []; dic = []
    for l in ls[1:]:
        if re.match(r'^[AB] \|', l):
            p = [x.strip() for x in l.split('|')]; e['turns'].append({'speaker': p[0], 'hu': p[1], 'ko': p[2], 'note': p[3] if len(p) > 3 else ''})
        elif l.startswith('key:'):
            p = [x.strip() for x in l[4:].split('|')]; keys.append({'hu': p[0], 'ko': p[1] if len(p) > 1 else '', 'note': p[2] if len(p) > 2 else ''})
        elif l.startswith('dict:'): dic.append(l[5:].strip())
        elif l.startswith(('title:', 'scene:')): k, _, v = l.partition(':'); e[k] = v.strip()
    names = [n for n in re.findall(r'[A-ZÁÉÍÓÖŐÚÜŰ][a-záéíóöőúüű]+', e.get('scene', '')) if n != 'John']
    e['b'] = names[0] if names else 'Anna'; e['expressions'] = '; '.join(k['hu'] for k in keys); e['emoji'] = '💬' if isl == 'chat' else '💞'
    d = H.to_json(e, lem); d['id'] = eid; d['speakers']['A'] = 'John'; d['genders'] = {'A': 'male', 'B': 'male' if e['b'] in MALE else 'female'}
    d['keys'] = keys; d['dict'] = dic; d['new'] = True
    d['written_by'] = 'cg' if any(v and v[0] != 0 for v in PK.get(eid, {}).values()) else 'c'  # 글쓴이 표시(화면에는 안 보임)
    if eid in FREE: d = {**{k: d[k] for k in ('id', 'region')}, 'free': True, **{k: v for k, v in d.items() if k not in ('id', 'region')}}
    p = f'{R}/assets/data/dialogues/R{lv}/{isl}/{eid}.json'; os.makedirs(os.path.dirname(p), exist_ok=True)
    json.dump(d, open(p, 'w', encoding='utf-8'), ensure_ascii=False, indent=1); new[lv].append(eid)
cp = f'{R}/assets/curriculum_hu.json'; c = json.load(open(cp, encoding='utf-8')); ch = False
for s in c['stages']:
    add = [i for i in new.get(s['n'], []) if i not in s['dialogueIds']]
    if add: s['dialogueIds'] += add; ch = True
if ch:
    c['rev'] += 1; json.dump(c, open(cp, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
print('새 회화 앱 반영 —', sum(map(len, new.values())), '편', {k: len(v) for k, v in new.items()}, '· 정규과정 rev', c['rev'])
