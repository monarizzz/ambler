#!/bin/bash
# 【お試し】pre-push から呼ばれ、push したコミットを Codex にレビューさせる。
# 使い方: codex-review.sh <ブランチ名> <コミット>
# 結果: PR のレビューと、<本体の .git>/codex-review/<ブランチ名>/<日時>-<コミット>.md

set -u
branch=$1
sha=$2
posted_url=
hooks_dir=$(cd "$(dirname "$0")" && pwd)

repo=$(git rev-parse --path-format=absolute --git-common-dir)
# フックから引き継ぐ GIT_DIR などが残っていると、下で作る worktree ではなく元の場所を見てしまう
unset $(git rev-parse --local-env-vars)
cd "$repo" || exit 1

out_dir=$repo/codex-review/$branch
result=$out_dir/$(date +%Y%m%d-%H%M%S)-${sha:0:7}.md
log=$out_dir/review.log
pid_file=$out_dir/review.pid
mkdir -p "$out_dir"

# 使い方: notify <題> <本文> [クリックで開く URL]
notify() {
  command -v terminal-notifier >/dev/null || return 0
  terminal-notifier -title "$1" -message "$2" -group "codex-review-$branch" ${3:+-open "$3"} >/dev/null 2>>"$log"
}

fail() {
  echo "$1" >>"$log"
  notify "Codex のレビューに失敗しました" "${branch}（${log}）"
  exit 1
}

# 標準入力の内容でレビューを投稿し、URL を出す
post_review() {
  gh api "repos/{owner}/{repo}/pulls/$1/reviews" --input - --jq .html_url 2>>"$log"
}

# 行へのコメントを本文に移す。宛先の変更や force push で、コミットや行が PR に無くなると投稿できないため
# shellcheck disable=SC2016
move_comments_to_body='{
  event,
  body: ([.body] + [.comments[] | "`\(.path):\(.start_line // .line)`\n\n\(.body)"] | join("\n\n"))
}'

# PR の宛先と違うブランチとの差分をレビューしていたら、そのことを書く（PR を作る前の推測が外れたとき）
# shellcheck disable=SC2016
note_other_base='
  .base as $base
  | if $base == $pr_base then . else .body |= sub("(?<commit>\\*\\*コミット:\\*\\* `[0-9a-f]+`)"; "\(.commit)（`\($base)` との差分をレビュー）") end
  | del(.base)
'

# まだ投稿していない結果を、すべて PR のレビューとして投稿する。最後のレビューの URL を posted_url に入れる。PR が無ければ失敗を返す
post_results() {
  local pr pr_base file review url failed=
  read -r pr pr_base < <(gh pr list --head "$branch" --state open --json number,baseRefName --jq '.[0] // empty | "\(.number) \(.baseRefName)"' 2>>"$log")
  [[ -n $pr ]] || return 1
  for file in "$out_dir"/*.json; do
    [[ -e $file && ! -e $file.posted ]] || continue
    review=$(jq --arg pr_base "origin/$pr_base" "$note_other_base" "$file" 2>>"$log")
    if url=$(post_review "$pr" <<<"$review") || url=$(jq "$move_comments_to_body" <<<"$review" | post_review "$pr"); then
      posted_url=$url
      touch "$file.posted"
    else
      # 残りの結果は投稿する。この結果は次の push でもう一度試す
      failed=1
    fi
  done
  [[ -z $failed ]] || fail "PR に投稿できない結果がありました"
}

# pre-push は push が終わる前に動くので、リモートに届くまで待つ。届かなければ（拒否・--dry-run）レビューしない
pushed=
for _ in {1..20}; do
  [[ $(git ls-remote origin "refs/heads/$branch" 2>/dev/null) == "$sha"* ]] && pushed=1 && break
  sleep 3
done
[[ -n $pushed ]] || exit 0

# 同じブランチの前のレビューが動いていれば止める
if old=$(cat "$pid_file" 2>/dev/null) && [[ $(ps -o command= -p "$old") == *codex-review.sh* ]]; then
  kill -TERM -- "-$old" 2>/dev/null
fi
echo $$ >"$pid_file"
: >"$log"

# レビュー中に手元でブランチを切り替えても影響しないように、push したコミットだけの worktree を作る
tmp=$(mktemp -d) || fail "一時フォルダーを作れませんでした"
cleanup() {
  cd "$repo" || return
  git -C "$repo" worktree remove --force "$tmp/src" 2>/dev/null
  rm -rf "$tmp"
  [[ $(cat "$pid_file" 2>/dev/null) == "$$" ]] && rm -f "$pid_file"
}
trap cleanup EXIT
trap 'exit 143' TERM INT
git worktree add --quiet --detach "$tmp/src" "$sha" 2>>"$log" || fail "worktree を作れませんでした"
cp "$hooks_dir/build-review.mjs" "$tmp/" || fail "build-review.mjs をコピーできませんでした"
cd "$tmp/src" || fail "worktree に移れませんでした"

# PR があれば、その宛先と比べる
pr_base=$(gh pr list --head "$branch" --state open --json baseRefName --jq '.[0].baseRefName // empty' 2>>"$log")
if [[ -n $pr_base ]] && git rev-parse --verify --quiet "origin/$pr_base" >/dev/null; then
  base=origin/$pr_base
else
  # PR を作る前は宛先が分からない。子ブランチは親ブランチから切るので、差分のコミットが最も少ないリモートのブランチと比べる
  base=origin/main
  fewest=$(git rev-list --count "$base..$sha" 2>>"$log") || fail "$base と比べられませんでした"
  while read -r ref; do
    case "$ref" in origin | origin/HEAD | origin/main | origin/release | "origin/$branch") continue ;; esac
    count=$(git rev-list --count "$ref..$sha")
    if ((count > 0 && count < fewest)); then
      base=$ref
      fewest=$count
    fi
  done < <(git for-each-ref --format='%(refname:short)' refs/remotes/origin)
fi

# 差分のコミットが無ければ、レビューするものが無い
[[ $(git rev-list --count "$base..$sha") == 0 ]] && exit 0

codex review --base "$base" >"$tmp/result" 2>>"$log" || fail "codex review が失敗しました"

# 一時フォルダーのパスは消して、リポジトリからのパスにする
sed -e "s#$(pwd -P)/##g" -e "s#$tmp/src/##g" "$tmp/result" >"$result"
node "$tmp/build-review.mjs" "$result" "$sha" "$base" >"$tmp/review.json" 2>>"$log" || fail "結果を投稿する形にできませんでした"
mv "$tmp/review.json" "${result%.md}.json"

title="Codex のレビューが終わりました"
if ! post_results; then
  # PR を作る前に push したときのために、10 分だけ PR ができるのを待つ。間に合わなければ次の push で投稿する
  notify "$title" "${branch}（PR ができたら投稿します）"
  for _ in {1..20}; do
    sleep 30
    post_results && break
  done
fi
if [[ -n $posted_url ]]; then
  notify "$title" "$branch" "$posted_url"
fi
