# mac

Mac アプリ。Xcode 27 以降と macOS 27 以降が必要。

## Xcode で動かす

`apps/mac/MonelogWork.xcodeproj` を開き、⌘R を押す。

## コマンドでビルドする

リポジトリのルートで実行する。

```bash
xcodebuild -project apps/mac/MonelogWork.xcodeproj -scheme MonelogWork \
  -destination 'platform=macOS' -derivedDataPath apps/mac/.build build

# ビルドしたアプリを起動する
open apps/mac/.build/Build/Products/Debug/MonelogWork.app
```
