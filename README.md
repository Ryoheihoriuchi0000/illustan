# illustan

TOEIC の単語を、点数ごとに簡単なイラストと例文で覚えるサイトです。

- `data/<点数>-<回>.js`：単語・品詞・意味・例文・訳・絵
- `tools/kit.js`：絵の部品、`tools/GUIDE.md`：書き方
- `node tools/check.js data/*-*.js`：点検、`node tools/sheet.js data/500-01.js`：絵の一覧
- `node tools/build.js site`：サイトを作る（公開は `gh-pages` の枝）
- `ios/`：iPhone のアプリ。単語と絵は公開中のサイトから作ります。アイコンの元の絵は `ios/tools/icon.svg`、アプリに入るのは `ios/illustan/AppIcon.icon`（立体の効果は切ってある）
- `node ios/tools/serve.js <公開するフォルダ>`：絵を変えて公開する前に実行します。変えた絵がアプリにも届きます（App Store の更新は不要）

単語表 `tools/list.json` は NGSL 1.2・TSL 1.2（Browne, Culligan, Phillips、CC BY-SA 4.0）、CEFR-J Wordlist 1.5（東京外国語大学投野由紀夫研究室）、Octanove Vocabulary Profile C1/C2（CC BY-SA 4.0）から作り、CC BY-SA 4.0 で公開しています。
