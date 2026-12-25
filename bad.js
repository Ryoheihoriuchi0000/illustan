// The "bad picture" button at the corner of each picture. A press sends the word's name, nothing else, to ntfy.sh;
// .github/workflows/collect-bad.yml on main copies what arrived to the bad-reports branch.
(()=>{const TO='https://ntfy.sh/illustan-bad-8992e5e60611';
const svg='<svg viewBox="0 0 24 24" width="20" height="20" aria-hidden="true"><path d="M17 3v11M17 14l-4 7c-1.6 0-2.4-1.2-2-3l.7-3H6c-1.3 0-2.2-1.1-2-2.3l1.3-7.4C5.5 4.1 6.4 3 7.7 3H20v11z"/></svg>';
const css=document.createElement('style');css.textContent='.cards li{position:relative}.bad{position:absolute;right:-2px;top:calc(50% + 28px);width:36px;height:36px;padding:0;border:1px solid #ccc;border-radius:50%;background:#fff;display:flex;align-items:center;justify-content:center;cursor:pointer}.bad svg{fill:none;stroke:#666;stroke-width:1.8;stroke-linecap:round;stroke-linejoin:round}.bad[aria-pressed=true]{background:#111;border-color:#111}.bad[aria-pressed=true] svg{fill:#fff;stroke:#fff}@media(min-width:760px){.bad{top:calc(50% + 39px)}}';document.head.append(css);
let sent=[];try{sent=JSON.parse(localStorage.getItem('bad'))||[]}catch(e){}
const save=()=>{try{localStorage.setItem('bad',JSON.stringify(sent))}catch(e){}};
for(const li of document.querySelectorAll('.cards li')){const b=document.createElement('button');b.type='button';b.className='bad';b.innerHTML=svg;b.setAttribute('aria-label','この絵はわかりにくい');b.setAttribute('aria-pressed',sent.includes(li.id));
 b.onclick=()=>{if(sent.includes(li.id))return;sent.push(li.id);save();b.setAttribute('aria-pressed',true);
  fetch(TO,{method:'POST',body:li.id}).then(r=>{if(!r.ok)throw 0}).catch(()=>{sent=sent.filter(x=>x!==li.id);save();b.setAttribute('aria-pressed',false)})};
 li.append(b)}})();
