// Core pictograms. One rule for all of them: the yellow ball is what moves or is placed, black is what it is placed against.
const S='stroke="#111" stroke-linecap="round" stroke-linejoin="round" fill="none"';
const B=(x,y,r=11)=>`<circle cx="${x}" cy="${y}" r="${r}" fill="#ffd21f" stroke="#111" stroke-width="4.5"/>`;
const G=(x,y,r=11)=>`<circle cx="${x}" cy="${y}" r="${r}" ${S} stroke-width="3" stroke-dasharray="1 6"/>`;
const L=(d,w=6)=>`<path d="${d}" ${S} stroke-width="${w}"/>`;
const D=(d,w=3.5)=>`<path d="${d}" ${S} stroke-width="${w}" stroke-dasharray="1 7"/>`;
// arrow: path plus a head at (x,y) pointing to angle a
const H=(x,y,a,z=9)=>`<path d="M${-z} ${-z}L0 0L${-z} ${z}" transform="translate(${x} ${y}) rotate(${a})" ${S} stroke-width="4.5"/>`;
const A=(d,x,y,a)=>L(d,4.5)+H(x,y,a);
const K=(x,y,w,h=w,r=4)=>`<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="#111"/>`;
const O=(x,y,r=6)=>`<circle cx="${x}" cy="${y}" r="${r}" fill="#111"/>`;
const T=`${L('M8 60H92',5)}`;
const prep={
場所:{
in:['〜の中',L('M50 14C78 14 88 32 88 50S76 86 50 86S12 70 12 50S24 14 50 14Z',5)+B(50,50)],
on:['〜にくっついて',L('M10 66H90')+B(50,52)],
at:['〜の一点',L('M50 10V90M10 50H90',3.5)+B(50,50)],
by:['〜のすぐそば',K(20,34,32)+B(68,50)],
near:['〜の近く',K(30,38,24)+D('M42 14A36 36 0 1 1 41.9 14')+B(68,66)],
beside:['〜の横に並んで',L('M10 72H90',4.5)+K(26,28,20,42)+B(62,58)],
inside:['〜の内側',`<rect x="17" y="17" width="66" height="66" rx="5" ${S} stroke-width="9"/>`+B(50,50)],
outside:['〜の外側',`<rect x="10" y="25" width="50" height="50" rx="5" ${S} stroke-width="9"/>`+B(82,50)],
between:['2つの間',K(8,34,22,32)+K(70,34,22,32)+B(50,50)],
among:['3つ以上の中',[[50,16],[20,30],[80,30],[16,62],[84,62],[34,84],[66,84]].map(p=>O(...p,7)).join('')+B(50,52)],
behind:['〜の後ろ',B(62,36,15)+K(22,36,38,44)],
'in front of':['〜の前',K(34,20,38,44)+B(42,64,15)],
over:['〜を越えて、覆って',K(36,56,28,30)+L('M14 74C16 10 78 8 85 58',4.5)+H(85,60,84)+B(14,75)],
under:['〜の真下、覆われて',L('M16 84V24H84V84')+B(50,66)],
above:['〜より高い所',L('M10 82H90')+D('M50 70V48')+B(50,30)],
below:['〜より低い所',L('M10 18H90')+D('M50 30V52')+B(50,70)],
beyond:['〜の向こう',L('M46 12V88')+D('M10 50H64')+B(80,50)],
against:['〜にぶつかって',L('M84 12V88',9)+A('M10 50H38',40,50,0)+B(66,50)],
around:['〜のまわり',K(39,40,22)+A('M50 18A33 33 0 1 0 83 51',83,49,-88)+B(50,18)],
within:['範囲の中',L('M14 28V72M86 28V72')+L('M14 50H86',4)+B(56,50)]},
動き:{
to:['〜に着く',K(74,34,18,32)+A('M24 50H66',68,50,0)+B(17,50)],
toward:['〜の方へ',K(78,34,16,32)+A('M24 50H50',52,50,0)+D('M60 50H72')+B(17,50)],
for:['〜を目指して',L('M78 82V20',5)+'<path d="M78 20L54 30L78 42Z" fill="#111" stroke="#111" stroke-width="4" stroke-linejoin="round"/>'+A('M28 68H58',60,68,0)+B(18,68)],
from:['〜から',K(8,34,18,32)+A('M56 50H86',88,50,0)+D('M34 50H38')+B(50,50)],
into:['〜の中へ',L('M50 20H88V80H50')+A('M22 50H56',58,50,0)+B(14,50)],
onto:['〜の上へ',L('M44 62H92')+A('M18 72C18 24 58 14 66 46',67,49,75)+B(18,76)],
out:['外へ',L('M50 20H12V80H50')+A('M46 50H82',84,50,0)+B(36,50)],
off:['くっついた所から離れて',L('M10 78H90')+G(28,64)+A('M37 54L52 38',54,36,-46)+B(70,24)],
away:['遠くへ離れて',K(8,38,14,24)+G(36,50,7)+D('M46 50H66')+B(82,50)],
back:['元の所へ',A('M22 28H62A21 21 0 0 1 62 70H38',36,70,180)+B(18,28)+G(18,70)],
up:['上へ',A('M50 62V18',50,16,-90)+B(50,78)],
down:['下へ',A('M50 38V82',50,84,90)+B(50,22)],
through:['〜を通り抜けて',L('M28 28H72M28 72H72',8)+A('M24 50H86',88,50,0)+B(14,50)],
across:['〜を横切って',L('M34 10V90M68 10V90',5)+A('M24 50H86',88,50,0)+B(16,50)],
along:['〜に沿って',L('M8 70H92',8)+A('M26 46H84',86,46,0)+B(16,46)],
past:['〜を通り過ぎて',K(38,14,24,28)+A('M24 66H86',88,66,0)+B(14,66)],
forward:['前へ',L('M16 30V70M32 38V62',4)+A('M62 50H88',90,50,0)+B(50,50)]},
つながり:{
of:['全体の一部',`<circle cx="50" cy="50" r="36" ${S} stroke-width="5"/><path d="M50 50V14A36 36 0 0 1 86 50Z" fill="#ffd21f" stroke="#111" stroke-width="5" stroke-linejoin="round"/>`],
with:['〜と一緒',`<rect x="10" y="28" width="80" height="44" rx="22" ${S} stroke-width="4"/>`+O(34,50,12)+B(65,50)],
without:['〜がない',`<rect x="10" y="28" width="80" height="44" rx="22" ${S} stroke-width="4"/>`+G(34,50,12)+B(65,50)],
about:['〜の周辺',O(50,50,9)+D('M50 14A36 36 0 1 1 49.9 14')+B(76,26)+B(22,64,8)],
except:['〜を除いて',`<rect x="8" y="24" width="52" height="52" rx="12" ${S} stroke-width="4"/>`+[[24,40],[44,40],[24,60],[44,60]].map(p=>O(...p,6)).join('')+B(80,50)]},
時間:{
before:['〜より前',T+L('M66 34V74')+B(34,60)],after:['〜より後',T+L('M34 34V74')+B(66,60)],
during:['〜の間のどこか',T+`<rect x="24" y="46" width="52" height="28" rx="4" fill="#fff" stroke="#111" stroke-width="5"/>`+B(50,60)],
until:['〜までずっと',L('M18 60H72',12)+L('M82 30V80')+B(18,60)],
since:['〜からずっと',L('M20 30V80')+L('M20 60H80',12)+H(92,60,0,13)+B(20,60)],
throughout:['初めから終わりまで',L('M12 30V80M88 30V80')+L('M20 60H80',14)+`<path d="M22 60H78" stroke="#ffd21f" stroke-width="7" stroke-linecap="round"/>`]}};
const conj={
however:['しかし',L('M76 10V56',8)+A('M24 32H56Q62 32 62 38V82',62,84,90)+B(14,32)],
although:['〜だけれども',A('M24 66H86',88,66,0)+B(14,66)+A('M84 34H58',56,34,180)+A('M52 34H26',24,34,180)],
despite:['〜にもかかわらず',L('M6 82H94',4.5)+K(40,52,20,28)+A('M18 66C26 18 74 18 84 62',85,65,76)+B(15,69)],
therefore:['したがって',O(22,24,8)+O(22,50,8)+O(22,76,8)+A('M38 50H60',62,50,0)+B(80,50)],
because:['〜なので',K(10,40,28,36)+B(78,58)+A('M72 40C62 16 34 14 25 30',24,32,112)],
unless:['〜しない限り',L('M8 66H92',4.5)+L('M50 66V36',7)+L('M50 38L82 14',7)+D('M50 38H88')+B(20,50)],
if:['もし〜なら',L('M24 50H42',4.5)+L('M42 50L66 26',4.5)+H(80,12,-45)+L('M66 26L80 12',4.5)+D('M42 50L78 86')+B(14,50)],
otherwise:['そうでなければ',L('M24 50H42',4.5)+D('M42 50L78 14')+A('M42 50L80 88',81,89,45)+B(14,50)],
while:['〜している間に',K(12,24,76,14)+`<rect x="34" y="58" width="38" height="16" rx="6" fill="#ffd21f" stroke="#111" stroke-width="4.5"/>`+L('M34 44V52M72 44V52',3)],
meanwhile:['その一方で同時に',A('M24 32H84',86,32,0)+B(14,32)+A('M24 70H84',86,70,0)+O(14,70,11)],
moreover:['その上',K(22,60,56,24)+B(50,45)+L('M78 14V36M67 25H89',5)],
instead:['その代わりに',L('M8 78H92',4.5)+G(30,62)+A('M72 30C56 14 34 20 30 38',30,42,98)+B(76,38)]};
const ban=(r=36)=>`<circle cx="50" cy="50" r="${r}" ${S} stroke-width="7"/>`+L('M25 25L75 75',7);
const dots=on=>[14,32,50,68,86].map((x,i)=>on.includes(i)?`<circle cx="${x}" cy="50" r="7.5" fill="#ffd21f" stroke="#111" stroke-width="3.5"/>`:`<circle cx="${x}" cy="50" r="3" fill="#111"/>`).join('');
const frame=L('M38 14V86M62 14V86',5);
const affix={
'pre-':['前',B(24,50)+K(48,32,36)],
'post-':['後',K(16,32,36)+B(76,50)],
'trans-':['越えて、横断',`<rect x="30" y="16" width="40" height="68" rx="4" ${S} stroke-width="5"/>`+A('M22 50H88',90,50,0)+B(14,50)],
'sub-':['下',L('M10 40H90')+K(34,12,32,24)+B(50,64)],
'inter-':['間',K(8,34,20,32)+K(72,34,20,32)+D('M30 50H70')+B(50,50)],
'ex-':['外へ',`<path d="M58 34V18H10V82H58V66" ${S} stroke-width="5"/>`+A('M44 50H84',86,50,0)+B(34,50)],
're-':['もう一度',A('M50 16A34 34 0 1 1 20 34',22,32,-52)+B(50,50)],
'con-':['一緒に',A('M12 22L32 38',34,40,40)+A('M12 78L32 62',34,60,-40)+A('M90 50H72',70,50,180)+B(50,50)],
'de-':['下へ、離れて',L('M10 24H64')+A('M50 40L72 70',74,73,54)+B(42,34)],
'pro-':['前へ',K(10,34,22,32)+B(48,50)+A('M62 50H86',88,50,0)],
'un-':['反対、〜でない',B(26,50,14)+A('M46 50H56',58,50,0)+G(78,50,14)],
'dis-':['ばらばらに',`<path d="M40 30A20 20 0 0 0 40 70Z" fill="#ffd21f" stroke="#111" stroke-width="4.5" stroke-linejoin="round"/><path d="M60 30A20 20 0 0 1 60 70Z" fill="#ffd21f" stroke="#111" stroke-width="4.5" stroke-linejoin="round"/>`+H(6,50,180,8)+H(94,50,0,8)],
'-able':['できる',B(40,54,24)+L('M28 54L38 64L74 24',7)],
'-less':['〜がない',L('M20 24V80H80V24')+G(50,56,13)],
'-ful':['いっぱい',`<path d="M23 34H77V77H23Z" fill="#ffd21f"/>`+L('M20 24V80H80V24')+L('M23 34H77',4)],
'-er':['する人',`<circle cx="50" cy="28" r="15" fill="#ffd21f" stroke="#111" stroke-width="5"/>`+L('M22 86V76Q22 54 50 54T78 76V86',6)]};
const adv={
barely:['かろうじて',L('M80 14V86')+L('M10 50H52',4.5)+B(64,50)],
nearly:['もう少しで',L('M86 14V86')+L('M10 50H34',4.5)+B(46,50)+D('M62 50H78')],
gradually:['だんだんと',L('M10 80C44 78 66 54 82 30',5)+B(83,28)],
abruptly:['突然',L('M10 74H60V32',5)+B(60,26)],
eventually:['最後には',L('M12 80C50 80 50 58 28 56S14 32 42 32H64',4.5)+B(76,32)],
immediately:['すぐに',L('M10 60H90',4.5)+L('M26 34V84')+B(42,60)],
rarely:['めったにない',dots([3])],
occasionally:['時々',dots([1,4])],
frequently:['頻繁に',dots([0,1,3,4])],
consistently:['一貫して、いつも',dots([0,1,2,3,4])],
temporarily:['一時的に',L('M8 60H92',4.5)+`<rect x="34" y="50" width="30" height="20" rx="5" fill="#ffd21f" stroke="#111" stroke-width="4.5"/>`+L('M34 34V84M64 34V84',4)],
permanently:['永久に',`<path d="M22 60H88" stroke="#111" stroke-width="20" stroke-linecap="round"/><path d="M22 60H84" stroke="#ffd21f" stroke-width="11" stroke-linecap="round"/>`+H(97,60,0,15)+L('M20 30V88')]};
const rule={
permit:['許可する',L('M56 8V28M56 72V92',9)+A('M30 50H84',86,50,0)+B(19,50)],
prohibit:['禁止する',A('M36 50H64',67,50,0)+ban()+B(32,50,8)],
restrict:['制限する',D('M50 8A42 42 0 1 1 49.9 8')+`<circle cx="50" cy="50" r="23" ${S} stroke-width="7"/>`+B(50,50)],
exempt:['免除する',L('M56 42V92',9)+A('M20 58C24 14 66 6 84 48',85,51,68)+B(20,68)+O(38,82,0)],
enforce:['守らせる',K(28,8,44,16)+A('M50 28V40',50,43,90)+L('M20 56V90H80V56')+B(50,66)],
comply:['従う',L('M8 24H78V92',5)+L('M8 62H42V92',5)+A('M20 43H60V82',60,84,90)+B(19,43)],
violate:['違反する',L('M8 46H40M66 46H92M8 84H92',5)+A('M24 65C48 64 52 44 56 20',57,17,-78)+B(20,65)],
require:['必要とする',`<path d="M44 16H90V84H44V66A16 16 0 0 0 44 34Z" fill="#111" stroke="#111" stroke-width="4" stroke-linejoin="round"/>`+B(18,50)+H(37,50,0,6)],
must:['〜しなければならない',K(6,24,22,52)+B(42,50)+A('M56 50H86',88,50,0)],
may:['〜してもよい',A('M28 44L74 22',77,20,-26)+A('M28 56L74 78',77,80,26)+B(18,50)],
should:['〜した方がよい',A('M28 44L74 22',77,20,-26)+D('M30 57L78 80')+B(18,50)+O(90,14,5)],
cannot:['〜できない',L('M66 10V90',9)+A('M28 50H52',54,50,0)+B(17,50)+D('M76 50H92')]};
const wrap=x=>`<svg viewBox="0 0 100 100" xmlns="http://www.w3.org/2000/svg">${x}</svg>`;
module.exports={prep,conj,affix,adv,rule,wrap,S,B,G,L,D,A,H,K,O};
