# Mac アプリの構成

`apps/mac` の画面の作り方と、層・フォルダー・パッケージの分け方。**まだ検討中で、ここに書くのは現時点の判断。** 作りながら見直す。

## 今の分け方

```
apps/mac/
├── Ambler/           … 起動と、API の接続先（`APIEnvironment.swift`）
│   ├── ActiveWork/   … 計測の画面・ViewModel・型・Repository
│   ├── Labels/       … ラベルの部品・ViewModel・型・Repository
│   └── Login/        … ログインの操作・ViewModel・型・Repository・ブラウザからの受け取り・トークンの保存と更新
├── AmblerTests/
└── APIClient/        … API を呼ぶコードのパッケージ
```

| 項目 | 現時点の判断 | 理由 |
| --- | --- | --- |
| アプリの中 | 機能ごとのフォルダーに分ける | 直す範囲が機能の中に収まる。Apple のサンプル（[Food Truck](https://github.com/apple/sample-food-truck)・[Backyard Birds](https://github.com/apple/sample-backyard-birds)）もこの形 |
| Repository | 使う型と同じ機能のフォルダーに置く | API の応答をアプリの型に直す、機能の一部のため。通信そのものは `APIClient` にある |
| パッケージ | `APIClient` だけにする | 生成したコードは、アプリのビルド設定（既定で MainActor）ではコンパイルできない。ほかは、今の規模では分ける手間が得を上回る |

## 画面と層

画面は SwiftUI で作り、足りないところだけ AppKit を使う。層は MVVM + Repository で分け、矢印の向きにだけ依存させる（仮）。

```
画面（View）→ ViewModel → Repository → APIClient
```

| 層 | 受け持つこと | 理由 |
| --- | --- | --- |
| 画面 | 状態を表示し、操作を ViewModel に伝える | |
| ViewModel | 状態と、状態を変える操作を持つ。`AmblerApp` に 1 つ置き、`.environment` で配る | 複数の画面やメニューバーで同じ状態を使うため |
| Repository | API を呼び、応答をアプリの型に直す | API の形が変わっても、画面と ViewModel を直さずに済む |

テストは ViewModel と Repository だけにし、画面はテストしない。壊れると困る処理はこの 2 つに集まり、画面は起動すれば確かめられるため。

## パッケージに分けることを考える場面

- ウィジェットを作るとき（#595）。アプリとは別のプログラムになり、型と Repository を共有する必要がある
- 機能どうしの参照が増え、依存の向きをビルドで守りたくなったとき
- ビルドやプレビューの遅さに困ったとき

## 未決定

- 今のフォルダーの分け方を続けるか（機能ごとか、層ごとか、パッケージに分けるか）
- 共有するコードの置き場所（#595）
- 送れなかった計測を手元に残して送り直す処理の置き場所と、手元と API のどちらを正とするか（#611）
