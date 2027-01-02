# Mac アプリの要件

Swift で作る Mac アプリの役割と、使う macOS の機能。使う技術とリポジトリの置き場所は [architecture.md](../server/architecture.md) にある。

## 役割

- ブラウザのタブに混ざらないように、独立したアプリとして立ち上げておく
- ウィンドウを開かなくても、ウィジェットとメニューバーから使える
- Web の機能をすべて持つ

## 使う macOS の機能

- ウィジェット
- メニューバー常駐
- 取り消し（仮）: 「編集」メニューと ⌘Z。API を呼んで戻す取り消しでは、確かめてもよい

## 対応する macOS

- macOS 27 以上

## 認証

Cloudflare Access の Managed OAuth（ベータ）を使う。普段のブラウザで Google ログインし、Access が発行したトークンをアプリが受け取る。ログイン後は `http://127.0.0.1:<ポート>` に戻し、ログインの間だけアプリが待ち受ける。比べた案と理由は [Notion](https://app.notion.com/p/4439eee2c53e81539801c67c719326d0) にある。

- トークンはキーチェーンに保存する。ウィジェットとの共有は、ウィジェットを作るとき（#595）に試す
  - 今の簡易な署名（証明書なし）では、ビルドし直すと別のアプリと見なされ、前に保存したトークンを読めない。そのときは未ログインとして扱う
- アクセストークンの期限は Access の設定で決める（[ログインの期限](../workflow/deploy.md#ログインの期限)）。アプリではトークンを更新せず、切れたらブラウザでのログインからやり直す。期限の管理を Web と同じ場所にそろえ、更新のコードを持たないため

### 通信の流れ

```mermaid
sequenceDiagram
  participant App as Mac アプリ
  participant Browser as ブラウザ
  participant Access as Cloudflare Access
  participant API

  Note over App,Access: ログイン
  App->>Browser: ログイン画面を開く
  Browser->>Access: Google でログイン
  Access-->>Browser: 認可コード
  Browser-->>App: 認可コード（127.0.0.1 に戻る）
  App->>Access: 認可コード
  Access-->>App: アクセストークン
  Note over App: キーチェーンに保存

  Note over App,API: API を呼ぶ
  App->>Access: アクセストークンを付けて呼ぶ
  Access->>API: 正しければ通す
  API-->>App: 応答

  Note over App,Access: 期限が切れたあと
  App->>Access: アクセストークンを付けて呼ぶ
  Access-->>App: 401（API には届かない）
  Note over App: ログインからやり直す
```

- アクセストークン: ログイン済みであることを示す文字列。API を呼ぶたびに付ける
- 認可コード: ログインできたことを示す、1 回だけ使える値。アクセストークンに交換する

### 確かめたこと

stg で確かめたこと（2026-12-28、Swift の確認用アプリと Chrome）:

- API のコードを変えずに、`Authorization: Bearer <トークン>` で呼べる
- アクセストークンはオペークトークンで、期限の初期値は 15 分
- ブラウザを開かずにトークンを更新できる。リフレッシュトークンは、更新のたびに新しいものに変わる
- トークンを無効にすると、API は 401 を返す
- ログイン後の戻り先
  - `http://127.0.0.1:<ポート>` は、アプリで受け取れる。Access の「ループバッククライアントを許可」を ON にする
  - アプリ専用の URL（`<アプリの ID>:/oauth/callback`）は、許可画面のあとに Chrome が警告を出し、進めてもアプリに戻らない
- Managed OAuth を ON にすると、未ログインの `fetch` への応答が、ログイン画面への転送（302）から 401 に変わる。ログイン済みの Web は今までどおり動く

## 接続先

起動のしかたとビルドの種類で決める。アプリの中では切り替えない。

| 起動のしかた | 接続先 | ログイン |
| --- | --- | --- |
| `pnpm dev:mac` | 手元の API | 要らない |
| `pnpm dev:mac:stg` | stg | 要る |
| `pnpm preview:mac <ブランチ名>` | 手元の API（`--stg` を付けると stg） | stg だけ要る |
| Release ビルド | 本番 | 要る |

- 開発用（Debug）のビルドからは、本番を選べない。試しの記録を本番に入れないため
- トークンは接続先ごとに分けて保存する

## 未決定

- 配布の方法（署名・公証をするかを含む）
- ウィジェット・メニューバーに出す内容と操作
- 通信できないときの、計測の開始・終了以外の扱い（開始・終了は [architecture.md](architecture.md#送れていない計測の持ち方)）

## 後で考えること

- ログイン後に、ブラウザから自動でアプリに戻るようにする（案: 自分の Web ページを挟んで、アプリ専用の URL を開く。Slack や Notion に近い形）
