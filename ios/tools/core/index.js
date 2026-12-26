// core.json for the "コア" tab. words: the words of the app (data.js); returns { groups: [{ name, cores: [...] }] }. Drawings are lines like those of pics.txt.
const I=require('./icons'),{N,P}=require('./phrases'),{M}=require('./affix'),W=require('./words'),svg=require('../svg');
module.exports=words=>{const by={};for(const w of words)by[w.w]??=w;
 const pic=s=>svg.text(`<svg viewBox="0 0 600 600"><g transform="scale(6)">${s}</g></svg>`).toString().trimEnd();
 const lib=n=>{const w=by[n];if(!w)throw Error('core: no word '+n);return{id:w.id}},prep=Object.assign({},...Object.values(I.prep)),near=n=>[...new Set(W.near.filter(x=>x.includes(n)).flat())].filter(x=>x!=n);
 const core=(w,i,items,ask)=>({w,ja:i[0],p:pic(i[1]),items,ask,near:near(w)}),blank=(en,re)=>{let n=0;const t=en.split('*').map((x,i)=>i%2&&!n&&re.test(x)?(n=1,x.replace(re,(_,a='')=>a+'＿')):x).join('');if(!n)throw Error('core: no blank in '+en);return t};
 const esc=s=>s.replace(/ /g,'\\s'),part=w=>new RegExp('(^|\\s)'+esc(w)+'(?=\\s|$)','i');
 const sent=(w,re,en,tr)=>[blank(en,re),tr];
 const G=[['前置詞・副詞',Object.entries(P).map(([w,l])=>{if(!prep[w])throw Error('core: '+w);const ask=[],items=l.split(',').map(x=>{const own=x[0]=='!',n=own?x.slice(1):x,o=own?{w:n,ja:N[n][0],en:N[n][1],tr:N[n][2],p:pic(N[n][3])}:lib(n),e=own?o:by[n];
   if(e.en.split('*').some((s,i)=>i%2&&part(w).test(s)))ask.push(sent(w,part(w),e.en,e.tr));else if(own)throw Error('core: '+n);return o});return core(w,prep[w],items,ask)})],
  ['接続詞',Object.entries(W.conj),I.conj],['接頭辞・接尾辞',Object.entries(M).map(([w,l])=>{const b=w.replace('-',''),re=w.endsWith('-')?new RegExp('^()'+b,'i'):new RegExp('()'+b+'$','i');const ask=[];
   return core(w,I.affix[w],l.map(([n,rest,mean,s,ja,en,tr])=>{const e=ja?{ja,en,tr}:by[n];if(!e)throw Error('core: no word '+n);ask.push(sent(w,re,e.en,e.tr));return{w:n,...(ja?{}:{id:by[n].id}),ja:e.ja,en:e.en,tr:e.tr,p:pic(s),rest,mean}}),ask)})],
  ['程度・頻度',Object.entries(W.adv),I.adv],['許可・制約',Object.entries(W.rule),I.rule]];
 const groups=G.map(([name,l,ic])=>({name,cores:!ic?l:l.map(([w,[s,r]])=>{const ex=s.map(x=>x.split('|'));return{...core(w,ic[w],r.split(',').map(lib),ex.map(([en,tr])=>sent(w,new RegExp('()'+w,'i'),en,tr))),ex}})}));
 const n=groups.map(g=>g.cores.length);if(n.join()!='48,12,16,12,12')throw Error('core: '+n);
 const all=groups.flatMap(g=>g.cores);for(const c of all){if(c.ask.length<3)throw Error('core: only '+c.ask.length+' questions for '+c.w);for(const x of c.near)if(!all.some(y=>y.w==x))throw Error('core: near '+x)}
 return{groups}};
