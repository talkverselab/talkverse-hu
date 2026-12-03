#!/usr/bin/env python3
"""새 회화(Gemini 작성) 리뷰 페이지 → data/review/gem_shadow/review.html (아티팩트로 올린다. 리뷰는 페이지의 db 에 저장: reviews/<편 id>).
  <venv>/bin/python tools/review_gem_new.py"""
import glob, html, json, os, re, subprocess, sys, datetime
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); G = f'{R}/data/review/gem_shadow'; sys.path.insert(0, f'{R}/tools')
import rd_hu  # noqa: E402
eps = []
try: NOTES = json.load(open(f'{G}/claude_notes.json', encoding='utf-8'))
except Exception: NOTES = {}
for f in sorted(glob.glob(f'{G}/l[12]_*_[0-9][0-9].md')):
    t = open(f, encoding='utf-8').read(); eid = os.path.basename(f)[:-3]; lv = eid[:2].upper()
    chk = subprocess.run([sys.executable, '-I', f'{R}/tools/freq/new_dialogue_check_hu.py', f, lv], capture_output=True, text=True).stdout.strip().split('\n')[0]
    g = lambda k: (re.search(rf'^{k}:\s*(.*)$', t, re.M) or [0, ''])[1].strip()
    turns = [[x.strip() for x in l.split('|')] for l in t.split('\n') if re.match(r'^[AB] \|', l)]
    m = re.search(r'· (\d+)% · 밖 (\d+)종 (\[.*\])', chk)
    eps.append({'id': eid, 'lv': lv, 'title': g('title'), 'scene': g('scene'), 'ok': chk.startswith('통과'), 'pct': int(m[1]) if m else 0,
                'out': [w.lstrip('?') for w in eval(m[3])] if m else [], 'cn': NOTES.get(eid, ''), 'key': [[c.strip() for c in l[4:].split('|')] for l in t.split('\n') if l.startswith('key:')], 'dict': [l[5:].strip() for l in t.split('\n') if l.startswith('dict:')], 'turns': [[x[0], x[1], rd_hu.rd(x[1]), x[2] if len(x) > 2 else '', x[3] if len(x) > 3 else ''] for x in turns]})
now = datetime.datetime.now().strftime('%m-%d %H:%M')
data = json.dumps(eps, ensure_ascii=False, separators=(',', ':')).replace('<', '\\u003c')
page = '''<!DOCTYPE html>
<html lang="ko"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>헝가리어 새 회화 리뷰</title>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Inter:wght@400;600;800&family=Noto+Sans+KR:wght@400;500;700;900&display=swap">
<style>
/* 배치: 위에 진행 요약, 아래로 편 카드(대사 왼쪽 · 뜻 오른쪽) + 편마다 판정·메모 */
:root{--bg:#f6f8f7;--card:#fff;--fg:#17211e;--mut:#5d6b66;--line:#dbe3df;--a:#2f6fb5;--b:#1f8a6b;--warn:#b4472e;--soft:#eaf1f8;
--kr:"Noto Sans KR",system-ui,sans-serif;--hu:"Inter","Noto Sans KR",system-ui,sans-serif}
@media (prefers-color-scheme:dark){:root:not([data-theme="light"]){--bg:#121816;--card:#1b2320;--fg:#e9efec;--mut:#9aa9a3;--line:#2c3733;--a:#6aa5e6;--b:#4fc3a0;--warn:#e98a6f;--soft:#1f2b3b;color-scheme:dark}}
:root[data-theme="dark"]{--bg:#121816;--card:#1b2320;--fg:#e9efec;--mut:#9aa9a3;--line:#2c3733;--a:#6aa5e6;--b:#4fc3a0;--warn:#e98a6f;--soft:#1f2b3b;color-scheme:dark}
body{margin:0;background:var(--bg);color:var(--fg);font-family:var(--kr);font-size:15px;line-height:1.6}
main{max-width:860px;margin:0 auto;padding:24px 16px 60px;display:flex;flex-direction:column;gap:18px}
h1{font-size:25px;font-weight:900;margin:0;text-wrap:balance}h2{font-size:17px;margin:0}
p{margin:0}.mut{color:var(--mut);font-size:13.5px}
.sum{display:flex;flex-wrap:wrap;gap:8px}.sum div{background:var(--soft);border-radius:8px;padding:7px 12px;font-size:13px}.sum b{font-size:18px;margin-right:4px;font-variant-numeric:tabular-nums}
.tabs{display:flex;gap:6px;flex-wrap:wrap}
.tabs button,.v button,.save{font:inherit;font-size:13.5px;border:1px solid var(--line);background:var(--card);color:var(--fg);border-radius:99px;padding:5px 13px;cursor:pointer}
.tabs button[aria-pressed=true],.v button[aria-pressed=true]{background:var(--fg);color:var(--bg);border-color:var(--fg)}
button:focus-visible,textarea:focus-visible{outline:2px solid var(--a);outline-offset:2px}
.ep{background:var(--card);border:1px solid var(--line);border-radius:12px;padding:14px;display:flex;flex-direction:column;gap:10px}
.hd{display:flex;flex-wrap:wrap;gap:6px 10px;align-items:baseline}.hd .id{font-size:12px;color:var(--mut);font-family:ui-monospace,monospace}
.pill{font-size:12px;border-radius:99px;padding:1px 9px;border:1px solid var(--line);color:var(--mut)}.pill.no{border-color:var(--warn);color:var(--warn)}.pill.ok{border-color:var(--b);color:var(--b)}
.t{display:grid;grid-template-columns:22px minmax(0,1.15fr) minmax(0,1fr);gap:2px 10px;padding:6px 0;border-top:1px solid var(--line)}
.t .s{font-weight:800;font-size:13px}.t .sA{color:var(--a)}.t .sB{color:var(--b)}
.t .hu{font-family:var(--hu);font-weight:600;font-size:16px;overflow-wrap:anywhere}.t .rd{display:block;font-family:var(--kr);font-weight:400;font-size:12px;color:var(--mut)}
.t .ko{overflow-wrap:anywhere}.t .nt{display:block;font-size:12px;color:var(--mut)}
.kx{background:var(--soft);border-radius:8px;padding:8px 12px;font-size:14px;display:flex;flex-direction:column;gap:4px}.kx b{font-size:12.5px;color:var(--mut)}.kx .kh{font-family:var(--hu);font-weight:600}.kx .nt{display:block;font-size:12px;color:var(--mut)}
.v{display:flex;flex-wrap:wrap;gap:6px;align-items:center}
textarea{font:inherit;width:100%;box-sizing:border-box;min-height:54px;border:1px solid var(--line);border-radius:8px;padding:8px;background:var(--bg);color:var(--fg);resize:vertical}
.st{font-size:12px;color:var(--mut)}.save{background:var(--a);color:#fff;border-color:var(--a)}
@media(max-width:560px){.t{grid-template-columns:20px minmax(0,1fr)}.t .ko{grid-column:2}}
</style></head><body><main>
<header><h1>헝가리어 새 회화 리뷰</h1>
<p class="mut">__NOW__ 기준. 섀도잉 훈련용 구성으로 요청문을 새로 써서 Gemini 가 한 편씩 다시 쓴 초안입니다(L1 = 채팅 8턴, L2 = 연애 위주 12턴). 편마다 대화 · 핵심 표현 · 받아쓰기 문장이 있습니다. 앞서 올렸던 초안 50편은 내렸습니다. 앱에는 아직 넣지 않았습니다. 낱말은 레벨 폭을 벗어나도 되고 자연스러움을 먼저 봅니다. 편마다 판정을 고르고 메모를 적으면 저장되고, 그 내용을 보고 고칩니다.</p></header>
<div class="sum" id="sum"></div>
<div class="tabs" id="tabs" role="group" aria-label="보기"></div>
<p class="st" id="dbst">저장소에 연결하는 중…</p>
<div id="list" style="display:flex;flex-direction:column;gap:14px"></div>
</main>
<script>
const E=__DATA__;
const $=id=>document.getElementById(id),esc=s=>String(s).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
let R={},db=null,view='all';
const VS=[['ok','통과'],['fix','고쳐서 통과'],['redo','다시 쓰기']];
function sum(){const n=l=>E.filter(e=>e.lv===l).length,d=Object.values(R).filter(r=>r&&r.verdict).length;
 $('sum').innerHTML=`<div><b>${n('L1')}</b>/ 20편 L1</div><div><b>${n('L2')}</b>/ 30편 L2</div><div><b>${Math.round(E.reduce((s,e)=>s+e.pct,0)/Math.max(E.length,1))}%</b>레벨 낱말 평균</div><div><b>${d}</b>리뷰한 편</div>`}
function tabs(){const T=[['all','전체'],['L1','L1'],['L2','L2'],['todo','리뷰 안 한 편'],['no','형식 안 맞음']];
 $('tabs').innerHTML=T.map(([k,n])=>`<button data-k="${k}" aria-pressed="${view===k}">${n}</button>`).join('')}
function show(e){const r=R[e.id]||{};return view==='all'||view===e.lv||(view==='todo'&&!r.verdict)||(view==='no'&&!e.ok)}
function render(){sum();tabs();const L=E.filter(show);
 $('list').innerHTML=L.length?L.map(e=>{const r=R[e.id]||{};return `<section class="ep" data-id="${e.id}">
 <div class="hd"><h2>${esc(e.title||e.id)}</h2><span class="id">${e.id}</span><span class="pill">${e.lv}</span>
 <span class="pill ${e.ok?'':'no'}">낱말 ${e.pct}% · 레벨 밖 ${e.out.length}종${e.ok?'':' · 형식 안 맞음'}</span></div>
 <p class="mut">${esc(e.scene)}${e.out.length?' · 레벨 밖: '+esc(e.out.join(', ')):''}</p>
 ${e.cn?`<p class="mut" style="color:var(--warn)">Claude 검토: ${esc(e.cn)}</p>`:''}
 <div>${e.turns.map(t=>`<div class="t"><span class="s s${t[0]}">${t[0]}</span><span class="hu" lang="hu">${esc(t[1])}<span class="rd">${esc(t[2])}</span></span><span class="ko">${esc(t[3])}<span class="nt">${esc(t[4])}</span></span></div>`).join('')}</div>
 ${e.key.length?`<div class="kx"><b>핵심 표현</b>${e.key.map(k=>`<div><span lang="hu" class="kh">${esc(k[0])}</span> — ${esc(k[1]||'')}<span class="nt">${esc(k[2]||'')}</span></div>`).join('')}</div>`:''}
 ${e.dict.length?`<div class="kx"><b>받아쓰기 문장</b>${e.dict.map(d=>`<div lang="hu" class="kh">${esc(d)}</div>`).join('')}</div>`:''}
 <div class="v" role="group" aria-label="판정">${VS.map(([k,n])=>`<button data-v="${k}" aria-pressed="${r.verdict===k}">${n}</button>`).join('')}<span class="st" data-st></span></div>
 <textarea id="note-${e.id}" placeholder="메모 — 어색한 줄, 바꿀 말, 턴 번호 등">${esc(r.note||'')}</textarea>
 <div><button class="save" data-save>메모 저장</button></div></section>`}).join(''):'<p class="mut">이 보기에 해당하는 편이 없습니다.</p>'}
async function save(id,patch,el){R[id]={...(R[id]||{}),...patch,at:new Date().toISOString()};const st=el.closest('.ep').querySelector('[data-st]');
 if(!db){st.textContent='저장소에 연결되지 않아 저장하지 못했습니다(로그인한 상태로 다시 열어 주세요).';return}
 st.textContent='저장 중…';try{await db.doc('reviews/'+id).set(R[id]);st.textContent='저장됨';sum()}catch(x){st.textContent='저장하지 못했습니다. 다시 눌러 주세요.'}}
document.addEventListener('click',ev=>{const b=ev.target.closest('button');if(!b)return;
 if(b.dataset.k){view=b.dataset.k;render();return}
 const ep=b.closest('.ep');if(!ep)return;const id=ep.dataset.id;
 if(b.dataset.v){const cur=(R[id]||{}).verdict;const v=cur===b.dataset.v?'':b.dataset.v;ep.querySelectorAll('[data-v]').forEach(x=>x.setAttribute('aria-pressed',x.dataset.v===v));save(id,{verdict:v,note:ep.querySelector('textarea').value},b)}
 if('save' in b.dataset)save(id,{note:ep.querySelector('textarea').value},b)});
render();
(async()=>{try{db=await claude.use('db')}catch(x){}
 if(!db){$('dbst').textContent='저장소에 연결되지 않았습니다 — 읽기만 됩니다.';return}
 const t=setTimeout(()=>{$('dbst').textContent='저장된 리뷰를 불러오지 못했습니다. 새로 적는 것은 저장됩니다.'},10000);
 try{const s=await db.collection('reviews').get();(s.docs||s).forEach(d=>{R[d.id]=typeof d.data==='function'?d.data():d.data});clearTimeout(t);$('dbst').textContent='리뷰는 누르는 즉시 저장됩니다.';render()}
 catch(x){clearTimeout(t);$('dbst').textContent='저장된 리뷰를 불러오지 못했습니다. 새로 적는 것은 저장됩니다.'}})();
</script></body></html>'''.replace('__NOW__', now).replace('__DATA__', data)
open(f'{G}/review.html', 'w', encoding='utf-8').write(page)
print(len(eps), sum(e['ok'] for e in eps), len(page))
