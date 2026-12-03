#!/usr/bin/python3
"""Gemini(M4 Chrome, GEMINI_CDP_PORT = hu 전용 포트 — ssh -L 터널. 9226 은 베트남어 세션 전용)에 프롬프트 파일을 보내고 답을 저장한다.
  /usr/bin/python3 tools/gemini_send.py <프롬프트> <저장>
건마다 전용 백그라운드 탭을 열고 끝나면 닫는다(새 창은 M4 화면을 가린다) — 그래서 여러 건을 동시에 돌릴 수 있다(tools/gemini_batch.py).
마지막 줄: OK <저장> | LOGGEDOUT | TIMEOUT | NOINPUT | BLOCKED(Google 로봇 확인) | NOSEND | BADMODEL <모델> | REFUSED <답 앞부분>
모델은 Pro 여야 한다(2026-11-06: 기본 Flash-Lite 는 거절·끊긴 답이 많았다 — 화면 왼쪽 아래 선택기에서 3.1 Pro). 저장 파일 첫 줄에 모델을 남긴다.
왜 전용 창인가(2026-11-06): 한 탭을 새 채팅으로 돌리면 옛 채팅이 남은 사이에 글을 넣었다가 화면이 바뀌며 글이 사라져, 질문 없이 5분을 기다리는 TIMEOUT 이 났다."""
import json, os, sys, time, urllib.request
sys.path.insert(0, '/Users/talkverse/Hanja/tools'); import grok_cdp as g
import websocket
PORT = os.environ.get('GEMINI_CDP_PORT') or sys.exit('GEMINI_CDP_PORT 를 정할 것 — hu 전용 포트·프로필만(M4 9226 은 베트남어 세션 전용, 쓰지 말 것)'); g.PORT = PORT; g.BASE = 'http://127.0.0.1:' + PORT
src, dst = sys.argv[1], sys.argv[2]
ANS = "[...document.querySelectorAll('model-response')].map(e=>e.innerText)"
BOX = "document.querySelector('rich-textarea .ql-editor, div[contenteditable=true]')"
BUSY = "!!document.querySelector('button[aria-label*=\"중지\"], button[aria-label*=\"Stop\"]')"
SEND = "(()=>{const b=document.querySelector('button.send-button, button[aria-label*=\"보내기\"], button[aria-label*=\"Send\"]');if(b)b.click()})()"
SIGNIN = "[...document.querySelectorAll('a,button')].filter(b=>/^(로그인|Sign in)$/.test((b.innerText||'').trim())).length"
ACCOUNT = "!!document.querySelector('a[aria-label*=\"Google 계정\"],a[aria-label*=\"Google Account\"],img.gb_P,img.gbii')"
MODEL = "[...document.querySelectorAll('button')].map(b=>(b.getAttribute('aria-label')||'').includes('모드 선택')?(b.getAttribute('aria-label')||''):b.innerText.trim()).filter(t=>/Flash|Pro|Argon|모드 선택/.test(t))[0]||''"  # 2026-11-23 새 화면은 「모드 선택 … 현재 심층 분석 모드」


def browser(method, **params):
    v = json.load(urllib.request.urlopen(g.BASE + '/json/version'))['webSocketDebuggerUrl']
    ws = websocket.create_connection(v.replace(':9222/', ':' + PORT + '/').replace('localhost', '127.0.0.1'), timeout=30, suppress_origin=True)
    ws.send(json.dumps({'id': 1, 'method': method, 'params': params}))
    while True:
        m = json.loads(ws.recv())
        if m.get('id') == 1:
            ws.close(); return m.get('result', m)


def run(c):
    for _ in range(40):  # 입력창·모델 단추가 뜰 때까지
        time.sleep(0.5)
        model = (c.ev(MODEL) or '').strip()
        if model and c.ev("!!" + BOX): break
    else:
        return 'BLOCKED' if 'google.com/sorry' in (c.ev('location.href') or '') else 'NOINPUT'
    # 12-02: 무료 계정은 「심층 분석」을 누르면 결제 안내가 뜬다 — 모델을 고르지 않고 GEMINI_AUTO=1 이면 자동 모드 그대로 보낸다(NOTICES 12-02)
    if 'Lite' in model or ('자동' in model and os.environ.get('GEMINI_AUTO') != '1'): return 'BADMODEL ' + model  # 「자동 모드」면 보내지 않음(uk 11-23 — 심층 분석이어야)
    # 로그인 판정(uk 11-23): 계정 단추가 있고 「로그인」 단추가 0개일 때만 — 로그아웃에서도 입력창·모드 단추는 뜬다
    if c.ev(SIGNIN) or not c.ev(ACCOUNT): return 'LOGGEDOUT'
    c.ev(BOX + ".focus()")
    c.call('Input.insertText', text=open(src, encoding='utf-8').read().strip()); time.sleep(1)
    for _ in range(5):
        c.ev(SEND); time.sleep(3)
        if c.ev("document.querySelectorAll('user-query').length"): break
    else:
        return 'NOSEND'
    last, stable, blank = '', 0, 0
    for k in range(60):
        time.sleep(5)
        path = c.ev('location.pathname') or ''
        busy = c.ev(BUSY)
        els = [x for x in (c.ev(ANS) or []) if len(x.strip()) > 40 or (os.environ.get('GEMINI_NEED') and os.environ['GEMINI_NEED'] in x)]   # 지적이 없는 짧은 검수 답(끝 표시만)도 답으로 받는다
        cur = els[-1] if els else ''
        # 생성이 끝났는데 본문이 비면 바로 새로 고친다. 채팅 주소(/app/…)가 생기기 전에 고치면 채팅이 사라진다.
        blank = blank + 1 if not busy and not cur and '/app/' in path else 0
        if blank >= 2:
            blank = 0; c.call('Page.reload'); time.sleep(6); continue
        if cur and cur == last and not busy and (not os.environ.get('GEMINI_NEED') or os.environ['GEMINI_NEED'] in cur or k > 40):   # 끝 표시가 나올 때까지 기다린다(생성이 잠깐 멈춘 것을 끝으로 보지 않게)
            stable += 1
            if stable >= 2: break
        else: stable = 0
        last = cur
    if not last:
        return 'TIMEOUT %s q %s r %s' % (c.ev('location.pathname'), c.ev("document.querySelectorAll('user-query').length"), c.ev("document.querySelectorAll('model-response').length"))
    need = os.environ.get('GEMINI_NEED')  # 답에 꼭 있어야 할 글자(회화 작성이면 '=== '). 없으면 검수 답으로 보고 ①~⑤ 를 찾는다
    if (need not in last) if need else (sum(m in last for m in '①②③④⑤') < 5):  # 기대한 모양이 아닌 답은 저장하지 않는다
        open(dst + '.refused', 'w', encoding='utf-8').write(last)   # 기대한 모양이 아닌 답도 따로 남긴다(확인용)
        return 'REFUSED ' + last.strip()[:60].replace('\n', ' ')
    open(dst, 'w', encoding='utf-8').write(f'<!-- Gemini 모델: {model} -->\n' + last.strip() + '\n')
    return 'OK ' + dst


tid = browser('Target.createTarget', url='https://gemini.google.com/app', background=not os.environ.get('GEMINI_FRONT'))['targetId']   # GEMINI_FRONT=1: 탭을 앞에 띄운다(뒤 탭은 긴 답의 화면 갱신이 멈출 때가 있다)
try:
    r = run(g.CDP({'webSocketDebuggerUrl': f'ws://127.0.0.1:{PORT}/devtools/page/{tid}'}))
finally:
    urllib.request.urlopen(g.BASE + '/json/close/' + tid).read()
print(r); sys.exit(0 if r.startswith('OK') else 1)
