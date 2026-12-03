#!/usr/bin/env python3
"""Claude 밑글(data/review/gem_shadow/claude_base/*.txt)을 한 편씩 GB10 젬마에 보내 줄마다 바꿔 말한 문장 2개를 받는다.
  python3 tools/shadow_gemma.py [편 id…]      → data/review/gem_shadow/gemma/<id>.json  {"1": [변형, 변형], …}
한 번에 한 편, 제한 시간 30분, 실패하면 5분 뒤 한 번 더. 이미 받은 편은 건너뛴다. 고르는 것·검토는 사람이(Claude) 한다."""
import glob, json, os, re, sys, time, urllib.request
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); G = f'{R}/data/review/gem_shadow'; os.makedirs(f'{G}/gemma', exist_ok=True)
URL = 'http://100.84.94.23:11434/api/chat'


def episodes():
    for f in sorted(glob.glob(f'{G}/claude_base/*.txt')):
        for blk in re.split(r'^=== ', open(f, encoding='utf-8').read(), flags=re.M)[1:]:
            ls = blk.strip().split('\n'); yield ls[0].strip(), [l.split('|')[1].strip() for l in ls if re.match(r'^[AB] \|', l)], [l[0] for l in ls if re.match(r'^[AB] \|', l)]


def ask(lines, who, love):
    kind = 'egy pár (vagy majdnem pár) beszélgetése' if love else 'két barát chatje'
    p = (f'Te budapesti, huszonéves magyar anyanyelvű vagy. Alább {kind} van, tegeződnek. A = John (magyarul tanuló külföldi), B = magyar.\n'
         'Minden sorhoz írj 2 átfogalmazást, ahogy egy magyar fiatal élőbeszédben mondaná: ugyanaz a jelentés és hangnem, hasonló hossz, a beszélgetésbe illik, hibátlan magyar helyesírás és nyelvtan. '
         'Ne használj emojit, ne ismételd meg szó szerint az eredetit, és a két változat különbözzön egymástól.\n'
         'Csak érvényes JSON-t adj vissza, magyarázat nélkül: {"1":["…","…"],"2":["…","…"], …}\n\n' + '\n'.join(f'{i + 1}. {w}: {l}' for i, (l, w) in enumerate(zip(lines, who))))
    b = json.dumps({'model': 'gemma4:31b-it-qat', 'stream': False, 'think': False, 'options': {'temperature': 0.7, 'num_ctx': 4096}, 'messages': [{'role': 'user', 'content': p}]}).encode()
    r = json.load(urllib.request.urlopen(urllib.request.Request(URL, b, {'Content-Type': 'application/json'}), timeout=1800))
    t = r['message']['content']; out = {}
    for m in re.finditer(r'"(\d+)"\s*:\s*\[(.*?)\]', t, re.S):          # 따옴표가 어긋난 답도 줄마다 건진다
        out[m[1]] = [x.strip() for x in re.findall(r'["“„\']\s*([^"”\n]+?)\s*["”\'](?=\s*[,\]]|\s*$)', m[2] + ']')][:2]
    return out, t


for eid, lines, who in episodes():
    if (sys.argv[1:] and eid not in sys.argv[1:]) or os.path.exists(f'{G}/gemma/{eid}.json'): continue
    for attempt in (1, 2):
        try:
            t0 = time.time(); out, raw = ask(lines, who, 'love' in eid)
            open(f'{G}/gemma/{eid}.raw.txt', 'w', encoding='utf-8').write(raw)
            if len(out) < len(lines) * 0.75: raise ValueError(f'줄 {len(out)}/{len(lines)}')
            json.dump({'base': lines, 'var': out}, open(f'{G}/gemma/{eid}.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
            print(time.strftime('%H:%M'), eid, '받음', len(out), '줄', round(time.time() - t0), '초', flush=True); break
        except Exception as e:
            print(time.strftime('%H:%M'), eid, '실패', repr(e)[:120], flush=True)
            if attempt == 1: time.sleep(300)
print('끝')
