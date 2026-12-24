#!/bin/bash
# review helper: check + sheets for the given batches
cd "$(dirname "$0")/.."; for b in "$@"; do (node tools/check.js data/$b.js | grep -v look; OUT=/tmp/sheets/me node tools/sheet.js data/$b.js >/dev/null; python3 - $b <<'P'
import sys,glob
from PIL import Image
b=sys.argv[1];L=[Image.open(f'/tmp/sheets/me/{b}-{i}.png') for i in(0,30,60,90,) if glob.glob(f'/tmp/sheets/me/{b}-{i}.png')]
W=Image.new('RGB',(2400,max(L[0].height+(L[2].height if len(L)>2 else 0),1)),'white')
for i,x in enumerate(L[:4]):
    if i<3:W.paste(x,((i%2)*1200,(i//2)*L[0].height))
    else:W.paste(x,(1200,L[0].height))
W.save(f'/tmp/sheets/me/{b}.png')
P
) & done; wait
