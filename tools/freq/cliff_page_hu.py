#!/usr/bin/env python3
"""「헝가리어 절벽구간과 진행률」 페이지 만들기: 틀 + 분석 값 + L0 문장 초안 → data/review/cliff/hu_cliff.html
  python3 tools/freq/cliff_page_hu.py     (분석 값 = cliff_analysis_hu.py 결과에서 words 를 뺀 hu_cliff_data.json, 낱말 목록 = hu_cliff_words.json)"""
import json, os
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); C = f'{R}/data/review/cliff'
d = json.load(open(f'{C}/hu_cliff_data.json', encoding='utf-8'))
l0 = json.load(open(f'{R}/data/l0/hu_l0_sentences.json', encoding='utf-8'))
for s in l0['sets']:
    s['sentences'] = [{k: x[k] for k in ('hu', 'rd', 'ko', 'hi')} for x in s['sentences']]
d['l0'] = {k: l0[k] for k in ('l0_words', 'covered', 'uses', 'sets')}
# 고를 안: 모집단(이름·사전 밖 말을 뺀 뒤 상위 N개)마다 끝 순위 — 끊는 법은 ~/talkverse/vi/tools/freq/cliff_levels.py(12-02) 와 같음, 소수언어는 L3 까지
import csv, glob
F = [int(r['freq']) for r in csv.DictReader(open(f'{R}/data/freq/hu_morph_freq.csv', encoding='utf-8'))]


def _ends(f, start, targets):
    base, acc, out, ti = sum(f[start:]), 0, [], 0
    for i in range(start, len(f)):
        acc += f[i]
        while ti < len(targets) and acc / base * 100 >= targets[ti]:
            out.append(i); ti += 1
    return out


d['options'] = []
for n in (2000, 3000, 5000):
    f = F[:n]; a_, b_ = _ends(f, 0, [55, 60]); (l1,) = _ends(f, b_, [55]); l2, l3 = _ends(f, l1, [30, 60])
    d['options'].append({'n': n, 'ends': [a_, b_, l1, l2, l3], 'cum': [round(sum(F[:e]) / sum(F) * 100, 1) for e in (a_, b_, l1, l2, l3)],
                         'pop': round(sum(f) / sum(F) * 100, 1)})
# 옛 회화 150편을 임시 주제 다섯으로(L3 로 옮길 때의 도메인 표)
DOM = {'travel': '여행', 'survival': '여행', 'life': '생활', 'love': '연애', 'friends': '친구·문화', 'culture': '친구·문화', 'work': '일·공부', 'study': '일·공부'}
dm = {}
for pth in glob.glob(f'{R}/assets/data/dialogues/R[0-4]/*/*.json'):
    e = json.load(open(pth, encoding='utf-8')); k = DOM.get(e['island'], e['island'])
    dm.setdefault(k, {}).setdefault(e['region'], 0); dm[k][e['region']] += 1
d['domains'] = [{'name': k, **dm[k]} for k in ('여행', '생활', '연애', '친구·문화', '일·공부') if k in dm]
t = open(f'{C}/hu_cliff_template.html', encoding='utf-8').read()
t = t.replace('const D=/*DATA*/;', 'const D=' + json.dumps(d, ensure_ascii=False, separators=(',', ':')) + ';D.words=[];')
a = '// 낱말 목록\n'; i = t.index(a); j = t.index('</script>', i)
t = (t[:i] + a + 'function lists(){' + t[i + len(a):j].rstrip() + "}\nlists();\nfetch('hu_cliff_words.json').then(r=>r.json()).then(w=>{D.words=w;lists()})"
     ".catch(()=>{$('lists').innerHTML='<p class=\"note\">낱말 목록을 불러오지 못했습니다. 새로 고쳐 보세요.</p>'});\n" + t[j:])
open(f'{C}/hu_cliff.html', 'w', encoding='utf-8').write(t)
print(len(t))
