---
name: pr
description: 現在のブランチから main 宛て（子の作業なら親ブランチ宛て）の PR を、docs/workflow/pull-request.md とテンプレートに沿って作成する。「PR 作って」と頼まれたときや、Issue の解決で PR を作るときに使う
---

# /pr

ルールは [docs/workflow/pull-request.md](../../../docs/workflow/pull-request.md) に従う。ここには手順だけを書く。

## 手順

1. docs/workflow/pull-request.md と `.github/PULL_REQUEST_TEMPLATE.md` を読む
2. 宛先（`<base>`）を決める
   - 子の作業ブランチなら親ブランチ、それ以外は `main`（[親と子](../../../docs/workflow/pull-request.md#親と子)）
3. 差分とコミット履歴を確認する
   - `git fetch` のうえ `git log --oneline origin/<base>..HEAD` と `git diff origin/<base>...HEAD`
   - 未 push のコミットがあれば `git push -u origin HEAD`
4. 関連 Issue を特定する
   - ブランチ名・コミット本文・会話から探し、`gh issue view <番号>` で内容を確認する
   - 無ければ PR を作らず、先に `/issue` の手順で Issue を作る
5. テンプレートに沿って本文を作る
   - 「見てほしい所」と「動作確認」の見出しは残し、HTML コメントは消す。「詳細」は、補足が無ければ折りたたみごと消す
   - 差分・コミット・Issue から判断できないこと（見てほしい所・動作確認など）は推測で埋めず、作成前にユーザーに確認する
   - 冒頭と「見てほしい所」だけを読み直し、差分を見ていない人がマージするか判断できるか確かめる
6. `gh pr create --base <base> --title "<件名>" --body-file <本文ファイル>` で作成する
   - 件名の形式は docs/workflow/pull-request.md に従う
7. 関連 Issue に種別ラベル（[対応表](../../../docs/workflow/git-commit-principles.md#種別)）が無ければ `gh issue edit <番号> --add-label <ラベル>` で付ける。子 Issue には付けない
8. 子 PR なら、子 Issue に紐付ける。自動では紐付かないため、次を実行する

   ```sh
   gh api graphql \
     -f issueId="$(gh issue view <子 Issue の番号> --json id --jq .id)" \
     -f pullRequestId="$(gh pr view <PR の番号> --json id --jq .id)" \
     -f query='mutation($issueId: ID!, $pullRequestId: ID!) { addCloseIssueReferences(input: {issueId: $issueId, pullRequestIds: [$pullRequestId]}) { issue { number } } }'
   ```

   - `gh pr view <PR の番号> --json closingIssuesReferences` に子 Issue が出ることを確認する
9. 作成した PR の URL を返す

## 既存 PR を更新するとき

1. `gh pr view <番号>` と `gh pr diff <番号>` で今の本文と差分を確認する
2. 変更のあった所だけ書き直し、それ以外はそのまま残す
3. `gh pr edit <番号> --title "<件名>" --body-file <本文ファイル>` で更新し、URL を返す
