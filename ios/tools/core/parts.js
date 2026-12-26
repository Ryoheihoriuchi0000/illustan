// Small things that take the place of the yellow ball in the drawings of the "コア" tab. Each is centered on 0,0.
const {S,B,G,L,D,A,H,K,O}=require('./icons');
const Y='fill="#ffd21f" stroke="#111" stroke-width="4" stroke-linejoin="round"',W='fill="#fff" stroke="#111" stroke-width="4" stroke-linejoin="round"',X='fill="#111" stroke="#111" stroke-width="3" stroke-linejoin="round"',Z='fill="none" stroke="#111" stroke-width="3" stroke-linecap="round" stroke-dasharray="1 6"';
const g=(x,y,k,s,a=0)=>`<g transform="translate(${x} ${y})${a?` rotate(${a})`:''} scale(${k})">${s}</g>`;
const p=d=>f=>`<path d="${d}" ${f}/>`,c=(x,y,r)=>f=>`<circle cx="${x}" cy="${y}" r="${r}" ${f}/>`,r=(x,y,w,h,q=2)=>f=>`<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${q}" ${f}/>`;
const wt='fill="#fff"',ink='fill="#111"',l=(d,w=3.5)=>L(d,w);
const o={
 man:f=>c(0,-9,7)(f)+p('M-10 14V8Q-10 1 0 1T10 8V14Z')(f),
 house:p('M-15 1L0 -14L15 1H11V14H-11V1Z'),
 cat:f=>p('M-11 5V-13L-5 -7H5L11 -13V5Q11 12 0 12T-11 5Z')(f)+O(-4.5,1,1.9)+O(4.5,1,1.9)+l('M-1.5 6H1.5',2.6),
 star:p('M0 -15L4 -5L15 -4L7 3L9 14L0 8L-9 14L-7 3L-15 -4L-4 -5Z'),
 heart:p('M0 13L-12 1Q-15 -9 -7 -11Q-1 -11 0 -5Q1 -11 7 -11Q15 -9 12 1Z'),
 sun:f=>c(0,0,7)(f)+l('M0 -13V-14M0 13V14M13 0H14M-13 0H-14M9 -9L10 -10M-9 -9L-10 -10M9 9L10 10M-9 9L-10 10',3.5),
 moon:p('M5 -12A12 12 0 1 0 11 6A10 10 0 0 1 5 -12Z'),
 tri:p('M-8 -7H8L0 6Z'),
 plate:f=>c(0,0,13)(W)+c(0,0,6)(f),
 doc:f=>r(-11,-15,22,30,2)(f)+l('M-5 -6H5M-5 1H5M-5 8H2',3),
 box:f=>r(-12,-12,24,24,3)(f)+l('M0 -12V-3',4),
 env:f=>r(-14,-10,28,20,2)(f)+l('M-13 -8L0 2L13 -8',3.5),
 eye:f=>p('M-14 0Q0 -16 14 0Q0 16 -14 0Z')(f)+O(0,0,4.5),
 say:p('M-14 -12H14V7H1L-7 14V7H-14Z'),
 car:f=>p('M-13 2L-9 -10H9L13 2V12H-13Z')(f)+l('M-7 12V15M7 12V15',5)+O(-7,6,2)+O(7,6,2),
 train:f=>r(-13,-16,26,28,5)(f)+r(-8,-11,16,9,1)(wt)+c(-6,5,2.5)(wt)+c(6,5,2.5)(wt)+l('M-9 16L-12 20M9 16L12 20',4),
 tree:f=>p('M0 -16L12 6H-12Z')(f)+l('M0 6V14',5),
 coin:f=>c(0,0,10)(f)+l('M0 -4V4',3.5),
 bulb:f=>p('M-5 8Q-5 4 -8 0A11 11 0 1 1 8 0Q5 4 5 8Z')(f)+l('M-4 14H4',4),
 cup:f=>p('M-12 -4H7V6Q7 13 0 13H-5Q-12 13 -12 6Z')(f)+l('M7 0H10Q14 0 14 4T10 8H7',3.5)+l('M-7 -9V-14M2 -9V-14',3),
 fish:p('M-15 -8L-6 -1Q3 -11 14 0Q3 11 -6 1L-15 8Z'),
 bag:f=>r(-12,-6,24,18,3)(f)+l('M-5 -6V-12H5V-6',4),
 lamp:f=>p('M-6 -12H6L11 2H-11Z')(f)+l('M0 2V13M-7 13H7',4),
 chair:f=>r(-9,0,18,6,1)(f)+l('M-9 -14V14M9 6V14',4.5),
 flame:p('M0 -16Q12 -3 11 5A11 11 0 0 1 -11 5Q-10 -2 -5 -5Q-1 -8 0 -16Z'),
 flag:f=>l('M-9 15V-14',4.5)+p('M-9 -14L12 -7L-9 0Z')(f),
 ship:f=>p('M-15 3H15Q12 13 6 13H-8Q-13 12 -15 3Z')(f)+l('M0 3V-7H7',4),
 way:f=>p('M-14 12L-6 -12H6L14 12Z')(f)+l('M0 8V3M0 -3V-7',3),
 pen:f=>g(0,0,1,p('M-4 -15H4V8L0 15L-4 8Z')(f)+l('M-4 8H4',3),35),
 earth:f=>c(0,0,13)(f)+l('M-13 0H13M0 -13Q9 0 0 13M0 -13Q-9 0 0 13',2.6),
 lock:f=>l('M-6 -2V-7A6 6 0 0 1 6 -7V-2',4.5)+r(-10,-2,20,16,3)(f),
 open:f=>l('M-6 -2V-9A6 6 0 0 1 5 -12',4.5)+r(-10,-2,20,16,3)(f),
 glad:f=>c(0,0,14)(f)+O(-5,-3,2)+O(5,-3,2)+l('M-6 4Q0 10 6 4',3),
 sad:f=>c(0,0,14)(f)+O(-5,-3,2)+O(5,-3,2)+l('M-6 8Q0 2 6 8',3),
 plug:f=>p('M9 -10V10H-2Q-12 10 -12 0T-2 -10Z')(f)+l('M9 -5H15M9 5H15',4)+l('M-12 0H-17',4),
 tag:f=>p('M-14 -8H5L14 0L5 8H-14Z')(f)+c(6,0,2.5)(wt),
 leaf:f=>p('M-11 10Q-13 -11 12 -11Q13 12 -11 10Z')(f)+l('M-11 11L3 -3',3),
 bottle:p('M-4 -15H4V-7Q8 -4 8 0V14H-8V0Q-8 -4 -4 -7Z'),
 brick:f=>r(-14,-8,28,16,2)(f)+l('M0 -8V8',3),
 note:f=>c(-5,8,6)(f)+l('M1 8V-13L11 -9',4),
 ball:c(0,0,11),
 cross:p('M-4 -13H4V-4H13V4H4V13H-4V4H-13V-4H-4Z'),
 bolt:p('M4 -16L-10 3H-1L-4 16L10 -4H1Z'),
 cap:p('M0 -10L16 -2L0 6L-16 -2Z'),
 play:p('M-8 -12L13 0L-8 12Z'),
 arrowR:f=>p('M-14 -4H1V-12L14 0L1 12V4H-14Z')(f),
};
const at=(n,x,y,k=1,f=Y,a=0)=>g(x,y,k,o[n](f),a);
const wave=y=>L(`M6 ${y}Q17 ${y-9} 28 ${y}T50 ${y}T72 ${y}T94 ${y}`,5);
module.exports={...require('./icons'),Y,W,X,Z,g,at,wave,l,r,c,p};
