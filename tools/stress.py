# Every entry carries exactly one main stress mark (ˈ), on the same word as the bold katakana; other marks in a phrase become ˌ.
# Words with only a weak vowel (a, the ...) stay unmarked. Prints what it could not place.
import json,re,os,sys
P=os.path.join(os.path.dirname(__file__),'..','data','pron.json');o=json.load(open(P))
FULL=re.compile('[aeiouæɑɔɝɪʊʌɛ]');n=0;bad=[]
for w,v in o.items():
    ipa,kana=v;a=ipa.split(' ');b=kana.split(' ');new=ipa
    if len(a)==1:
        if ipa.count('ˈ')==0:
            if not FULL.search(ipa):continue
            syl=len(re.findall('[aeiouæɑɔəɚɝɪʊʌɛ]',re.sub('aɪ|aʊ|eɪ|oʊ|ɔɪ','A',ipa).replace('A','a')))
            if syl!=1:bad.append((w,v));continue
            new='ˈ'+ipa
        elif ipa.count('ˈ')>1:bad.append((w,v));continue
    else:
        i=[k for k,x in enumerate(b) if '*' in x]
        if len(a)!=len(b) or not i:bad.append((w,v));continue
        i=i[0];t=[x.replace('ˈ','ˌ') if k!=i else x for k,x in enumerate(a)]
        if 'ˈ' not in t[i]:
            t[i]=t[i].replace('ˌ','ˈ',1) if 'ˌ' in t[i] else 'ˈ'+t[i]
        elif t[i].count('ˈ')>1:bad.append((w,v));continue
        new=' '.join(t)
    if new!=ipa:n+=1;v[0]=new
print('marked',n,'could not place',len(bad));[print(' ',x) for x in bad[:80]]
if '-n' not in sys.argv:json.dump(o,open(P,'w'),ensure_ascii=False,indent=0)
