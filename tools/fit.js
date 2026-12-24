// node tools/fit.js -> data/fit.json. Finds pictures that run past the 600x600 frame and
// stores a wider square frame for each, so nothing is cut off. Pictures in data/art are left alone.
const fs=require('fs'),{execSync}=require('child_process'),{chromium}=require('playwright'),{svg}=require('./kit');
const D=__dirname+'/../data/',files=execSync('git ls-files data',{cwd:__dirname+'/..'}).toString().split('\n').filter(f=>/\/(\d+|n)-p?\d+\.js$/.test(f));
(async()=>{const b=await chromium.launch(),out={},J=[],seen=new Set();
for(const f of files)for(const x of require(__dirname+'/../'+f)){const w=x[0],art=x[x.length-1];if(typeof art!='function'||seen.has(w)||fs.existsSync(`${D}art/${w}.svg`))continue;seen.add(w);J.push([w,svg(art())])}
// 200 pictures at a time, four pages side by side
let k=0;const work=async()=>{const g=await b.newPage();while(k<J.length){const c=J.slice(k,k+=200);await g.setContent(c.map(x=>x[1]).join(''));
 const O=await g.evaluate(()=>[...document.querySelectorAll('svg')].map(s=>{const b=s.querySelector(':scope>g').getBBox();return[-b.x,-b.y,b.x+b.width-600,b.y+b.height-600]}));if(O.length!=c.length)throw Error('pictures lost');
 c.forEach(([w],i)=>{const o=O[i],p=o.map(v=>v>-5?Math.ceil(v+8):0);if(!Math.max(...p))return;if(Math.max(...p)>220)throw Error(w+' is drawn far outside the frame: '+o);
 const[l,t,r,d]=p,z=600+Math.max(l+r,t+d),at=(a,q)=>-Math.round(a+(z-600-a-q)/2);out[w]=[at(l,r),at(t,d),z]})}};
await Promise.all([1,2,3,4].map(work));
fs.writeFileSync(D+'fit.json','{\n'+J.filter(x=>out[x[0]]).map(x=>[x[0],out[x[0]]]).map(([k,v])=>JSON.stringify(k)+':'+JSON.stringify(v)).join(',\n')+'\n}\n');console.log(Object.keys(out).length,'pictures need a wider frame');await b.close()})()
