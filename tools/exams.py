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
# idioms: tools/newp.json (school, talk and general ones, 4 tiers) + the TOEIC ones already drawn
import re
Q=json.load(open(H+'/newp.json'));tp=lambda l:[eval(a) for f in sorted(os.listdir(H+'/../data')) if re.match(l+r'-p\d',f) for a in re.findall(r'''^\s*\[\s*('(?:[^'\\]|\\.)+'|"[^"]+")''',open(H+'/../data/'+f).read(),re.M)]
OFF=set('''at no extra charge;no later than;be scheduled to;be equipped with;log in;print out;make a payment;give a presentation;on behalf of;in the event of;in bulk;on site;upon request;at one's convenience;at no cost;under warranty;until further notice;be eligible for;be exempt from;be on leave;be entitled to;place an order;meet a deadline;file a complaint;file a claim;issue a refund;submit a proposal;take inventory;notify A of B;lay off;pay off;in observance of;at the discretion of;courtesy of;on back order;on a first-come, first-served basis;out of print;out of service;in transit;be contingent on;be affiliated with;be slated to;roll out;waive a fee;honor a commitment;go on a business trip;leave a message;out of stock;in stock;ahead of schedule;on business;on sale'''.split(';'))
n1,n2,n3,n4=([x[0] for x in Q[k]] for k in '1234');t5,t6,t7,t8,t9=(tp(l) for l in('500','600','730','860','990'))
assert len(t5+t6+t7+t8+t9)>=589,len(t5+t6+t7+t8+t9)
g=lambda v:[w for w in v if w not in OFF];SAY={x[0] for k in '1234' for x in Q[k] if x[1]=='間'}
ALL=n1+t5+n2+t6+n3+t7+n4+t8+t9
def fit(ws,sizes):
    o=[];i=0
    for q in sizes:o.append(ws[i:i+q]);i+=q
    return o
mix=lambda *v:[w for _,_,w in sorted((i/len(a),j,w) for j,a in enumerate(v) for i,w in enumerate(a))]
b1=mix(n1,g(t5));b2=mix(n2,g(t6));b3=mix(n3,g(t7));b4=mix(n4,g(t8))
E['eiken-p']=fit(b1+b2+b3+b4+[w for w in ALL if w in OFF]+t9,[60,110,190,280,330,340,430,9999])
E['koukou-p']=fit(b1+[w for w in b2 if w not in SAY],[110,120,130,120])
E['daigaku-p']=fit([w for w in b2+b3+b4 if w not in SAY],[230,330,330,230,150])
E['toefl-p']=fit([w for w in mix([w for w in n2 if w not in SAY],t6)+b3+b4+t9 if w not in OFF],[330,350,350,300])
E['ielts-p']=fit([w for w in mix([w for w in n2 if w not in SAY],t6)+b3+b4+t9 if w not in OFF],[350,370,350,300])
E['eikaiwa-p']=[mix(n1,t5),b2,n4]
if __name__=='__main__':
    q=[w for k in E if k.endswith('-p') for v in E[k] for w in v];print('idioms',len(ALL),'used',len(set(q)))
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
