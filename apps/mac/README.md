# mac

Mac アプリ。Xcode 27 以降と macOS 27 以降が必要。

リポジトリのルートで実行する。

```bash
# ビルドして起動する（起動中なら、終了してから開き直す）
pnpm dev:mac

# stg の API につないで起動する
pnpm dev:mac:stg

# ほかのブランチをビルドして起動する（--stg を付けると stg の API につなぐ）
pnpm preview:mac <ブランチ名>

# ビルド
pnpm build:mac

# テスト
pnpm test:mac

# 書き方のチェック・整形（swift-format）
pnpm lint:mac
pnpm format:mac
```

`pnpm dev:mac` は手元の API につなぐ。`pnpm dev:server` も起動しておく。`pnpm dev:mac:stg` では、メニュー「Ambler」→「stg にログイン…」でログインする。接続先の決め方は [requirements.md](../../docs/mac/requirements.md#接続先) に書く。

`pnpm preview:mac` の使い方は [preview.md](../../docs/mac/preview.md) に書く。

Xcode で動かすときは `apps/mac/Ambler.xcodeproj` を開き、⌘R を押す。初めてビルドするときは、プラグイン `OpenAPIGenerator` を信頼するか聞かれるので、許可する。

## API を呼ぶコード

`docs/server/openapi.json` から、`swift-openapi-generator` がビルドのたびに生成する。生成したコードはコミットしない。

- 生成の設定は `APIClient` パッケージにある。使うファイルで `import APIClient` と書く
- API を変えたら `pnpm openapi:server` で `openapi.json` を更新し、もう一度ビルドする
