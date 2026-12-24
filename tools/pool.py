import csv,collections
B='';rows={}
def add(w,src,**k):
    w=w.strip().lstrip('\ufeff')
    if not w:return
    d=rows.setdefault(w.lower(),{'w':w,'src':set(),'pos':[]});d['src'].add(src);d.update({a:b for a,b in k.items() if a not in d})
def rd(f):return csv.reader(open(f,encoding='utf-8-sig',errors='replace'))
for r in list(rd('TSL_12_stats.csv'))[1:]: add(r[0],'TSL',tsl=int(r[1]),tslU=r[3])
for r in list(rd('NGSL_12_stats.csv'))[1:]: add(r[0],'NGSL',ngsl=int(r[1]))
for r in list(rd('BSL_120_stats.csv'))[1:]:
    if r[0]: add(r[0],'BSL',bsl=int(r[1]))
o=['A1','A2','B1','B2','C1','C2']
for f,s in(('olp-en-cefrj/cefrj-vocabulary-profile-1.5.csv','CEFRJ'),('olp-en-cefrj/octanove-vocabulary-profile-c1c2-1.0.csv','OCT')):
    for r in list(rd(f))[1:]:
        for w in r[0].split('/')[:1]:
            add(w,s);d=rows[w.lower().strip()];d['pos'].append(r[1]);
            if 'cefr' not in d or o.index(r[2])<o.index(d['cefr']): d['cefr']=r[2]
if __name__=='__main__':
    print(len(rows));print(collections.Counter(tuple(sorted(d['src'])) for d in rows.values()).most_common())
    c=[d for d in rows.values() if d['src']&{'TSL','NGSL','BSL'}];print('core',len(c),'no cefr',sum('cefr' not in d for d in c))
    for s in('TSL','NGSL','BSL'):print(s,collections.Counter(d.get('cefr') for d in rows.values() if s in d['src']))
    print(collections.Counter(d.get('cefr') for d in rows.values()))
