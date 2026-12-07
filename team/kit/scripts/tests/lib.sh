#!/usr/bin/env bash
# Shared helpers for the kit script tests. Sourced by each test-*.sh, never run alone.
# Every test builds throwaway repos under one mktemp folder and removes it at the end.
# Run all of them with scripts/check-kit.sh (Home Repo), or one with: bash test-<name>.sh
set -u
export LC_ALL=C
tests_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
kit_scripts="$(cd "$tests_dir/.." && pwd)"
T=$(mktemp -d) || exit 1
trap 'rm -rf "$T"' EXIT
# A clean Git identity and no user or system config, so a test never depends on the machine.
export HOME="$T/home"; mkdir -p "$HOME"
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL="$T/home/.gitconfig-tests"
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
git config --global core.autocrlf false
git config --global init.defaultBranch main
git config --global advice.detachedHead false
pass=0; failed=0; idx=0
ok()  { pass=$((pass + 1)); }
no()  { failed=$((failed + 1)); echo "  FAIL: $1"; }
# expect_rc <want> <got> <label>
expect_rc() { if [ "$1" = "$2" ]; then ok; else no "$3 (exit $2, wanted $1)"; fi; }
# expect_has <text> <needle> <label>
expect_has() { case "$1" in *"$2"*) ok ;; *) no "$3 (output lacks '$2')" ;; esac; }
expect_lacks() { case "$1" in *"$2"*) no "$3 (output has '$2')" ;; *) ok ;; esac; }
# commit_with <parent...> -- <mode,path,file>...: a commit whose tree is the first parent's
# tree plus the given entries, built with plumbing only. Prints the commit id.
commit_with() {
  local parents=() first="" entry mode path file bl tree
  while [ "$1" != "--" ]; do parents+=(-p "$1"); [ -n "$first" ] || first=$1; shift; done; shift
  idx=$((idx + 1))
  export GIT_INDEX_FILE="$T/index.$idx"
  git read-tree "$first"
  for entry in "$@"; do
    mode=${entry%%,*}; entry=${entry#*,}; path=${entry%%,*}; file=${entry#*,}
    if [ "$file" = DELETE ]; then git update-index --force-remove "$path"; continue; fi
    bl=$(git hash-object -w "$file")
    git update-index --add --cacheinfo "$mode,$bl,$path"
  done
  tree=$(git write-tree); unset GIT_INDEX_FILE
  git commit-tree "$tree" "${parents[@]}" -m "test commit $idx"
}
# rule_file <name> <line>...: writes $T/<name> from the lines and prints its path.
rule_file() { local f="$T/$1"; shift; printf '%s\n' "$@" > "$f"; echo "$f"; }
finish() {
  echo "$(basename "$0"): $pass passed, $failed failed"
  [ "$failed" -eq 0 ]
}
