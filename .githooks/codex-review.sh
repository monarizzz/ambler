#!/bin/bash
# 【お試し】pre-push から呼ばれ、push したコミットを Codex にレビューさせる。
# 使い方: codex-review.sh <ブランチ名> <コミット>
# 結果: PR のコメントと、<本体の .git>/codex-review/<ブランチ名>/<日時>-<コミット>.md

set -u
branch=$1
sha=$2

repo=$(git rev-parse --path-format=absolute --git-common-dir)
# フックから引き継ぐ GIT_DIR などが残っていると、下で作る worktree ではなく元の場所を見てしまう
unset $(git rev-parse --local-env-vars)
cd "$repo" || exit 1

out_dir=$repo/codex-review/$branch
result=$out_dir/$(date +%Y%m%d-%H%M%S)-${sha:0:7}.md
log=$out_dir/review.log
pid_file=$out_dir/review.pid
mkdir -p "$out_dir"

notify() {
  osascript -e 'on run argv' -e 'display notification (item 2 of argv) with title (item 1 of argv)' -e 'end run' "$1" "$2" >/dev/null 2>&1
}

fail() {
  echo "$1" >>"$log"
  notify "Codex のレビューに失敗しました" "${branch}（${log}）"
  exit 1
}

# まだ投稿していない結果を、すべて PR にコメントする。PR が無ければ失敗を返す
post_results() {
  local pr file
  pr=$(gh pr list --head "$branch" --state open --json number --jq '.[0].number // empty' 2>>"$log")
  [[ -n $pr ]] || return 1
  for file in "$out_dir"/*.md; do
    [[ -e $file && ! -e $file.posted ]] || continue
    gh pr comment "$pr" --body-file "$file" >/dev/null 2>>"$log" || fail "PR にコメントできませんでした"
    touch "$file.posted"
  done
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

# 一時フォルダーのパスは消して、リポジトリからのパスにする。
# @ の後ろに見えない文字を挟み、コメントで @claude や @codex が起動しないようにする
{
  echo "## 【お試し】手元の Codex のレビュー"
  echo
  echo "- コミット: $sha"
  echo "- 比べた相手: $base"
  echo
  sed -e "s#$(pwd -P)/##g" -e "s#$tmp/src/##g" -e 's/@/@​/g' "$tmp/result"
  echo
  echo "🤖 Codex（手元）"
} >"$result"
notify "Codex のレビューが終わりました" "$branch"

# PR を作る前に push したときのために、10 分だけ PR ができるのを待つ。間に合わなければ次の push で投稿する
for _ in {1..20}; do
  post_results && break
  sleep 30
done
