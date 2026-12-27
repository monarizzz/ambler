# mac

Mac アプリ。Xcode 27 以降と macOS 27 以降が必要。

リポジトリのルートで実行する。

```bash
# ビルドして起動する（起動中なら、終了してから開き直す）
pnpm dev:mac

# ビルド
pnpm build:mac

# テスト
pnpm test:mac

# 書き方のチェック・整形（swift-format）
pnpm lint:mac
pnpm format:mac
```

Xcode で動かすときは `apps/mac/MonelogWork.xcodeproj` を開き、⌘R を押す。
