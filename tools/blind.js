// node tools/blind.js 730-01 [3,17,40 [-r2]]  -> /tmp/blind/730-01-<n>.png (with numbers: 730-01-r-<n>.png, or the given suffix)
// Numbered pictures with no word on them, 20 a sheet, for testing whether a picture alone gets its meaning across.
const {chromium}=require('playwright'),fs=require('fs'),path=require('path'),{svg}=require('./kit');
const id=process.argv[2],only=process.argv[3]?process.argv[3].split(',').map(Number):null,suf=process.argv[4]||'-r',OUT=process.env.OUT||'/tmp/blind';fs.mkdirSync(OUT,{recursive:true});
const slug=w=>w=='résumé'?'resume-cv':w.normalize('NFD').replace(/[\u0300-\u036f]/g,'').toLowerCase().replace(/[^a-z0-9]+/g,'-').replace(/^-|-$/g,'');
const d=require(path.resolve(__dirname,'../data',id+'.js'));
const cells=d.map((x,i)=>{const f=`${__dirname}/../data/art/${slug(x[0])}.svg`;return[i,fs.existsSync(f)?fs.readFileSync(f,'utf8'):svg(x[5]())]}).filter(([i])=>!only||only.includes(i));
(async()=>{const b=await chromium.launch();for(let k=0;k<cells.length;k+=20){const c=cells.slice(k,k+20),g=await b.newPage({viewport:{width:1250,height:Math.ceil(c.length/5)*270}});
 await g.setContent(`<style>body{margin:0;display:grid;grid-template-columns:repeat(5,250px);font:700 22px Arial}div{height:270px;box-sizing:border-box;border:1px solid #bbb;position:relative;overflow:hidden}svg{position:absolute;left:20px;top:44px;width:210px;height:210px;overflow:visible}span{position:absolute;left:6px;top:4px;background:#fff;z-index:1}</style>`+c.map(([i,s])=>`<div><span>${i}</span>${s}</div>`).join(''));
 const f=`${OUT}/${id}${only?suf:''}-${k/20}.png`;await g.screenshot({path:f});await g.close();console.log(f)}await b.close()})();
