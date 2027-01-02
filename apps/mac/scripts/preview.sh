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

git fetch --quiet origin
if git rev-parse --verify --quiet "refs/remotes/origin/$branch" >/dev/null; then
  commit="origin/$branch"
elif git rev-parse --verify --quiet "refs/heads/$branch" >/dev/null; then
  commit="refs/heads/$branch"
else
  echo "ブランチが見つからない: $branch" >&2
  exit 1
fi

# ほかの worktree で使用中のブランチも開けるように、ブランチではなくコミットを取り出す
if [ -d "$worktree" ]; then
  git -C "$worktree" checkout --quiet --detach "$commit"
else
  git worktree prune
  git worktree add --quiet --detach "$worktree" "$commit"
fi

echo "${commit}（$(git -C "$worktree" log -1 --format='%h %s')）をビルドして起動する"
cd "$worktree/apps/mac"
pnpm run "$script"
