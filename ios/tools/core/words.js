// Example sentences for the drawings that are words themselves, "English with *word*|translation", and words with a close meaning.
const conj={
however:[['I want to go. *However*, I am too busy.|行きたい。しかし、忙しすぎる。','The room is small. *However*, it is very clean.|その部屋は狭い。しかし、とてもきれいだ。','He studied hard. *However*, he failed the exam.|彼は一生懸命勉強した。しかし、試験に落ちた。'],'but,yet,nevertheless,nonetheless'],
although:[['*Although* he is old, he runs very fast.|彼は年を取っているけれども、とても速く走る。','*Although* it was raining, we went out.|雨が降っていたけれども、私たちは出かけた。','I like this bag, *although* it is a little heavy.|少し重いけれども、このかばんが好きだ。'],'though,whereas'],
despite:[['They played soccer *despite* the heavy rain.|大雨にもかかわらず、彼らはサッカーをした。','*Despite* the delay, we arrived on time.|遅れにもかかわらず、私たちは時間どおりに着いた。','She went to work *despite* her cold.|風邪にもかかわらず、彼女は仕事に行った。'],'in spite of,regardless of'],
therefore:[['It rained; *therefore*, the game was canceled.|雨が降った。したがって、試合は中止になった。','The road is closed. *Therefore*, we must turn back.|道は通行止めだ。したがって、引き返さなければならない。','He was ill and *therefore* could not come.|彼は病気だった。したがって、来られなかった。'],'thus,consequently,as a result,accordingly'],
because:[['I am wet *because* it rained.|雨が降ったので、ぬれている。','She stayed home *because* she was sick.|彼女は具合が悪かったので、家にいた。','I took a taxi *because* I was late.|遅れていたので、タクシーに乗った。'],'since,because of,due to,owing to'],
unless:[['I walk to school *unless* it rains.|雨が降らない限り、歩いて学校へ行く。','You cannot enter *unless* you have a ticket.|チケットを持っていない限り、入れない。','*Unless* we hurry, we will miss the train.|急がない限り、電車に乗り遅れる。'],'as long as,provided that'],
if:[['*If* it rains, I will stay home.|もし雨が降れば、家にいる。','Call me *if* you need help.|もし手伝いが必要なら、電話してください。','*If* you turn right, you will see the bank.|もし右に曲がれば、銀行が見える。'],'provided that,in case of,as if'],
otherwise:[['Take an umbrella; *otherwise*, you will get wet.|傘を持って行きなさい。そうでなければ、ぬれるよ。','Leave now; *otherwise*, you will be late.|今すぐ出なさい。そうでなければ、遅れるよ。','Write it down. *Otherwise*, you will forget it.|書き留めなさい。そうでなければ、忘れるよ。'],'unless'],
while:[['Mom cooked *while* I did my homework.|私が宿題をしている間に、母は料理をした。','The phone rang *while* I was sleeping.|眠っている間に、電話が鳴った。','Please wait here *while* I park the car.|車を止めている間、ここで待っていてください。'],'at the same time,simultaneously'],
meanwhile:[['I cleaned the room. *Meanwhile*, he cooked dinner.|私は部屋を掃除した。その一方で同時に、彼は夕食を作った。','She is on the phone. *Meanwhile*, the soup is burning.|彼女は電話中だ。その一方で、スープが焦げている。','The new office is being built. *Meanwhile*, we work from home.|新しいオフィスは建設中だ。その間、私たちは在宅で働く。'],'in the meantime,at the same time'],
moreover:[['The hotel is cheap; *moreover*, it is near the sea.|そのホテルは安い。その上、海に近い。','She is smart. *Moreover*, she works hard.|彼女は賢い。その上、よく働く。','The food was cold. *Moreover*, it was expensive.|料理は冷めていた。その上、高かった。'],'furthermore,in addition,besides'],
instead:[['We had no bread, so I ate rice *instead*.|パンがなかったので、その代わりにご飯を食べた。','He was sick, so I went *instead*.|彼は病気だったので、その代わりに私が行った。','Don’t take the elevator. Use the stairs *instead*.|エレベーターに乗らないで、その代わりに階段を使ってください。'],'instead of,in place of,on behalf of'],
};
const adv={
barely:[['She *barely* passed the test.|彼女はかろうじて試験に合格した。','We *barely* caught the last train.|かろうじて終電に間に合った。','The old bridge is *barely* standing.|その古い橋はかろうじて立っている。'],'hardly'],
nearly:[['The bottle is *nearly* full.|そのびんはもう少しで満杯だ。','I *nearly* missed the bus.|もう少しでバスに乗り遅れるところだった。','It is *nearly* ten o’clock.|もう少しで10時だ。'],'almost,practically'],
gradually:[['The weather is *gradually* getting warmer.|気候はだんだんと暖かくなっている。','His English *gradually* improved.|彼の英語はだんだんと上達した。','The sky *gradually* became dark.|空はだんだんと暗くなった。'],'slowly,steadily'],
abruptly:[['The car stopped *abruptly*.|その車は突然止まった。','The music ended *abruptly*.|音楽は突然終わった。','He left the room *abruptly*.|彼は突然部屋を出て行った。'],'suddenly,all of a sudden,sharply'],
eventually:[['He *eventually* reached his goal.|彼は最後には目標にたどり着いた。','We got lost, but *eventually* found the hotel.|道に迷ったが、最後にはホテルを見つけた。','The rain *eventually* stopped.|雨は最後にはやんだ。'],'finally,at last,in the end,ultimately'],
immediately:[['Call the fire department *immediately*!|すぐに消防署に電話してください。','She answered my email *immediately*.|彼女はすぐにメールに返事をくれた。','Stop the machine *immediately*.|すぐに機械を止めてください。'],'right away,at once,instantly,promptly'],
rarely:[['He *rarely* eats breakfast.|彼はめったに朝食を食べない。','It *rarely* snows here.|ここではめったに雪が降らない。','She is *rarely* late for work.|彼女はめったに仕事に遅れない。'],'seldom,hardly'],
occasionally:[['It *occasionally* rains here in summer.|夏、ここでは時々雨が降る。','I *occasionally* cook dinner.|私は時々夕食を作る。','We *occasionally* eat out on Fridays.|私たちは金曜日に時々外食する。'],'sometimes,from time to time'],
frequently:[['She *frequently* travels to Osaka on business.|彼女は仕事で頻繁に大阪へ行く。','This bus stops *frequently*.|このバスは頻繁に止まる。','He *frequently* forgets his keys.|彼は頻繁に鍵を忘れる。'],'often,regularly'],
consistently:[['She *consistently* gets high scores on tests.|彼女はいつもテストで高得点を取る。','The shop *consistently* gets good reviews.|その店はいつも高い評価を得ている。','He has *consistently* supported us.|彼は一貫して私たちを支えてくれた。'],'always,constantly,continuously'],
temporarily:[['The elevator is *temporarily* out of service.|エレベーターは一時的に停止している。','The road is *temporarily* closed.|その道は一時的に閉鎖されている。','I am *temporarily* living with my parents.|私は一時的に両親と暮らしている。'],'for a while,for the time being,briefly'],
permanently:[['The old store has closed *permanently*.|その古い店は永久に閉店した。','The data was *permanently* deleted.|そのデータは永久に削除された。','She moved to Canada *permanently*.|彼女は永久にカナダへ移り住んだ。'],'forever'],
};
const rule={
permit:[['Staff are *permitted* to park here.|職員はここに駐車することを許可されている。','The school does not *permit* phones in class.|その学校は授業中の電話を許可していない。','Dogs are *permitted* in this park.|この公園では犬が許可されている。'],'allow,be allowed to,authorize,approve,grant'],
prohibit:[['The law *prohibits* smoking in this area.|この区域での喫煙は法律で禁止されている。','Swimming is *prohibited* here.|ここで泳ぐことは禁止されている。','The museum *prohibits* photos.|その美術館は写真撮影を禁止している。'],'forbid,ban,prohibit A from B'],
restrict:[['The fence *restricts* access to the site.|フェンスで現場への出入りを制限している。','The doctor *restricted* my salt.|医者は私の塩分を制限した。','Parking is *restricted* to one hour.|駐車は1時間に制限されている。'],'limit'],
exempt:[['Some visitors are *exempted* from the tax.|一部の訪問者は税金を免除される。','Students are *exempted* from the fee.|学生は料金を免除される。','He was *exempted* from the final exam.|彼は期末試験を免除された。'],'be exempt from,waive,excuse'],
enforce:[['Police *enforce* the speed limit near schools.|警察は学校の近くで速度制限を守らせる。','The staff *enforce* the dress code.|職員は服装の決まりを守らせる。','The new law will be strictly *enforced*.|新しい法律は厳しく守らせることになる。'],'impose,implement,oblige'],
comply:[['All staff must *comply* with the rules.|全社員が規則に従わなければならない。','You must *comply* with the police order.|警察の命令に従わなければならない。','Our products *comply* with the law.|当社の製品は法律に従っている。'],'comply with,obey,follow,abide by,adhere to'],
violate:[['The man *violated* the rule and entered the area.|男性は規則に違反してその区域に入った。','The company *violated* the contract.|その会社は契約に違反した。','Drivers who *violate* the law must pay.|法律に違反した運転手は支払わなければならない。'],'breach,break'],
require:[['This job *requires* good English.|この仕事は高い英語力を必要とする。','The recipe *requires* two eggs.|そのレシピは卵を2つ必要とする。','Visitors are *required* to wear a helmet.|来訪者はヘルメットの着用を必要とする。'],'need,demand,be required to,mandatory'],
must:[['You *must* wear a helmet.|ヘルメットをかぶらなければならない。','I *must* finish this today.|これを今日終えなければならない。','You *must* stop at the red light.|赤信号では止まらなければならない。'],'have to,be required to,obligation'],
may:[['You *may* sit here.|ここに座ってもよい。','*May* I use your pen?|ペンを使ってもよいですか。','You *may* leave early today.|今日は早く帰ってもよい。'],'be allowed to,can'],
should:[['You *should* see a doctor.|医者に診てもらった方がよい。','We *should* leave now.|もう出た方がよい。','You *should* drink more water.|もっと水を飲んだ方がよい。'],'ought to,had better,be supposed to'],
cannot:[['I *cannot* open this box.|この箱を開けることができない。','She *cannot* come today.|彼女は今日来ることができない。','You *cannot* enter without a ticket.|チケットなしでは入ることができない。'],'unable,impossible'],
};
// Never offered together in a question: both would fit.
const near=['in inside into within','on onto over above','at by near beside','to toward for','under below','behind back after','out outside off away','across through over past','along by beside','around about near','before "in front of"','among between with','forward up','until to by before','since from after','of from','of about','during throughout in within','except without','however although despite','therefore because','if unless otherwise','while meanwhile','moreover therefore','instead however','otherwise unless','barely nearly','rarely barely','abruptly immediately','frequently consistently occasionally','temporarily occasionally','permanently consistently','prohibit restrict cannot','permit may exempt','enforce require must','comply must','should must','pre- pro-','de- dis- un-','con- inter-','ex- de-','-ful -able','-less un-'].map(s=>s.match(/"[^"]+"|\S+/g).map(x=>x.replace(/"/g,'')));
module.exports={conj,adv,rule,near};
