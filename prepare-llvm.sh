#!/bin/sh
set -eu

repo_root=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
upstream="$repo_root/llvm-project"
source="$repo_root/.work/llvm-project"
prepared_head="$repo_root/.work/prepared-head"
base=$(git -C "$repo_root" rev-parse HEAD:llvm-project)
set -- "$repo_root"/patches/*.patch
patch_hashes=$(git -C "$repo_root" hash-object -- "$@")
inputs=$(printf '%s\n%s\n' "$base" "$patch_hashes" | git -C "$repo_root" hash-object --stdin)

git -C "$repo_root" submodule update --init --checkout \
  --no-recommend-shallow --no-single-branch -- llvm-project

# Upgrade LLVM clones created by the earlier shallow setup.
if [ "$(git -C "$upstream" rev-parse --is-shallow-repository)" = true ]; then
  git -C "$upstream" remote set-branches origin '*'
  git -C "$upstream" fetch --unshallow --tags origin
fi

if git -C "$upstream" symbolic-ref --quiet HEAD >/dev/null; then
  git -C "$upstream" checkout --detach "$base"
fi

if [ -e "$source" ]; then
  if [ -f "$prepared_head" ] &&
     [ "$inputs $(git -C "$source" rev-parse HEAD)" = "$(cat "$prepared_head")" ]; then
    printf '%s\n' "Patched LLVM source is ready at $source."
    exit 0
  fi
  printf '%s\n' "An existing LLVM worktree needs attention at $source." >&2
  printf '%s\n' "Save any work, then remove it with: git -C \"$upstream\" worktree remove \"$source\"" >&2
  exit 1
fi

mkdir -p "$repo_root/.work"
git -C "$upstream" worktree add --detach "$source" "$base"

# Git am preserves the patch author. Set a local identity for the replayed commit.
if ! GIT_COMMITTER_NAME='AME LLVM Patch Replay' \
     GIT_COMMITTER_EMAIL='patch-replay@localhost' \
     git -C "$source" am --keep-non-patch --no-3way --no-gpg-sign \
       --whitespace=error --committer-date-is-author-date "$@"; then
  if [ -d "$(git -C "$source" rev-parse --git-path rebase-apply)" ]; then
    git -C "$source" am --abort
  fi
  git -C "$upstream" worktree remove "$source"
  exit 1
fi

printf '%s %s\n' "$inputs" "$(git -C "$source" rev-parse HEAD)" > "$prepared_head"
printf '%s\n' "Patched LLVM source is ready at $source."
