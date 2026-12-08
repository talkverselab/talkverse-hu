"""낱말 메모(「헝가리어 = 뜻」) 번역이 같은 꼴인지 검사 — 앞부분이 원문과 다르면 걸린다. 쓰기: check_gloss.py <코드>..."""
import json,sys,glob,os
out={}
for c in sys.argv[1:]:
    m={}
    for f in sorted(glob.glob(f'data/i18n/content_tr/{c}/*.json')):
        j=json.load(open(f))
        if isinstance(j,dict): m.update({k:v for k,v in j.items() if isinstance(v,str)})
    bad=[]
    for ko,v in m.items():
        if ' = ' not in ko: continue
        head=ko.split(' = ')[0].strip()
        if not head or any('가'<=ch<='힣' for ch in head): continue
        if v and not v.strip().startswith(head): bad.append((ko,v))
    out[c]=bad
    print(c,len(m),'mismatch',len(bad))
json.dump(out,open('data/i18n/gloss_fix/_todo.json','w'),ensure_ascii=False,indent=1)
