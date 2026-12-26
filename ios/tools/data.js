// Makes the app's data from the same source as the website: node ios/tools/data.js <built site> <output folder>
// words.json: { words: [...], books: [...] }   pics.txt: the drawings, one after another; each word keeps its start and length.
const fs=require('fs'),path=require('path'),svg=require('./svg');const[SITE,OUT]=process.argv.slice(2);
const EX=[['TOEIC','',{500:'500点',600:'600点',730:'730点',860:'860点',990:'990点'}],['TOEFL','toefl',{3:'3〜3.5',4:'4〜4.5'}],['IELTS','ielts',{5:'5',6:'5.5〜6.5'}],['英検','eiken',{5:'5級',4:'4級',3:'3級',pre2:'準2級',pre2plus:'準2級プラス'}],['大学受験','daigaku',{1:'基礎',2:'共通テスト',3:'標準大'}],['高校受験','koukou',{1:'中1',2:'中2',3:'中3',4:'難関高'}],['英会話','eikaiwa',{1:'初級',2:'中級',3:'上級'}]];
const ORDER={500:0,600:1,730:2,860:3,990:4,pre2:5.5,pre2plus:5.7};
const un=s=>s.replace(/&#39;/g,"'").replace(/&quot;/g,'"').replace(/&lt;/g,'<').replace(/&gt;/g,'>').replace(/&amp;/g,'&');const mk=s=>un(s.replace(/<\/?b>/g,'*'));
const words=[],at={},books=[];
for(const[ex,dir,lv]of EX)for(const[l,name]of Object.entries(lv).sort((a,b)=>ex=='英検'?['5','4','3','pre2','pre2plus'].indexOf(a[0])-['5','4','3','pre2','pre2plus'].indexOf(b[0]):0)){
 const d=path.join(SITE,dir,l),ids=[];if(!fs.existsSync(d))throw Error('no level '+d);
 const pages=fs.readdirSync(d).filter(x=>/^p?\d+$/.test(x)).sort((a,b)=>(a[0]=='p')-(b[0]=='p')||a.replace('p','')-b.replace('p',''));
 for(const p of pages){const h=fs.readFileSync(path.join(d,p,'index.html'),'utf8'),li=h.split('<li id="').slice(1);for(const x of li){
  const m=x.match(/^([^"]+)">(?:<figure>)?<img.*?<h2[^>]*>(.*?)<\/h2><p class="pr"><span class="ip"[^>]*>(.*?)<\/span><span class="kn">(.*?)<\/span><\/p><p class="ja"><span>(.*?)<\/span>(.*?)<\/p><p class="en"[^>]*>(.*?)<\/p><p class="tr">(.*?)<\/p>/s);if(!m)throw Error('card '+x.slice(0,80));
  const[,id,w,ip,kn,pos,ja,en,tr]=m,o={id,w:un(w),ip:un(ip),kn:mk(kn),pos:un(pos),ja:un(ja),en:mk(en),tr:un(tr)};
  if(at[id]===undefined){at[id]=words.push(o)-1}else if(JSON.stringify(words[at[id]])!=JSON.stringify(o))throw Error('two versions of '+id);
  ids.push(at[id])}}
 if(new Set(ids).size!=ids.length)throw Error('twice in '+d);books.push({id:(dir||'toeic')+'/'+l,exam:ex,name,cover:ex=='TOEIC'?l:name.replace(/[級点]$/,''),words:ids})}
let pos=0;const parts=[],same={};for(const o of words){const t=svg.text(fs.readFileSync(path.join(SITE,'i',o.id+'.svg'),'utf8')),k=t.toString('base64');
 if(same[k]){[o.o,o.l]=same[k]}else{same[k]=[o.o,o.l]=[pos,t.length];parts.push(t);pos+=t.length}}
// more.json: the words under the pictures (data/notes/*.txt, "id|part＝meaning|...") and the colors for Plus (data/colors.txt and data/colors-hand.txt, "id hash line:rrggbb,...").
const D=__dirname+'/../../data/',more={},rd=f=>fs.existsSync(D+f)?fs.readFileSync(D+f,'utf8').split('\n').filter(Boolean):[],known=i=>{if(at[i]===undefined)throw Error('no word '+i);return more[i]??={}};
if(fs.existsSync(D+'notes'))for(const f of fs.readdirSync(D+'notes').sort())for(const l of rd('notes/'+f)){const i=l.indexOf('|');known(l.slice(0,i)).n=l.slice(i+1)}
// a: approved by the owner. A drawing with words under it counts only when the words were approved too (data/approved-notes.txt).
const okn=new Set(rd('approved-notes.txt'));for(const i of rd('approved.txt').filter(l=>l[0]!='#'))if(!known(i).n||okn.has(i))more[i].a=true;
const all=Buffer.concat(parts),hash=o=>require('crypto').createHash('sha256').update(all.subarray(o.o,o.o+o.l)).digest('hex').slice(0,8);
for(const f of['colors.txt','colors-hand.txt'])for(const l of rd(f)){const[i,h,c]=l.split(' ');const m=known(i);if(hash(words[at[i]])!=h)continue;m.c=m.c&&m.h==h?m.c+','+c:c;m.h=h}
fs.mkdirSync(OUT,{recursive:true});fs.writeFileSync(OUT+'/more.json',JSON.stringify(more));fs.writeFileSync(OUT+'/pics.txt',Buffer.concat(parts));fs.writeFileSync(OUT+'/words.json',JSON.stringify({words,books}));
// near.bin: for every word, the words that must not stand beside it in a question: the meaning is close, or the drawing is taken for the same thing.
// data/near.json.gz { ids, near: [steps to the next higher word] } holds every pair once. Here each word gets its whole row: 7 bits a byte, steps from -1; rows start at the UInt32s at the front.
{const f=JSON.parse(require('zlib').gunzipSync(fs.readFileSync(D+'near.json.gz'))),row=words.map(()=>[]);
 f.near.forEach((st,i)=>{let j=i;for(const s of st){j+=s;const a=at[f.ids[i]],b=at[f.ids[j]];if(a!==undefined&&b!==undefined){row[a].push(b);row[b].push(a)}}});
 const head=Buffer.alloc(4*(words.length+1)),body=[];row.forEach((r,i)=>{head.writeUInt32LE(body.length,4*i);let p=-1;for(const j of r.sort((a,b)=>a-b)){let s=j-p;p=j;while(s>127){body.push(s&127|128);s>>=7}body.push(s)}});head.writeUInt32LE(body.length,4*words.length);
 const ask=(a,b)=>row[at[a]].includes(at[b]);if(!ask('transaction','settle')||!ask('settle','transaction')||ask('transaction','sign-a-contract'))throw Error('near');
 const none=words.filter((w,i)=>!row[i].length);if(none.length)console.log('no near words yet: '+none.length+' '+none.slice(0,20).map(w=>w.id).join(' '));
 fs.writeFileSync(OUT+'/near.bin',Buffer.concat([head,Buffer.from(body)]))}
fs.writeFileSync(OUT+'/core.json',JSON.stringify(require('./core')(words)));
console.log(words.length+' words, '+parts.length+' pictures, '+books.map(b=>b.id+':'+b.words.length).join(' '));
