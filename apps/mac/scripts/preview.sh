#!/bin/bash
# 指定したブランチの Mac アプリを、確認専用の worktree でビルドして起動する
set -euo pipefail

branch=""
script="dev"
for argument in "$@"; do
  case "$argument" in
    --stg) script="dev:stg" ;;
    -*) echo "使えないオプション: $argument" >&2; exit 1 ;;
    *) branch="$argument" ;;
  esac
done
if [ -z "$branch" ]; then
  echo "使い方: pnpm preview:mac <ブランチ名> [--stg]" >&2
  exit 1
fi

# どの worktree から実行しても、本体の .claude/worktrees に置く
root="$(dirname "$(git rev-parse --path-format=absolute --git-common-dir)")"
worktree="$root/.claude/worktrees/mac-preview"

# 手元に残った古い情報を開かないように、毎回 GitHub から直接取ってくる
if ! git fetch --quiet origin "refs/heads/$branch"; then
  echo "GitHub から取ってこられない（ブランチ名を確かめる）: $branch" >&2
  exit 1
fi
commit="$(git rev-parse FETCH_HEAD)"

# ほかの worktree で使用中のブランチも開けるように、ブランチではなくコミットを取り出す
# .git が無いフォルダーで git を動かすと、本体のブランチを切り替えてしまう
if [ -e "$worktree/.git" ]; then
  git -C "$worktree" checkout --quiet --detach "$commit"
else
  git worktree prune
  git worktree add --quiet --detach "$worktree" "$commit"
fi

echo "${branch}（$(git -C "$worktree" log -1 --format='%h %s')）をビルドして起動する"
cd "$worktree/apps/mac"
pnpm run "$script"
