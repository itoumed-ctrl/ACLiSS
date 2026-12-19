@AGENTS.md

## 院内サーバー版（intranet/）を変更した時に毎回やること

院内サーバー版に変更を入れたら、次の3つを必ずすべて更新し、ユーザーに出力する（ユーザーの指示）。

1. **入れ替え用zip**: `npm run build:intranet -- --preview` のあと、**変わったファイルだけ**を入れた
   `acliss-update.zip` を作って送る（ユーザーの指示。全部入りのzipは送らない）。
   - サーバーでは `C:\inetpub\wwwroot\acliss\` にアプリが置いてある（開くURLは `https://院内サーバー/acliss/`）。zip の中は `acliss/` フォルダ1つにし、
     その下に `intranet-dist/` と同じ並びで、変わったファイルだけを入れる。ユーザーはフォルダごと `wwwroot` にドラッグして上書きする。
   - `app.js`・`app.css` を変えた時は `index.html` も入れる（読み込みURLの `?v=` が新しくなり、古い表示が残りにくい）。
   - `master/`・`torisetsu/`・`shorts/`・`web.config` はサーバーにあるものを使っているので、入れない
     （上書きすると院内のデータが消える）。マスタCSVなどを作り直す時だけ、そのファイルを入れる。
   - `intranet/log-summary.html` を変えた時は、zip の直下に `ログ集計ツール.html` として入れ、
     同じ画面の管理者ページ `acliss/admin/index.html` も入れる。`admin/web.config` は変えた時だけ入れる
     （アプリ直下の `web.config` とは別物）。
   - サーバーの設定スクリプト（`intranet/server/*.ps1`）を変えた時は、zip の直下の `サーバー設定/` に入れる。
   - 送る時に「どのファイルが入っているか」と「上書き後に Ctrl + F5」を添える。
   - zip は日本語のファイル名に UTF-8 フラグを立てて作る（Python の zipfile で `flag_bits |= 0x800`）。
     ロケールが POSIX の環境で `zip` コマンドを使うとフラグが付かず、Windows で展開すると名前が化ける。
   - 初めから置き直す時（ユーザーに頼まれた時だけ）の全部入りの形: `acliss/` に `intranet-dist/` の中身。
     `acliss/master/` にはひな型 `ACLiSSマスタ.xlsx` の「材料」→ `containers.csv`、「オーダ可能項目」→ `test_items.csv`
     （UTF-8・BOM付き）。電話帳・トリセツ一覧はデータがなければ見出し行だけのCSV
     （`大分類,小分類,内線番号,説明` / `分類,タイトル,ファイル名,説明,更新日`）。xlsx・PDF・MP4・電話帳は院内のデータなので
     リポジトリには入れない。手元にない時はユーザーに渡してもらう。
2. **プレビュー**: 同じURLのまま公開し直す。
   - アプリ: `intranet-preview/acliss-preview.html` → https://claude.ai/artifact/3Zq6YrB63hvNcmFxnkRsgM
   - ログ管理ダッシュボード: `intranet-preview/log-dashboard-preview.html` → https://claude.ai/artifact/4P6aHi8wcdkdAWrdHFEyif
3. **提案書**: 情報管理G宛ての提案シート（Claude Docs）の、変更に関係する箇所を書き直す。
   https://claude.ai/code/artifact/ff54bb46-f048-4e54-9667-54d4cf988374

Vercel版（`src/`）の画面やCSV形式は、ユーザーの指示がない限り変えない。
