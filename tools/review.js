// node tools/review.js <batch> -> one PNG with every picture of data/<batch>.js + its text, and the texts on stdout
const {chromium}=require('playwright'),path=require('path');const {svg}=require('./kit');
(async()=>{const f=process.argv[2],d=require(path.resolve('data',f+'.js')),b=await chromium.launch(),w=150,c=10;
const g=await b.newPage({viewport:{width:c*w,height:Math.ceil(d.length/c)*(w+32)}});
await g.setContent(`<style>body{margin:0;display:grid;grid-template-columns:repeat(${c},${w}px);font:12px/15px sans-serif;text-align:center;align-content:start}div{height:${w+32}px;box-sizing:border-box;border:1px solid #ccc;overflow:hidden}svg{width:${w-2}px;height:${w-2}px;display:block}</style>`+d.map((e,i)=>`<div>${svg(e[5]())}${i} <b>${e[0]}</b><br>${e[2]}</div>`).join(''));
await g.screenshot({path:(process.env.OUT||'/tmp')+`/rev-${f}.png`});await b.close();
console.log(d.map((e,i)=>`${i} ${e[0]} [${e[1]}] ${e[2]} | ${e[3]} | ${e[4]}`).join('\n'))})();
