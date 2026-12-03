#!/usr/bin/env python3
"""「헝가리어 절벽구간과 진행률」 페이지 — 베트남어 페이지와 같은 틀(구획 차례·표의 칸·그래프 모양, 본보기 ~/talkverse/vi/tools/review/progress_vi.py).
  <venv>/bin/python tools/freq/progress_hu.py [모집단=3000] <단어표.csv>   → data/review/cliff/hu_cliff.html
모집단은 상위 3,000개(사용자 12-02 hu 창 「모집단은 바꾸지 말고」). 「고를 안」 표는 견줄 값으로 남긴다.
회화·문장의 낱말 나누기는 빈도표를 만든 도구(hu_morph_cliff.split2)와 같다. 소수언어라 레벨은 L3 까지."""
import csv, datetime, glob, html, json, os, re, sys
H = os.path.dirname(os.path.abspath(__file__)); R = os.path.dirname(os.path.dirname(H)); sys.path.insert(0, H)
from hu_morph_cliff import split2, WORD  # noqa: E402
e = html.escape
POP = int(sys.argv[1]) if len(sys.argv) > 2 else 3000
TAB = sys.argv[-1]
rows = list(csv.DictReader(open(f'{R}/data/freq/hu_morph_freq.csv', encoding='utf-8')))
WORDS = [r['word'] for r in rows]; F = [int(r['freq']) for r in rows]; TOT = sum(F)
rank = {w: i + 1 for i, w in enumerate(WORDS)}
info = json.load(open(f'{R}/data/freq/hu_morph_info.json', encoding='utf-8')); KEEP = set(info['keep'])
old = [r['word'] for r in csv.DictReader(open(f'{R}/data/freq/hu_morph_freq_v1.csv', encoding='utf-8'))][:1500]
LAB = dict(zip(old, list(csv.DictReader(open(TAB, encoding='utf-8')))[:1500]))
BAD = {'baszik', 'fasz', 'kibaszott', 'kurva', 'picsa', 'ribanc', 'seggfej', 'szar', 'geci', 'kurvára', 'elbasz', 'kibasz', 'basz', 'szarik', 'fasza', 'rohadt', 'rohadék'}
LV = ['L0', 'L1', 'L2', 'L3']; col = {'L0': 'c0', 'L1': 'c2', 'L2': 'c3', 'L3': 'c5', '밖': 'c4'}


def ends(f, start, targets):
    base, acc, out, ti = sum(f[start:]), 0, [], 0
    for i in range(start, len(f)):
        acc += f[i]
        while ti < len(targets) and acc / base * 100 >= targets[ti]:
            out.append(i); ti += 1
    return out


def cuts(n):
    f = F[:n]; a, b = ends(f, 0, [55, 60]); (l1,) = ends(f, b, [55]); l2, l3 = ends(f, l1, [30, 60])
    return [a, b, l1, l2, l3]


E5 = cuts(POP); A, B, E1, E2, E3 = E5; PT = sum(F[:POP])
ZN = ['L0', 'L1', 'L2', 'L3']; ZR = list(zip(ZN, [0, B, E1, E2], [B, E1, E2, E3]))   # L0A·L0B 는 L0 하나(사용자 12-03)
lv_of = lambda r: 'L0' if r <= B else 'L1' if r <= E1 else 'L2' if r <= E2 else 'L3' if r <= E3 else '밖'


def name(w):
    m = LAB.get(w)
    if m and m.get('word'): return m['word']
    return '-' + w[2:] if w[:2] in ('V:', 'N:') else w


def toks(s):
    out = []
    for i, w in enumerate(WORD.findall(re.sub(r'\{[^}]*\}', ' ', s))):
        if i > 0 and w[0].isupper(): continue
        t = [x for x in split2(w.lower()) if x and (x[:2] not in ('V:', 'N:') or x in KEEP)]
        out += t or ['?' + w.lower()]
    return out


# 회화(옛 단계 R1·R2·R3)와 L0 문장이 담은 낱말
DOM = {'travel': '여행', 'survival': '여행', 'life': '생활', 'love': '연애', 'friends': '친구·문화', 'culture': '친구·문화', 'work': '일·공부', 'study': '일·공부'}
CL = {r['id']: r for r in csv.DictReader(open(f'{R}/data/review/cliff_classify_hu.csv', encoding='utf-8-sig'))}   # tools/freq/cliff_classify_hu.py 를 먼저 돌릴 것
seen = {r: set() for r in ('L1', 'L2', 'L3')}; neps = {r: 0 for r in seen}; dom = {}; alltok = []; oldn = {}
for p in glob.glob(f'{R}/assets/data/dialogues/R[0-4]/*/*.json'):
    d = json.load(open(p, encoding='utf-8'))
    if d['id'] not in CL: continue   # 새 회화(l1_·l2_)는 아래 「새 회화 진행」에서 따로 센다
    c = CL[d['id']]['cliff']; neps[c] += 1; oldn[d['region']] = oldn.get(d['region'], 0) + 1
    k = DOM.get(d['island'], d['island'])
    if c == 'L3': dom.setdefault(k, {}).setdefault(d['region'], 0); dom[k][d['region']] += 1
    for t in d['turns']:
        tk = toks(t['hu']); seen[c] |= set(tk); alltok += tk
L0S = json.load(open(f'{R}/data/l0/hu_l0_sentences.json', encoding='utf-8')); l0seen = set(); NS = 0
for st in L0S['sets']:
    for x in st['sentences']: l0seen |= set(toks(x['hu'])); NS += 1
anyseen = l0seen | seen['L1'] | seen['L2'] | seen['L3']
OLD = {'L1': 'L1', 'L2': 'L2', 'L3': 'L3'}
status = lambda w: '비속어로 제외' if w in BAD else '학습'
WS = {}; cum = set(l0seen)
for l in LV:
    ws = [w for i, w in enumerate(WORDS[:E3]) if lv_of(i + 1) == l]; learn = [w for w in ws if status(w) == '학습']
    if l != 'L0': cum |= seen[OLD[l]]
    WS[l] = dict(total=len(ws), learn=len(learn), ex=len(ws) - len(learn), upto=sum(w in cum for w in learn), any=sum(w in anyseen for w in learn))
# 새 회화(Gemini 가 쓴 초안 — 앱에는 아직 안 들어감)와 사용자 리뷰 진행(리뷰 페이지의 db 를 받아 둔 reviews.json: {편 id: {verdict, note}})
REVIEW_URL = 'https://claude.ai/artifact/JN5MoYz1yiGPmkxpxVXQdG'
NEWD = {l: sorted(os.path.basename(f)[:-3] for f in glob.glob(f'{R}/data/review/gem_shadow/final/{l.lower()}_*_[0-9][0-9].md')) for l in ('L1', 'L2')}
try: RV = json.load(open(f'{R}/data/review/gem_shadow/reviews.json', encoding='utf-8'))
except Exception: RV = {}
rv = lambda l, *v: sum(1 for i in NEWD[l] if (RV.get(i) or {}).get('verdict') in (v or ('ok', 'fix', 'redo')))
GOAL = {'L0': ('화자들이 가장 많이 쓰는 문장', '자주 쓰는 문장', None), 'L1': ('챗으로 갈 수 있는 교두보', '짧은 채팅(8턴)', 20),
        'L2': ('친구를 만들 수 있는 교두보', '연애 위주의 긴 채팅·대화(12턴)', 30), 'L3': ('일상 회화 가능', '주제별 묶음(턴 수 제한 없음)', None)}   # 소수언어 12-02 확정
PCT = 95
meter = lambda a, b, c: f'<div class="mt"><span class="{c}" style="width:{min(a / b * 100 if b else 0, 100):.0f}%"></span></div><span class="mv">{a:,}/{b:,} · {(a / b * 100 if b else 0):.0f}%</span>'


def drow(l):
    g = GOAL[l]
    if l == 'L0': return f'<tr><th><span class="dot c0"></span>L0</th><td class="tx">{g[0]}</td><td class="tx">{g[1]}</td><td>문장 {NS}개</td><td class="m">—</td><td class="tx">기기 음성(TTS) · 앱 게시</td></tr>'
    n = neps[OLD[l]]; goal = (meter(len(NEWD[l]), g[2], col[l]) + '<span class="sub">확정 · 사용자 결정 전에는 앱에 안 넣음</span>') if g[2] else '—'
    return f'<tr><th><span class="dot {col[l]}"></span>{l}</th><td class="tx">{g[0]}</td><td class="tx">{g[1]}</td><td>{n}편<span class="sub">옛 {n} · 새 0</span></td><td class="m">{goal}</td><td class="tx">기기 음성(TTS)</td></tr>'


def wrow(l):
    w = WS[l]; goal = round(w['learn'] * PCT / 100); left = max(goal - w['upto'], 0)
    now = f'문장 {NS}개' if l == 'L0' else f'{neps[OLD[l]]}편'
    plan = now if l == 'L0' else (f'{neps[l] + GOAL[l][2]}편<span class="sub">옛 {neps[l]} + 새 {GOAL[l][2]}</span>' if GOAL[l][2] else f'{neps[l]}편<span class="sub">그대로 · 주제별</span>')
    return (f'<tr><th><span class="dot {col[l]}"></span>{l}</th><td>{now}</td><td>{plan}</td><td>{w["learn"]:,}</td><td>{w["ex"]}</td><td>{goal:,}</td>'
            f'<td class="m">{meter(w["upto"], goal, col[l])}</td><td>{left:,}</td><td class="m">{meter(w["any"], w["learn"], col[l])}</td></tr>')


XM = 1500   # 그래프 가로축은 1,500위까지, 그래프마다 남은 레벨을 모두 보인다(사용자 12-02 hu 창)


def chart(x0, cs, cols, lab):
    base = sum(F[x0:POP]); c_ = []; t_ = 0
    for x in F[x0:XM]: t_ += x; c_.append(min(t_ / base * 100, 100))
    Wd, Hh, l, r, t, b = 720, 300, 44, 14, 16, 34; pw = Wd - l - r; ph = Hh - t - b
    X = lambda rk: l + (rk - x0) / (XM - x0) * pw; Y = lambda p: t + ph - p / 100 * ph
    o = f'<svg viewBox="0 0 {Wd} {Hh}" role="img" aria-label="{lab}">'
    for p in (0, 20, 40, 60, 80, 100): o += f'<line x1="{l}" x2="{Wd - r}" y1="{Y(p):.1f}" y2="{Y(p):.1f}" class="g"/><text x="{l - 6}" y="{Y(p) + 4:.1f}" class="ax" text-anchor="end">{p}%</text>'
    prev = x0; lastx = -99; tier = 0
    for i, c in enumerate(cs + [XM]):
        pts = [(X(prev), Y(0))] + [(X(k), Y(c_[k - x0 - 1] if k > x0 else 0)) for k in range(prev, c + 1, 2)] + [(X(c), Y(c_[c - x0 - 1])), (X(c), Y(0))]
        o += f'<polygon points="{" ".join(f"{a:.1f},{q:.1f}" for a, q in pts)}" fill="var(--{cols[i]})" opacity=".8"/>'
        if i < len(cs):
            yy = Y(c_[c - x0 - 1]); tier = (tier + 1) % 3 if X(c) - lastx < 80 else 0; dy = 26 + 14 * tier; lastx = X(c)
            if yy - dy < t + 10: dy = -(16 + 14 * tier)   # 위가 막히면 선 아래쪽에 적는다
            anchor = 'start' if X(c) < l + 60 else 'middle'
            o += f'<line x1="{X(c):.1f}" x2="{X(c):.1f}" y1="{yy - max(dy, 0) + 4:.1f}" y2="{Y(0):.1f}" class="cut"/><text x="{X(c):.1f}" y="{yy - dy:.1f}" class="ax" text-anchor="{anchor}">{c:,}위 · {c_[c - x0 - 1]:.0f}%</text>'
        prev = c
    o += f'<polyline points="{" ".join(f"{X(k):.1f},{Y(c_[k - x0 - 1]):.1f}" for k in range(x0 + 1, XM + 1, 3))}" fill="none" stroke="var(--fg)" stroke-width="1.6"/>'
    for xt in (x0 + 1, 500, 1000, XM):
        if xt > x0 and (xt == x0 + 1 or xt - x0 > 150): o += f'<text x="{X(xt):.1f}" y="{Hh - 12}" class="ax" text-anchor="middle">{xt:,}위</text>'
    return o + '</svg>'


known = lambda end: sum(rank.get(x, 10 ** 9) <= end for x in alltok) / len(alltok) * 100
zrows = ''; prev = 0
for n_, a_, b_ in ZR:
    sh = sum(F[a_:b_]) / PT * 100
    zrows += (f'<tr><th><span class="dot {col[n_]}"></span>{n_}</th><td>{a_ + 1:,}~{b_:,}위</td><td>{b_ - a_:,}</td><td>{sh:.1f}%p</td><td>{sum(F[:b_]) / PT * 100:.1f}%</td>'
              f'<td>{sh / (b_ - a_) * 100:.1f}</td><td class="grp">{known(b_):.1f}%</td></tr>')
bars = ('<div class="bars" style="margin-top:6px"><span class="lab">낱말 수</span><div class="bar">' + ''.join(f'<span class="{col[n_]}" style="flex:{b_ - a_}" title="{n_}"></span>' for n_, a_, b_ in ZR)
        + f'<span class="rest" style="flex:{POP - E3}"></span></div><span class="lab">덮는 몫</span><div class="bar">'
        + ''.join(f'<span class="{col[n_]}" style="flex:{sum(F[a_:b_]) / PT * 100:.1f}" title="{n_}"><b>{n_}</b></span>' for n_, a_, b_ in ZR)
        + f'<span class="rest" style="flex:{(1 - sum(F[:E3]) / PT) * 100:.1f}"></span></div></div>')
opt = ''
for n in (2000, 3000, 5000):
    c = cuts(n); pt = sum(F[:n])
    opt += (f'<tr><th>상위 {n:,}개{" ← 이 페이지" if n == POP else ""}</th>' + ''.join(f'<td>{x:,}</td>' for x in c[1:])
            + f'<td>{c[4]:,}</td><td>{sum(F[:c[4]]) / TOT * 100:.1f}%</td><td>{pt / TOT * 100:.1f}%</td></tr>')
seg = lambda a_, b_: [w for w in WORDS[a_:b_] if not w.startswith(('-', 'V:', 'N:', '소유'))]
suf = lambda a_, b_: sum(w.startswith(('-', 'V:', 'N:', '소유')) for w in WORDS[a_:b_])
ex = lambda a_, b_, pick: ' · '.join(w for w in pick if w in WORDS[a_:b_]) or ' · '.join(seg(a_, b_)[:8])
FEAT = [
    ('L0', '말의 뼈대', f'관사·부정·대답·대명사와 문장을 잇는 말, 그리고 격·소유·복수 접미사와 동사 어미. {B}개 가운데 {suf(0, B)}개가 접미사·어미입니다. 낱말 하나가 {F[0]:,}~{F[B - 1]:,}번 나옵니다. 「무언가·아무것도·매우·잘」 같은 틀 낱말과 가장 흔한 동사 몇 개도 들어 있습니다. 여기까지가 「자주 쓰는 문장」으로 배우는 범위입니다.', ex(0, B, ['nem', 'van', 'hogy', 'ez', 'tud', 'kell', '-t', '-ban/-ben', '-val/-vel', 'valami', 'akkor', 'szeret', 'ember', 'néz', 'nincs', 'jól', 'csinál', 'semmi', 'nagyon', 'beszél'])),
    ('L1', '기본 동사·형용사', f'믿다·생각하다·기다리다 같은 기본 동사, 때·장소·사람을 말하는 낱말, 인사와 맞장구. 접미사·어미가 {suf(B, E1)}개 더 나옵니다. {F[B]:,}~{F[E1 - 1]:,}번.', ex(B, E1, ['hisz', 'gondol', 'vár', 'köszön', 'kér', 'idő', 'nap', 'talán', 'holnap', 'eszik', 'haza'])),
    ('L2', '생활 낱말', f'집·돈·일·사람 사이를 말하는 낱말과 접두사가 붙은 동사(meg-·el-·vissza-). {F[E1]:,}~{F[E2 - 1]:,}번.', ex(E1, E2, ['boldog', 'fizet', 'ajtó', 'hónap', 'kocsi', 'orvos', 'ruha', 'víz', 'megért', 'elfelejt', 'visszatér'])),
    ('L3', '장면 낱말', f'장면마다 다른 물건·직업·감정 이름. {F[E2]:,}~{F[E3 - 1]:,}번이라 회화 한 편에 한두 번만 나옵니다. 영화 대사에서 온 낱말(경찰·감옥·폭탄)이 섞여 있어 가르칠 낱말을 한 번 골라야 합니다.', ex(E2, E3, ['autó', 'film', 'kutya', 'kórház', 'ország', 'vélemény', 'étel', 'emlék', 'kedvenc', 'meglepetés', 'rendőr'])),
]
frow = ''.join(f'<tr><th><span class="dot {col[n]}"></span>{n}</th><td class="tx"><b>{t}</b></td><td class="tx">{d}</td><td class="tx" lang="hu">{e(x)}</td></tr>' for n, t, d, x in FEAT)


def tile(i, w, out=False):
    m = LAB.get(w) or {}; st = status(w)
    if out: return f'<li class="x"><span class="rk">{i}</span><span class="vi" lang="hu">{e(name(w))}</span></li>'
    x = ' class="x"' if st != '학습' else ''
    ko = st if st != '학습' else (m.get('ko') or ('동사 어미' if w.startswith('V:') else '접미사' if w.startswith('N:') else ''))
    return f'<li{x}><span class="rk">{i}</span><span class="vi" lang="hu">{e(name(w))}</span><span class="rd">{e(m.get("reading", ""))}</span><span class="ko">{e(ko)}</span></li>'


lists = ''
for n_, a_, b_ in ZR:
    ws = WORDS[a_:b_]; exn = sum(status(w) != '학습' for w in ws)
    lists += (f'<details class="lv"><summary><span class="dot {col[n_]}"></span><b>{n_}</b><span class="sm">{a_ + 1:,}~{b_:,}위 · 학습 {len(ws) - exn:,}개' + (f' · 제외 {exn}개' if exn else '')
              + '</span></summary><ul class="tiles">' + ''.join(tile(a_ + k + 1, w) for k, w in enumerate(ws)) + '</ul></details>')
lists += (f'<details class="lv"><summary><span class="dot c4"></span><b>학습범위 밖</b><span class="sm">{E3 + 1:,}위~ · {len(WORDS) - E3:,}개 · 지우지 않고 둠(앞 400개만 보임)</span></summary><ul class="tiles">'
          + ''.join(tile(E3 + k + 1, w, True) for k, w in enumerate(WORDS[E3:E3 + 400])) + '</ul></details>')
sents = ''; k = 0
flat = [x for st in L0S['sets'] for x in st['sentences']]
for d0 in range(0, len(flat), 20):
    part = flat[d0:d0 + 20]
    sents += (f'<details class="lv"><summary><b>{d0 // 20 + 1}일차</b><span class="sm">{d0 + 1}~{d0 + len(part)}번</span></summary><ul class="tiles" style="grid-template-columns:repeat(auto-fill,minmax(200px,1fr))">'
              + ''.join(f'<li><span class="rk">{d0 + j + 1}</span><span class="vi" lang="hu">{e(x["hu"])}</span><span class="rd">{e(x["rd"])}</span><span class="ko">{e(x["ko"])}</span></li>' for j, x in enumerate(part)) + '</ul></details>')
domk = [k for k in ('여행', '생활', '연애', '친구·문화', '일·공부') if k in dom]
drows = ''.join(f'<tr><th>{k}</th>' + ''.join(f'<td>{dom[k].get(r, 0)}</td>' for r in ('R1', 'R2', 'R3')) + f'<td>{sum(dom[k].values())}</td></tr>' for k in domk)
# 새 회화 진행(12-03 방식: Claude 밑글 → 젬마 변형 → Claude 가 줄마다 고르고 살림 → Gemini 검수 → 저장소에만 보관)
G_ = f'{R}/data/review/gem_shadow'
def _src(l):
    c = {'G': 0, 'C': 0, 'B': 0}
    for i in NEWD[l]:
        m = re.search(r'^src: (.*)$', open(f'{G_}/final/{i}.md', encoding='utf-8').read(), re.M)
        for x in (m.group(1) if m else ''):
            if x in 'GCB': c[x] += 1
    return c
def _rev(l):
    n = k = 0
    for i in NEWD[l]:
        f = f'{G_}/gemini_review/{i}.md'
        if os.path.exists(f): k += 1; n += sum(1 for x in open(f, encoding='utf-8') if ' | ' in x and not x.startswith(('<!--', '===')))
    return k, n
try: APPL = json.load(open(f'{G_}/review_applied.json', encoding='utf-8'))
except Exception: APPL = {}
try: COV = json.load(open(f'{G_}/coverage.json', encoding='utf-8'))
except Exception: COV = {'episodes': 0, 'zones': []}
def _nrow(l):
    c = _src(l); k, n = _rev(l); t = max(sum(c.values()), 1)
    return (f'<tr><th><span class="dot {col[l]}"></span>{l}</th><td>{GOAL[l][2]}편</td><td class="m">{meter(len(NEWD[l]), GOAL[l][2], col[l])}</td>'
            f'<td>{c["G"]}<span class="sub">{c["G"] / t * 100:.0f}%</span></td><td>{c["C"]}<span class="sub">{c["C"] / t * 100:.0f}%</span></td><td>{c["B"]}<span class="sub">{c["B"] / t * 100:.0f}%</span></td>'
            f'<td class="m">{meter(k, max(len(NEWD[l]), 1), col[l])}</td><td>{n}</td><td>{APPL.get(l, "—")}</td><td>{len(NEWD[l])}</td></tr>')
NEWSEC = ('<section><h2>새 회화 진행</h2><div class="tw"><table><thead><tr><th>레벨</th><th>목표</th><th style="text-align:left">확정한 편</th><th>젬마 그대로(줄)</th><th>젬마를 고침(줄)</th><th>밑글(줄)</th>'
          '<th style="text-align:left">Gemini 검수한 편</th><th>Gemini 지적</th><th>반영</th><th>앱에 넣은 편</th></tr></thead><tbody>' + ''.join(_nrow(l) for l in ('L1', 'L2')) + '</tbody></table></div>'
          '<p class="mut" style="margin-top:10px">쓰는 법(12-03): Claude 가 밑글을 쓰고, GB10 의 젬마가 줄마다 두 가지로 바꿔 말하고, Claude 가 줄마다 고릅니다 — 젬마 문장을 그대로 쓰거나, 틀린 낱말·빠진 핵심 표현만 고쳐 살리거나, 쓸 변형이 없으면 밑글을 둡니다. 그다음 Gemini 가 편마다 검수하고 맞는 지적만 반영합니다. '
          '확정한 50편은 모두 앱과 서버 원고에 넣었습니다(12-03 저녁, 빌드 46). 음성은 아직 없어 기기 음성으로 나옵니다. 그전에 다른 방식으로 받아 둔 11편은 쓰지 않고 같은 장면을 이 방식으로 다시 썼습니다. 학습자 이름은 John 입니다.</p>'
          f'<h2 style="margin-top:22px">절벽구간 커버률 — 새 회화 {COV["episodes"]}편</h2><div class="tw"><table><thead><tr><th>구간</th><th>낱말 수</th><th>회화에 나온 수</th><th style="text-align:left">커버률</th></tr></thead><tbody>'
          + ''.join(f'<tr><th><span class="dot {col[z["zone"]]}"></span>{z["zone"]}</th><td>{z["words"]:,}</td><td>{z["hit"]:,}</td><td class="m">{meter(z["hit"], z["words"], col[z["zone"]])}</td></tr>' for z in COV['zones'])
          + '</tbody></table></div><p class="mut" style="margin-top:10px">새 회화의 대사에 한 번이라도 나온 구간 낱말의 수입니다(원형·접미사 단위, 이름 제외). 옛 회화 150편과 「자주 쓰는 문장」은 이 표에 넣지 않았습니다.</p></section>')
# 지금 상태 한눈에(12-03 저녁) — 화면 언어·음성·그림·빌드·정할 것. 수치는 손으로 적는다(바뀌면 여기를 고친다).
STATUS = ('<section><h2>지금 상태</h2><div class="tw"><table><thead><tr><th style="text-align:left">갈래</th><th style="text-align:left">상태</th></tr></thead><tbody>'
          '<tr><td style="text-align:left"><b>회화</b></td><td style="text-align:left"><b>다 씀 50편</b>(1단계 문자 대화 20 · 2단계 사랑 30, 536줄) — 앱과 서버 원고에 넣음. 전체 200편.</td></tr>'
          '<tr><td style="text-align:left"><b>빌드</b></td><td style="text-align:left"><b>46 끝</b> — <a href="https://apps.talkverse.uk/wIk0E/954">apps.talkverse.uk/wIk0E/954</a>(안드로이드, 12월 3일 20:29). 아이폰은 아직.</td></tr>'
          '<tr><td style="text-align:left">회화 내용</td><td style="text-align:left">앱에 든 것 205편(정규 200편 + 첫 만남 5편). 옛 150편 가운데 검수 모델이 본 것 65편, 안 본 것 85편. 새 50편은 밑글 → 바꿔쓰기 모델 → 검수 모델을 모두 거침(아래 표).</td></tr>'
          '<tr><td style="text-align:left">무료 범위</td><td style="text-align:left">L0 전부 · L1 절반(47편) · L2 5편 · L3 5편. 화면 목록 236개 = 무료 83 · 이용권 153. 잠금은 편을 여는 자리에서.</td></tr>'
          '<tr><td style="text-align:left">화면 언어</td><td style="text-align:left">22개 가운데 고름(처음 켤 때 · 프로필). 화면 문구 738개가 21개 언어로 들어 있음. 더 나은 모델로 전부 다시 옮기는 일은 11개 언어까지 하고 멈춤(앱에는 아직 옛 번역). 뜻풀이는 영어만 있고 새 50편은 뜻풀이 번역 없음. 원어민 검수 전.</td></tr>'
          '<tr><td style="text-align:left">음성</td><td style="text-align:left">녹음 있는 줄 0 — 지금은 전부 기기 음성. 녹음할 줄 1,240개를 표시만 해 둠(L0 문장 292 · 새 회화 520 · 옛 무료 회화 428). 며칠 뒤 한꺼번에 만듦.</td></tr>'
          '<tr><td style="text-align:left">낱말 그림</td><td style="text-align:left">그림 있는 낱말 0 · 없는 낱말 전부(그리지 않음 — 사용자 지시 대기). L0 문장 그림도 없음.</td></tr>'
          '<tr><td style="text-align:left">마지막 빌드</td><td style="text-align:left">안드로이드 빌드 46(12월 3일) · 서버 원고 rev 17. 아이폰은 빌드 기계 디스크 여유가 모자라 보류.</td></tr>'
          '<tr><td style="text-align:left">사용자가 정할 것</td><td style="text-align:left">① 남자 학습자 이름(John / Alex) ② 새 회화의 여자 학습자 판을 만들지 ③ 화면 문구 다시 옮기기를 이어 갈지(11/21 언어에서 멈춤) ④ 첫 출시 기준에서 남은 것(홈 차례 · 새 낱말/문법 한 장 · L0 열두 문장 흐름 · 달성 · 부록) ⑤ 옛 회화 6편의 술 대사 ⑥ 음성 예시 통과 여부(만든 뒤)</td></tr>'
          '</tbody></table></div></section>')
leg = lambda *ks: '<div class="leg">' + ''.join(f'<span><span class="dot {c}"></span>{n}</span>' for n, c in ks) + '</div>'
now = datetime.datetime.now().strftime('%Y년 %-m월 %-d일 %H:%M')
STYLE = open(f'{R}/data/review/cliff/hu_style.html', encoding='utf-8').read()
now = datetime.datetime.now().strftime('%Y년 %-m월 %-d일 %H:%M')
c0 = sum(F[:B]) / PT * 100; c1 = sum(F[:E1]) / PT * 100
page = f'''<!DOCTYPE html>
<html lang="ko"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>헝가리어 절벽구간과 진행률</title>
{STYLE}<style>a{{color:var(--c5)}}</style></head><body><main>
<header><h1>헝가리어 절벽구간과 진행률</h1>
<p class="mut">{now} 기준입니다. 헝가리어는 소수언어라 L3 까지입니다. 모집단은 상위 {POP:,}개이고, 구간은 L0 1~{B}위 · L1 ~{E1} · L2 ~{E2} · L3 ~{E3:,}위입니다. 회화는 150편, 「자주 쓰는 문장」은 {NS}개입니다.</p></header>
<section><h2>레벨의 뜻과 회화 목표</h2>
<div class="tw"><table><thead><tr><th>레벨</th><th style="text-align:left">뜻</th><th style="text-align:left">형식</th><th>지금 있는 것</th><th style="text-align:left">새로 쓰는 회화 / 목표</th><th style="text-align:left">음성</th></tr></thead><tbody>{"".join(drow(l) for l in LV)}</tbody></table></div>
<p class="mut" style="margin-top:10px">소수언어 회화 계획(12-02 확정): 새로 쓰는 회화는 L1 20편 × 8턴, L2 30편 × 12턴입니다. 지금 있는 150편은 장면을 먼저 정하고 쓴 것이라 절벽구간으로 분류하니 모두 L3 가 됐습니다(옛 초보 {oldn.get("R1", 0)} · 중급 {oldn.get("R2", 0)} · 고급 {oldn.get("R3", 0)}편). L1·L2 에 남길 기준은 그 레벨까지 낱말을 90% 이상 알고 레벨 밖 낱말이 4종 이하인 편인데, 가장 쉬운 편도 L1 낱말로는 90%에 못 미칩니다(가장 높은 편 89.6%, 가운데 편 72.5%, 레벨 밖 낱말이 가운데 편 기준 15종). 그래서 L1·L2 는 모두 새로 씁니다. 앱 화면은 아직 옛 단계 그대로이고, 새 회화 쓰기는 시작하지 않았습니다. 헝가리어는 녹음이 없어 기기 음성으로 읽습니다.</p>
<div class="tw" style="margin-top:14px"><table><thead><tr><th>L3 주제(임시)</th><th>옛 초보에서</th><th>옛 중급에서</th><th>옛 고급에서</th><th>합</th></tr></thead><tbody>{drows}</tbody></table></div>
<p class="mut" style="margin-top:10px">주제 다섯은 임시입니다(다른 언어 L4 의 묶음을 빌림 — 이름과 개수는 정해지지 않음).</p></section>
{STATUS}
{NEWSEC}
<section><h2>레벨별 낱말 목표</h2>
<div class="tw"><table><thead><tr><th>레벨</th><th>회화 편 수(지금)</th><th>회화 편 수(예정)</th><th>학습 낱말</th><th>제외</th><th>목표(95%)</th><th style="text-align:left">그 레벨까지 배우면서 만나는 낱말 / 목표</th><th>더 넣을 낱말</th><th style="text-align:left">전체 회화 어디에든 나오는 낱말</th></tr></thead><tbody>{"".join(wrow(l) for l in LV)}</tbody></table></div>
<p class="mut" style="margin-top:10px">「그 레벨까지 배우면서 만나는 낱말」은, 예를 들어 L1 줄이면 L0 문장과 L1 회화를 모두 공부한 사람이 L1 낱말 {WS["L1"]["learn"]}개 가운데 한 번이라도 본 낱말 수입니다. 지금은 L1·L2 회화가 없어 L1·L2 줄은 「자주 쓰는 문장」에서 만난 낱말뿐이고, 새 회화 50편으로 채웁니다. 헝가리어는 격·소유 접미사와 동사 어미도 낱말 하나로 셉니다. 목표 95% 는 다른 언어의 기준을 그대로 적은 것이고, 소수언어에도 둘지는 정해지지 않았습니다. 제외는 비속어만 자동으로 잡은 것입니다.</p></section>
<h1 style="margin-top:14px">절벽구간</h1>
<section><h2>구간 — L0 · L1 · L2 · L3</h2>
{bars}
<div class="tw" style="margin-top:14px"><table><thead><tr><th>구간</th><th>빈도 순위</th><th>낱말 수</th><th>덮는 몫</th><th>전체 누적</th><th>낱말 100개당 %p</th><th class="grp">지금 회화 150편에서 아는 낱말(누적)</th></tr></thead><tbody>{zrows}</tbody></table></div>
<h2 style="margin-top:22px">모집단별 견줌</h2>
<div class="tw"><table><thead><tr><th>모집단</th><th>L0 끝</th><th>L1 끝</th><th>L2 끝</th><th>L3 끝</th><th>학습 낱말 수</th><th>L3 까지가 덮는 몫(전체 말뭉치)</th><th>모집단이 덮는 몫</th></tr></thead><tbody>{opt}</tbody></table></div>
<p class="mut" style="margin-top:10px">모집단 = 이름·사전 밖 말을 뺀 원형 빈도표의 상위 N개(100%로 놓는 표 길이). 이 페이지는 상위 3,000개로 냈습니다. 견줄 값: 카자흐어 모집단 2,000 · L3 끝 915, 몽골어 5,000 · 2,130, 미얀마어 L3 끝 909. 「자주 쓰는 문장」은 1~116위를 기준으로 써서 세 안의 L0 를 모두 덮습니다.</p>
<h2 style="margin-top:22px">구간별 특징</h2><div class="tw"><table><thead><tr><th>구간</th><th style="text-align:left">성격</th><th style="text-align:left">어떤 낱말인가</th><th style="text-align:left">보기</th></tr></thead><tbody>{frow}</tbody></table></div>
<p class="mut" style="margin-top:10px">학습 범위는 1~{E3:,}위이고, 그 뒤는 학습범위 밖입니다.</p>
<p class="mut" style="margin-top:6px">끊는 법: L0는 모집단의 60%. L1은 L0를 뺀 나머지의 55%. L2 · L3는 L0 · L1을 뺀 나머지의 60%까지를 덮는 몫이 같게 둘로 나눈 것. 소수언어라 L4 는 없습니다. 세는 단위는 원형(기본형)이고, 사전에 없는 낱말(이름·외국어·오타)은 셈에서 뺐습니다 — 낱말 등장의 {info["dropped_words"] / info["words"] * 100:.1f}%.</p></section>
<section><h2>그래프 1 — L0 포함, 전체 낱말로</h2><div class="fig">{chart(0, [B, E1, E2, E3], ['c0', 'c2', 'c3', 'c5', 'c4'], 'L0 포함')}{leg(('L0', 'c0'), ('L1', 'c2'), ('L2', 'c3'), ('L3', 'c5'), ('학습범위 밖', 'c4'))}</div>
<p class="mut" style="margin-top:8px">세로는 모집단에서 차지하는 누적 몫입니다. 낱말 {B}개가 {c0:.0f}%를 덮습니다. 그래프는 모두 1,500위까지 그렸고, 그래프마다 남은 레벨을 다 표시했습니다.</p></section>
<section><h2>그래프 2 — L0 제외, {B + 1}위부터 남은 낱말로</h2><div class="fig">{chart(B, [E1, E2, E3], ['c2', 'c3', 'c5', 'c4'], 'L0 제외')}{leg(('L1', 'c2'), ('L2', 'c3'), ('L3', 'c5'), ('학습범위 밖', 'c4'))}</div>
<p class="mut" style="margin-top:8px">L0가 덮는 {c0:.0f}%를 빼고 남은 {100 - c0:.0f}%를 100%로 놓았습니다. 그 55%에 닿는 {E1}위가 L1의 끝입니다.</p></section>
<section><h2>그래프 3 — L0 · L1 제외, {E1 + 1}위부터 남은 낱말로</h2><div class="fig">{chart(E1, [E2, E3], ['c3', 'c5', 'c4'], 'L0·L1 제외')}{leg(('L2', 'c3'), ('L3', 'c5'), ('학습범위 밖', 'c4'))}</div>
<p class="mut" style="margin-top:8px">L0 · L1이 덮는 {c1:.0f}%를 빼고 남은 {100 - c1:.0f}%를 100%로 놓았습니다. 30%와 60%에서 끊어 L2 · L3가 됩니다.</p></section>
<section><h2>낱말 목록 — {E3:,}위가 기준</h2>
<p class="mut">학습 범위 안에서 가르치지 않을 낱말은 지우지 않고 「○○로 제외」라고 적었고, {E3 + 1:,}위부터는 「학습범위 밖」으로 두었습니다. 제외 표시는 비속어만 자동으로 잡은 것이라 영화 대사에서 온 낱말은 아직 남아 있습니다. 뜻이 비어 있는 낱말은 아직 뜻풀이를 만들지 않은 것입니다. 「-」로 시작하는 것은 접미사·어미입니다.</p>
<div style="margin-top:14px">{lists}</div></section>
<section><h2>L0 자주 쓰는 문장 — {NS}문장</h2>
<p class="mut">앱에 들어간 문장입니다(하루 20문장). Claude 가 쓰고 한 번 훑어 고쳤고 원어민 검수는 거치지 않았습니다. 문장 그림은 아직 없습니다.</p>
<div style="margin-top:14px">{sents}</div></section>
</main></body></html>'''
# 공개 페이지: 도구 이름을 쓰지 않는다
for _a, _b in (('GB10 의 젬마', '바꿔쓰기 모델'), ('젬마', '바꿔쓰기 모델'), ('Gemini', '검수 모델'), ('Grok', '다시쓰기 모델'), ('Claude', 'AI')):
    page = page.replace(_a, _b)
for _a, _b in (('모델가', '모델이'), ('모델 가 ', '모델이 '), ('모델 를', '모델을'), ('모델를', '모델을'), ('모델 는', '모델은'), ('모델는', '모델은'), ('모델 와', '모델과')):
    page = page.replace(_a, _b)
open(f'{R}/data/review/cliff/hu_cliff.html', 'w', encoding='utf-8').write(page)
print(POP, E5, {l: (WS[l]['learn'], WS[l]['ex'], WS[l]['upto'], WS[l]['any']) for l in LV}, len(page))
