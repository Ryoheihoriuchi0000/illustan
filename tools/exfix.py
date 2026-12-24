# After exams.py: one spelling per word (cafe -> café, the spelling the TOEIC pages use) and no word-list artefacts (ling).
import json,os
P=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','data','exams.json');E=json.load(open(P));SAME={'cafe':'café'};OFF={'ling'}
for k,v in E.items():
    seen=set()
    for l in (v.values() if isinstance(v,dict) else v):
        ws=l if isinstance(l,list) else l['words'];out=[]
        for x in ws:
            w=x if isinstance(x,str) else x[0];w=SAME.get(w,w)
            if w in OFF or w in seen:continue
            seen.add(w);out.append(w if isinstance(x,str) else [w]+x[1:])
        if len(out)!=len(ws):print(k,len(ws),'->',len(out))
        ws[:]=out
# The same expression with and without hyphens: keep the word, drop the idiom, within one exam.
key=lambda w:w.replace('-',' ').lower();name=lambda x:x if isinstance(x,str) else x[0];L=lambda v:[(l if isinstance(l,list) else l['words']) for l in (v.values() if isinstance(v,dict) else v)]
for k in E:
    if k.endswith('-p'):
        have={key(name(x)) for l in L(E[k[:-2]]) for x in l}
        for ws in L(E[k]):
            d=[x for x in ws if key(name(x)) in have]
            if d:print(k,'drop',d);ws[:]=[x for x in ws if x not in d]
json.dump(E,open(P,'w'),ensure_ascii=False)
