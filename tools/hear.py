# python3 tools/hear.py <in.json> <out.json> : moves the katakana closer to what is heard, guided by the IPA beside it.
#   L with no vowel after it      people ピープル -> ピーポー, milk ミルク -> ミオク, girl ガール -> ガーオ
#   T between vowels, not stressed  water ウォーター -> ウォーラー, city シティ -> シリ
#   T at the end                  about アバウト -> アバウッ   (kept after ー: start スタート, and before a vowel in an idiom: get up ゲット アップ)
# Run it once, on katakana that pron.py and pronfix.py made. Words whose sounds and katakana cannot be matched one to one are printed and left alone; EXTRA holds those by hand.
import json,re,sys
VOW='aeiouæɑɔəɚɝɪʊʌɛ'
PH=re.compile(r'[ˈˌ]?(?:tʃ|dʒ|eɪ|aɪ|ɔɪ|aʊ|oʊ|iː|uː|ɑː|ɔː|ɝː|[a-zæɑɔəɚɝɪʊʌɛθðʃʒŋɡ])')
KEEP_T={'comfortable','uncomfortable','comfortably'}   # said in three parts: kʌmf-tə-bəl
FL=[('ティ','リ'),('トゥ','ル'),('テュ','リュ'),('タ','ラ'),('テ','レ'),('ト','ロ'),('チ','リ')]
# the last mora before a weak əl -> its O column
O={'プ':'ポー','ブ':'ボー','ク':'コー','グ':'ゴー','トゥ':'トー','ト':'トー','ドゥ':'ドー','ド':'ドー','フ':'フォー','ヴ':'ヴォー','ス':'ソー','ズ':'ゾー','ム':'モー','ヌ':'ノー','シュ':'ショー','チュ':'チョー','ジュ':'ジョー','ル':'ロー','ウ':'ウォー'}
COL={}
for row,o in(('パピペポ','ポー'),('バビベボ','ボー'),('カキケコ','コー'),('ガギゲゴ','ゴー'),('タテト','トー'),('ダデド','ドー'),('サシセソ','ソー'),('ザジゼゾ','ゾー'),('マミメモ','モー'),('ナニネノ','ノー'),('ラリレロ','ロー'),('ワ','ウォー'),('ヤヨ','ヨー')):
    for c in row:COL[c]=o
for a,b in(('ファ','フォー'),('フィ','フォー'),('フェ','フォー'),('フォ','フォー'),('ヴァ','ヴォー'),('ヴィ','ヴォー'),('ヴェ','ヴォー'),('ヴォ','ヴォー'),('シャ','ショー'),('シェ','ショー'),('ショ','ショー'),('チャ','チョー'),('チェ','チョー'),('チョ','チョー'),('ジャ','ジョー'),('ジェ','ジョー'),('ジョ','ジョー'),('ティ','トー'),('ディ','ドー'),('スィ','ソー'),('ズィ','ゾー'),('ウェ','ウォー'),('ウィ','ウォー'),('ウォ','ウォー'),('クワ','クウォー')):COL[a]=b
COL.update(O)
def word(w,ipa,k,nextv):
    p=PH.findall(ipa)
    if ''.join(p)!=ipa:return None,'ipa'
    b=[x.lstrip('ˈˌ') for x in p];n=len(b);v=lambda i:0<=i<n and b[i][0] in VOW
    liq=[i for i in range(n) if b[i]=='l' or b[i]=='r' and v(i+1)]
    ts=[i for i in range(n) if b[i]=='t']
    kl=[m.start() for m in re.finditer('[ラリルレロ]',k)]
    kt=[m.start() for m in re.finditer('[タテトツ]',k)]
    ed=[]                                          # (start, end, new text) in k
    needL=[i for i in liq if b[i]=='l' and not v(i+1) and not(i+1<n and b[i+1]=='j')]
    def flap(i):return w not in KEEP_T and p[i][0] not in 'ˈˌ' and (v(i-1) or i>1 and b[i-1]=='r' and v(i-2)) and i+1<n and b[i+1] in('ə','ɚ','i','ɪ','oʊ') and p[i+1][0] not in 'ˈˌ' and not(b[i+1]=='ə' and i+2<n and b[i+2]=='n' and not v(i+3))
    needT=[i for i in ts if flap(i)]
    end=ts and ts[-1]==n-1 and v(n-2) and not nextv
    if needL and len(kl)!=len(liq):return None,'l'
    if (needT or end) and len(kt)!=len(ts):return None,'t'
    fl={}
    for i in needT:
        s=kt[ts.index(i)]
        a=next((x for x in FL if k.startswith(x[0],s)),None)
        if not a:return None,'flap'
        fl[s]=a;ed.append((s-(k[s-1:s]=='ッ'),s+len(a[0]),a[1]))   # getaway ゲットアウェイ -> ゲラウェイ
    for i in needL:
        s=kl[liq.index(i)]
        if k[s]!='ル':return None,'not ル'
        if b[i-1]=='ə':
            e=s
            q=k[:s].rstrip('*');star=k[len(q):s]
            m=next((x for x in(q[-2:],q[-1:]) if x in COL),None)
            vb=v(i-2)
            if vb and q and q[-1] in 'アイウエオー':                     # real リーアル -> リーオ, usual ユージュアル -> ユージュオー
                a=len(q)-1 if q[-1] in 'アエオイウ' and len(q)>1 and not(q[-1] in 'イウ' ) else len(q)
                ed.append((a,s+1,star+('オ' if b[i-2] in('iː','uː','aɪ','ɔɪ','aʊ','oʊ','eɪ','ɔː') else 'オー')))
            elif m:
                a=len(q)-len(m);t=COL[m]
                if a in fl:t='ロー';ed=[x for x in ed if x[0]!=a]
                ed.append((a,s+1,t+star))
            else:return None,'əl '+q[-2:]
        elif b[i-1]=='ɔː' and i+1<n:ed.append((s,s+1,''))
        elif b[i-1]=='oʊ' and i+1<n:ed.append((s,s+1,''))
        elif b[i-1][0] in VOW or b[i-1]=='r':ed.append((s,s+1,'オ'))
        else:return None,'l after '+b[i-1]
    for a,e,t in sorted(ed,reverse=True):k=k[:a]+t+k[e:]
    if end:
        m=re.search(r'(ッ?)(\*?)(ッ?)ト(\*?)$',k)
        if not m:return None,'end t'
        h=k[:m.start()]
        if not h.rstrip('*').endswith('ー'):
            # the small ッ belongs to the part before it
            s2=m[2]+m[4]
            k=(h[:-1]+'ッ*' if h.endswith('*') and not s2 else h+'ッ'+s2)
    return k,None
EXTRA={'entrepreneurial':'アントレプレ*ナー*リオー','genial':'*ジー*ニョー','congenial':'コン*ジー*ニョー'}
if __name__=='__main__':
    o=json.load(open(sys.argv[1]));bad=[];n=0
    for w,(ipa,k) in o.items():
        if w in EXTRA:o[w][1]=EXTRA[w];continue
        W=re.split(r'[ ]',w);I=ipa.split(' ');K=k.split(' ')
        if len(I)!=len(K):bad.append((w,ipa,k,'parts'));continue
        for j in range(len(I)):
            nv=j+1<len(I) and I[j+1].lstrip('ˈˌ')[:1] in VOW and I[j+1][:1]!=''
            r,e=word(W[j].lower().strip(',.') if len(W)==len(I) else '',I[j].strip(',.'),K[j],nv)
            if e:bad.append((w,I[j],K[j],e))
            else:K[j]=r
        k2=' '.join(K)
        if k2!=k:n+=1;o[w][1]=k2
    json.dump(o,open(sys.argv[2],'w'),ensure_ascii=False,indent=0)
    print(len(o),'changed',n,'left',len(bad));print('\n'.join(' | '.join(x) for x in bad))
