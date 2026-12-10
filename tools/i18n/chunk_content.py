#!/usr/bin/env python3
"""회화·낱말 뜻풀이 번역용 번호 묶음 만들기와 합치기.

  python3 tools/i18n/chunk_content.py make            # content_src 의 문장·낱말·회화를 번호 묶음 m01… 로(data/i18n/content_num/src/)
  python3 tools/i18n/chunk_content.py merge-g <코드>…  # 문법·언어감각 설명 묶음(content_num/src_g/g01.json) 합치기
  python3 tools/i18n/chunk_content.py merge <코드>…    # data/i18n/content_num/<코드>/m??.json {"번호": "번역"} → content_tr/<코드>/m??.json {한국어: 번역}

make 는 영어처럼 이미 옮긴 언어가 있으면 그 언어에 빠진 것만 담은 묶음(src_<코드>/)도 만든다.
merge 검사: 번호 집합 · 자리표 · 한글/자모 0. 어긋나면 그 묶음은 합치지 않고 알린다.
"""
import json
import re
import sys
from pathlib import Path

R = Path(__file__).resolve().parents[2] / 'data/i18n'
AREAS = ['sentences', 'vocab', 'freq', 'dialogues']
HAN = re.compile('[가-힣ㄱ-ㅎㅏ-ㅣ]')
PH = re.compile(r'\{[^{}]*\}')
SIZE = 600


def rows():
    return [x for a in AREAS for x in json.loads((R / f'content_src/{a}.json').read_text(encoding='utf-8'))]


def done(code):
    d = {}
    for p in (R / 'content_tr' / code).glob('*.json'):
        d.update(json.loads(p.read_text(encoding='utf-8')))
    return d


def write(dst, items, prefix):
    dst.mkdir(parents=True, exist_ok=True)
    for i in range(0, len(items), SIZE):
        part = items[i:i + SIZE]
        out = [{'n': n + 1, 'ko': x['ko'], **({'hu': x['vi']} if 'vi' in x else {})} for n, x in enumerate(part)]
        (dst / f'{prefix}{i // SIZE + 1:02d}.json').write_text(json.dumps(out, ensure_ascii=False, indent=0) + '\n', encoding='utf-8')
    print(dst.name, len(items), '항목', (len(items) + SIZE - 1) // SIZE, '묶음')


def ph_key(x):
    return '|' + x.rsplit('|', 1)[1] if '|' in x else x


def merge(code, src=None):
    ok = bad = 0
    if src is None:
        src = R / f'content_num/src_{code}'
    if not src.exists():
        src = R / 'content_num/src'
    for p in sorted(src.glob('*.json')):
        items = json.loads(p.read_text(encoding='utf-8'))
        f = R / f'content_num/{code}/{p.name}'
        if not f.exists():
            print(code, p.stem, '없음'); bad += 1; continue
        try:
            tr = json.loads(f.read_text(encoding='utf-8'))
        except ValueError as e:
            print(code, p.stem, 'JSON 오류', e); bad += 1; continue
        err = []
        if set(tr) != {str(x['n']) for x in items}:
            want = {str(x['n']) for x in items}
            err.append(f'번호 빠짐 {sorted(want - set(tr), key=int)[:8]} 남음 {sorted(set(tr) - want)[:8]}')
        for x in items:
            v = tr.get(str(x['n']), '')
            if not v:
                continue
            if HAN.search(PH.sub('', v)): err.append(f'{x["n"]} 한글')
            if sorted(map(ph_key, PH.findall(x['ko']))) != sorted(map(ph_key, PH.findall(v))): err.append(f'{x["n"]} 자리표')
        empty = sum(1 for v in tr.values() if not v)
        if empty > len(items) * 0.03:
            err.append(f'빈 값 {empty}')
        if err:
            print(code, p.stem, '✗', len(err), err[:12]); bad += 1; continue
        out = R / f'content_tr/{code}'
        out.mkdir(parents=True, exist_ok=True)
        (out / p.name).write_text(json.dumps({x['ko']: tr[str(x['n'])] for x in items}, ensure_ascii=False, indent=0) + '\n', encoding='utf-8')
        ok += 1
    print(code, '합침', ok, '묶음 · 문제', bad)


if __name__ == '__main__':
    if sys.argv[1] == 'make':
        all_rows = rows()
        write(R / 'content_num/src', all_rows, 'm')
        for d in sorted((R / 'content_tr').iterdir()):
            have = done(d.name)
            miss = [x for x in all_rows if x['ko'] not in have]
            if len(miss) < len(all_rows) / 2:
                write(R / f'content_num/src_{d.name}', miss, 'm')
    elif sys.argv[1] == 'merge-g':
        # 문법·언어감각 설명(content_src/grammar.json) + 나중에 바뀐 대사 몇 줄 — 묶음 content_num/src_g/g01.json
        for c in sys.argv[2:]:
            merge(c, R / 'content_num/src_g')
    else:
        for c in sys.argv[2:]:
            merge(c)
