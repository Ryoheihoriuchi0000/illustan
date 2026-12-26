// Lets the app take new pictures, new words under them and new colors from the website without an App Store update.
// Run on the site's folder before every publish that changes pictures: OUT=<folder the app takes from> node ios/tools/serve.js <site folder> [more.json made by data.js from the same site]
// OUT/index.json  { pics: { word id: hash } }  every picture that changed since ios/tools/base.json was made
// OUT/p/<hash>.txt  the drawing itself, in the app's own format (ios/tools/svg.js)
// "more" in the index: the hash of the file with the words under the pictures and the colors; it is also in OUT/p
// A word stays in the index once it is there, so an app of any age ends up with the picture the site has now.
// "ads" in the index: false takes the advertisements away for everybody without an update of the app. It stays as it was when the pictures are published again.
// If the format of the drawings ever changes, use roze/2 and keep roze/1 for the older apps.
const fs=require('fs'),path=require('path'),svg=require('./svg');const SITE=process.argv[2],D=process.env.OUT||SITE+'/app/1',B=__dirname+'/base.json';
const hash=t=>require('crypto').createHash('sha256').update(t).digest('hex').slice(0,16);
const now={},text={};for(const f of fs.readdirSync(SITE+'/i').filter(f=>f.endsWith('.svg')).sort()){const id=f.slice(0,-4),t=svg.text(fs.readFileSync(path.join(SITE,'i',f),'utf8'));now[id]=hash(t);text[id]=t}
if(process.argv[3]=='--base'){fs.writeFileSync(B,JSON.stringify(now,null,0).replace(/,/g,',\n'));console.log('base',Object.keys(now).length);process.exit()}
const base=JSON.parse(fs.readFileSync(B)),last=fs.existsSync(D+'/index.json')?JSON.parse(fs.readFileSync(D+'/index.json')):{},old=last.pics||{},ads=last.ads!==false,pics={};
for(const id in now)if(base[id]!=now[id]||old[id])pics[id]=now[id];
fs.mkdirSync(D+'/p',{recursive:true});for(const id in pics)fs.writeFileSync(`${D}/p/${pics[id]}.txt`,text[id]);
let more;if(process.argv[3]){const t=fs.readFileSync(process.argv[3]);if(t.length>7e6)throw Error('too big for the app');more=hash(t);fs.writeFileSync(`${D}/p/${more}.txt`,t)}
fs.writeFileSync(D+'/index.json',JSON.stringify({pics,more,ads}));console.log(Object.keys(pics).length+' pictures for the app to take');
