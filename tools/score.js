// node tools/score.js list  730-01          -> /tmp/blind/730-01-list.txt (shuffled words + meanings, no numbers)
// node tools/score.js check 730-01 [-r]     -> says only whether the tester's two files are complete (no answers shown)
// node tools/score.js score 730-01 [-r]     -> /tmp/blind/730-01[-r]-result.json and a summary (for the person redrawing)
const fs=require('fs'),path=require('path'),[, ,cmd,id,r='']=process.argv,B=process.env.OUT||'/tmp/blind';
const d=require(path.resolve(__dirname,'../data',id+'.js')),J=f=>JSON.parse(fs.readFileSync(`${B}/${id}${r}-${f}.json`,'utf8'));
if(cmd=='list'){let s=7;const rnd=()=>(s=s*16807%2147483647)/2147483647;const l=d.map(x=>`${x[0]}\t${x[1]}\t${x[2]}`).map(v=>[rnd(),v]).sort((a,b)=>a[0]-b[0]).map(v=>v[1]);fs.writeFileSync(`${B}/${id}-list.txt`,l.join('\n')+'\n')}
else{const g=J('guess'),p=J('pick'),words=d.map(x=>x[0]),want=r?Object.keys(g):d.map((_,i)=>''+i);const miss=want.filter(i=>!g[i]||!g[i].see||!Array.isArray(g[i].guess)||!p[i]),bad=Object.entries(p).filter(([,w])=>!words.includes(w)).map(([i,w])=>i+':'+w);
 if(cmd=='check'){console.log(miss.length||bad.length?`NOT complete. missing numbers: ${miss.join(' ')||'-'} ; picks that are not in the list: ${bad.join(' ')||'-'}`:`ok, ${want.length} pictures answered`);process.exit(miss.length||bad.length?1:0)}
 const norm=s=>(''+s).toLowerCase().replace(/[^a-z]/g,''),stem=s=>norm(s).replace(/(ing|ed|es|s|ly|ion|ment|ness|al|e)$/,'');
 const out=want.map(i=>{const x=d[i];return{i:+i,word:x[0],ja:x[2],en:x[3],see:g[i].see,guess:g[i].guess,pick:p[i],pickOk:p[i]==x[0],guessOk:g[i].guess.some(q=>stem(q)==stem(x[0]))}});
 fs.writeFileSync(`${B}/${id}${r}-result.json`,JSON.stringify(out,null,1));console.log(id+r,'pictures',out.length,'matched from list',out.filter(o=>o.pickOk).length,'guessed the word',out.filter(o=>o.guessOk).length)}
