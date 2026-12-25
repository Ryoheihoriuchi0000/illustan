// node tools/build.js [outDir]  -> static site. Only batches that exist in data/ are published.
const fs=require('fs'),path=require('path');const {svg}=require('./kit');
const OUT=process.argv[2]||'site',D=__dirname+'/../data';fs.rmSync(OUT,{recursive:true,force:true});fs.mkdirSync(OUT+'/i',{recursive:true});
const esc=s=>s.replace(/&/g,'&amp;').replace(/</g,'&lt;'),OWN={'résumé':'resume-cv','out-of-date':'out-of-date-adj','up-to-date':'up-to-date-adj','face to face':'face-to-face-p'},slug=w=>OWN[w]||w.normalize('NFD').replace(/[\u0300-\u036f]/g,'').toLowerCase().replace(/[^a-z0-9]+/g,'-').replace(/^-|-$/g,'');
const TV=[[500,'500点','基礎の単語'],[600,'600点','よく出る単語'],[730,'730点','仕事の単語'],[860,'860点','差がつく単語'],[990,'990点','満点を狙う単語']];
// Only files known to git are published, so half-written batches never go out.
const tracked=require('child_process').execSync('git ls-files data',{cwd:__dirname+'/..'}).toString().split('\n').map(f=>path.basename(f));
// data/fit.json (made by tools/fit.js) holds a wider frame for pictures that run past the edge.
const fit=fs.existsSync(D+'/fit.json')?require(D+'/fit.json'):{};const fitBySlug=Object.fromEntries(Object.entries(fit).map(([w,v])=>[slug(w),v]));
const frame=(s,t)=>{const v=fitBySlug[s];return v?t.replace('viewBox="0 0 600 600"',`viewBox="${v[0]} ${v[1]} ${v[2]} ${v[2]}"`).replace('<rect width="600" height="600"',`<rect x="${v[0]}" y="${v[1]}" width="${v[2]}" height="${v[2]}"`):t};
const art=(s,a)=>fs.existsSync(`${D}/art/${s}.svg`)?fs.readFileSync(`${D}/art/${s}.svg`,'utf8'):frame(s,svg(a()));
const fixed=require(D+'/fixed.js');const B={},P={};// B words, P phrases (熟語) per level
for(const f of tracked.filter(f=>/^\d+-p?\d+\.js$/.test(f)).sort()){const[l,n]=f.slice(0,-3).split('-');const ph=n[0]=='p';((ph?P:B)[l]??=[]).push({n:ph?n:+n,d:require(path.resolve(D,f)).map(x=>fixed[x[0]]?[x[0],...fixed[x[0]],x[5]]:x)})}
// n-*.js hold the words that only the other exam tabs use, n-p*.js their idioms.
const X={};const put=x=>{X[x[0]]??=x};[...Object.values(B),...Object.values(P)].flat().flatMap(b=>b.d).forEach(put);
for(const f of tracked.filter(f=>/^n-p?\d+\.js$/.test(f)).sort())require(path.resolve(D,f)).forEach(put);
const seen={};const fileOf=w=>{const s=slug(w);if(seen[s]&&seen[s]!=w)throw Error('slug clash '+w);seen[s]=w;return s};
const hash=s=>require('crypto').createHash('md5').update(s).digest('hex').slice(0,8);
const css=fs.readFileSync(__dirname+'/style.css','utf8');fs.writeFileSync(OUT+'/style.css',css);
const quiz=fs.readFileSync(__dirname+'/quiz.js','utf8');fs.writeFileSync(OUT+'/quiz.js',quiz);const qv=hash(quiz);
// Exams. lv: [folder, short name for the level bar, name, note]. TOEIC levels come from the batch files, the others from data/exams.json.
const EX=[
{n:'TOEIC',d:'',lv:TV.map(([l,n,s])=>[l,l,n,s]),bar:'点数',h:'TOEIC 単語をイラストで覚える',foot:up=>`<p>点数の分け方は目安です。ETS が公表している点数と CEFR の対応を軸に、CEFR-J Wordlist の級と、英語全体・TOEIC 教材での出やすさから決めています。</p>`,tm:'TOEIC is a registered trademark of ETS. This website is not endorsed or approved by ETS.<br>TOEIC は ETS の登録商標です。このサイトは ETS の承認を受けたものではありません。'},
{n:'TOEFL',d:'toefl/',k:'toefl',bar:'スコア',lv:[['3','3〜3.5','3〜3.5','CEFR B1 の単語'],['4','4〜4.5','4〜4.5','CEFR B2 の単語'],['5','5〜5.5','5〜5.5','CEFR C1 の単語'],['6','6','6','CEFR C2 の単語']],h:'TOEFL 単語をイラストで覚える',foot:up=>`<p>スコア（1〜6）の分け方は目安です。ETS が公表しているスコアと CEFR の対応を軸に、CEFR-J Wordlist の級と、英語全体での出やすさから決めています。</p>`,tm:'TOEFL and TOEFL iBT are registered trademarks of ETS. This website is not endorsed or approved by ETS.<br>TOEFL、TOEFL iBT は ETS の登録商標です。このサイトは ETS の承認を受けたものではありません。'},
{n:'IELTS',d:'ielts/',k:'ielts',bar:'バンド',lv:[['5','5','5','CEFR B1 の単語'],['6','5.5〜6.5','5.5〜6.5','CEFR B2 の単語'],['7','7〜7.5','7〜7.5','CEFR C1 の単語'],['8','8〜9','8〜9','CEFR C2 の単語']],h:'IELTS 単語をイラストで覚える',foot:up=>`<p>バンドの分け方は目安です。公表されているバンドと CEFR の対応を軸に、CEFR-J Wordlist の級と、英語全体での出やすさから決めています。</p>`,tm:'IELTS は共同所有者（British Council、IDP IELTS、Cambridge University Press &amp; Assessment）の登録商標です。このサイトは IELTS の共同所有者と関係がなく、承認も受けていません。'},
{n:'英検',d:'eiken/',k:'eiken',bar:'級',lv:[['5','5','5級','中学初級程度'],['4','4','4級','中学中級程度'],['3','3','3級','中学卒業程度'],['pre2','準2','準2級','高校中級程度'],['pre2plus','準2＋','準2級プラス','高校上級程度'],['2','2','2級','高校卒業程度'],['pre1','準1','準1級','大学中級程度'],['1','1','1級','大学上級程度']],h:'英検の単語をイラストで覚える',foot:up=>`<p>級の分け方は目安です。CEFR-J Wordlist の級と、英語全体での出やすさから決めています。各級には、その級で新しく覚える単語を載せています。</p>`,tm:'英検® は、公益財団法人 日本英語検定協会の登録商標です。このサイトは、公益財団法人 日本英語検定協会の承認や推奨、その他の検討を受けたものではありません。'},
{n:'大学受験',d:'daigaku/',k:'daigaku',bar:'レベル',lv:[['1','基礎','基礎','高校1年までの単語'],['2','共通テスト','共通テスト','共通テストの単語'],['3','標準','標準大','標準的な私大・国公立大の単語'],['4','難関','難関大','難関大の単語'],['5','最難関','最難関大','最難関大の単語']],h:'大学受験の単語をイラストで覚える',foot:up=>`<p>レベルの分け方は目安です。CEFR-J Wordlist の級と、英語全体での出やすさから決めています。</p>`},
{n:'高校受験',d:'koukou/',k:'koukou',bar:'学年',lv:[['1','中1','中1','中学1年までの単語'],['2','中2','中2','中学2年の単語'],['3','中3','中3','中学3年の単語'],['4','難関高','難関高','難関高の単語']],h:'高校受験の単語をイラストで覚える',foot:up=>`<p>学年の分け方は目安です。CEFR-J Wordlist の級と、英語全体での出やすさから決めています。</p>`},
{n:'英会話',d:'eikaiwa/',k:'eikaiwa',bar:'レベル',lv:[['1','初級','初級','まず覚える単語'],['2','中級','中級','会話が広がる単語'],['3','上級','上級','くわしく話す単語']],h:'英会話の単語をイラストで覚える',foot:up=>`<p>レベルの分け方は目安です。CEFR-J Wordlist の級と、話し言葉での出やすさから決めています。</p>`}];
const LIST=fs.existsSync(D+'/exams.json')?require(D+'/exams.json'):{};
const css8=hash(css);
const credit=up=>`<p>単語の選定：<a href="https://www.newgeneralservicelist.com/">New General Service List 1.2、NGSL-Spoken 1.2、New Academic Word List 1.2、TOEIC Service List 1.2、Business Service List 1.2</a>（Browne, C., Culligan, B., and Phillips, J.、CC BY-SA 4.0）。級：『CEFR-J Wordlist Version 1.5』東京外国語大学投野由紀夫研究室、Octanove Vocabulary Profile C1/C2（CC BY-SA 4.0）。単語表は CC BY-SA 4.0 で公開しています。</p><p>発音：<a href="${up}cmudict-license.txt">The CMU Pronouncing Dictionary</a>（Carnegie Mellon University）をもとに作成したアメリカ英語の発音です。カタカナは目安で、太字がアクセントです。</p>`;
const DOC=require('./docs');const ROW={};const links=up=>`<nav class="fl" aria-label="このサイトについて">${DOC.map(([d,t])=>`<a href="${up}${d}/">${t}</a>`).join('')}</nav>`;
const page=(up,title,desc,body,e=EX[0])=>{const on=e.lv?.filter(l=>l.on)||[];const lv=on.length?`<nav class="lv" aria-label="${e.bar}">${on.map(([l,s])=>`<a href="${up}${e.d}${l}/">${s}</a>`).join('')}</nav>`:'',tabs=`<nav class="tabs" aria-label="試験">${EX.map(x=>`<a href="${up}${x.d||'./'}"${x==e?' aria-current="page"':''}>${x.n}</a>`).join('')}</nav>`;return`<!doctype html><html lang="ja"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>${title}</title><meta name="description" content="${desc}"><link rel="icon" href="${up}i/unwavering.svg"><link rel="stylesheet" href="${up}style.css?v=${css8}"></head><body><header><a class="logo" href="${up}./">illustan</a>${tabs}</header>${lv}<main>${body}</main><footer>${on.length?`${e.foot(up)}${credit(up)}${e.tm?`<p>${e.tm}</p>`:''}`:''}${links(up)}</footer></body></html>`};
// A repeated attribute makes the browser refuse the whole SVG file, so stop the build.
const wr=(f,s)=>{if(f.endsWith('.svg'))for(const t of s.match(/<[a-z][^>]*>/gi)){const n=[...t.matchAll(/\s([\w:-]+)="/g)].map(m=>m[1]);if(new Set(n).size<n.length)throw Error(f+' repeated attribute '+t)}fs.mkdirSync(path.dirname(OUT+'/'+f),{recursive:true});fs.writeFileSync(OUT+'/'+f,s)};
// data/pron.json: word -> [IPA, katakana with the stressed part between * *]
const PR=fs.existsSync(D+'/pron.json')?require(D+'/pron.json'):{};
const mark=s=>esc(s).replace(/\*([^*]+)\*/,'<b>$1</b>');
// The data keeps ˈ and ˌ before the syllable; the page shows them on the vowel, as Japanese dictionaries do: ˈ -> á, ˌ -> à.
const onVowel=(s,w)=>{const r=s.replace(/([ˈˌ])([^ˈˌ aeiouæɑɔɝɪʊʌɛəɚ]*)([aeiouæɑɔɝɪʊʌɛəɚ])/g,(_,m,c,v)=>c+(v+(m=='ˈ'?'\u0301':'\u0300')).normalize('NFC'));if(/[ˈˌ]/.test(r))throw Error('stress mark without a vowel: '+w+' '+s);return r};
const pron=w=>`<p class="pr"><span class="ip" lang="en-fonipa">/${esc(onVowel(PR[w][0],w))}/</span><span class="kn">${mark(PR[w][1])}</span></p>`;
// data/notes/*.txt: the words under a picture, "id|part＝meaning|..."
const NOTE={};if(fs.existsSync(D+'/notes'))for(const f of fs.readdirSync(D+'/notes').sort())for(const l of fs.readFileSync(D+'/notes/'+f,'utf8').split('\n').filter(Boolean)){const i=l.indexOf('|');NOTE[l.slice(0,i)]=l.slice(i+1)}
const drawn={};const pict=x=>{const s=fileOf(x[0]);if(!drawn[s]){drawn[s]=1;wr(`i/${s}.svg`,art(s,x[5]))}return s};
const noPr=new Set();const N0=n=>n.toLocaleString();let used=new Set();
for(const e of EX){
 // e.lv[i].w / .p : sets of words / idioms on this level, in page order. A level goes out only when every word of it exists.
 e.lv.forEach((l,i)=>{const cut=(ws,ph)=>{const o=[];for(let a=0;a<ws.length;a+=100)o.push({n:(ph?'p':'')+(o.length+1),ph,d:ws.slice(a,a+100)});if(o.length>1&&o.at(-1).d.length<30){const t=o.pop();o.at(-1).d=o.at(-1).d.concat(t.d)}return o};
  if(!e.k){l.w=(B[l[0]]||[]).map(b=>({n:b.n,d:b.d}));l.p=(P[l[0]]||[]).map(b=>({n:b.n,ph:1,d:b.d}))}
  else{const ws=(LIST[e.k]?.[i]||[]).filter(w=>!process.env.PREVIEW||X[w]&&PR[w]),ps=LIST[e.k+'-p']?.[i]||[],ok=ws.length&&ws.every(w=>X[w]&&PR[w]);l.w=ok?cut(ws.map(w=>X[w])):[];l.p=ok?cut(ps.filter(w=>X[w]&&PR[w]).map(w=>X[w]),1):[]}
  l.on=l.w.length>0;for(const s of[l.w,l.p]){let n=0;for(const b of s){b.from=n+1;b.to=n+=b.d.length;for(const x of b.d){used.add(x[0]);if(!PR[x[0]])noPr.add(x[0])}}}
  for(const b of l.w)for(const x of b.d)(ROW[x[0]]??={})[e.n]=l[2];
  l.cw=l.w.reduce((a,b)=>a+b.d.length,0);l.cp=l.p.reduce((a,b)=>a+b.d.length,0)});
 if(noPr.size)throw Error('no pronunciation: '+[...noPr].join(', '));   // every word that goes out has one
 const up1='../'.repeat(e.d?2:1),up2=up1+'../',T=e.k?e.n+' ':'TOEIC ';
 for(const l of e.lv){if(!l.on)continue;const[dir,,name,sub]=l,all=[...l.w,...l.p],base=e.d+dir+'/',full=e.k?`${e.n} ${name}`:name;
  all.forEach((b,i)=>{const cards=b.d.map((x,j)=>{const[w,pos,ja,en,tr]=x,s=pict(x);return`<li id="${s}"><figure><img src="${up2}i/${s}.svg" alt="" width="600" height="600" loading="${j<5?'eager':'lazy'}">${NOTE[s]?`<figcaption>${NOTE[s].split('|').map(t=>`<span>${esc(t)}</span>`).join('')}</figcaption>`:''}</figure><div><h2 lang="en" data-n="${b.from+j}">${esc(w)}</h2>${pron(w)}<p class="ja"><span>${pos}</span>${esc(ja.replace(/；/g,'、').replace(/～/g,'〜'))}</p><p class="en" lang="en">${mark(en.replace(/'/g,"’"))}</p><p class="tr">${esc(tr)}</p></div></li>`}).join('');
   const go=(x,t)=>x?`<a href="../${x.n}/">${t}</a>`:'<span></span>',k=b.ph?'熟語 ':'',r=`${k}${b.from}〜${b.to}`;
   wr(`${base}${b.n}/index.html`,page(up2,`${full} ${r} | illustan`,`${T}${name}レベルの英${b.ph?'熟語':'単語'}をイラストと例文で。`,`<p class="crumb"><a href="../">${name}</a></p><h1>${name}　${r}</h1><a class="tb" href="#_test">テスト</a><ol class="cards">${cards}</ol><div class="pn">${go(all[i-1],'前の回')}${go(all[i+1],'次の回')}</div><section id="_test" data-r="${r}" hidden></section><script src="${up2}quiz.js?v=${qv}"></script>`,e))});
  const pic=(b,n)=>b.d.filter((_,i)=>i%Math.floor(b.d.length/n)==0).slice(0,n).map(x=>`<img src="${up1}i/${slug(x[0])}.svg" alt="" width="600" height="600" loading="lazy">`).join('');
  const list=xs=>`<ul class="sets">${xs.map(b=>`<li><a href="${b.n}/"><strong>${b.from}〜${b.to}</strong><span class="pics">${pic(b,4)}</span><span class="ws" lang="en">${b.d.slice(0,b.ph?3:4).map(x=>esc(x[0])).join(', ')} …</span></a></li>`).join('')}</ul>`;
  wr(`${base}index.html`,page(up1,`${full}の単語 | illustan`,`${T}${name}レベルの英単語 ${l.cw}語${l.cp?`と熟語 ${l.cp}個`:''}。`,`<h1>${name}　${sub}</h1><p class="lead">${N0(l.cw)}語</p>${list(l.w)}${l.cp?`<h1 class="sec" id="jukugo">熟語</h1><p class="lead">${l.cp}個</p>${list(l.p)}`:''}`,e))}
 const up0=e.d?'../':'',cw=e.lv.reduce((a,l)=>a+l.cw,0),cp=e.lv.reduce((a,l)=>a+l.cp,0);
 wr(e.d+'index.html',cw?page(up0,e.k?`${e.h} | illustan`:'illustan | TOEIC 単語をイラストで覚える',e.k?`${e.n} の英単語を、レベルごとに簡単なイラストと例文で覚えるサイトです。`:'TOEIC の英単語を、点数ごとに簡単なイラストと例文で覚えるサイトです。',`<h1>${e.h}</h1><p class="lead">${cp?`単語 ${N0(cw)}語・熟語 ${N0(cp)}個、`:`全${N0(cw)}語、`}すべてイラストと例文付き</p><ul class="levels">${e.lv.map(l=>{const[dir,,n,s]=l;if(!l.on)return`<li class="off"><div><strong>${n}</strong><span>${s}</span><em>準備中</em></div></li>`;const xs=l.w.flatMap(x=>x.d);return`<li><a href="${dir}/"><div><strong>${n}</strong><span>${s}</span><em>${l.cw}語${l.cp?`<br>熟語 ${l.cp}個`:''}</em></div><span class="pics">${[.13,.37,.62].map(q=>xs[Math.floor(xs.length*q)]).map(x=>`<img src="${up0}i/${slug(x[0])}.svg" alt="" width="600" height="600">`).join('')}</span></a></li>`}).join('')}</ul>`,e):page(up0,`${e.n} | illustan`,`${e.n} の英単語をイラストと例文で。準備中です。`,`<h1>${e.n}</h1><p class="lead">準備中です</p>`,e));
 if(cw)console.log(e.n,cw,'words',cp,'idioms')}
for(const[d,t,h]of DOC)wr(d+'/index.html',page('../',`${t} | illustan`,`illustan の${t}です。`,`<article class="doc"><h1>${t}</h1>${h}</article>`,{}));
wr('wordlist.csv','\ufeffword,'+EX.map(e=>e.n).join(',')+'\n'+Object.entries(ROW).map(([w,o])=>[w,...EX.map(e=>o[e.n]||'')].join(',')).join('\n')+'\n');
if(!drawn.unwavering)wr('i/unwavering.svg',art('unwavering'));
fs.copyFileSync(D+'/CMUDICT-LICENSE.txt',OUT+'/cmudict-license.txt');wr('.nojekyll','');if(process.env.CNAME)wr('CNAME',process.env.CNAME+'\n');console.log(used.size,'entries ->',OUT);
require('./sitemap')(OUT);
