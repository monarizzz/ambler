> ⚠️ 現在開発中です

作業時間と状態を記録し、振り返りや再開に使う作業管理アプリケーションです。
Web と Mac アプリ（開発中）から使えます。

## アーキテクチャ

![アーキテクチャ図](docs/images/architecture.png)

## 技術スタック

### Web（`apps/web`）

- **フレームワーク**: [Next.js](https://nextjs.org) 16 (App Router)
- **言語**: TypeScript
- **スタイリング**: Tailwind CSS v4
- **UIコンポーネント**: shadcn/ui (Radix UI)
- **フォーム**: React Hook Form + Zod
- **デプロイ**: Cloudflare Workers（[OpenNext](https://opennext.js.org/cloudflare)）
- **テスト**: Vitest・Storybook

### API（`apps/server`）

- **フレームワーク**: [Hono](https://hono.dev)（Cloudflare Workers）
- **言語**: TypeScript
- **DB**: Cloudflare D1 (SQLite)
- **認証**: Cloudflare Access
- **テスト**: Vitest

### Mac アプリ（`apps/mac`・開発中）

- **言語**: Swift
- **UI**: SwiftUI
- **テスト**: Swift Testing

## ドキュメント

- 設計・要件: [docs/](docs/README.md)
- Web のコマンド: [apps/web/README.md](apps/web/README.md)
- API のコマンド: [apps/server/README.md](apps/server/README.md)
- Mac アプリのコマンド: [apps/mac/README.md](apps/mac/README.md)

## セットアップ

Node.js 24 系と pnpm が必要です（`package.json` の `engines` と `packageManager` で指定しています）。
pnpm workspaces で管理しているため、`pnpm install` と `pnpm <script>` はリポジトリのルートで実行します。

```bash
pnpm install
```

各アプリの準備は、それぞれの README を参照してください。

### 【お試し】push したときに Codex でレビューする

`git push` すると、手元の Codex CLI が裏でレビューします。push は待たず、指摘があっても止まりません。
使うには、Codex CLI にログインしたうえで、次を 1 回だけ実行します。

```bash
brew install terminal-notifier # レビューが終わったことの通知に使う
git config core.hooksPath .githooks
```

- 結果: PR のレビューとして、指摘の該当行に毎回残る。手元の `.git/codex-review/<ブランチ名>/` にも残る。終わると Mac の通知が出て、クリックするとレビューが開く
- 指摘が妥当かは人が判断する
- 対象: Open の PR があるブランチへの push。PR が無いか Draft のときは、10 分以内に Open になればレビューする
  - それより後に Open にしたときは、次に push するまでレビューしない
- 対象外: `main`・`release` への push
- 1 回だけ飛ばす: `git push --no-verify`
- やめる: `git config --unset core.hooksPath`

## 開発

`dev` `build` `typecheck` `test` は web と server の両方を対象にする。
片方だけ動かす場合は `:web` / `:server` を付ける（例: `pnpm dev:web`）。
Mac アプリはどれにも含まれない。`:mac` を付けて動かす（[apps/mac/README.md](apps/mac/README.md)）。

```bash
# 開発サーバー起動（web: http://localhost:3000、API: http://localhost:8787）
pnpm dev

# 型チェック
pnpm typecheck

# テスト
pnpm test

# ビルド
pnpm build

# Lint・フォーマット
pnpm lint
pnpm format
```
