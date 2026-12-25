// kinds: reads every picture, names each closed shape by its form (and what it holds), gives [{f, i(line), kind, box, col}]
const svg=require('../../ios/tools/svg.js'),fs=require('fs');
exports.shapes=t=>{const L=t.split('\n'),o=[];L.forEach((l,i)=>{if(l[0]!='F')return;const[c,d]=l.slice(1).split('|');const v=(d.match(/-?[\d.]+/g)||[]).map(Number);let a=1e9,b=1e9,A=-1e9,B=-1e9;for(let k=0;k<v.length;k+=2){a=Math.min(a,v[k]);A=Math.max(A,v[k]);b=Math.min(b,v[k+1]);B=Math.max(B,v[k+1])}o.push({i,c,d,v,a,b,A,B,z:Math.max(A-a,B-b)||1})});
 const inn=(p,q)=>q!==p&&q.a>=p.a&&q.A<=p.A&&q.b>=p.b&&q.B<=p.B&&q.i>p.i;
 for(const p of o){const s=p.d.replace(/[-\d. ]+/g,'');const n=p.v.map((x,k)=>Math.round((k%2?x-p.b:x-p.a)/p.z*12)).join(',');p.w=/^fff|^bbb|^ccc/.test(p.c);
  const round=/^MC{4}Z$|^MCCCCZ$/.test(s)&&Math.abs((p.A-p.a)-(p.B-p.b))<p.z*.04;let h='';
  if(round){const k=o.filter(q=>inn(p,q)&&q.z<p.z*.28&&q.z>p.z*.08);const T=L.some(l=>l[0]=='T'&&(()=>{const m=l.split('|')[2].split(' ').map(Number);return m[4]>p.a&&m[4]<p.A&&m[5]>p.b&&m[5]<p.B+p.z*.2})());h=k.length>=2&&Math.abs(k[0].b-k[1].b)<p.z*.3?'face':T?'text':p.z<60?'small':'';
   if(!h){const st=L.slice(p.i+1,p.i+6).filter(l=>l[0]=='S'&&!l.includes('Z')).map(l=>l.split('|').pop().replace(/[-\d. ]+/g,'')).join('_').slice(0,12);h='in:'+st}}
  p.kind=(p.w?'w':p.c.slice(0,6)=='111111'?'b':'o')+(round?'O'+h:s.replace(/C{2,}/g,m=>'C'+m.length)+':'+n)}
 return o.filter(p=>p.z>=14)};
exports.all=D=>{const r=[];for(const f of fs.readdirSync(D).filter(f=>f.endsWith('.svg'))){const t=svg.text(fs.readFileSync(D+'/'+f,'utf8')).toString();for(const p of exports.shapes(t))r.push({f:f.slice(0,-4),...p})}return r};
