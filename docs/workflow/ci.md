# CI

GitHub Actions のワークフローと、それぞれが動く条件・やること。定義は [.github/workflows/](../../.github/workflows/) にある。

## ワークフロー

| ワークフロー | ジョブ | 動く条件 |
| --- | --- | --- |
| `repo` | Format check（`pnpm format:check`）・Lint（`pnpm lint`） | 常に |
| `web` | Type check（`pnpm typecheck:web`） | `apps/web/**`・`apps/server/**`・共通ファイル |
| `storybook` | Storybook test（`pnpm test:storybook`） | `apps/web/**`・共通ファイル |
| `server` | Type check（`pnpm typecheck:server`）・Test（`pnpm test:server`） | `apps/server/**`・共通ファイル |
| `mac` | Lint（`pnpm lint:mac`）・Build and test（`pnpm build:mac`・`pnpm test:mac`） | `apps/mac/**`・`docs/server/openapi.json`・`.github/actions/setup/**`・`mac` のワークフロー自身 |
| `Claude Code` | `@claude` への応答 | Issue の本文・タイトル、Issue・PR のコメント、PR のレビューに `@claude` があるとき |
| `Claude のレビュー` | Claude が差分をレビューし、PR のレビューとして投稿。指摘が無ければ、PR の説明文に 👍 を付けるだけ | PR を Open で作ったときと、ドラフトを Open に変えたとき |

- 共通ファイルは `package.json`・`pnpm-lock.yaml`・`pnpm-workspace.yaml`・`.github/actions/setup/**` と、そのワークフロー自身
- `web` は server の型（`AppType` など）を参照するため、server の変更でも型チェックする
- `mac` は macOS 27 と Xcode 27 が入った `xcode-27` で動く。ほかは `ubuntu-latest`
- `mac` は npm のライブラリを使わないため、`package.json`・`pnpm-lock.yaml`・`pnpm-workspace.yaml` の変更では動かない
- `repo`・`web`・`storybook`・`server`・`mac` は PR と main への push で動く。PR から読めるのは、その PR と宛先のブランチ・main で作ったキャッシュだけのため
- `Claude のレビュー` は、Claude の利用枠を抑えるため push では動かさない。もう一度見てほしいときは `@claude` で頼む
  - Dependabot の PR・`release` 宛ての PR・`docs/` と `.md` だけを変える PR は対象外
  - 指摘が妥当かは人が判断する
- main に必須チェックは無い。動かなかったワークフローがあっても、PR のマージは止まらない

## 共通の構成

- 同じ PR に続けて push したときは、古い実行を打ち切る（`concurrency`）
- 権限は `contents: read` のみ（`Claude Code` と `Claude のレビュー` を除く）
- pnpm・Node.js の準備と依存の用意は [.github/actions/setup](../../.github/actions/setup/action.yml) にまとめ、各ジョブがそれを呼ぶ
- `mac` 以外の各ジョブが `node_modules`（ルートと `apps/*`）を自分でキャッシュする。キーは `pnpm-lock.yaml` のハッシュで、ヒットしたときは `pnpm install` を飛ばす。pnpm の store はキャッシュしない
- `mac` は npm のライブラリを使わないため、`node_modules` を用意しない（setup の `install: "false"`）。代わりに、Xcode のビルド結果（`apps/mac/.build`）をキャッシュし、生成ツールとライブラリのビルドを省く。キーは Xcode の版と、`Package.resolved`・`apps/mac/APIClient`・`openapi.json` のハッシュ
- install 専用の前段ジョブは置かず、ジョブ間に依存関係を作らない
- `storybook` は Playwright のブラウザ本体（`~/.cache/ms-playwright`）も別にキャッシュする

## 依存の更新

- Dependabot が GitHub Actions と npm の依存を毎週確認し、それぞれ 1 つの PR にまとめて更新する（[.github/dependabot.yml](../../.github/dependabot.yml)）

## CI で動かしていないもの

- web の単体テスト（`pnpm test:web`）
- ビルド（`pnpm build:web`・`pnpm build:server`）
