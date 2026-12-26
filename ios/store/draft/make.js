// node cl.js <screens folder> <out folder> [first slide only: 0/1]
const {chromium}=require('playwright'),fs=require('fs');
const D='/tmp/claude-0/s/653671998668/scratchpad/',S=process.argv[2],O=process.argv[3];fs.mkdirSync(O,{recursive:true});
const W={};for(const w of JSON.parse(fs.readFileSync(D+'appdata/words.json')).words)W[w.id]=w;
const pic=x=>`<img src="data:image/svg+xml;base64,${fs.readFileSync(D+'live/i/'+x+'.svg').toString('base64')}">`;
const kana=s=>s.split('*').map((t,i)=>i%2?`<b>${t}</b>`:`<i>${t}</i>`).join('');
const ph=(n,w,x,y,r)=>`<img class=ph src="file://${S}/${n}.png" style="width:${w}px;left:${x}px;top:${y}px;transform:rotate(${r}deg)">`;
const card=(x,w,l,t,r)=>`<div class="pop" style="width:${w}px;left:${l}px;top:${t}px;transform:rotate(${r}deg)">${pic(x)}</div>`;
const side=(t,l,y,r)=>`<div class="side" style="left:${l}px;top:${y}px;transform:rotate(${r}deg)">${t}</div>`;
const badge=(t,l,y)=>`<div class="badge" style="left:${l}px;top:${y}px">${pic(t)}</div>`;
const ex=[['TOEIC','500点〜990点'],['英検','5級〜準2級プラス'],['TOEFL','3〜4.5'],['IELTS','5〜6.5'],['大学受験','基礎〜標準大'],['高校受験','中1〜難関高'],['英会話','初級〜上級']];
const pw=(x,w,l,t,r)=>`<div class="pop pw" style="width:${w}px;left:${l}px;top:${t}px;transform:rotate(${r}deg)">${pic(x)}<h2>${W[x].w}</h2><p>${kana(W[x].kn)}</p><h3>${W[x].ja}</h3></div>`;
const P={
1:['英単語を<br>直感で覚える',ph('word-reluctant',1080,300,610,20)+`<div class=side style="left:196px;top:596px;font-size:68px;line-height:1.18;transform:rotate(20deg)">ピクトグラムで<br>覚える英単語帳</div>`+pw('reluctant',900,70,1000,20)+ph('word-threat',700,850,2060,20)+'<div class=seal><span>収録単語数</span><b>7000<i>語</i></b><span>以上もある！</span></div>'],
2:['<span class="plate">抽象的な単語も</span><br><span class="plate">ピクトで表現</span>',[['threat',-22,470,8],['justice',640,440,-8],['success',-22,1490,8],['unwavering',640,1460,-8]].map(a=>ph('word-'+a[0],700,a[1],a[2],a[3])).join('')],
3:['英単語に合う<br>ピクトを選ぶ',ph('circle',1100,110,560,0)],
4:['実際の音に近い<br>カタカナ発音',ph('word-possible',1080,180,600,-20)+ph('word-final',760,-250,1960,-20)+`<div class="pop kp" style="left:130px;top:1230px;transform:rotate(-20deg)"><div>possible</div><p>${kana(W.possible.kn)}</p><div>university</div><p>${kana(W.university.kn)}</p><div>final</div><p>${kana(W.final.kn)}</p></div>`],
5:['試験対策から<br>英会話まで対応',ph('books',1080,120,600,20)+`<div class="pop ex" style="left:130px;top:1040px;transform:rotate(20deg)">${ex.map(e=>`<div><b>${e[0]}</b><span>${e[1]}</span></div>`).join('')}</div>`+'<div class=seal><span>収録単語数</span><b>7000<i>語</i></b><span>以上もある！</span></div>'],
6:['ピクト付きで<br>単語を一覧表示',ph('list',1100,110,560,0)]};
const css=`*{box-sizing:border-box;margin:0}body{width:1320px;height:2868px;color:#111;font-family:'Noto Sans JP';font-weight:900;overflow:hidden;position:relative}
h1{position:absolute;left:0;right:0;top:84px;font-size:166px;line-height:1.3;text-align:center;font-weight:400;font-family:'RocknRoll One';z-index:5;letter-spacing:4px}
.plate{display:inline-block;background:#111;color:#fff;padding:0 44px 8px;margin-bottom:14px;border-radius:26px;line-height:1.36}
.ph{position:absolute;filter:drop-shadow(0 26px 50px #0005)}
.pw{padding:20px 40px 46px;text-align:center}.pw h2{font:900 118px/1.1 Inter,'Noto Sans JP';letter-spacing:-3px}.pw p{font-size:66px;line-height:1.35}.pw p i{font-style:normal;font-weight:500}.pw h3{font-size:84px;line-height:1.3;font-weight:900}
.pop{position:absolute;background:#fff;border:12px solid #111;border-radius:88px;box-shadow:0 40px 90px #0005;z-index:3;overflow:hidden}.pop img{display:block;width:100%}
.seal{position:absolute;left:36px;bottom:70px;width:620px;height:620px;border-radius:50%;background:#111;color:#FFD21F;border:16px solid #fff;box-shadow:0 30px 70px #0007;transform:rotate(-10deg);display:flex;flex-direction:column;align-items:center;justify-content:center;line-height:1.08;white-space:nowrap;z-index:6;font-family:'RocknRoll One';font-weight:400}.seal b{font-weight:400;font-size:156px;letter-spacing:-4px;line-height:1.14}.seal i{font-style:normal;font-size:88px;letter-spacing:0;margin-left:6px}.seal span{font-size:78px;color:#fff}
.side{font-family:'RocknRoll One';font-weight:400;position:absolute;writing-mode:vertical-rl;font-size:84px;line-height:1;z-index:4;white-space:nowrap;transform-origin:50% 0}
.kp{padding:52px 64px 60px;width:1040px}.kp div{font-size:92px;line-height:1.1}.kp p{font-size:96px;line-height:1.2;margin-bottom:34px;white-space:nowrap}.kp p:last-child{margin:0}.kp i{font-style:normal;font-weight:500}
.ex{padding:34px 54px;width:1010px}.ex div{display:flex;align-items:center;justify-content:space-between;padding:30px 0;border-bottom:6px solid #ddd;white-space:nowrap}.ex div:last-child{border:0}.ex b{font-size:88px;line-height:1.2}.ex span{font-size:62px;font-weight:700}`;
const BG={w:'#ffffff',g:'#e9e9ea',y:'#ffd21f'};
(async()=>{const b=await chromium.launch(),c=await b.newContext({viewport:{width:1320,height:2868}});
const jobs=(process.argv[4]||'1w,1g,1y,2w,3w,4w,5w,6w').split(',');
await Promise.all(jobs.map(async k=>{const p=await c.newPage(),f=O+'/'+k+'.html',[h,m]=P[k[0]];
fs.writeFileSync(f,`<!doctype html><meta charset=utf-8>${[500,700,900].map(w=>`<link rel=stylesheet href="file://${D}st/f/package/${w}.css">`).join('')}<link rel=stylesheet href="file://${D}st/f/rocknroll-one/package/400.css"><link rel=stylesheet href="file://${D}st/f/in/package/900.css"><style>${css}</style><body style="background:${BG[k[1]]}"><h1>${h}</h1>${m}`);
await p.goto('file://'+f);await p.evaluate(()=>document.fonts.ready);await p.screenshot({path:O+'/'+k+'.png'});fs.unlinkSync(f)}));await b.close()})();
