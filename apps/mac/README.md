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

ラベルは手元の API から取る。`pnpm dev:server` も起動しておく。

Xcode で動かすときは `apps/mac/Ambler.xcodeproj` を開き、⌘R を押す。初めてビルドするときは、プラグイン `OpenAPIGenerator` を信頼するか聞かれるので、許可する。

## API を呼ぶコード

`docs/server/openapi.json` から、`swift-openapi-generator` がビルドのたびに生成する。生成したコードはコミットしない。

- 生成の設定は `APIClient` パッケージにある。使うファイルで `import APIClient` と書く
- API を変えたら `pnpm openapi:server` で `openapi.json` を更新し、もう一度ビルドする
