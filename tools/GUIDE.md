# How to write a batch

Site: TOEIC words, each with one simple black-line drawing, a Japanese meaning, and an example sentence.
You write `data/<batch>.js` for the words in `tools/batch/<batch>.txt` (one per line, optional tab + part-of-speech hint). Same order, every word, none added.

## Entry
`[word, pos, ja, en, tr, ()=>art]` — see `data/sample.js` (copy its first `require` line and `module.exports=[`; same path depth).
- pos: 名 動 形 副 前 接 助 間 代, joined with ・ (`名・動`). Use the part of speech used in the example.
- ja: the sense that matters in TOEIC/business, 1–2 short glosses, 20 characters or fewer. `（目的語を）` hints are fine.
- en: your own natural sentence, 5–11 words, office/shop/travel/daily life, vocabulary no harder than the word itself. Mark the headword (inflected is fine) once: `*arrives*`.
- tr: natural Japanese translation ending in ですます form + 。
- art: a string of kit calls. No English or Japanese words in the picture (digits, ¥ % $ ! ? are fine via `txt`).

## The picture
The reader sees picture + sentence together. The picture must make the MEANING guessable:
- concrete word → draw the thing large, or the thing in use.
- verb → the moment of the action (person + object + arrow).
- adjective → contrast: two things side by side, the one meant marked (`k.check`, or filled black), or an extreme example.
- abstract word / adverb / conjunction → draw the situation in the example sentence. Choose the sentence so that it is drawable.
Good reference for quality and variety: `data/860-04.js` (skim 15 entries, do not copy compositions).
One idea per picture, 2–5 elements, big (fill x 50–550, y 60–510). No tiny props floating in empty space; props are ~130px at scale 1, so use 1.3–2.6 when there are few. Elements must not collide by accident, nor leave the canvas. Hands should reach what they hold. Do not reuse one composition with a swapped icon for many words. No blood, nudity or real people.

## Kit (canvas 600x600, ground line at y=510)
`G` ground line. Join with `+`. Look at the catalogue pictures once: `/tmp/sheets/people.png`, `/tmp/sheets/ground.png`, `/tmp/sheets/float.png`.
- `man(x,{y,k,m,a,b,legs,rot,flip,hair,hat,tie,skirt})` feet at (x,y); height 320*k; m = face; `a` = arm on the right side of the screen, `b` = arm on the left. Each arm is a name or `[[elbowX,elbowY],[handX,handY]]` measured from the shoulder (which is 228*k above the feet; x always points outward from the body, y down). Vary people: hair 'long'(+skirt) 'bun' 'short' 'old', hats.
- `hand(x,'fwd',1,{k,y,legs})` → [x,y] of that hand (1 right, -1 left): place held things there, e.g. `const [hx,hy]=hand(...)`. Shoulder height at k=1 is y=282; hands: down y≈392, fwd 282, low 348, up 198, hold (x+52,290), point (x+128,252).
- Icon of an open hand is `k.palm(x,y,k)` (not `hand`, which returns a position).
- legs 'sit': seat height ~80, use with `k.chair(x-10,.95)`; at a desk: `man(300,{legs:'bust',y:480})` drawn BEFORE `k.desk(300)` + white `r()` if something must be hidden. Later items paint over earlier ones; white-filled shapes hide what is behind.
- `head(x,y,m,k,{hair,hat})`, `k.lying(x,y)`, `crowd(x,y,n,k,gap,m)`.
- standing props: `k.name(x, scale, y=510, rot, flip)`. floating props: `k.name(x, y, scale, rot, flip)`. (Mind the different argument order!) Names are in the catalogue.
- `arrow(x1,y1,x2,y2,bend,width)`, `line(x1,y1,x2,y2,w)`, `dash(...)`, `dbox(x,y,w,h)` dashed box, `div(x,y1,y2)` dotted divider for left/right comparison, `txt(x,y,'50%',size,color)`, `shine(x,y,radius)`, `pop(x,y,k)`, `speed(x,y,k)`, `wave(x,y,k)`, `sweat(x,y)`, `shake(x,y,k)`.
- raw: `p(d,fill,width)` fill 'n' none/'w' white/'b' black; `r(x,y,w,h,fill,width,rx)`; `c(x,y,R,fill,width)`; `dot(x,y,R)`; `wl(d,width)` white line on black. Default width 10, thin 7.

## Work order
1. Look at the three catalogue pictures, `data/sample.js`, and your word list.
2. Write the whole file (write tool, in 2–3 parts if long). Keep art code short: usually 40–140 characters.
3. `node tools/check.js data/<batch>.js` until it exits clean.
4. `node tools/sheet.js data/<batch>.js` and look at every PNG it prints. Fix pictures that are wrong, cut off, tiny, colliding, or that would not help someone guess the word. Look again only at the fixed ranges (`node tools/sheet.js data/<batch>.js 30 60`).
Render sheets into your own folder: `OUT=/tmp/sheets/<batch> node tools/sheet.js data/<batch>.js`. Other people work in parallel, so put helper scripts in your own subfolder too.
Translate He/She as 彼/彼女 or leave it out, never その人.
Only touch your own data file. No git commands. Do not edit the kit; use raw `p()` for missing things.
