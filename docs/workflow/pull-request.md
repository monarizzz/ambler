# PR・Issue の書き方

PR の本文は [.github/PULL_REQUEST_TEMPLATE.md](../../.github/PULL_REQUEST_TEMPLATE.md) に沿って書く。

PR は基本的に Issue に対応させる。無ければ、PR より先に Issue を作る。`release` に反映する PR と Dependabot の PR は除く。

## 件名

- `<種別>(<対象>) <内容>` の形式で、72 文字以内（例: `fix(server) 許可したGoogleアカウントのみログインできるように制限する`）
  - `<種別>` は [コミットと同じ](git-commit-principles.md#種別)
  - `<対象>` は変更する `apps/` 配下のアプリ（`web` / `server` / `mac`）か、デザインファイル（`design`）。複数なら `web,server` のようにつなぎ、どれでもなければ `(<対象>)` ごと省く
  - 1 つのアプリだけのデザインなら、`design:mac` のようにアプリ名を付けてもよい
  - 親 Issue・親 PR は `(<対象>)` ごと省く（[親と子](#親と子)）
- Issue の件名も同じ形式にする

## PR の本文

冒頭と「見てほしい所」だけ読めば、マージするか判断できるように書く。

- 冒頭は 3 文以内で、何がどう変わるか・なぜ要るかを書く
- 「見てほしい所」は重い順に 3 つまで。影響の大きい変更と、確かめていないこともここに書く
- 差分を見れば分かること（変更点の一覧・追加したテストの一覧）は書かない
- 差分から読み取れない補足があるときだけ、折りたたみの「詳細」に書く
- 差分に無い変更・影響・確認内容を書かない
- Mac アプリを変更した PR の「動作確認」は、`pnpm preview:mac <PR のブランチ名>` から始める（stg で確かめるなら `--stg` を付ける。[preview.md](../mac/preview.md)）

## Issue のラベル

- 親 Issue には付け、子 Issue には付けない（[親と子](#親と子)）
- 種別に合うラベルを付ける（[対応表](git-commit-principles.md#種別)）
- 種別とは別に、内容に合えば次のラベルも付ける。`AI・開発フロー` を付けるときは、`保守` を付けない

| ラベル | 付ける Issue |
| --- | --- |
| `AI・開発フロー` | `docs/workflow/`・AGENTS.md・Skill・hook・Issue/PR テンプレートの変更 |
| `デザイン` | デザインファイル（`.pen`）の変更 |
| `インフラ` | デプロイ・Cloudflare の設定 |
| `調査・設計` | 実装の前に調べる・決める |
| `依存更新` | 依存パッケージ・Node の更新（Dependabot が付ける） |

## 親と子

機能の追加は、機能単位の親 Issue・親 PR と、作業単位の子 Issue・子 PR に分ける。1 PR で済みそうな機能でも、親 Issue から作る。

- 親 Issue: 何に困っていて、どうしたいか
- 子 Issue: そのための作業内容

理由:

- 1 Issue = 1 PR で `main` に出すと、Issue が作業の並びになり、どの機能に向かっているのかが見えない。親 Issue に実現したいことを書き、子 Issue をその下に並べて見えるようにする
- 子 PR は小さく保ち、AI にも人にもレビューしやすくする。機能全体は親 PR で追う

### 親

- Issue: [parent_template.md](../../.github/ISSUE_TEMPLATE/parent_template.md) で、実現したいことと必要な機能を書く
- PR: 親ブランチから `main` 宛て。最初の子 Issue に取りかかるときに、空コミットを積んでドラフトで作り、子 Issue がすべて終わったらレビュー待ちにする。本文の `Close #` の行に、親 Issue と子 Issue をすべて `Close #<番号>` で書く

### 子

- Issue: 作業ごとに作り、親 Issue のサブ Issue にする。1 子 Issue = 1 子 PR。「目的・背景」は「なし」とし、作業に要る事実は「詳細」に書く
- PR: 子の作業ブランチから親ブランチ宛て。`Close #` の行は、親 Issue の `Refs #<番号>` に変える。`Close` は `main` 宛てでしか効かないため、次のようにする
  - 子の作業ブランチを `gh issue develop` で切る。子 PR は、作ったあとに子 Issue の「Development」欄に紐付ける（手順は [/pr](../../.claude/skills/pr/SKILL.md)）
  - 子 PR がマージされて作業が終わったら、子 Issue を手で閉じる
