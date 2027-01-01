#!/bin/bash
# 【お試し】pre-push から呼ばれ、push したコミットを Codex にレビューさせる。
# 使い方: codex-review.sh <ブランチ名> <コミット>
# 結果: <本体の .git>/codex-review/<ブランチ名>.md

set -u
branch=$1
sha=$2

repo=$(git rev-parse --path-format=absolute --git-common-dir)
# フックから引き継ぐ GIT_DIR などが残っていると、下で作る worktree ではなく元の場所を見てしまう
unset $(git rev-parse --local-env-vars)
cd "$repo" || exit 1

out_dir=$repo/codex-review
result=$out_dir/$branch.md
log=$out_dir/$branch.log
pid_file=$out_dir/$branch.pid
mkdir -p "$(dirname "$result")"

notify() {
  osascript -e 'on run argv' -e 'display notification (item 2 of argv) with title (item 1 of argv)' -e 'end run' "$1" "$2" >/dev/null 2>&1
}

fail() {
  echo "$1" >>"$log"
  notify "Codex のレビューに失敗しました" "${branch}（${log}）"
  exit 1
}

# 同じブランチの前のレビューが動いていれば止める
if old=$(cat "$pid_file" 2>/dev/null) && [[ $(ps -o command= -p "$old") == *codex-review.sh* ]]; then
  kill -TERM -- "-$old" 2>/dev/null
fi
echo $$ >"$pid_file"
: >"$log"
# 前回の結果を、今回の結果と取り違えないように消す
rm -f "$result"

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

if codex review --base "$base" >"$tmp/result" 2>>"$log"; then
  {
    echo "# $branch のレビュー"
    echo
    echo "- コミット: $sha"
    echo "- 比べた相手: $base"
    echo
    cat "$tmp/result"
  } >"$result"
  notify "Codex のレビューが終わりました" "$branch"
else
  fail "codex review が失敗しました"
fi
