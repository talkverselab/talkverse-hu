"""헝가리어 절벽(형태소 단위, 일본어 방식에 맞춘 근사) — 공개 자막 말뭉치 표본.
토큰 = 기본형 1개 + 꼬리(낱말 − 기본형)를 접미사 목록으로 나눈 것(격 접미사는 모음조화 짝을 하나로, 소유·복수 각각 1개,
목록에 없는 나머지 꼬리 = 동사 어미 등 1개). 숫자·문장부호 제외, 문장 첫 낱말이 아닌 대문자 시작 낱말(고유명사 추정) 제외.
사용: python tools/freq/hu_morph_cliff.py <sample.txt> <out_prefix>
"""
import collections, json, re, sys
from functools import lru_cache

import simplemma

WORD = re.compile(r"[A-Za-zÁÉÍÓÖŐÚÜŰáéíóöőúüű]+")
# 끝에서부터 떼는 순서: 격 → 소유 → 복수. (모양, 이름)
CASE = [
    ('ból', '-ból/-ből'), ('ből', '-ból/-ből'), ('ról', '-ról/-ről'), ('ről', '-ról/-ről'), ('tól', '-tól/-től'), ('től', '-tól/-től'),
    ('nál', '-nál/-nél'), ('nél', '-nál/-nél'), ('hoz', '-hoz/-hez/-höz'), ('hez', '-hoz/-hez/-höz'), ('höz', '-hoz/-hez/-höz'),
    ('ban', '-ban/-ben'), ('ben', '-ban/-ben'), ('nak', '-nak/-nek'), ('nek', '-nak/-nek'), ('val', '-val/-vel'), ('vel', '-val/-vel'),
    ('ként', '-ként'), ('kor', '-kor'), ('ért', '-ért'), ('ba', '-ba/-be'), ('be', '-ba/-be'), ('ra', '-ra/-re'), ('re', '-ra/-re'),
    ('vá', '-vá/-vé'), ('vé', '-vá/-vé'), ('ig', '-ig'), ('on', '-on/-en/-ön'), ('en', '-on/-en/-ön'), ('ön', '-on/-en/-ön'),
    ('t', '-t (목적격)'),
]
POSS = [('juk', '소유 3복'), ('jük', '소유 3복'), ('uk', '소유 3복'), ('ük', '소유 3복'), ('tok', '소유 2복'), ('tek', '소유 2복'), ('tök', '소유 2복'),
        ('nk', '소유 1복'), ('ja', '소유 3단'), ('je', '소유 3단'), ('m', '소유 1단'), ('d', '소유 2단'), ('a', '소유 3단'), ('e', '소유 3단')]
PLUR = [('k', '-k (복수)'), ('i', '-i (소유 복수)')]
LINK = 'aáeéoóöőuúüűij'


def lem(w):
    return simplemma.lemmatize(w, lang='hu').lower()


@lru_cache(maxsize=None)
def is_verb(lm):
    # 기본형 + -ni(부정사)가 다시 그 기본형으로 돌아오면 동사로 본다(사전형 = 현재 3인칭 단수)
    stem = lm[:-2] if lm.endswith('ik') else lm
    return any(simplemma.is_known(stem + s, lang='hu') and lem(stem + s) == lm for s in ('ni', 'ani', 'eni'))
    # -ni 형이 사전에 실제로 있어야 동사(모르는 낱말은 규칙으로 -ni 를 떼어 버려 명사가 동사로 잡혔다)


@lru_cache(maxsize=None)
def lemma(w):
    l1 = lem(w)
    if l1 == w or is_verb(l1):
        return l1
    l2 = lem(l1)  # barátommal → barátom → barát (소유가 남은 경우 한 번 더)
    if l2 != l1 and len(l2) >= 2 and l1.startswith(l2[:-1]) and len(l1) - len(l2) <= 4:
        return l2
    return l1


def norm(t):
    """동사 어미 모양을 모음조화 짝 하나로(o/e/ö → o, a/e → a 계열) — 같은 어미가 두세 종으로 갈라지지 않게."""
    return t.translate(str.maketrans({'e': 'a', 'é': 'á', 'ö': 'o', 'ő': 'ó', 'ü': 'u', 'ű': 'ú'}))


# 변환기가 잘못 자르는 잦은 기능어는 그대로 둔다(igen → ige + n 등)
KEEP = {'igen', 'nincs', 'sincs', 'nincsen', 'semmi', 'senki', 'soha', 'tessék', 'persze', 'kérem', 'szia', 'helló', 'jaj', 'oké'}


@lru_cache(maxsize=None)
def split(w):
    if w in KEEP:
        return (w,)
    lm = lemma(w)
    if lm == w:
        return (lm,)
    p = 0
    while p < min(len(w), len(lm)) and w[p] == lm[p]:
        p += 1
    if is_verb(lm):
        tail = w[p:]
        return (lm, 'V:' + norm(tail)) if tail else (lm,)  # 동사 어미 묶음 = 1토큰
    if p < max(2, len(lm) - 1):
        return (lm,)  # 어간이 크게 바뀐 불규칙 명사형 — 기본형만
    tail = w[p:]
    out = []
    # 자음 뒤 도구격·변화격은 자음이 겹친다(barát-om-mal, ház-zá) — 겹친 자음 하나는 앞에 남긴다
    m = re.search(r'([bcdfghjklmnprstvzy])\1([aáeé]l)$', tail) or re.search(r'([bcdfghjklmnprstvzy])\1([áé])$', tail)
    if not m and len(tail) in (2, 3) and tail[0] == lm[-1] and re.fullmatch(r'.([aáeé]l|[áé])', tail):
        # 어간 끝 자음이 그대로 겹친 경우(tej-jel, ház-zal, ház-zá)
        out.insert(0, '-val/-vel' if tail.endswith('l') else '-vá/-vé')
        return (lm, *out)
    if m:
        out.insert(0, '-val/-vel' if m.group(2).endswith('l') else '-vá/-vé')
        tail = tail[:m.start() + 1]
        lm_tail = True
    for table in (CASE if not m else [], POSS, PLUR):
        for form, name in table:
            if tail.endswith(form):
                out.insert(0, name)
                tail = tail[:-len(form)]
                if table is not PLUR:
                    tail = tail.rstrip(LINK) if table is CASE else tail
                break
    if tail.strip(LINK):
        out.insert(0, 'N:' + norm(tail))  # 목록에 없는 명사 꼬리
    return (lm, *out)


def main(src, out):
    cnt = collections.Counter()
    lines = words = 0
    for line in open(src, encoding='utf-8'):
        ws = WORD.findall(line)
        if not ws:
            continue
        lines += 1
        for i, w in enumerate(ws):
            if i > 0 and w[0].isupper():
                continue  # 고유명사 추정
            words += 1
            for t in split(w.lower()):
                if t:
                    cnt[t] += 1
    total = sum(cnt.values())
    ranked = cnt.most_common()
    cum = 0
    th = {'R1': .55, 'R2': .60, 'R3': .70, 'R4': .80}
    cut, cov = {}, {}
    for i, (w, n) in enumerate(ranked, 1):
        cum += n
        for k, v in th.items():
            if k not in cut and cum / total >= v:
                cut[k] = i
        if i in (100, 500, 1000, 1500, 2500):
            cov[i] = round(cum / total * 100, 1)
    res = {'lines': lines, 'word_tokens': words, 'morph_tokens': total, 'types': len(cnt), 'cut': cut, 'coverage': cov, 'top60': ranked[:60]}
    json.dump(res, open(out + '_result.json', 'w'), ensure_ascii=False, indent=1)
    with open(out + '_ranked.tsv', 'w', encoding='utf-8') as f:
        for i, (w, n) in enumerate(ranked, 1):
            f.write(f'{i}\t{w}\t{n}\n')
    print(json.dumps({k: v for k, v in res.items() if k != 'top60'}, ensure_ascii=False))
    print(res['top60'])




# ── 원형 기준 정리(2026-12-01 「반드시 원형으로 묶어 센다」) ─────────────────────────────
# ① 사전에 없는 낱말은 명령형·겹자음 규칙과 l→I(글자 인식 오류)로 기본형을 한 번 더 찾고, 그래도 없으면 셈에서 뺀다(이름·외국어·오타).
# ② 동사 어미 묶음(V:)·명사 꼬리(N:)는 여러 기본형에 두루 붙는 것만 접미사로 세고(서로 다른 기본형 MIN_STEMS 개 이상),
#    나머지는 잘못 쪼개진 것으로 보아 기본형에 합친다(따로 세지 않는다).
MIN_STEMS = 30
_IMP = sorted(['j', 'jál', 'jél', 'd', 'jad', 'jed', 'jon', 'jen', 'jön', 'junk', 'jünk', 'jatok', 'jetek', 'játok', 'jétek', 'janak', 'jenek',
               'ják', 'jék', 'ja', 'je', 'juk', 'jük', 'jam', 'jem', 'jak', 'jek', 'játok'], key=len, reverse=True)
_SIB = sorted(['', 'a', 'e', 'ák', 'ék', 'unk', 'ünk', 'atok', 'etek', 'anak', 'enek', 'am', 'em', 'ál', 'él', 'ad', 'ed', 'uk', 'ük', 'átok', 'étek', 'on', 'en', 'ak', 'ek'], key=len, reverse=True)


# 사전에 빠진 흔한 입말(이름·외국어 아님)
KEEP2 = {'mintha', 'nyugi', 'hello', 'odakint', 'odabent', 'idekint', 'idebent', 'odafent', 'odalent', 'bocs', 'köszi', 'légyszi', 'szióka', 'hé', 'hű', 'ó', 'ja'}


def known(w):
    return w in KEEP or w in KEEP2 or simplemma.is_known(w, lang='hu')


@lru_cache(maxsize=None)
def recover(w):
    """사전에 없는 꼴 → 기본형(못 찾으면 None)."""
    cands = []
    for e in _IMP:
        if w.endswith(e) and len(w) - len(e) >= 2:
            cands.append(w[:-len(e)])
    for e in _SIB:
        for dbl, one in (('ss', 't'), ('ss', 's'), ('zz', 'z'), ('ssz', 'sz'), ('ddj', 'd'), ('ggy', 'gy'), ('lj', 'l'), ('nj', 'n')):
            if w.endswith(dbl + e) and len(w) - len(dbl + e) >= 1:
                cands.append(w[:len(w) - len(dbl + e)] + one)
        if e and w.endswith('sd') is False:
            pass
    if w.endswith('sd'):
        cands.append(w[:-2] + 't')
    if w.endswith('dd'):
        cands.append(w[:-2])
    for st in cands:
        for form in (st, st + 'ik'):
            if simplemma.is_known(form, lang='hu'):
                lm = lem(form)
                if is_verb(lm):
                    return lm
    if w.startswith('l') and len(w) > 2 and known('i' + w[1:]):
        return 'i' + w[1:] if ('i' + w[1:]) in KEEP else lem('i' + w[1:])
    return None


@lru_cache(maxsize=None)
def split2(w):
    """원형 기준 쪼개기: (기본형, 접미사…) 또는 () = 셈에서 뺌."""
    t = split(w)
    lm = t[0]
    if not known(lm):
        r = recover(w)
        return (r,) if r else ()
    return t


def count(src):
    cnt = collections.Counter(); stems = collections.defaultdict(set)
    words = dropped = 0; drop = collections.Counter()
    for line in open(src, encoding='utf-8'):
        ws = WORD.findall(line)
        for i, w in enumerate(ws):
            if i > 0 and w[0].isupper():
                continue
            words += 1
            t = split2(w.lower())
            if not t:
                dropped += 1; drop[w.lower()] += 1
                continue
            for x in t:
                if x:
                    cnt[x] += 1
                    if x[:2] in ('V:', 'N:'):
                        stems[x].add(t[0])
    keep = {x for x, s in stems.items() if len(s) >= MIN_STEMS}
    merged = sum(n for x, n in cnt.items() if x[:2] in ('V:', 'N:') and x not in keep)
    cnt = collections.Counter({x: n for x, n in cnt.items() if x[:2] not in ('V:', 'N:') or x in keep})
    return cnt, keep, {'words': words, 'dropped_words': dropped, 'dropped_types': len(drop), 'merged_tail_tokens': merged,
                       'kept_endings': len(keep), 'top_dropped': drop.most_common(40)}


def main2(src, out):
    import csv
    cnt, keep, info = count(src)
    with open(out + '_freq.csv', 'w', newline='', encoding='utf-8') as f:
        w = csv.writer(f); w.writerow(['word', 'freq']); w.writerows(cnt.most_common())
    info['types'] = len(cnt); info['tokens'] = sum(cnt.values())
    json.dump({**info, 'keep': sorted(keep)}, open(out + '_info.json', 'w', encoding='utf-8'), ensure_ascii=False)
    print(json.dumps(info, ensure_ascii=False))


if __name__ == '__main__' and len(sys.argv) > 3 and sys.argv[3] == '--lemma':
    main2(sys.argv[1], sys.argv[2])
elif __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
