#!/usr/bin/env python3
"""확정본(final/<id>.md)을 Gemini 에 한 편씩 보내 검수받는다 — 틀린 문법·어색한 말·섞인 글자를 줄 번호로 지적.
  GEMINI_CDP_PORT=9267 python3 tools/shadow_gemini_review.py [편 id…]   → data/review/gem_shadow/gemini_review/<id>.md
이미 받은 편은 건너뛴다. 지적을 보고 고치는 것은 Claude 가 한다(고친 뒤 final 을 다시 만든다)."""
import glob, os, re, subprocess, sys, time
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); G = f'{R}/data/review/gem_shadow'; os.makedirs(f'{G}/gemini_review', exist_ok=True)
for f in sorted(glob.glob(f'{G}/final/*.md')):
    eid = os.path.basename(f)[:-3]; out = f'{G}/gemini_review/{eid}.md'
    if (sys.argv[1:] and eid not in sys.argv[1:]) or os.path.exists(out): continue
    t = open(f, encoding='utf-8').read(); rows = [l for l in t.split('\n') if re.match(r'^[AB] \|', l)]
    scene = (re.search(r'^scene: (.*)$', t, re.M) or [0, ''])[1]
    body = '\n'.join(f"{i + 1}. {r.split('|')[0].strip()}: {r.split('|')[1].strip()}  ({r.split('|')[2].strip()})" for i, r in enumerate(rows))
    keys = '\n'.join(l for l in t.split('\n') if l.startswith('key:'))
    p = f'''당신은 부다페스트에서 나고 자란 헝가리어 원어민 교정자입니다. 아래는 외국인 학습자가 소리 내어 따라 말할 헝가리어 대화입니다(친한 사이 반말, A = 헝가리어를 배우는 외국인 John, B = 헝가리 사람). 괄호 안은 한국어 번역입니다.
장면: {scene}

{body}

핵심 표현:
{keys}

줄마다 검수해 주세요. 지적할 것만 적습니다:
- 문법·철자·활용이 틀린 것, 없는 낱말, 다른 언어·다른 글자가 섞인 것
- 원어민이 그렇게 말하지 않는 어색한 표현(번역투), 앞뒤 줄과 안 맞는 것
- 한국어 번역이 헝가리어와 뜻이 다른 것, 핵심 표현의 뜻풀이가 틀린 것
자연스럽고 맞는 줄은 적지 않습니다. 취향 차이로 바꾸지 마세요.

[출력 형식 — 이 형식 그대로, 설명·인사 없이]
=== {eid}
<줄 번호> | <무엇이 문제인지 한국어 한 줄> | <고친 헝가리어 문장>
(key 는 줄 번호 대신 key 라고 씁니다. 지적할 것이 하나도 없으면 「문제 없음」 한 줄만. 표로 만들지 말고 줄글로)
=== 끝
'''
    pf = f'{G}/gemini_review/{eid}.prompt.txt'; open(pf, 'w', encoding='utf-8').write(p)
    r = subprocess.run(['/usr/bin/python3', f'{R}/tools/gemini_send.py', pf, out], capture_output=True, text=True, timeout=900, env={**os.environ, 'GEMINI_AUTO': '1', 'GEMINI_NEED': '=== 끝', 'GEMINI_FRONT': '1'})
    st = (r.stdout.strip().split('\n') or ['?'])[-1]; print(time.strftime('%H:%M'), eid, st, flush=True)
    if not st.startswith('OK'):
        if os.path.exists(out): os.remove(out)
        if any(k in st for k in ('LOGGEDOUT', 'BLOCKED', 'BADMODEL', 'LIMIT')): print('멈춤 — 사용자 확인 필요'); break
    time.sleep(45)
