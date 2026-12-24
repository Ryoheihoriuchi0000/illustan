# python3 tools/pronfix.py : keeps data/pron.json even (same katakana for the same word, alone and inside a phrase)
import json,re,os
P=os.path.dirname(os.path.abspath(__file__))+'/../data/pron.json';o=json.load(open(P));log=[]
def put(w,k):
    if o[w][1]!=k:log.append((w,o[w][1],k));o[w][1]=k
for w,(i,k) in list(o.items()):                                   # a long vowel takes no ッ : take テイク, page ペイジ
    a=i.split(' ');b=k.split(' ')
    if len(a)!=len(b):continue
    for j,x in enumerate(a):
        if re.search(r'(eɪ|aɪ|ɔɪ|iː|uː|oʊ|aʊ)(k|t|p|dʒ|tʃ|d|ɡ)$',x):b[j]=re.sub(r'ッ(\*?[クトプジチドグ]\*?)$',r'\1',b[j])
        if re.search(r'(?<![eaɔ])[ɪæɑeʌ]ks$',x):b[j]=re.sub(r'(?<=[ァ-ヴ])(?<![ッンー])(\*?)クス$',r'\1ックス',b[j])
    put(w,' '.join(b))
for w,k in{'of':'*オ*ヴ','on':'*オン*','to':'*トゥ*','really':'*リー*アリ','desperate':'*デ*スパレット','at':'*ア*ット'}.items():
    if w in o:put(w,k)
KEEP={('content','コンテント'),('rebel','リベル'),('used','ユースト'),('have','ハフ'),('close','クロウス'),('use','ユース'),('object','オブジェクト'),('excess','イクセス'),('elaborate','イラボレイト'),('record','レカード'),('wind','ワインド'),('excuse','イクスキューズ'),('subject','サブジェクト'),('to','トゥ'),('at','アト'),('or','オア'),('a','ア'),('and','アンド'),('the','ザ'),('the','ズィ')}
for w,(i,k) in list(o.items()):
    if ' ' not in w:continue
    W=w.split(' ');K=k.split(' ')
    if len(W)!=len(K):continue
    for j,x in enumerate(W):
        s=o.get(x);b=K[j].replace('*','')
        if not s or ' ' in x or s[1].replace('*','')==b or (x,b) in KEEP:continue
        K[j]=s[1] if '*' in K[j] else s[1].replace('*','')
    put(w,' '.join(K))
for w,k in{'subject':'*サ*ブジェクト','climate':'ク*ライ*メット','settle':'*セ*トル','box':'*バ*ックス'}.items():
    if w in o:put(w,k)
json.dump(o,open(P,'w'),ensure_ascii=False,indent=0);print(len(o),'changed',len(log));print('\n'.join(' | '.join(x) for x in log))
