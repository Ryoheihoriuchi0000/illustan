const {man,hand,crowd,head,arrow,line,dash,dbox,div,txt,shine,pop,speed,wave,sweat,shake,dot,p,r,c,wl,G,...k}=require('../tools/kit').kit;
module.exports=[
['reimburse','動','（費用を）払い戻す','The company will *reimburse* your travel costs.','会社が交通費を払い戻します。',()=>G+man(120,{m:'flat',tie:1,a:[[56,30],[112,60]]})+k.bill(300,350)+man(480,{b:[[60,-10],[118,-40]]})+k.receipt(300,210)+arrow(345,120,255,120)+arrow(255,420,345,420)],
['scarce','形','乏しい、少ない','Water is *scarce* in this region.','この地域では水が乏しいです。',()=>G+man(140,{m:'sad'})+sweat(200,210)+k.shelf(420,1.2)+k.bottle(420,340,.7)],
['arrive','動','到着する','The train *arrives* at nine.','電車は9時に到着します。',()=>G+k.train(240,1.1)+speed(70,400)+k.sign(500,.9)+k.clock(500,180)],
['although','接','〜だけれども','*Although* it was raining, we went out.','雨が降っていましたが、出かけました。',()=>G+k.rain(300,110,1.6)+man(220,{legs:'walk',a:'hold'})+k.umbrella(275,270,1.2)+man(400,{legs:'walk',m:'laugh',b:'up'})],
['unwavering','形','揺るぎない','She has our *unwavering* support.','私たちは彼女を変わらず支えます。',()=>G+man(230,{m:'firm',a:'hip',b:'hip',k:1.1})+k.wind(110,150)+k.wind(110,380,.8)+p('M420 510Q416 390 480 320','n',16)+p('M480 320Q520 250 580 270Q525 276 480 320ZM480 320Q540 290 590 330Q530 316 480 320ZM480 320Q540 330 560 390Q520 344 480 320Z','b',6)],
['budget','名','予算','The *budget* for this project is small.','この企画の予算は少ないです。',()=>k.pie(190,300,1.7)+k.moneybag(430,1.5,410)+arrow(420,440,250,430,-.3)],
];
