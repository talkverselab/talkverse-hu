#!/usr/bin/env python3
"""새 회화 요청문 — 섀도잉 훈련용 구성으로 처음부터 다시 씀(사용자 지시 12-03, 옛 요청문은 지움).
  GEMINI_CDP_PORT=9267 <venv>/bin/python tools/gem_new_dialogues.py [L1|L2] [편 id…]     # Gemini 에 한 편씩 보냄
  <venv>/bin/python tools/gem_new_dialogues.py --print [L1|L2] [편 id…]                    # 요청문만 파일로 씀
한 편 = 장면 대화 + 핵심 표현(key) + 받아쓰기 문장(dict). 학습 순서는 듣기 → 읽기 → 보며 따라 말하기 → 안 보고 따라 말하기 → 녹음.
답 data/review/gem_shadow/<id>.md, 요청문 <id>.prompt.txt, 기록 run.log. 형식이 맞는 편은 건너뛴다. 앱에는 넣지 않는다.
턴 수(L1 8·L2 12)·학습자 이름·나라 언급 없음·낱말은 권장만 — 사용자가 정한 것 그대로."""
import os, re, subprocess, sys, time
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); G = f'{R}/data/review/gem_shadow'
A_NAME = 'John'                      # 남성 학습자 이름(여성판은 Stella 로 바꿔 따로 저장)
B_L1 = ['Anna', 'Bence', 'Réka', 'Máté', 'Dávid', 'Zsófi']
B_L2 = ['Anna', 'Réka', 'Zsófi']    # 연애 편: 학습자가 John 이면 상대는 여자 이름

# 묶음(주제) → 편. 편마다 「상황 — 두 사람이 각각 바라는 것 — 걸리는 것」을 한 줄로 준다.
L1 = [
 ('첫인사', '언어교류 앱에서 처음 말을 건다 — A 는 연습 상대를 찾고, B 는 A 가 왜 헝가리어를 배우는지 궁금하다 — A 가 인사말을 틀리게 써서 B 가 웃으며 고쳐 준다'),
 ('첫인사', '어제 처음 얘기한 사람에게 다시 말 걸기 — A 는 대화를 이어가고 싶고, B 는 바쁜 척하지만 반갑다 — B 가 A 이름을 잠깐 헷갈린다'),
 ('첫인사', '아침 인사 — A 는 일찍 일어났고 B 는 아직 침대다 — B 는 다섯 분만 더 자고 싶다'),
 ('첫인사', '자기 전 인사 — A 는 내일 일찍 일어나야 하고 B 는 아직 얘기하고 싶다 — 「잘 자」를 세 번 하고도 못 끊는다'),
 ('안부', '지금 뭐 해? — A 는 심심하고 B 는 뭔가 하는 중이다 — B 가 하던 일이 생각보다 웃기다'),
 ('안부', '오늘 어땠어? — A 는 하루 얘기를 듣고 싶고 B 는 별일 없었다고 한다 — 사실은 큰일이 하나 있었다'),
 ('안부', '뭐 먹었어? — A 는 저녁을 못 정했고 B 는 방금 먹었다 — B 가 먹은 것을 듣고 A 가 더 배고파진다'),
 ('안부', '답장이 늦어서 미안 — B 는 한참 답이 없었고 A 는 걱정했다 — 이유가 싱겁다(휴대폰을 집에 두고 나감)'),
 ('약속', '오늘 저녁에 시간 돼? — A 는 만나고 싶고 B 는 일이 있다 — 다른 날로 바로 잡는다'),
 ('약속', '몇 시에 어디서? — 둘 다 「아무 때나 괜찮아」만 한다 — 결국 A 가 정한다'),
 ('약속', '어디야? 나 벌써 왔어 — A 는 도착했고 B 는 「거의 다 왔어」라고 한다 — B 는 아직 집이다'),
 ('약속', '미안, 오늘 못 가 — B 가 약속을 미룬다 — A 는 괜찮다고 하지만 아쉽고, B 가 그걸 알아챈다'),
 ('약속', '집에 잘 갔어? — 만나고 헤어진 뒤 안부 — B 가 버스를 반대로 탔다'),
 ('말 배우기', '이 말 무슨 뜻이야? — A 가 길에서 본 낱말을 묻는다 — B 도 설명이 어려워 예를 들어 준다'),
 ('말 배우기', '헝가리어 어렵지? — B 는 왜 배우는지 묻고 A 는 이유를 말한다 — A 가 제일 어려워하는 것이 뜻밖에 사소하다'),
 ('말 배우기', '내 헝가리어 어때? — A 는 틀릴까 봐 걱정하고 B 는 칭찬한다 — 그런데 방금 문장에 틀린 데가 하나 있다'),
 ('부탁·고마움', '나 좀 도와줄래? — A 가 짧은 글을 봐 달라고 한다 — B 는 지금은 안 되고 저녁에 본다고 한다'),
 ('부탁·고마움', '고마워, 네 덕분이야 — A 가 B 가 알려 준 말을 실제로 써 봤다 — 상대가 알아들어서 A 가 신났다'),
 ('소식', '진짜야? — B 에게 놀라운 소식이 있다 — A 가 믿지 않아서 B 가 사진을 보낸다'),
 ('소식', '주말에 뭐 해? — A 는 계획이 없고 B 는 계획이 너무 많다 — B 가 하나에 A 를 끼워 준다'),
]
L2 = [
 ('썸의 시작', '처음 만난 날 집에 와서 보내는 첫 문자 — A 는 보낼까 말까 하다 보냈고 B 도 기다리고 있었다 — 둘 다 아닌 척한다'),
 ('썸의 시작', '또 보고 싶다 — A 는 두 번째 만남을 청하고 B 는 뜸을 들인다 — B 가 먼저 날짜를 말해 버린다'),
 ('썸의 시작', '네 생각 하고 있었어 — B 가 갑자기 문자를 보낸다 — A 는 좋으면서 무슨 일인지 묻는다'),
 ('썸의 시작', '무슨 음악 좋아해? — 취향을 알아간다 — 둘이 좋아하는 것이 전혀 다른데 그게 재미있다'),
 ('썸의 시작', '우리 어떤 사이야? — A 가 마음을 묻는다 — B 는 말을 돌리다가 솔직해진다'),
 ('썸의 시작', '좋아해 — 고백 — A 가 준비한 말을 틀리게 해서 B 가 웃고, 그 덕에 분위기가 풀린다'),
 ('데이트', '영화 볼래? — 첫 데이트를 정한다 — 볼 영화를 못 골라서 결국 다른 걸 하기로 한다'),
 ('데이트', '늦어서 미안, 기다렸지? — A 가 늦었다 — B 는 화난 척하다가 봐준다'),
 ('데이트', '오늘 예뻤어 — 데이트 뒤 칭찬 — B 는 쑥스러워서 말을 돌린다'),
 ('데이트', '같이 걷자 — 강가 산책 — A 는 손을 잡고 싶은데 타이밍을 못 잡는다'),
 ('데이트', '헤어지기 싫어 — 역 앞에서 — 막차 시간이 다가오는데 둘 다 안 간다'),
 ('데이트', '다음에 언제 봐? — 다음 약속 — B 의 일정이 꽉 차서 A 가 서운해하고, B 가 시간을 만들어 낸다'),
 ('다툼과 화해', '답이 없어서 걱정했어 — B 가 하루 종일 답이 없었다 — A 는 화난 게 아니라 걱정한 거라고 말한다'),
 ('다툼과 화해', '질투 나 — 사진 속 그 사람 누구야? — 알고 보니 B 의 사촌이다'),
 ('다툼과 화해', '화났어? — B 가 말이 없다 — A 는 이유를 모르고, B 는 사소한 일이 서운했다'),
 ('다툼과 화해', '미안해, 내가 잘못했어 — 다툰 뒤 사과 — A 가 먼저 사과하고 B 도 자기 잘못을 말한다'),
 ('다툼과 화해', '맨날 늦는 사람 — B 가 A 의 버릇을 따진다 — A 는 변명하다가 약속을 한다'),
 ('깊어지는 사이', '생일 축하해 — 작은 선물 — B 는 A 가 그걸 기억한 데 놀란다'),
 ('깊어지는 사이', '나 오늘 힘들었어 — B 가 지친 하루를 말한다 — A 는 해결책 대신 들어 주기로 한다'),
 ('깊어지는 사이', '아파? 내가 갈게 — B 가 아프다 — B 는 오지 말라면서 사실은 와 주길 바란다'),
 ('깊어지는 사이', '비밀 하나 말해 줄게 — B 의 작은 비밀 — A 도 하나 털어놓는다'),
 ('깊어지는 사이', '꿈이 뭐야? — 미래 이야기 — B 의 꿈이 뜻밖이고 A 가 응원한다'),
 ('깊어지는 사이', '내 친구들 만나 볼래? — 친구 소개 — A 는 떨리고 B 는 괜찮다고 다독인다'),
 ('깊어지는 사이', '부모님이 너 보고 싶대 — 집에 초대 — A 는 헝가리어로 뭐라고 인사할지 걱정이다'),
 ('깊어지는 사이', '우리 처음 만난 날 기억해? — 둘의 기억이 조금 다르다 — 누가 먼저 말을 걸었는지 다툰다'),
 ('깊어지는 사이', '헝가리어로 「사랑해」는 뭐야? — 말을 배우다 설렌다 — B 가 따라 말해 보라고 한다'),
 ('떨어져 있을 때', '보고 싶어 — 며칠 못 보는 사이 — 날짜를 세고 있다'),
 ('떨어져 있을 때', '오늘 밤 전화해도 돼? — A 는 목소리가 듣고 싶고 B 는 늦게 끝난다 — 그래도 기다리겠다고 한다'),
 ('떨어져 있을 때', '같이 여행 가자 — 여행 이야기 — 가고 싶은 곳이 달라서 하나씩 양보한다'),
 ('떨어져 있을 때', '너 없으면 심심해 — 하루 끝 문자 — 별말 아닌데 끊기 싫다'),
]
SPEC = {
 'L1': dict(scenes=L1, turns=8, key=5, kind='chat', B=B_L1, name='L1 — 채팅으로 갈 수 있는 교두보', words=['words_L1.txt'],
            form='언어교류 앱·SNS·친구 문자로 주고받는 채팅', tone='친구 사이 반말(te).', breath='한 줄은 한 문장, 3~8낱말. 짧은 맞장구 줄(1~3낱말)이 두세 번 섞입니다.'),
 'L2': dict(scenes=L2, turns=12, key=7, kind='love', B=B_L2, name='L2 — 친구를 만들 수 있는 교두보', words=['words_L1.txt', 'words_L2.txt'],
            form='썸·연인 사이의 대화(문자 또는 마주 보고)', tone='썸·연인 사이 반말(te). 편마다 마음이 들키는 한 줄이 있습니다.',
            breath='한 줄은 한두 문장, 길어도 14낱말. 짧은 맞장구 줄(1~4낱말)과 긴 줄이 번갈아 나옵니다.'),
}
VENV = os.environ.get('HU_VENV') or sys.executable


def eid_of(lv, i): return f"{lv.lower()}_{SPEC[lv]['kind']}_{i + 1:02d}"


def prompt(lv, i, extra=''):
    s = SPEC[lv]; eid = eid_of(lv, i); part, scene = s['scenes'][i]; b = s['B'][i % len(s['B'])]
    words = ' '.join(open(f'{G}/{w}', encoding='utf-8').read() for w in s['words'])
    return eid, f'''당신은 부다페스트에서 나고 자란 20대 헝가리어 원어민이고, 외국인을 위한 회화 교재의 대본 작가입니다. **섀도잉 훈련용 헝가리어 대화 한 편**을 써 주세요.

[이 대본이 쓰이는 법]
학습자는 이 한 편으로 다섯 단계를 밟습니다: ① 글 없이 듣기 ② 읽으며 핵심 표현 익히기 ③ 글을 보며 원어민 음성과 동시에 따라 말하기 ④ 글 없이 따라 말하기 ⑤ 자기 목소리 녹음해 견주기.
그래서 대본은 **소리 내어 따라 말하기 좋아야** 합니다.
- 원어민이 실제로 입으로 하는 말. 글말·교과서 문장·번역투는 안 됩니다.
- {s['breath']} 한 줄은 한숨에 말할 수 있어야 합니다.
- 맞장구·되묻기·감탄이 살아 있어야 합니다(자리에 맞는 것으로 — 같은 감탄을 편마다 되풀이하지 말고, 뜻이 맞는 자리에만). 설명하는 줄만 이어지면 안 됩니다.
- 음성으로 녹음하므로 이모지·줄임 표기·괄호·말줄임표 남용 없이, 읽으면 그대로 말이 되게 씁니다.
- 통째로 외워 다른 자리에서도 쓸 수 있는 덩어리 표현이 줄마다 하나씩 들어가면 좋습니다.

[이 편]
- 레벨: {s['name']}
- 묶음: {part}
- 상황: {scene}
- 형식: {s['form']}. 정확히 **{s['turns']}턴**(A 와 B 가 번갈아, A 로 시작).
- A = 헝가리어를 배우는 외국인 **{A_NAME}**, B = **{b}**(헝가리 사람). {s['tone']}
- 처음·가운데·끝이 있는 한 장면입니다. 상황에 적힌 「걸리는 것」이 대화 안에서 드러나고, 마지막 줄은 여운이나 웃음으로 끝납니다. 앞뒤가 맞아야 합니다.

[지킬 것]
- A 의 나라·국적·모국어를 말하지 않습니다(특정 나라의 음식·도시·말도 없이 — 전 세계 학습자가 씁니다). 이름 자리표시(중괄호)는 쓰지 않습니다. 이름은 자연스러운 곳에서만 부릅니다.
- 12세 이용가: 술·욕·성적인 말·데이트 앱 없음(앱은 「언어교류 앱」). 연애는 설렘·다정한 말까지.
- 낱말: **자연스러움이 먼저**입니다. 아래 권장 낱말(기본형)과 그 활용·접미사 꼴을 되도록 쓰되, 자연스러운 말에 필요하면 목록 밖 낱말도 씁니다. 어렵고 드문 낱말만 피하세요.
- 권장 낱말: {words}
{extra}
[출력 형식 — 이 형식 그대로. 설명·인사 없이, 표로 만들지 말고 줄글로]
=== {eid}
title: <한국어 제목, 짧고 상황이 보이게>
scene: <한국어 한 줄 장면 설명>
A | <헝가리어> | <자연스러운 한국어 번역(반말)> | <그 줄의 덩어리 표현 = 한국어 뜻>
B | ...
(대화는 정확히 {s['turns']}줄)
key: <핵심 표현(대화에 나온 꼴 그대로)> | <한국어 뜻> | <언제 쓰는 말인지 한국어 한 줄>
(key 는 정확히 {s['key']}줄 — 이 편에서 꼭 가져갈 덩어리 표현. 낱말 하나보다 두세 낱말짜리 덩어리를 먼저)
dict: <받아쓰기 문장 — 대화에 나온 줄을 글자 그대로>
(dict 는 정확히 3줄 — 듣고 받아쓰기 좋은, 대화의 중심이 되는 줄)
'''


def fmt_check(path, lv):
    """형식 검사: 턴 수·칸 수·A 시작 번갈아·key 줄 수·dict 3줄이 대화에 그대로 있는지·자리표시 없음."""
    s = SPEC[lv]; t = open(path, encoding='utf-8').read(); bad = []
    rows = [[c.strip() for c in l.split('|')] for l in t.split('\n') if re.match(r'^[AB] \|', l)]
    if len(rows) != s['turns']: bad.append(f'턴 {len(rows)}')
    if any(len(r) < 4 or not all(r[:4]) for r in rows): bad.append('칸')
    if [r[0] for r in rows] != ['A', 'B'] * (s['turns'] // 2): bad.append('차례')
    keys = [l for l in t.split('\n') if l.startswith('key:')]; dic = [l[5:].strip() for l in t.split('\n') if l.startswith('dict:')]
    if len(keys) != s['key'] or any(len(k.split('|')) < 3 for k in keys): bad.append(f'key {len(keys)}')
    hu = [r[1] for r in rows if len(r) > 1]
    if len(dic) != 3 or any(d not in hu for d in dic): bad.append(f'dict {len(dic)}')
    if '{' in t: bad.append('자리표시')
    if not re.search(r'^title: \S', t, re.M) or not re.search(r'^scene: \S', t, re.M): bad.append('제목')
    return ('통과' if not bad else '미달 ' + '·'.join(bad))


def log(*a):
    open(f'{G}/run.log', 'a', encoding='utf-8').write(time.strftime('%m-%d %H:%M ') + ' '.join(map(str, a)) + '\n'); print(*a, flush=True)


def words_ref(path, lv):
    r = subprocess.run([VENV, '-I', f'{R}/tools/freq/new_dialogue_check_hu.py', path, lv], capture_output=True, text=True)
    return ' '.join((r.stdout.strip().split('\n') or [''])[0].split(' ')[2:])


def send(eid, text):
    pf = f'{G}/{eid}.prompt.txt'; open(pf, 'w', encoding='utf-8').write(text); out = f'{G}/{eid}.md'
    if os.path.exists(out): os.remove(out)
    env = {**os.environ, 'GEMINI_AUTO': '1', 'GEMINI_NEED': '=== '}
    r = subprocess.run(['/usr/bin/python3', f'{R}/tools/gemini_send.py', pf, out], capture_output=True, text=True, env=env, timeout=900)
    return (r.stdout.strip().split('\n') or ['?'])[-1]


def main():
    args = [a for a in sys.argv[1:] if a != '--print']; only_print = '--print' in sys.argv
    lvs = [a for a in args if a in SPEC] or ['L1', 'L2']; only = [a for a in args if a not in SPEC]
    for lv in lvs:
        for i in range(len(SPEC[lv]['scenes'])):
            eid, text = prompt(lv, i); out = f'{G}/{eid}.md'
            if only and eid not in only: continue
            if only_print: open(f'{G}/{eid}.prompt.txt', 'w', encoding='utf-8').write(text); continue
            if os.path.exists(out) and fmt_check(out, lv) == '통과': continue
            for attempt in (1, 2):
                st = send(eid, text)
                if not st.startswith('OK'):
                    log(eid, '전송', st)
                    if any(k in st for k in ('LOGGEDOUT', 'BLOCKED', 'BADMODEL', 'LIMIT')): log('멈춤 — 사용자 확인 필요'); return
                    time.sleep(90); continue
                c = fmt_check(out, lv); log(eid, c, '·', words_ref(out, lv))
                if c == '통과': break
                if attempt == 1:
                    os.replace(out, f'{G}/{eid}.try1.md'); _, text = prompt(lv, i, f'\n[다시 쓰기] 앞서 쓴 판은 형식이 달랐습니다({c}). 출력 형식의 줄 수를 정확히 지켜 주세요.\n')
                time.sleep(60)
            time.sleep(60)
    log('끝')


if __name__ == '__main__':
    main()
