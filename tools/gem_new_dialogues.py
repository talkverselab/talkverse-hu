#!/usr/bin/env python3
"""새 회화를 Gemini 에 **한 편씩** 요청한다(사용자 12-02 「제미나이에는 한 다이얼로그씩 요청해」).
  GEMINI_CDP_PORT=9267 <venv>/bin/python tools/gem_new_dialogues.py [L1|L2] [편 id…]
편마다: 요청문 → tools/gemini_send.py(자동 모드) → 낱말 기준 측정. 미달이면 레벨 밖 낱말을 알려 주고 한 번 더 쓰게 한다.
답 data/review/gem_new/<id>.md(미달본은 <id>.try1.md), 요청문 <id>.prompt.txt, 기록 run.log. 이미 통과한 편은 건너뛴다. 앱에는 넣지 않는다."""
import os, re, subprocess, sys, time
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); G = f'{R}/data/review/gem_new'
B = ['Anna', 'Bence', 'Réka', 'Máté', 'Dávid', 'Zsófi']
L1 = ['언어교류앱에서 처음 인사 — 이름과 어디 사람인지', '지금 뭐 해? — 심심해서 말 걸기', '오늘 저녁에 시간 돼? — 약속 잡기', '어디야? 나 벌써 왔어 — 기다리는 중', '답장이 늦어서 미안 — 일하고 있었어',
      '잘 잤어? — 아침 인사', '오늘 어땠어? — 하루 묻기', '뭐 먹었어? — 밥 얘기', '헝가리어 어렵지? — 왜 배우는지', '이 말 무슨 뜻이야? — 낱말 묻기',
      '집에 잘 갔어? — 헤어진 뒤 안부', '주말에 뭐 해? — 계획 묻기', '미안, 오늘 못 가 — 약속 미루기', '사진 봤어? — 보낸 사진 얘기', '몇 시에 볼까? — 시간 정하기',
      '나 좀 도와줄래? — 부탁하기', '진짜야? — 놀라운 소식', '잘 자 — 자기 전 인사', '어디 살아? 누구랑 살아? — 사는 곳과 가족', '고마워, 네 덕분이야 — 고마움 전하기']
L2 = ['처음 만난 날, 집에 와서 보내는 첫 문자', '또 보고 싶다 — 두 번째 만남 청하기', '영화 볼래? — 첫 데이트 정하기', '네 생각 하고 있었어 — 갑자기 온 문자', '답이 없어서 걱정했어',
      '오늘 예뻤어/멋졌어 — 데이트 뒤 칭찬', '질투 나 — 누구랑 있었어?', '미안해, 내가 잘못했어 — 다툰 뒤 사과', '우리 어떤 사이야? — 마음 묻기', '좋아해 — 고백',
      '생일 축하해 — 작은 선물', '보고 싶어 — 멀리 있을 때', '부모님이 너 보고 싶대 — 집에 초대', '늦어서 미안, 기다렸지? — 데이트에 늦음', '같이 걷자 — 산책 약속',
      '무슨 음악 좋아해? — 취향 알아가기', '꿈이 뭐야? — 미래 이야기', '나 오늘 힘들었어 — 위로받기', '아파? 내가 갈게 — 아픈 날', '비밀 하나 말해 줄게',
      '같이 여행 가자 — 여행 이야기', '내 친구들 만나 볼래? — 친구 소개', '우리 처음 만난 날 기억해?', '화났어? — 말없는 상대', '네가 웃으면 좋아 — 다정한 말',
      '오늘 밤 전화해도 돼?', '헝가리어로 「사랑해」는 뭐야? — 말 배우며 설레기', '헤어지기 싫어 — 역 앞에서', '다음에 언제 봐? — 다음 약속', '너 없으면 심심해 — 하루 끝 문자']
SPEC = {'L1': dict(scenes=L1, turns=8, form='메신저 채팅(언어교류 앱·SNS·친구 문자)', words=['words_L1.txt'], name='L1 — 채팅으로 갈 수 있는 교두보', tone='친구 사이 반말(te). 한 턴은 짧게(1문장, 길어도 2문장).', out=3),
        'L2': dict(scenes=L2, turns=12, form='연애·썸 위주의 긴 채팅 또는 마주 보고 하는 대화', words=['words_L1.txt', 'words_L2.txt'], name='L2 — 친구를 만들 수 있는 교두보', tone='썸·연인 사이 반말(te). 한 턴은 1~2문장. 편마다 설레는 한 줄(마음을 들키는 말·여운).', out=4)}
VENV = os.environ.get('HU_VENV') or sys.executable


def prompt(lv, i, extra=''):
    s = SPEC[lv]; eid = f'{lv.lower()}_{"chat" if lv == "L1" else "love"}_{i + 1:02d}'
    words = ' '.join(open(f'{G}/{w}', encoding='utf-8').read() for w in s['words'])
    return eid, f'''당신은 부다페스트에서 나고 자란 20대 헝가리어 원어민 작가입니다. 한국인 학습자용 **헝가리어 대화 한 편**을 써 주세요.

[레벨 {s['name']}]
- 형식: {s['form']}. 정확히 **{s['turns']}턴**.
- 화자: A = 헝가리어를 배우는 외국인 **John**(존), B = {B[i % len(B)]}(헝가리 사람). {s['tone']}
- A 의 이름은 John 으로 정해 씁니다(사용자 12-02 「글로벌 이름인 John으로 해」). {{name}} 같은 자리표시는 쓰지 마세요. A 의 나라·국적은 말하지 않습니다(한국·한국 음식·한국어 같은 말 없이 — 전 세계 학습자용). 이름은 자연스러운 곳에서만 부르면 됩니다.
- 헝가리 20대가 실제로 쓰는 자연스러운 구어. 교과서 문장·번역투 금지. 앞뒤가 맞는 대화. 이모지는 1~2개까지.
- 12세 이용가: 술·욕·성적인 말·데이트 앱 없음(「언어교류 앱」이라고 함). 연애는 썸·설렘·다정한 말까지.
- 작은 반전이나 웃음 한 번(현실에서 있을 법한 것).
- 장면: {s['scenes'][i]}

[낱말 — 자연스러움이 먼저]
- 가장 중요한 것은 **자연스러움**입니다. 헝가리 사람이 정말 그렇게 말하는 문장이어야 합니다(사용자 12-02 「낱말 폭을 벗어나는 건 괜찮아, 자연스러움이 더 중요해」).
- 아래 **권장 낱말**(기본형)과 그 활용·접미사 꼴을 되도록 많이 쓰되, 자연스러운 말에 필요하면 목록 밖 낱말을 써도 됩니다. 억지로 목록에 맞추느라 어색해지면 안 됩니다. 다만 어려운 낱말·드문 낱말은 피하세요.
- 권장 낱말: {words}
{extra}
[출력 형식 — 이 형식 그대로, 설명·인사 없이, 표로 만들지 말고 줄글로]
=== {eid}
title: <한국어 제목, 짧고 재미있게>
scene: <한국어 한 줄 장면 설명>
A | <헝가리어> | <자연스러운 한국어 번역(반말)> | <그 줄의 핵심 표현 = 한국어 뜻>
B | ...
(정확히 {s['turns']}줄. A·B 둘 다 {s['turns'] // 2 - 1}줄 이상.)
'''


def log(*a):
    open(f'{G}/run.log', 'a', encoding='utf-8').write(time.strftime('%m-%d %H:%M ') + ' '.join(map(str, a)) + '\n'); print(*a, flush=True)


def check(path, lv):
    r = subprocess.run([VENV, '-I', f'{R}/tools/freq/new_dialogue_check_hu.py', path, lv], capture_output=True, text=True)
    return (r.stdout.strip().split('\n') or [''])[0]


def send(eid, text):
    pf = f'{G}/{eid}.prompt.txt'; open(pf, 'w', encoding='utf-8').write(text); out = f'{G}/{eid}.md'
    if os.path.exists(out): os.remove(out)
    env = {**os.environ, 'GEMINI_AUTO': '1', 'GEMINI_NEED': '=== '}
    r = subprocess.run(['/usr/bin/python3', f'{R}/tools/gemini_send.py', pf, out], capture_output=True, text=True, env=env, timeout=900)
    return (r.stdout.strip().split('\n') or ['?'])[-1]


def main():
    lvs = [a for a in sys.argv[1:] if a in SPEC] or ['L1', 'L2']; only = [a for a in sys.argv[1:] if a not in SPEC]
    for lv in lvs:
        for i in range(len(SPEC[lv]['scenes'])):
            eid, text = prompt(lv, i); out = f'{G}/{eid}.md'
            if only and eid not in only: continue
            if os.path.exists(out) and check(out, lv).startswith('통과'): continue
            for attempt in (1, 2):
                st = send(eid, text)
                if not st.startswith('OK'):
                    log(eid, '전송', st)
                    if any(k in st for k in ('LOGGEDOUT', 'BLOCKED', 'BADMODEL', 'LIMIT')): log('멈춤 — 사용자 확인 필요'); return
                    time.sleep(90); continue
                c = check(out, lv); log(c)
                if c.startswith('통과'): break
                if attempt == 1:
                    os.replace(out, f'{G}/{eid}.try1.md'); _, text = prompt(lv, i, f"\n[다시 쓰기] 앞서 쓴 판은 턴 수가 맞지 않았거나 형식이 달랐습니다. 정확히 {SPEC[lv]['turns']}턴, 출력 형식 그대로 써 주세요.\n")
                time.sleep(60)
            time.sleep(60)
    log('끝')


if __name__ == '__main__':
    main()
