// How many words of each exam level still have no accepted (git-tracked) picture.
const {execSync}=require('child_process'),path=require('path');
const files=execSync('git ls-files data',{cwd:path.join(__dirname,'..')}).toString().split('\n').filter(f=>/^data\/[^/]+\.js$/.test(f));
const have=new Set();for(const f of files){const d=require('../'+f);if(Array.isArray(d))for(const e of d)have.add(e[0]);}
const E=require('../data/exams.json');
for(const k in E)console.log(k,Object.values(E[k]).map(l=>{const w=(Array.isArray(l)?l:l.words||[]).map(x=>Array.isArray(x)?x[0]:x);return w.length+':'+w.filter(x=>!have.has(x)).length}).join('  '));
