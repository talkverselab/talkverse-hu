#!/usr/bin/env python3
"""화면 문구 번역 묶음 만들기 — data/i18n/tr/<코드>.json(번역 원고) → assets/data/i18n/<코드>.json(앱·서버 원고).

  python3 tools/i18n/pack_ui.py          # 검사하고 묶음을 쓴다

검사: 원본(data/i18n/ui_src.json)에 없는 키는 버리고, 자리표가 원문과 다른 틀·한글이 남은 번역은 빼고 알린다(앱에서는 한국어로 나온다).
묶음 형식 {"s": {한국어: 번역}, "t": [[한국어 틀, 번역 틀]]} — 틀은 긴 것부터(먼저 맞는 것을 쓴다).
새 문구가 생기면 tools/i18n/extract_ui.py → 빠진 키만 번역해 tr/<코드>.json 에 더함 → 이 도구 → tools/script_publish.py --publish.
"""
import glob
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
HAN = re.compile('[가-힣ㄱ-ㅎㅏ-ㅣ]')
PH = re.compile(r'\{\d+\}')
# 코드에서는 없어졌지만 이미 깔린 앱(빌드 64까지)이 쓰는 문구 — 서버 묶음을 함께 쓰므로 빼지 않는다
KEEP = {'그림 준비 중', '나중에 — 앱 먼저 열기(뒤에서 계속 받음)'}


def main():
    src = json.loads((ROOT / 'data/i18n/ui_src.json').read_text(encoding='utf-8'))
    S, T = set(src['s']) | KEEP, set(src['t'])
    out_dir = ROOT / 'assets/data/i18n'
    out_dir.mkdir(parents=True, exist_ok=True)
    for p in sorted(glob.glob(str(ROOT / 'data/i18n/tr/*.json'))):
        code = Path(p).stem
        d = json.loads(Path(p).read_text(encoding='utf-8'))
        s = {k: v for k, v in d.get('s', {}).items() if k in S and v and not HAN.search(v) and v != k and sorted(PH.findall(k)) == sorted(PH.findall(v))}   # s 에도 trf() 틀({0}개)이 있다 — 자리표가 다르면 뺀다
        t, bad = [], 0
        for k, v in d.get('t', {}).items():
            if k not in T or not v: continue
            if sorted(PH.findall(k)) != sorted(PH.findall(v)) or HAN.search(v):
                bad += 1; continue
            t.append([k, v])
        if code == 'en':   # 회화의 이름 틀(pack_content.py 가 씀) — 까닭은 그쪽 설명
            t += json.loads((ROOT / 'data/i18n/en_name_templates.json').read_text(encoding='utf-8'))
        t.sort(key=lambda x: -len(PH.sub('', x[0])))
        han = sum(1 for k, v in d.get('s', {}).items() if k in S and v and HAN.search(v))
        (out_dir / f'{code}.json').write_text(json.dumps({'s': s, 't': t}, ensure_ascii=False, separators=(',', ':')) + '\n', encoding='utf-8')
        print(f'{code}: 문장 {len(s)}/{len(S)} · 틀 {len(t)}/{len(T)} · 뺀 틀 {bad} · 한글 남아 뺀 문장 {han}')


if __name__ == '__main__':
    main()
