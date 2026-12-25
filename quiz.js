// Test on a word page. Reads the cards that are already on the page, so it needs no data file.
(()=>{
const $=(s,r=document)=>r.querySelector(s),box=$('#_test'),main=$('main'),N=10;if(!box)return;
const words=[...document.querySelectorAll('.cards li')].map(li=>({li,w:$('h2',li).textContent,pos:$('.ja span',li).textContent,ja:$('.ja',li).lastChild.textContent,pr:$('.pr',li)?.outerHTML||'',img:$('img',li).getAttribute('src'),en:$('.en',li).innerHTML,tr:$('.tr',li).textContent}));
const mix=a=>{a=[...a];for(let i=a.length-1;i>0;i--){const j=Math.random()*(i+1)|0;[a[i],a[j]]=[a[j],a[i]]}return a};
const parts=s=>s.replace(/（[^）]*）/g,'').split(/[、／；]/).map(x=>x.replace(/[〜～\s]/g,'')).filter(Boolean);
// Two wrong meanings: same part of speech first, never one that shares a meaning with the answer.
const wrong=q=>{const a=parts(q.ja),ok=x=>x!=q&&!parts(x.ja).some(p=>a.some(r=>r.includes(p)||p.includes(r)));const p=mix(words.filter(ok));const s=[...p.filter(x=>x.pos==q.pos),...p.filter(x=>x.pos!=q.pos)],o=[];for(const x of s){if(o.every(y=>y.ja!=x.ja))o.push(x);if(o.length==2)break}return o};
let mode='3',pic='1',left=[],round=[],at=0,miss=[];
const top=()=>{scrollTo(0,0);$('h1,.q h2',box)?.focus({preventScroll:true})};
const pick=(name,v,items)=>`<div class="pick">${items.map(([k,t])=>`<label><input type="radio" name="${name}" value="${k}"${k==v?' checked':''}><span>${t}</span></label>`).join('')}</div>`;
const start=()=>{left=mix(words);box.innerHTML=`<h1 tabindex="-1">テスト　${box.dataset.r}</h1><fieldset><legend>答え方</legend>${pick('m',mode,[['3','３択'],['s','自分で〇×']])}</fieldset><fieldset><legend>イラスト</legend>${pick('p',pic,[['1','あり'],['0','なし']])}</fieldset><button class="go">はじめる</button><p class="end"><a href="#">単語の一覧に戻る</a></p>`;
$('.go',box).onclick=()=>{mode=$('[name=m]:checked',box).value;pic=$('[name=p]:checked',box).value;next10()};top()};
const next10=()=>{if(!left.length)left=mix(words);run(left.splice(0,N))};
const run=r=>{round=r;at=0;miss=[];ask()};
const ask=()=>{const q=round[at],im=x=>pic=='1'?`<img src="${x.img}" alt="" width="600" height="600">`:'';box.innerHTML=`<p class="no">${at+1} / ${round.length}</p><div class="q"><h2 lang="en" tabindex="-1">${q.li.querySelector('h2').innerHTML}</h2>${q.pr}</div><div class="a" aria-live="polite"></div>`;const a=$('.a',box);
const more=`<p class="en" lang="en">${q.en}</p><p class="tr"></p>`,put=()=>{$('.tr',a).textContent=q.tr};
const step=ok=>{if(!ok)miss.push(q);if(++at<round.length)ask();else done()};
if(mode=='3'){const c=mix([q,...wrong(q)]);a.classList.toggle('pics',pic=='1');a.innerHTML=c.map(x=>`<button class="c">${im(x)}<i></i><span></span></button>`).join('');const bs=[...a.children];bs.forEach((b,i)=>{b.lastChild.textContent=c[i].ja;b.onclick=()=>{const ok=c[i]==q;bs.forEach((x,j)=>{x.disabled=true;if(c[j]==q){x.classList.add('ok');$('i',x).textContent='〇'}else if(j==i){x.classList.add('ng');$('i',x).textContent='×'}});a.insertAdjacentHTML('beforeend',more+`<button class="go">${at+1<round.length?'次へ':'結果を見る'}</button>`);put();const g=$('.go',a);g.onclick=()=>step(ok);g.focus({preventScroll:true});g.scrollIntoView({block:'nearest'})}})}
else{a.innerHTML='<button class="go">答えを見る</button>';$('.go',a).onclick=()=>{a.innerHTML=`<p class="ans"></p>${im(q)}${more}<div class="ox"><button aria-label="〇 わかった">〇</button><button aria-label="× わからなかった">×</button></div>`;$('.ans',a).textContent=q.ja;put();const[o,x]=a.querySelectorAll('.ox button');o.onclick=()=>step(true);x.onclick=()=>step(false);o.focus({preventScroll:true});x.scrollIntoView({block:'nearest'})}}
top()};
const done=()=>{const m=miss;box.innerHTML=`<h1 tabindex="-1">${round.length-m.length} / ${round.length} 問正解</h1><div class="btns"><button class="go n">次の${Math.min(N,left.length||words.length)}問</button>${m.length?'<button class="go r">間違えた単語をもう一度</button>':''}</div>${m.length?'<h2 class="mh">間違えた単語</h2><ol class="cards"></ol>':''}<p class="end"><a href="#">単語の一覧に戻る</a></p>`;m.forEach(q=>{const l=q.li.cloneNode(true);l.removeAttribute('id');$('.bad',l)?.remove();$('.cards',box).append(l)});$('.n',box).onclick=next10;if(m.length)$('.r',box).onclick=()=>run(mix(m));top()};
const show=()=>{const on=location.hash=='#_test';if(on==main.classList.contains('testing'))return;main.classList.toggle('testing',on);box.hidden=!on;if(on)start();else{box.innerHTML='';scrollTo(0,0)}};
addEventListener('hashchange',show);show()})();
