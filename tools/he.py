import re,sys
for f in sys.argv[1:]:
    o=open(f).read().split('\n');n=0
    for i,l in enumerate(o):
        m=re.match(r"\['[^']*','[^']*','[^']*',(.*)",l)
        if m and re.search(r'\b(He|His)\b',l) and 'その人' in l:o[i]=l.replace('その人','彼');n+=1
    if n:open(f,'w').write('\n'.join(o));print(f,n)
