# デプロイ

環境ごとの役割とデプロイのされ方、stg とプレビューの作り方。

## 環境

| 環境 | URL | デプロイされるとき | Worker | D1 |
| --- | --- | --- | --- | --- |
| 本番 | `work.monelog.me` | `release` の更新 | `web`・`server` | `worklog` |
| stg | `work-stg.monelog.me` | `main` の更新 | `web-stg`・`server-stg` | `worklog-stg` |
| ブランチごとのプレビュー | `<ブランチ>-web.monariza915.workers.dev` | `release` 以外のブランチの更新 | `web`・`server` のプレビュー | `worklog-preview`（全ブランチで共有） |
| ローカル | `localhost:3000` | —（`pnpm dev` で起動） | — | ローカルの D1 |

### 使い分け

| 環境 | 何をするところか |
| --- | --- |
| ローカル | 実装しながら動かす |
| ブランチごとのプレビュー | マージする前に、PR の変更を URL を開いて触る。Cloudflare 向けにビルドできるかも、ここで確かめる（CI に Web のビルドは無い） |
| stg | `main` に入った変更を、本番と同じ経路で確かめてから `release` に出す |
| 本番 | 実際に使う |

### 構成

- 本番と stg は、Web をカスタムドメインに、API を `/api/*` のルートに割り当てる
- プレビューではルートが使えないため、Web の Worker が `/api/*` を同じブランチの API のプレビュー（`<ブランチ>-server.monariza915.workers.dev`）へ中継する（[next.config.ts](../../apps/web/next.config.ts)）。ブラウザからは本番と同じく、同じドメインの `/api` に見える
- Access は `/api` にだけ掛ける。Access のアプリは本番（`work`）・stg（`work-stg`）・プレビュー（`*-web.monariza915.workers.dev`）で分かれ、AUD も違う
- API のプレビューの URL には Access を掛けない。直接開いても、server が Access の JWT を検証して 401 を返す
- デプロイは Workers Builds が行う。stg の設定は `wrangler.jsonc` の `env.stg` にある

### プレビューの使い方

1. PR を push すると、Cloudflare の bot が PR に URL をコメントする。`<ブランチ>-web.monariza915.workers.dev` を開く
   - ブランチ名の `/`・`_` は `-` に、大文字は小文字になる（`add/Foo_x` → `add-foo-x`）
   - コミットごとの URL（`<ID>-web…`）では API を呼べない。ID が Web と API で違うため
   - 新しいブランチの Web だけが先にできると、API のビルドが終わるまで API を呼べない
2. `/api/login` を開いてログインする

データは全ブランチで共有する。本番・stg のデータは入っていない。

## ログインの期限

Cloudflare Access の、環境ごとのアプリの設定で決める。切れたら、ブラウザで Google ログインからやり直す。

| 環境 | Web（Session Duration） | Mac アプリ（Managed OAuth の Access token lifetime） |
| --- | --- | --- |
| 本番（`work`） | 1 週間（`168h`） | 1 週間（`168h`） |
| stg（`work-stg`） | 24 時間（`24h`） | 24 時間（`24h`） |
| プレビュー（`*-web`） | 24 時間（`24h`） | —（使わない） |

- 設定する場所: Zero Trust → Access controls → Applications → アプリの Edit。Managed OAuth は、その中の Advanced settings にある
- 変えた期限は、次にログインしたときから使われる

## 環境変数

web は、ビルドするときにある `.env*` ファイルの値を Worker のコードに埋め込む（OpenNext の仕様）。Workers Builds ではリポジトリのファイルだけでビルドするため、`.gitignore` で外した `.env*` は入らない。

- シークレットは、ダッシュボードの Worker の Settings → Variables and Secrets（実行時の変数）に入れる。Build の変数には入れない
- シークレットに `NEXT_PUBLIC_` を付けない。付けた値はブラウザ向けの JS に書き込まれる

## マイグレーション

どの環境でも、デプロイでは流れない。マイグレーションが入ったら、`apps/server` で流す。

- プレビュー（マージ前に、マイグレーションを含む PR を触るとき）: `npx wrangler d1 migrations apply worklog-preview --remote -c wrangler.preview-migrations.jsonc`
  - 全ブランチで共有するため、ほかのブランチのプレビューにも影響する
- stg（`main` に入ったとき）: `npx wrangler d1 migrations apply worklog-stg --env stg --remote`
- 本番（`release` に入ったとき）: `npx wrangler d1 migrations apply worklog --remote`

## stg 環境の作り方

1. D1 を作り、`database_id` を `apps/server/wrangler.jsonc` の `env.stg` に書く: `npx wrangler d1 create worklog-stg`
2. Zero Trust の Access → アプリケーションに、セルフホスト型のアプリを作る。AUD を `env.stg` の `ACCESS_AUD` に書く
   - 宛先: `work-stg.monelog.me` / パス `api`
   - ポリシー: 「自分だけ」
   - ID プロバイダー: Google
   - 期限: [ログインの期限](#ログインの期限)のとおり
3. 手元から 1 回デプロイする
   1. `apps/server`: `npx wrangler d1 migrations apply worklog-stg --env stg --remote`
   2. `apps/server`: `npx wrangler deploy --env stg`
   3. `apps/web`: `npx opennextjs-cloudflare build && npx opennextjs-cloudflare deploy --env stg`
      - ビルドする前に、`apps/web` の `.env*` に `.env.example` にない値が無いことを確かめる。手元の値が Worker のコードに埋め込まれるため
4. Workers Builds で `server-stg`・`web-stg` をリポジトリにつなぐ

| 項目 | `server-stg` | `web-stg` |
| --- | --- | --- |
| プロダクション ブランチ | `main` | `main` |
| ルート ディレクトリ | `apps/server` | `apps/web` |
| ビルド コマンド | `pnpm run build` | `npx opennextjs-cloudflare build` |
| デプロイ コマンド | `npx wrangler deploy --env stg` | `npx opennextjs-cloudflare deploy --env stg` |
| プレビューブランチのビルド | 切る | 切る |
| ビルド キャッシュ | 入れる | 入れる |

- `env.stg` の `routes` は書き直す。トップレベルから引き継がれ、本番のルートを取りに行くため
- `env.stg` の `vars`・`d1_databases` はトップレベルから引き継がれないため、すべて書く

## プレビューの作り方

1. D1 を作り、`database_id` を `apps/server` の `wrangler.jsonc` の `previews` と `wrangler.preview-migrations.jsonc` に書く: `npx wrangler d1 create worklog-preview`
2. Access に、セルフホスト型のアプリを作る。AUD を `apps/server/wrangler.jsonc` の `previews` の `ACCESS_AUD` に書く
   - 宛先: `*-web.monariza915.workers.dev` / パス `api`
   - ポリシー・ID プロバイダー・期限は stg と同じ
3. Workers Builds の `web` と `server` を、次のように揃える。片方だけ変えた PR でも両方のプレビューを作り、Web のつなぎ先があるようにするため
   - プレビューブランチのビルド: 入れる
   - ビルド監視パス: どちらにも `apps/web/*`・`apps/server/*` を入れる
4. プレビューの workers.dev の URL を有効にする。`wrangler.jsonc` の `preview_urls` は本番のデプロイで反映されるため、先に使うときはダッシュボードの「ドメイン」で、プレビューだけを有効にする（プロダクションは有効にしない）

- `previews` の `vars`・`d1_databases` はトップレベルから引き継がれないため、すべて書く
