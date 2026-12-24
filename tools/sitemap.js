// sitemap.xml and robots.txt for a built site folder
const fs=require('fs');
module.exports=dir=>{const base='https://'+(process.env.CNAME||'illustan.artemisapp.fyi')+'/';
const urls=fs.readdirSync(dir,{recursive:true}).filter(f=>f==='index.html'||f.endsWith('/index.html')).map(f=>encodeURI(base+f.slice(0,-10))).sort();
fs.writeFileSync(dir+'/sitemap.xml','<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'+urls.map(u=>`<url><loc>${u}</loc></url>`).join('\n')+'\n</urlset>\n');
fs.writeFileSync(dir+'/robots.txt','User-agent: *\nAllow: /\nSitemap: '+base+'sitemap.xml\n');return urls.length};
if(require.main===module)console.log(module.exports(process.argv[2]),'urls');
