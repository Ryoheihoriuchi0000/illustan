// Colors for the shapes of a drawing (Plus shows them; the drawings themselves stay black and white). Same shape, same color: shapes.json.
// node tools/color/paint.js <built site>  -> data/colors.txt
const K=require('./shapes.js'),C=require('./shapes.json'),M=require('./known.json'),fs=require('fs');
const SH=['#4aa8ff','#ff7b6b','#6fd08c','#a98bff','#ffc24a'];const DOG=new Set(M.dog),DROP=M.drop;
exports.paint=t=>{const P=K.shapes(t),o={};let n=0,e=0;const dogs=P.filter(p=>DOG.has(p.kind));for(const p of P){let c=C[p.kind];if(!c)continue;if(p.kind==DROP&&dogs.some(d=>p.A>d.a-5&&p.a<d.A+5&&p.B>d.b-5&&p.b<d.B+5))c='#a9743f';const has=q=>q.a>=p.a-1&&q.A<=p.A+1&&q.b>=p.b-1&&q.B<=p.B+1&&q!==p;
 if(p.kind==M.mouth){const f=P.find(q=>q.i<p.i&&q.z>p.z*1.8&&p.a>=q.a&&p.A<=q.A&&p.b>=q.b&&p.B<=q.B);const nx=t.split('\n').slice(p.i+1,p.i+8).find(l=>l[0]=='F'&&l.startsWith('F111'));const v=nx?(nx.split('|')[1].match(/-?[\d.]+/g)||[]).map(Number):[];const eye=v.length&&v[0]>=p.a&&v[0]<=p.A&&v[1]>=p.b&&v[1]<=p.B;if(eye)c='#ffd9b3';else if(!(f&&/face/.test(f.kind)&&f.kind[0]=='w'))continue}
 if((p.kind==M.head||p.kind==M.face)&&P.some(q=>q.i>p.i&&q.w&&q.z>p.z*.3&&has(q)))c='#d8efff';
 if(c=='#c98a4b'&&t.split('\n').some(l=>l[0]=='T'&&(m=>m[4]>p.a&&m[4]<p.A&&m[5]>p.b&&m[5]<p.B+9)(l.split('|')[2].split(' ').map(Number))))c='#ffe9a8';
 if(c=='shirt')c=SH[n++%5];if(c=='stripe')c=e++%2?null:'#ff6b5a';if(c)o[p.i]=c}return o};
const col=c=>'#'+c.slice(0,6),J={r:'round',b:c=>c,m:'miter'};
exports.svg=(t,o={})=>{let d=0;return`<svg viewBox="0 0 600 600" xmlns="http://www.w3.org/2000/svg"><rect width="600" height="600" fill="#fff"/>`+t.split('\n').map((l,i)=>{const p=l.slice(1).split('|');if(l[0]=='F')return`<path d="${p[1]}" fill="${o[i]||col(p[0])}"/>`;if(l[0]=='S')return`<path d="${p[5]}" fill="${o[i]||'none'}" stroke="${col(p[0])}" stroke-width="${p[1]}" stroke-linecap="${{r:'round',s:'square',b:'butt'}[p[2]]}" stroke-linejoin="${{r:'round',b:'bevel',m:'miter'}[p[3]]}" stroke-dasharray="${p[4]||'none'}"/>`;if(l[0]=='T')return`<text transform="matrix(${p[2]})" font-size="${p[1]}" font-family="Arial" font-weight="700" text-anchor="middle" fill="${col(p[0])}">${p.slice(3).join('|')}</text>`;return''}).join('')+'</svg>'};
if(require.main===module){const app=require('../../ios/tools/svg.js'),D=process.argv[2]+'/i/',H=b=>require('crypto').createHash('sha256').update(b).digest('hex').slice(0,8),r=[];
 for(const f of fs.readdirSync(D).filter(f=>f.endsWith('.svg')).sort()){const t=app.text(fs.readFileSync(D+f,'utf8')),o=Object.entries(exports.paint(t.toString()));if(o.length)r.push(`${f.slice(0,-4)} ${H(t)} ${o.map(([i,c])=>i+':'+c.slice(1)).join(',')}`)}
 fs.writeFileSync(__dirname+'/../../data/colors.txt',r.join('\n')+'\n');console.log(r.length)}
