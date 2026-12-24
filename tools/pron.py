# Draft pronunciations: CMUdict -> IPA + katakana (the stressed part between * *).
# python3 tools/pron.py cmudict.dict out.tsv   Drafts are then corrected by hand into data/pron/*.tsv
import json,re,sys
D={}
for l in open(sys.argv[1],encoding='utf8'):
    l=l.split('#')[0].split()
    if l:D.setdefault(l[0].split('(')[0],[]).append(l[1:])
V=set('AA AE AH AO AW AY EH ER EY IH IY OW OY UH UW'.split())
C={'B':'b','CH':'tʃ','D':'d','DH':'ð','F':'f','G':'ɡ','HH':'h','JH':'dʒ','K':'k','L':'l','M':'m','N':'n','NG':'ŋ','P':'p','R':'r','S':'s','SH':'ʃ','T':'t','TH':'θ','V':'v','W':'w','Y':'j','Z':'z','ZH':'ʒ'}
VI={'AA':'ɑː','AE':'æ','AO':'ɔː','AW':'aʊ','AY':'aɪ','EH':'e','EY':'eɪ','IH':'ɪ','IY':'iː','OW':'oʊ','OY':'ɔɪ','UH':'ʊ','UW':'uː'}
ON=set('P R|P L|P Y|B R|B L|B Y|T R|T W|D R|D W|K R|K L|K W|K Y|G R|G L|G W|F R|F L|F Y|TH R|TH W|SH R|S P|S T|S K|S M|S N|S L|S W|S F|S P R|S P L|S T R|S K R|S K W|S K Y|S P Y|HH Y|HH W|M Y|V Y'.split('|'))
def isv(p):return p[:2] in V and p[-1].isdigit()
def syl(ph):
    vs=[i for i,p in enumerate(ph) if isv(p)];st=[0]
    for a,b in zip(vs,vs[1:]):
        c=ph[a+1:b];k=0
        while k<len(c):
            t=c[k:]
            if (len(t)==1 and t[0]!='NG') or ' '.join(t) in ON:break
            k+=1
        # a stressed short vowel keeps the s of s+stop in the next syllable, as dictionaries do
        st.append(a+1+k)
    return st,vs
def ipa(ph):
    st,vs=syl(ph);o='';multi=len(vs)>1
    for i,p in enumerate(ph):
        if i in st:
            v=ph[vs[st.index(i)]]
            if multi and v[-1]=='1':o+='ˈ'
            if multi and v[-1]=='2':o+='ˌ'
        if isv(p):
            b,s=p[:2],p[2];r=i+1<len(ph) and ph[i+1]=='R'
            if b=='AH':o+='ə' if s=='0' else 'ʌ'
            elif b=='ER':o+='ɚ' if s=='0' else 'ɝː'
            elif b=='IY' and s=='0':o+='i'
            elif b=='UW' and s=='0' and i+1<len(ph) and isv(ph[i+1]):o+='u'
            elif b=='IH' and r:o+='ɪ'
            elif b=='EH' and r:o+='e'
            else:o+=VI[b]
        else:o+=C[p]
    return o
# letters for each phone: a small alignment so a weak vowel can follow the spelling
G={'B':'b bb','CH':'ch tch t c','D':'d dd ed','DH':'th','F':'f ff ph gh','G':'g gg gh gu','HH':'h wh','JH':'j g dg d gg','K':'k c ck cc ch q que kh','L':'l ll','M':'m mm mb mn','N':'n nn kn gn','NG':'ng n','P':'p pp','R':'r rr wr rh','S':'s ss c sc ce se st ps','SH':'sh ti ci ssi si s ch ss c t','T':'t tt ed th bt pt','TH':'th','V':'v f ve','W':'w wh u o','Y':'y i u e','Z':'z s zz es x ss','ZH':'s si z g ti'}
def align(w,ph):
    from functools import lru_cache
    w=w.lower()
    @lru_cache(None)
    def f(i,j):
        if j==len(ph):return (0.6*(len(w)-i),())
        best=(99,())
        p=ph[j]
        opts=[('',2.5)]
        if isv(p):
            for n in(1,2,3,4):
                s=w[i:i+n]
                if len(s)<n:break
                if s[0] in 'aeiouy' and all(c in 'aeiouyw' or (k==n-1 and c in 'rh' and p[:2] in('ER','AO','AA') ) for k,c in enumerate(s)):opts.append((s,0.1*n if n<3 else .5))
            if p[:2]=='ER' and w[i:i+1]=='r':opts.append((w[i:i+1],1))
        else:
            for g in G[p].split():
                if w.startswith(g,i):opts.append((g,0.2-0.05*len(g)))
        for s,c in opts:
            r=f(i+len(s),j+1)
            if c+r[0]<best[0]:best=(c+r[0],(s,)+r[1])
        # silent letter / x = K S
        if i<len(w):
            r=f(i+1,j)
            if 1+r[0]<best[0]:best=(1+r[0],r[1])
            if w[i]=='x' and j+1<len(ph) and not isv(p) and ph[j+1] in('S','Z','SH'):
                r=f(i+1,j+2)
                if r[0]<best[0]:best=(r[0],('x','')+r[1])
        return best
    r=f(0,0)[1]
    return list(r)+['']*(len(ph)-len(r))
R={'':'アイウエオ','K':'カキクケコ','G':'ガギグゲゴ','S':'サスィスセソ','Z':'ザズィズゼゾ','T':'タティトゥテト','D':'ダディドゥデド','N':'ナニヌネノ','HH':'ハヒフヘホ','B':'バビブベボ','P':'パピプペポ','M':'マミムメモ','R':'ラリルレロ','L':'ラリルレロ'}
T={k:([*v] if len(v)==5 else None) for k,v in R.items()}
T.update({'S':['サ','スィ','スー'[0],'セ','ソ'],'Z':['ザ','ズィ','ズ','ゼ','ゾ'],'T':['タ','ティ','トゥ','テ','ト'],'D':['ダ','ディ','ドゥ','デ','ド'],
'F':['ファ','フィ','フ','フェ','フォ'],'V':['ヴァ','ヴィ','ヴ','ヴェ','ヴォ'],'SH':['シャ','シ','シュ','シェ','ショ'],'CH':['チャ','チ','チュ','チェ','チョ'],'JH':['ジャ','ジ','ジュ','ジェ','ジョ'],'ZH':['ジャ','ジ','ジュ','ジェ','ジョ'],
'W':['ワ','ウィ','ウ','ウェ','ウォ'],'Y':['ヤ','イ','ユ','イェ','ヨ']});T['TH']=T['S'];T['DH']=T['Z']
T['NG']=['ンガ','ンギ','ング','ンゲ','ンゴ'];T['S'][1]='シ';T['TH']=['サ','スィ','ス','セ','ソ'];T['Z'][1]='ジ'
F={'B':'ブ','CH':'チ','D':'ド','DH':'ズ','F':'フ','G':'グ','HH':'','JH':'ジ','K':'ク','L':'ル','M':'ム','N':'ン','NG':'ング','P':'プ','R':'ア','S':'ス','SH':'シュ','T':'ト','TH':'ス','V':'ヴ','W':'ウ','Y':'イ','Z':'ズ','ZH':'ジュ'}
YO={'K':'キ','G':'ギ','N':'ニ','HH':'ヒ','B':'ビ','P':'ピ','M':'ミ','R':'リ','L':'リ','T':'テ','D':'デ','F':'フ','V':'ヴ','S':'ス'}
VK={'AA':(0,''),'AE':(0,''),'AO':(4,'ー'),'AW':(0,'ウ'),'AY':(0,'イ'),'EH':(3,''),'EY':(3,'イ'),'IH':(1,''),'IY':(1,'ー'),'OW':(4,'ウ'),'OY':(4,'イ'),'UH':(2,''),'UW':(2,'ー'),'ER':(0,'ー')}
def kana(w,ph):
    al=align(w,ph);o='';i=0;n=len(ph)
    while i<n:
        p=ph[i]
        if not isv(p):
            nx=ph[i+1] if i+1<n else ''
            if nx and isv(nx):on=p;i+=1
            elif nx=='Y' and i+2<n and isv(ph[i+2]) and p in YO:on=p+'Y';i+=2
            else:
                if p=='R':
                    o+='' if i and ph[i-1][:2] in('AA','AO') else 'ア'
                elif p=='N' and nx in('M',):o+='ン'
                elif p=='M' and nx in('P','B'):o+='ン'
                elif p=='NG' and nx in('K','G'):o+='ン'
                elif p=='T' and nx=='S':o+='ツ';i+=1
                else:
                    k=F[p]
                    if p in('K','T','P','D','G','CH','SH','JH') and i and isv(ph[i-1]) and ph[i-1][-1]=='1' and ph[i-1][:2] in('AE','EH','IH','AH','UH','AA') and i==n-1:k='ッ'+k
                    o+=k
                i+=1;continue
        else:on=''
        v=ph[i];b,s=v[:2],v[2];L=al[i];wk=b in('AH','IH') and s=='0'
        c,t=VK.get(b,(0,''))
        if b=='AH':c=0
        if wk and L:
            x=L[0]
            if b=='AH':c={'a':0,'e':3,'i':1,'o':4,'u':0,'y':1}.get(x,0)
            else:c={'a':1,'e':1}.get(x,1)
        if b=='AH' and s=='0' and not L and i+1<n and ph[i+1] in('L','M','N'):c=2
        if L in('io','ia','iou','ie') and s=='0' and b=='AH':c={'io':4,'iou':0,'ia':0,'ie':3}[L]
        if b=='IY' and s=='0':t='ー' if i==n-1 else ''
        if b=='UW' and s=='0' and i+1<n and isv(ph[i+1]):t=''
        if b=='AA' and i+1<n and ph[i+1]=='R':t='ー'
        if b=='AA' and i+1<n and ph[i+1]!='R' and L.startswith('a') and i==n-1:t='ー'
        if b=='AW' and i+1<n and ph[i+1]=='ER0':pass
        if on.endswith('Y') and len(on)>1:k=YO[on[:-1]]+['ャ','','ュ','ェ','ョ'][c]
        else:k=T[on][c]
        k+=t
        if s=='1':
            if i+1<n and ph[i+1]=='N' and not(i+2<n and isv(ph[i+2])):k+='ン';i+=1
            k='*'+k+'*'
        o+=k;i+=1
    return o
if __name__=='__main__':
    print(len(D))
