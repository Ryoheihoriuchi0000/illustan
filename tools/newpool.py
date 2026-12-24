import sys,json,re,collections,csv
sys.path.insert(0,'/home/user/toeic-illust/src')
from pool import rows,add,rd
from wordfreq import zipf_frequency as z
for r in list(rd('NAWL_12_stats.csv'))[1:]:
    if r[0]:add(r[0],'NAWL')
for i,r in enumerate(list(rd('NGSL-Spoken_12_stats.csv'))[1:]):
    if r[0]:add(r[0],'NGSLS',spk=i+1)
have={x['w'].lower() for x in json.load(open('/home/user/illustan/tools/list.json'))}
GB={}
def us(w):
    for a,b in(('isation','ization'),('ise','ize'),('ising','izing'),('yse','yze'),('our','or'),('tre','ter'),('ogue','og'),('lled','led'),('lling','ling'),('ller','ler'),('ence','ense'),('aeo','eo'),('ae','e'),('grey','gray'),('programme','program'),('cheque','check')):
        if a in w:
            v=w.replace(a,b)
            if v!=w and (v in rows or v in have) and z(v,'en')>=z(w,'en')-.6:return v
new=[]
drop=collections.defaultdict(list)
for k,d in rows.items():
    w=d['w']
    if k in have:continue
    if '\ufffd' in w or not re.fullmatch(r"[A-Za-z][A-Za-z'\-\. ]*",w):drop['char'].append(w);continue
    if us(k):drop['british'].append(w);continue
    f=z(w,'en')
    c=d.get('cefr')
    if not c and d['src']<={'BSL'}:drop['bsl'].append(w);continue
    if f<2.3:drop['rare'].append(w);continue
    new.append((w,c,round(f,2),''.join(sorted(s[0]+s[-1] for s in d['src'])),','.join(sorted(set(d['pos'])))))
if __name__=='__main__':
    print({k:len(v) for k,v in drop.items()},len(new),collections.Counter(x[1] for x in new))
    print('brit',drop['british']);print('char',drop['char'][:60])
    ex=collections.Counter(rows[w].get('cefr') if w in rows else None for w in have);print('existing',ex)
    for c in('A1','A2'):print(c,' '.join(x[0].replace(' ','_') for x in sorted(new,key=lambda x:-x[2]) if x[1]==c))
    print('none',' '.join(x[0].replace(' ','_') for x in sorted(new,key=lambda x:-x[2]) if not x[1]))
