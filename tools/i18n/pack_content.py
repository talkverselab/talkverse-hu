#!/usr/bin/env python3
"""학습 자료 뜻풀이 번역 원고 → 서버 묶음.

  python3 tools/i18n/pack_content.py            # 묶음만 만들어 수를 본다(build/i18n_content/<코드>.json)
  python3 tools/i18n/pack_content.py --upload   # 서버 script/hu/i18n_content/<코드>.json 에 올린다

원고 = data/i18n/content_tr/<코드>/*.json {한국어: 번역}. 앱(lib/core/ui_lang.dart)은 고른 언어의 묶음만 받아
화면 문구 묶음 뒤에 얹는다. 그래서 화면 문구와 같은 키는 뺀다(화면 문구가 이긴다).
`{name}` 이 든 문장은 앱이 이름을 넣은 뒤에 그리므로 틀(t)로 보낸다.
"""
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
HAN = re.compile('[가-힣ㄱ-ㅎㅏ-ㅣ]')
PH = re.compile(r'\{[^{}]*\}')


def ph_key(x):
    # {낱말|번호} 색칠 표시는 안의 낱말이 번역되므로 번호만 견준다
    return '|' + x.rsplit('|', 1)[1] if '|' in x else x


def main():
    ui = set(json.loads((ROOT / 'data/i18n/ui_src.json').read_text(encoding='utf-8'))['s'])
    # 낱말 화면(절벽 단어·회화 단어·단어 퀴즈)에 나오는 낱말 뜻 — 화면 문구와 겹치면 "c" 칸에 따로 싣는다(「나」= Me / I)
    words = set()
    for name in ('cliff_words_hu.json', 'conv_words_hu.json'):
        words |= {w.get('ko', '') for w in json.loads((ROOT / 'assets/data/freq' / name).read_text(encoding='utf-8'))['words']}
    def _walk(x):
        if isinstance(x, dict):
            if 'ko' in x and 'tx' in x: words.add(x['ko'])
            for v in x.values(): _walk(v)
        elif isinstance(x, list):
            for v in x: _walk(v)
    for name in ('travel_words.json', 'travel_expressions.json'):  # 단어 카드·주제별 단어와 표현
        _walk(json.loads((ROOT / 'assets/data/vocab' / name).read_text(encoding='utf-8')))
    words |= {w.get('ko', '') for w in json.loads((ROOT / 'assets/data/vocab/lexicon_hu.json').read_text(encoding='utf-8'))['words'].values()}  # 회화 낱말 칩·낱말 창
    out_dir = ROOT / 'build/i18n_content'
    out_dir.mkdir(parents=True, exist_ok=True)
    for d in sorted((ROOT / 'data/i18n/content_tr').iterdir()):
        if not d.is_dir(): continue
        s, t, c, empty, han, ph = {}, [], {}, 0, 0, 0
        for p in sorted(d.glob('*.json')):
            for ko, tr in json.loads(p.read_text(encoding='utf-8')).items():
                if ko in ui:
                    # 화면 문구가 이긴다. 다만 낱말 뜻은 따로 실어 낱말 화면에서만 쓴다
                    if ko in words and tr and not HAN.search(tr): c[ko] = tr
                    continue
                if not tr: empty += 1; continue
                if HAN.search(PH.sub('', tr)): han += 1; continue
                if sorted(map(ph_key, PH.findall(ko))) != sorted(map(ph_key, PH.findall(tr))): ph += 1; continue
                if '{name}' in ko:
                    t.append([ko.replace('{name}', '{0}'), tr.replace('{name}', '{0}')])
                else:
                    s[ko] = tr
        if d.name == 'en':
            # 영어 뜻풀이는 다른 화면 언어에서도 밑에 깔리는데, 빌드 64까지의 앱은 먼저 읽은 틀을 쓴다 → 이름 든 문장이 어디서나 영어로 나온다.
            # 그래서 영어 이름 틀은 영어 화면에서만 읽는 화면 문구 묶음(assets/data/i18n/en.json)에 싣는다(pack_ui.py 가 이 파일을 읽는다).
            (ROOT / 'data/i18n/en_name_templates.json').write_text(json.dumps(t, ensure_ascii=False, indent=0) + '\n', encoding='utf-8')
            t = []
        f = out_dir / f'{d.name}.json'
        f.write_text(json.dumps({'s': s, 't': t, 'c': c}, ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
        print(f'{d.name}: 문장 {len(s)} · 겹친 낱말 뜻 {len(c)} · 이름 틀 {len(t)} · 빈 값 {empty} · 한글 남아 뺌 {han} · 자리표 달라 뺌 {ph} · {f.stat().st_size // 1024}KB')
        if '--upload' in sys.argv:
            r = subprocess.run(['npx', '-y', 'wrangler@4', 'r2', 'object', 'put', f'talkverse-art/script/hu/i18n_content/{d.name}.json', '--file', str(f),
                                '--content-type', 'application/json; charset=utf-8', '--remote'], cwd=ROOT, capture_output=True, text=True)
            if r.returncode != 0: sys.exit(f'올리기 실패 {d.name}\n{r.stdout[-300:]}{r.stderr[-300:]}')
            print('  올림')


if __name__ == '__main__':
    main()
