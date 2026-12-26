"""단어표 고침(사용자 결정 2026-12-26) — 독음 규칙·뜻·뺄 낱말·잘린 꼴을 한곳에 둔다. 여러 번 돌려도 결과가 같다.
  python3 tools/word_fixes.py     # 절벽 단어·회화 단어·단어장·단어 카드·회화 낱말 칩을 고친다
build_freq_words.py 도 [DROP]·[RENAME] 을 함께 쓴다(표를 다시 만든 뒤에는 이 도구를 한 번 더 돌린다).
"""
import glob, json, os

from rd_hu import rd

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
A = lambda p: os.path.join(ROOT, 'assets/data', p)

# 카드·퀴즈에서 뺀다(순위 번호는 다시 매기지 않는다)
ROUGH = {'rohadék', 'rohadt', 'fene', 'franc', 'pofa', 'szex'}  # 거친 말·성 낱말 — 회화에 나올 수 있어 단어장(칩)에는 남긴다
JUNK = {'t', 'i', 'm', 'l', 'h', 'n', 'd',  # 글자
        'fi', 'the', 'you', 'on', 'et', 'san', 'mr', 'mrs',  # 다른 언어
        'jack', 'john', 'sam',  # 이름
        'len', 'ot', 'ch', 'áll.',  # 조각
        'ben', 'es', 'nak', 'nek', 'ban', 're', 'val', 'ra', 'as', 'ba', 'vel',  # 접미사 조각(-ban/-ben 등이 따로 있다)
        'éle', 'jele', 'belől', 'egésze', 'létez', 'folyt', 'veszik', 'üzenete', 'utolja', 'vize', '-szar', 'szükségem'}  # 바른 꼴이 표에 따로 있다
DROP = ROUGH | JUNK
# 잘린 꼴 → 바른 꼴(그림은 lib/services/art_service.dart 의 renamed 가 옛 이름으로 잇는다)
RENAME = {'dolgoz': 'dolgozik', 'csatlakoz': 'csatlakozik', 'számom': 'számomra', 'mindannyi': 'mindannyian', 'állap': 'állapot',
          'amily': 'amilyen', 'bármily': 'bármilyen', 'semmily': 'semmilyen', 'bű': 'bűn', 'éjszak': 'éjszaka',
          'egyed': 'egyedül', 'bél': 'bele'}  # 회화의 egyedül·bele 를 잘못 자른 것(개체·창자가 아님)
# 뜻 (한국어, 영어)
GLOSS = {'dolgozik': ('일하다', 'to work'), 'csatlakozik': ('합류하다', 'to join'), 'számomra': ('나에게는', 'for me'), 'mindannyian': ('모두, 전부', 'all'),
         'állapot': ('상태', 'state'), 'amilyen': ('~와 같은(관계대명사)', 'such as'), 'bármilyen': ('어떤 ~든', 'whatever'), 'semmilyen': ('아무 ~도 아닌', 'no kind of'),
         'bűn': ('죄', 'sin'), 'éjszaka': ('밤', 'night'),
         'ért': ('이해하다', 'to understand'), 'mi': ('무엇, 우리', 'what; we'), 'talál': ('찾아내다, 발견하다', 'to find'),
         'kis': ('작은 (명사 앞)', 'small (before a noun)'), 'kicsi': ('작은 (홀로 또는 서술어로)', 'small (on its own)'),
         'bán': ('후회하다, 유감으로 여기다', 'to regret'), 'elment': ('떠나갔다 (사전형: elmegy)', 'went away'),
         'félt': ('염려하다, 걱정하다', 'to fear for'), 'őrül': ('미치다', 'to go crazy'), 'hazudik': ('거짓말하다', 'to lie'),
         # 번역을 한국어 뜻 글자로 찾으므로, 글자가 같은 다른 말과 갈라 적는다(12-26) — 산다(사다/살다), 복수(여럿/앙갚음), 핵심(레벨 이름) 등
         'él': ('살다, 살아 있다', 'to live'), 'bosszú': ('복수(앙갚음)', 'revenge'), 'lényeg': ('핵심, 본질', 'essence'),
         'beszél': ('말하다, 이야기하다', 'to speak'), 'valószínűleg': ('아마, 십중팔구', 'probably'), 'rendőr': ('경찰관', 'police officer'),
         'zsaru': ('경찰관(속어)', 'cop'), 'bízik': ('믿다, 신뢰하다', 'to trust'), 'megismer': ('(사람을) 알게 되다, 사귀다', 'to get to know'),
         'szórakozik': ('재미있게 놀다', 'to have fun'), 'mind': ('모두, 전부', 'all'), 'kint': ('바깥에, 밖에서', 'outside'),
         # 뜻이 틀렸거나, 한국어가 두 가지로 읽혀 화면 언어 여럿에서 잘못 옮겨진 것(12-26) — 차다(가득/발로), 보내다(시간/물건) 등
         'vesz': ('사다', 'to buy'), 'egyedül': ('혼자', 'alone'), 'bele': ('그 안으로', 'into it'),
         'ok': ('이유, 까닭', 'reason, cause'), 'kösz': ('고마워', 'thanks'), 'elől': ('~의 앞에서부터', 'from in front of'),
         'tölt': ('채우다, (시간을) 보내다', 'to fill, to spend (time)'), 'telik': ('(시간이) 지나다, 가득 차다', 'to pass, to fill up'),
         'láthat': ('볼 수 있다', 'can see'), 'különb': ('더 나은', 'better'),
         'eb': ('개(옛말)', 'dog (archaic)'),
         'amennyi': ('~만큼', 'as much as'),  # 자기 자신을 사전형으로 적은 꼬리표를 뗌
         '-ról/-ről': ('~위에서부터·~에 대해(위에서 떠나는 격)', 'from, about (delative)')}
POS = {'őrül': 'verb', 'egyedül': 'adv', 'bele': 'adv'}
# 표기 규칙(rd_hu.py)으로는 어긋나는 것 — 줄임말·감탄사·외래어·겹쳐 나는 소리
READ = {'dr.': '도크토르', 'oh': '오', 'ah': '아', 'uh': '우', 'film': '필름', 'program': '프로그럼', 'ülj': '위이', 'nyugodj': '뉴고지', 'helyi': '헤이이', 'miss': '미스'}
# 회화 낱말 칩의 잘못 뽑힌 기본형: (표면형 또는 *, 옛 기본형) → 새 기본형(None = 칩을 뺀다)
CHIP = {('fiam', 'fi'): 'fiú', ('*', 'fi'): None, ('*', 'you'): None, ('*', 'john'): None, ('*', 'ben'): None, ('*', 'es'): None, ('*', 're'): None,
        ('*', 'len'): 'lent', ('*', 'éle'): 'él', ('*', 'egésze'): 'egész', ('*', 'üzenete'): 'üzenet', ('*', 'vize'): 'víz', ('*', 'veszik'): 'vesz', ('*', 'szükségem'): 'szükség',
        **{('*', a): b for a, b in RENAME.items()}}


# 회화 칩의 기본형 바로잡기(12-26 전수 점검) — hu 가 있으면 그 문장에서만(글자가 같은 다른 낱말: ki 누구/밖으로, hét 일곱/일주일)
CHIP.update({(r['s'], r['l'], *([r['hu']] if 'hu' in r else [])): r['new'] for r in json.load(open(os.path.join(ROOT, 'data/chip_fixes.json'), encoding='utf-8'))})


def reading(w):
    return READ.get(w.lower()) or rd(w)


def load(p):
    return json.load(open(A(p), encoding='utf-8'))


def fix(e, w):
    """낱말 하나의 독음·뜻. 접미사 토큰(-t)처럼 독음이 빈 것은 그대로."""
    e['rd'] = reading(w) if not w.startswith('-') else e.get('rd', '')
    g = GLOSS.get(w.lower())
    if g:
        e['ko'] = g[0]
        if 'en' in e: e['en'] = g[1]
    if w in POS: e['pos'] = POS[w]


def main():
    from build_freq_words import CONV, LEX, TOP, dump
    n = {}

    def count(name, a, b):
        if a != b: n[name] = n.get(name, 0) + 1

    top = load('freq/cliff_words_hu.json')
    out = []
    for e in top['words']:
        if e['word'] in DROP: n['뺌'] = n.get('뺌', 0) + 1; continue
        old = dict(e)
        e['word'] = RENAME.get(e['word'], e['word'])
        fix(e, e['word'])
        for k in ('word', 'rd', 'ko'): count(k, old[k], e[k])
        out.append(e)
    top['words'] = out
    dump(TOP, top)
    names = {e['word'] for e in out}

    lex = load('vocab/lexicon_hu.json')
    words = {}
    for w, e in lex['words'].items():
        if w in JUNK: continue
        w = RENAME.get(w, w)
        if w in words: continue  # éjszaka(3002) — 472위가 이긴다
        fix(e, w)
        words[w] = e
    lex['words'] = words
    dump(LEX, lex)

    conv = load('freq/conv_words_hu.json')
    conv['words'] = [e for e in conv['words'] if e['word'] not in names]
    for e in conv['words']: fix(e, e['word'])
    dump(CONV, conv)

    p = A('vocab/travel_words.json')
    raw = open(p, encoding='utf-8').read()
    tw = json.loads(raw)
    for th in tw['themes']:
        for s in th['sections']:
            for e in s['words']: e['rd'] = ' '.join(reading(x) for x in e['tx'].split())
    open(p, 'w', encoding='utf-8').write(json.dumps(tw, ensure_ascii=False, indent=1) + ('\n' if raw.endswith('\n') else ''))

    files = 0
    for p in sorted(glob.glob(A('dialogues/**/*.json'), recursive=True)):
        raw = open(p, encoding='utf-8').read()
        d = json.loads(raw)
        hit = 0

        def walk(o):
            nonlocal hit
            if isinstance(o, dict):
                for k in ('lemmas', 'lemmas_f'):
                    if not isinstance(o.get(k), list): continue
                    new = []
                    hu = (o.get('hu_f') if k == 'lemmas_f' else None) or o.get('hu') or o.get('es') or ''
                    for l in o[k]:
                        low = l[0].lower()
                        key = next((x for x in ((low, l[1], hu), (low, l[1]), (l[0], l[1]), ('*', l[1])) if x in CHIP), None)
                        if key is None: new.append(l); continue
                        hit += 1
                        b = CHIP[key]
                        if b: new.append([l[0], b, *([reading(b)] if len(l) > 2 else [])])
                    o[k] = new
                for v in o.values(): walk(v)
            elif isinstance(o, list):
                for v in o: walk(v)
        walk(d)
        if hit:
            files += 1
            n['칩'] = n.get('칩', 0) + hit
            for kw in ({'indent': 1}, {'indent': 2}, {'indent': 0}, {}, {'separators': (',', ':')}):
                if json.dumps(json.loads(raw), ensure_ascii=False, **kw).strip() == raw.strip(): break
            else: raise SystemExit(f'들여쓰기를 알 수 없음 {p}')
            open(p, 'w', encoding='utf-8').write(json.dumps(d, ensure_ascii=False, **kw) + ('\n' if raw.endswith('\n') else ''))
    print(n, '회화 파일', files, '· 절벽', len(out), '· 단어장', len(words), '· 회화 단어', len(conv['words']))


if __name__ == '__main__':
    main()
