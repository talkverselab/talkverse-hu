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
t = open(f'{C}/hu_cliff_template.html', encoding='utf-8').read()
t = t.replace('const D=/*DATA*/;', 'const D=' + json.dumps(d, ensure_ascii=False, separators=(',', ':')) + ';D.words=[];')
a = '// 낱말 목록\n'; i = t.index(a); j = t.index('</script>', i)
t = (t[:i] + a + 'function lists(){' + t[i + len(a):j].rstrip() + "}\nlists();\nfetch('hu_cliff_words.json').then(r=>r.json()).then(w=>{D.words=w;lists()})"
     ".catch(()=>{$('lists').innerHTML='<p class=\"note\">낱말 목록을 불러오지 못했습니다. 새로 고쳐 보세요.</p>'});\n" + t[j:])
open(f'{C}/hu_cliff.html', 'w', encoding='utf-8').write(t)
print(len(t))
