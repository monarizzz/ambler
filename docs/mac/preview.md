# ほかのブランチの動作確認

今いるブランチを切り替えずに、ほかのブランチの Mac アプリをビルドして起動する。

```bash
pnpm preview:mac <ブランチ名>

# stg の API につなぐ
pnpm preview:mac <ブランチ名> --stg
```

- 開くのは GitHub にある内容。push していない変更は、そのブランチで `pnpm dev:mac` を使って確かめる
- `--stg` を付けないときは手元の API につなぐ。`pnpm dev:server` も起動しておく
- 起動中の Ambler は終了する
- ログインが切れていたら、ログインし直す（[認証](requirements.md#認証)）

## 取り出す場所

`.claude/worktrees/mac-preview` に取り出す。今のブランチと作業中の変更には触らない。

ビルド結果を次のビルドに使うため、ブランチごとに分けず、同じ worktree を使い回す。削除しても、次に実行したときに作り直す。
