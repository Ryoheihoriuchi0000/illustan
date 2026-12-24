// node tools/fit.js -> data/fit.json. Finds pictures that run past the 600x600 frame and
// stores a wider square frame for each, so nothing is cut off. Pictures in data/art are left alone.
const fs=require('fs'),{execSync}=require('child_process'),{chromium}=require('playwright'),{svg}=require('./kit');
const D=__dirname+'/../data/',files=execSync('git ls-files data',{cwd:__dirname+'/..'}).toString().split('\n').filter(f=>/\/\d+-p?\d+\.js$/.test(f));
(async()=>{const b=await chromium.launch(),g=await b.newPage(),out={};
for(const f of files)for(const x of require(__dirname+'/../'+f)){const w=x[0],art=x[x.length-1];if(typeof art!='function'||fs.existsSync(`${D}art/${w}.svg`))continue;
 await g.setContent(svg(art()));
 const o=await g.evaluate(()=>{const b=document.querySelector('svg>g').getBBox();return[-b.x,-b.y,b.x+b.width-600,b.y+b.height-600]});
 const p=o.map(v=>v>-5?Math.ceil(v+8):0);if(!Math.max(...p))continue;if(Math.max(...p)>220)throw Error(w+' is drawn far outside the frame: '+o);
 const[l,t,r,d]=p,s=600+Math.max(l+r,t+d),at=(a,z)=>-Math.round(a+(s-600-a-z)/2);
 out[w]=[at(l,r),at(t,d),s]}
fs.writeFileSync(D+'fit.json','{\n'+Object.entries(out).map(([k,v])=>JSON.stringify(k)+':'+JSON.stringify(v)).join(',\n')+'\n}\n');console.log(Object.keys(out).length,'pictures need a wider frame');await b.close()})()
