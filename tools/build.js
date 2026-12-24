// node tools/build.js [outDir]  -> static site. Only batches that exist in data/ are published.
const fs=require('fs'),path=require('path');const {svg}=require('./kit');
const OUT=process.argv[2]||'site',D=__dirname+'/../data';fs.rmSync(OUT,{recursive:true,force:true});fs.mkdirSync(OUT+'/i',{recursive:true});
const esc=s=>s.replace(/&/g,'&amp;').replace(/</g,'&lt;'),slug=w=>w=='résumé'?'resume-cv':w.normalize('NFD').replace(/[\u0300-\u036f]/g,'').toLowerCase().replace(/[^a-z0-9]+/g,'-').replace(/^-|-$/g,'');
const LV=[[500,'500点','基礎の単語'],[600,'600点','よく出る単語'],[730,'730点','仕事の単語'],[860,'860点','差がつく単語'],[990,'990点','満点を狙う単語']];
// Only files known to git are published, so half-written batches never go out.
const tracked=require('child_process').execSync('git ls-files data',{cwd:__dirname+'/..'}).toString().split('\n').map(f=>path.basename(f));
// data/fit.json (made by tools/fit.js) holds a wider frame for pictures that run past the edge.
const fit=fs.existsSync(D+'/fit.json')?require(D+'/fit.json'):{};const fitBySlug=Object.fromEntries(Object.entries(fit).map(([w,v])=>[slug(w),v]));
const frame=(s,t)=>{const v=fitBySlug[s];return v?t.replace('viewBox="0 0 600 600"',`viewBox="${v[0]} ${v[1]} ${v[2]} ${v[2]}"`).replace('<rect width="600" height="600"',`<rect x="${v[0]}" y="${v[1]}" width="${v[2]}" height="${v[2]}"`):t};
const art=(s,a)=>fs.existsSync(`${D}/art/${s}.svg`)?fs.readFileSync(`${D}/art/${s}.svg`,'utf8'):frame(s,svg(a()));
const fixed=require(D+'/fixed.js');const B={},P={};// B words, P phrases (熟語) per level
for(const f of tracked.filter(f=>/^\d+-p?\d+\.js$/.test(f)).sort()){const[l,n]=f.slice(0,-3).split('-');const ph=n[0]=='p';((ph?P:B)[l]??=[]).push({n:ph?n:+n,d:require(path.resolve(D,f)).map(x=>fixed[x[0]]?[x[0],...fixed[x[0]],x[5]]:x)})}
const seen={};const fileOf=w=>{const s=slug(w);if(seen[s]&&seen[s]!=w)throw Error('slug clash '+w);seen[s]=w;return s};
const css=fs.readFileSync(__dirname+'/style.css','utf8');fs.writeFileSync(OUT+'/style.css',css);
const cnt=o=>Object.values(o).flat().reduce((a,b)=>a+b.d.length,0),total=cnt(B),totalP=cnt(P);
// Exam tabs. Only TOEIC has words so far; the others get a page that says 準備中.
const EX=[['TOEIC',''],['TOEFL','toefl/'],['IELTS','ielts/'],['英検','eiken/'],['大学受験','daigaku/'],['高校受験','koukou/'],['英会話','eikaiwa/']];
const page=(up,title,desc,body,cur='TOEIC')=>{const lv=cur=='TOEIC'?`<nav class="lv" aria-label="点数">${LV.filter(([l])=>B[l]).map(([l])=>`<a href="${up}${l}/">${l}</a>`).join('')}</nav>`:'',tabs=`<nav class="tabs" aria-label="試験">${EX.map(([n,d])=>`<a href="${up}${d||'./'}"${n==cur?' aria-current="page"':''}>${n}</a>`).join('')}</nav>`;return`<!doctype html><html lang="ja"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>${title}</title><meta name="description" content="${desc}"><link rel="icon" href="${up}i/unwavering.svg"><link rel="stylesheet" href="${up}style.css?v=${require('crypto').createHash('md5').update(css).digest('hex').slice(0,8)}"></head><body><header><a class="logo" href="${up}./">illustan</a>${tabs}</header>${lv}<main>${body}</main>${cur!='TOEIC'?'':`<footer><p>点数の分け方は目安です。ETS が公表している点数と CEFR の対応を軸に、CEFR-J Wordlist の級と、英語全体・TOEIC 教材での出やすさから決めています。</p><p>単語の選定：<a href="https://www.newgeneralservicelist.com/">New General Service List 1.2、TOEIC Service List 1.2</a>（Browne, C., Culligan, B., and Phillips, J.、CC BY-SA 4.0）。級：『CEFR-J Wordlist Version 1.5』東京外国語大学投野由紀夫研究室、Octanove Vocabulary Profile C1/C2（CC BY-SA 4.0）。単語表は CC BY-SA 4.0 で公開しています。</p><p>発音：<a href="${up}cmudict-license.txt">The CMU Pronouncing Dictionary</a>（Carnegie Mellon University）をもとに作成したアメリカ英語の発音です。カタカナは目安で、太字がアクセントです。</p><p>TOEIC is a registered trademark of ETS. This website is not endorsed or approved by ETS.<br>TOEIC は ETS の登録商標です。このサイトは ETS の承認を受けたものではありません。</p></footer>`}</body></html>`};
// A repeated attribute makes the browser refuse the whole SVG file, so stop the build.
const wr=(f,s)=>{if(f.endsWith('.svg'))for(const t of s.match(/<[a-z][^>]*>/gi)){const n=[...t.matchAll(/\s([\w:-]+)="/g)].map(m=>m[1]);if(new Set(n).size<n.length)throw Error(f+' repeated attribute '+t)}fs.mkdirSync(path.dirname(OUT+'/'+f),{recursive:true});fs.writeFileSync(OUT+'/'+f,s)};
// data/pron.json: word -> [IPA, katakana with the stressed part between * *]
const PR=fs.existsSync(D+'/pron.json')?require(D+'/pron.json'):{};
const pron=w=>PR[w]?`<p class="pr"><span class="ip" lang="en-fonipa">/${esc(PR[w][0])}/</span><span class="kn">${mark(PR[w][1])}</span></p>`:'';
const quiz=fs.readFileSync(__dirname+'/quiz.js','utf8');fs.writeFileSync(OUT+'/quiz.js',quiz);const qv=require('crypto').createHash('md5').update(quiz).digest('hex').slice(0,8);
const mark=s=>esc(s).replace(/\*([^*]+)\*/,'<b>$1</b>');
// Every word and phrase must have a pronunciation before it goes out.
const noPr=[...Object.values(B),...Object.values(P)].flat().flatMap(b=>b.d).filter(x=>!PR[x[0]]).map(x=>x[0]);if(noPr.length)throw Error('no pronunciation: '+noPr.join(', '));
let first={};
let firstP={};
for(const[l,name,sub]of LV){const bs=B[l];if(!bs)continue;const ps=P[l]||[],all=[...bs,...ps];let no=0;
 all.forEach((b,i)=>{b.ph=typeof b.n=='string';if(b.ph&&!all[i-1].ph){first[l]=no;no=0}const from=no+1;const cards=b.d.map(([w,pos,ja,en,tr,a])=>{no++;const s=fileOf(w);wr(`i/${s}.svg`,art(s,a));return`<li id="${s}"><img src="../../i/${s}.svg" alt="" width="600" height="600" loading="${no-from<6?'eager':'lazy'}"><div><h2 lang="en">${esc(w)}</h2>${pron(w)}<p class="ja"><span>${pos}</span>${esc(ja.replace(/；/g,'、').replace(/～/g,'〜'))}</p><p class="en" lang="en">${mark(en)}</p><p class="tr">${esc(tr)}</p></div></li>`}).join('');b.from=from;b.to=no;
 const go=(x,t)=>x?`<a href="../${x.n}/">${t}</a>`:'<span></span>',k=b.ph?'熟語 ':'';
 wr(`${l}/${b.n}/index.html`,page('../../',`${name} ${k}${from}〜${no} | illustan`,`TOEIC ${name}レベルの英${b.ph?'熟語':'単語'}をイラストと例文で。`,`<p class="crumb"><a href="../">${name}</a></p><h1>${name}　${k}${from}〜${no}</h1><a class="tb" href="#_test">テスト</a><ol class="cards">${cards}</ol><div class="pn">${go(all[i-1],'前の回')}${go(all[i+1],'次の回')}</div><section id="_test" data-r="${k}${from}〜${no}" hidden></section><script src="../../quiz.js?v=${qv}"></script>`))});
 if(ps.length)firstP[l]=no;else first[l]=no;
 const pic=(b,n)=>b.d.filter((_,i)=>i%Math.floor(b.d.length/n)==0).slice(0,n).map(x=>`<img src="../i/${slug(x[0])}.svg" alt="" width="600" height="600" loading="lazy">`).join('');
 const list=xs=>`<ul class="sets">${xs.map(b=>`<li><a href="${b.n}/"><strong>${b.from}〜${b.to}</strong><span class="pics">${pic(b,4)}</span><span class="ws" lang="en">${b.d.slice(0,b.ph?3:4).map(x=>esc(x[0])).join(', ')} …</span></a></li>`).join('')}</ul>`;
 wr(`${l}/index.html`,page('../',`${name}の単語 | illustan`,`TOEIC ${name}レベルの英単語 ${first[l]}語${ps.length?`と熟語 ${firstP[l]}個`:''}。`,`<h1>${name}　${sub}</h1><p class="lead">${first[l]}語</p>${list(bs)}${ps.length?`<h1 class="sec" id="jukugo">熟語</h1><p class="lead">${firstP[l]}個</p>${list(ps)}`:''}`))}
wr('index.html',page('','illustan | TOEIC 単語をイラストで覚える','TOEIC の英単語を、点数ごとに簡単なイラストと例文で覚えるサイトです。',`<h1>TOEIC 単語をイラストで覚える</h1><p class="lead">${total?`${totalP?`単語 ${total.toLocaleString()}語・熟語 ${totalP.toLocaleString()}個、`:`全${total.toLocaleString()}語、`}すべてイラストと例文付き`:"準備中です"}</p><ul class="levels">${LV.map(([l,n,s])=>{const b=B[l];if(!b)return`<li class="off"><div><strong>${n}</strong><span>${s}</span><em>準備中</em></div></li>`;const xs=b.flatMap(x=>x.d);return`<li><a href="${l}/"><div><strong>${n}</strong><span>${s}</span><em>${first[l]}語${firstP[l]?`<br>熟語 ${firstP[l]}個`:''}</em></div><span class="pics">${[.13,.37,.62].map(q=>xs[Math.floor(xs.length*q)]).map(x=>`<img src="i/${slug(x[0])}.svg" alt="" width="600" height="600">`).join('')}</span></a></li>`}).join('')}</ul>`));
if(!fs.existsSync(OUT+'/i/unwavering.svg'))wr('i/unwavering.svg',art('unwavering'));
for(const[n,d]of EX.slice(1))wr(d+'index.html',page('../',`${n} | illustan`,`${n} の英単語をイラストと例文で。準備中です。`,`<h1>${n}</h1><p class="lead">準備中です</p>`,n));
fs.copyFileSync(D+'/CMUDICT-LICENSE.txt',OUT+'/cmudict-license.txt');wr('.nojekyll','');if(process.env.CNAME)wr('CNAME',process.env.CNAME+'\n');console.log(total,'words ->',OUT);
