# the thin frame of the drafts, measured from 6y.jpg (1100 wide on a 1320 page), drawn around the screen at its own size
import glob,os
from PIL import Image,ImageDraw
D='./'
K=1206/1020; Q=2
def px(v): return round(v*K*Q)
W,H=1100,2280
def box(d,a,r,c): d.rounded_rectangle([px(a[0]),px(a[1]),px(a[2])-1,px(a[3])-1],px(r),fill=c)
f=Image.new('RGBA',(px(W),px(H)),(0,0,0,0)); d=ImageDraw.Draw(f)
for a in ((4,417,30,514),(4,566,30,732),(4,767,30,934),(1070,616,1096,884)): box(d,a,4,(58,56,60,255))
sx,sy,sw,sh=40,30,1020,2220
box(d,(sx-25,sy-25,sx+sw+25,sy+sh+25),157+25,(112,110,112,255)); box(d,(sx-20,sy-20,sx+sw+20,sy+sh+20),157+20,(14,14,16,255))
size=(round(W*K),round(H*K)); f=f.resize(size,Image.LANCZOS)
m=Image.new('L',(1206*Q,2622*Q),0); ImageDraw.Draw(m).rounded_rectangle([0,0,1206*Q-1,2622*Q-1],round(157*K*Q),fill=255); m=m.resize((1206,2622),Image.LANCZOS)
os.makedirs(D+'framed',exist_ok=True)
for p in glob.glob(D+'scr/*.png'):
    s=Image.open(p).convert('RGB'); assert s.size==(1206,2622),(p,s.size)
    o=f.copy(); o.paste(s,(round(sx*K),round(sy*K)),m); o.save(D+'framed/'+os.path.basename(p))
