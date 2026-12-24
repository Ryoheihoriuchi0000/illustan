# Which word belongs to which exam level. python3 tools/exams.py -> data/exams.json ; with "batch": writes tools/batch/n-*.txt
import json,sys,os,collections
H=os.path.dirname(os.path.abspath(__file__));A=json.load(open(H+'/list.json'));N=json.load(open(H+'/new.json'))
I={'A1':0,'A2':1,'B1':2,'B2':3,'C1':4,'C2':5}
W=[dict(x,toeic=1) for x in A]+[dict(x,t=0,tsl=None) for x in N]
m={c:sorted(x['z'] for x in W if x['c']==c) for c in I};med={c:v[len(v)//2] for c,v in m.items()}
def lev(x):
    if x['c']:return I[x['c']]
    if x['t']:return {500:1,600:2,730:2.6,860:3.3,990:4}[x['t']]
    z=x['z'];return 2.6 if z>=4.3 else 3.2 if z>=3.8 else 3.8 if z>=3.2 else 4.4
def near(l):
    a=min(int(l),4);k=list(I);return med[k[a]]+(med[k[a+1]]-med[k[a]])*(l-a)
# difficulty: the CEFR level, moved up to about one level by how often the word is used in general English
for x in W: l=lev(x);x['l']=l;lo,hi=(-.6,.6) if l<=1 else (-1,1);x['d']=l+max(lo,min(hi,.65*(near(l)-x['z'])))
W.sort(key=lambda x:(x['d'],x['w']))
def cut(ws,sizes):
    o=[];i=0
    for s in sizes:o.append([x['w'] for x in ws[i:i+s]]);i+=s
    return o
biz=lambda x:x.get('toeic') and not x['c'] and x['z']<4.0      # office words that only TOEIC asks for
gen=[x for x in W if not biz(x)]
school=[x for x in gen if x['l']<=3]
talk=sorted([x for x in W if x['l']<=3.3],key=lambda x:x['l']*.6-x['z'])[:3200];talk.sort(key=lambda x:x['d'])
E={'eiken':cut(W,[700,700,900,1100,1200,1300,1700,99999]),
 'koukou':cut(school,[700,700,700,650]),
 'daigaku':cut(gen[1500:],[1000,1800,1300,1100,700]),
 'toefl':cut(gen[2000:],[1300,1900,1900,1500]),
 'ielts':cut(gen[1900:],[1500,1900,1700,1500]),
 'eikaiwa':cut(talk,[1000,1000,1200])}
if __name__=='__main__':
    print(len(W));
    for k,v in E.items():
        print('##',k,sum(map(len,v)),[len(q) for q in v])
        for q in v:print('   ',' '.join(q[::max(1,len(q)//28)]))
    if 'batch' in sys.argv:
        n=[x for x in W if not x.get('toeic')];P={'noun':'名','verb':'動','adjective':'形','adverb':'副','preposition':'前','conjunction':'接','pronoun':'代','number':'名・形','determiner':'形','interjection':'間','modal auxiliary':'助','be-verb':'動','do-verb':'助','have-verb':'助','infinitive-to':'前'}
        c=[n[i:i+100] for i in range(0,len(n),100)]
        if len(c[-1])<50:t=c.pop();c[-1]+=t
        for i,b in enumerate(c):open(H+f'/batch/n-{i+1:02d}.txt','w').write('\n'.join(x['w']+('\t'+'/'.join(P.get(p,p) for p in (x['pos'].split(',') if isinstance(x['pos'],str) else x['pos'])) if x['pos'] else '') for x in b)+'\n')
        print(len(c),'batches')
    else:json.dump(E,open(H+'/../data/exams.json','w'),ensure_ascii=False)
