#!/usr/bin/env python3
"""공용 화면 문구 번역표를 data/i18n/tr/<코드>.json 에 맞춘다.

  python3 tools/i18n/apply_menu.py          # 맞춘 뒤 pack_ui.py 를 돌린다

표 = ~/talkverse/_shared/menu/ — shared/<코드>.json 먼저, app/hu/<코드>.json 이 우선.
값이 "" 인 문구와 표에 없는 문구는 지금 번역을 그대로 둔다. 자리표가 원문과 다르거나 한글이 남은 표 값은 쓰지 않고 알린다.
"""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MENU = Path.home() / 'talkverse/_shared/menu'
HAN = re.compile('[가-힣ㄱ-ㅎㅏ-ㅣ]')
PH = re.compile(r'\{\d+\}')


def main():
    src = json.loads((ROOT / 'data/i18n/ui_src.json').read_text(encoding='utf-8'))
    for p in sorted((ROOT / 'data/i18n/tr').glob('*.json')):
        code = p.stem
        if not (MENU / 'shared' / f'{code}.json').exists():
            print(f'{code}: 표 없음 — 그대로')
            continue
        tab = {}
        for f in (MENU / 'shared' / f'{code}.json', MENU / 'app/hu' / f'{code}.json'):
            if f.exists():
                tab.update(json.loads(f.read_text(encoding='utf-8')))
        d = json.loads(p.read_text(encoding='utf-8'))
        changed, bad = 0, []
        for sec in ('s', 't'):
            cur = d.setdefault(sec, {})
            for k in src[sec]:
                v = tab.get(k)
                if not v or cur.get(k) == v:
                    continue
                if sorted(PH.findall(k)) != sorted(PH.findall(v)) or HAN.search(v):
                    bad.append((k, v))
                    continue
                cur[k] = v
                changed += 1
        p.write_text(json.dumps(d, ensure_ascii=False, indent=0) + '\n', encoding='utf-8')
        miss = [k for sec in ('s', 't') for k in src[sec] if not d[sec].get(k) and not k.startswith(('ContentSync', 'ScriptSync', 'ArtService', 'CustomScript', 'DialogueAudio', 'Achievement'))]
        print(f'{code}: 바꿈 {changed} · 표 값 못 씀 {len(bad)} · 번역 없음 {len(miss)}')
        for k, v in bad:
            print('    못 씀', repr(k), '->', repr(v))
        if code in ('en', 'vi'):
            print('    번역 없음:', miss)


if __name__ == '__main__':
    main()
