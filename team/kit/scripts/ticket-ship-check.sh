#!/usr/bin/env bash
# May the Merger ship this ticket/ pull request without the owner, as far as its files go?
# The Ship station's structural check (ADR 0011, third adversarial review 2026-11-26).
# Synced from the Home Repo team/kit. Do not edit here.
#
# Usage: ticket-ship-check.sh <base-sha> <head-sha>
#   <base-sha>: the current tip of the default branch. <head-sha>: the pull request's
#   head.sha. Both full hex object ids, both already fetched into this clone.
# Run it from the Merger's own clone. It never checks out the head and never runs a file
# from the head. Its only Git write is the tree object "git merge-tree" stores (Git 2.38+).
# Run the BASE copy, never the head's copy:
#   bash -c "$(git -c core.fsmonitor= -c core.hooksPath=/dev/null cat-file blob <base-sha>:scripts/ticket-ship-check.sh)" ticket-ship-check.sh <base-sha> <head-sha>
# (in the Home Repo the path is team/kit/scripts/ticket-ship-check.sh).
#
# Exit 0: the pull request's files are clear AND the base copy of stations.md says
#         "auto-merge-tickets: on". The other Ship rules still apply (green CI, both reviews
#         on this head, a two-way door, no conflict): routines/merger.md.
# Exit 4: the files are clear, but automatic merging of ticket pull requests is off: the
#         base copy of stations.md has no "auto-merge-tickets: on" line (missing, "off",
#         any other value, or more than one such line all mean off). This is the default.
#         The Merger posts this output and hands the pull request to the owner. It never merges.
# Exit 1: anything else. The Merger hands the pull request to the owner with this output.
#
# WHY THE SWITCH IS OFF BY DEFAULT (fourth round, verification, 2026-11-26)
# This script is sound about files. It cannot make ticket merging sound, because the
# reviews it relies on are not: the Merge station runs the ticket's code in the same
# session and as the same user as the review-input step, the reviewers and the hand-off,
# and a process that code leaves behind was shown to replace the diff the reviewers read
# and the standards they read it against. Review comments are written by one shared
# account, so any agent can write one. Until the Merge station runs in a separate sandbox
# or session with no write access outside its worktree, and review comments come from a
# separate account, a human merges ticket pull requests. Turning the switch on is
# The owner's decision (ADR 0011, docs/agents/TEAM.md).
#
# WHY A SCRIPT
# Before this, the Merger (a model) read the diff and judged whether it touched test, lint
# or gate configuration or anything agents read. The Merge station's "needs-human" result
# was never checked again at Ship, and a pull request's text could argue with the model.
# This script decides instead, the same way every time:
#   - History shape: base and head have exactly one merge base, and no commit between
#     base and head is a merge commit. (A head built on the two parents of an old merge
#     hides a revert from every one-merge-base diff, the pull request page included.)
#   - "git merge-tree base head" must merge cleanly, and the files the merge result
#     changes against base must be the same files the pull request's own diff changes.
#   - None of those files is a protected path: the default set below (test, lint and gate
#     configuration for Python and JavaScript, dependency and lock files, Git attributes,
#     editor and container configuration, and everything agents read, with .claude/ at any
#     depth) plus the protected-paths lines of the BASE copy of stations.md. Names are
#     compared without regard to case.
#   - No symlink and no submodule link is added, changed or removed.
# merge-station.sh applies the same path list earlier, in the graph run. This script is
# the one the merge decision rests on, because it runs where nothing from the pull
# request has run. scripts/check-kit.sh (Home Repo) checks that the list and the lines
# that match a path against it are the same in both scripts.
# What it cannot see: whether the product code itself is honest. That is the reviewers'
# job, and CI's.
set -u
umask 077
export LC_ALL=C
export GIT_NO_REPLACE_OBJECTS=1

default_protected="conftest.py pytest.ini .pytest.ini pytest.toml .pytest.toml tox.ini setup.cfg setup.py sitecustomize.py usercustomize.py noxfile.py pyproject.toml ruff.toml .ruff.toml requirements*.txt Pipfile Pipfile.lock poetry.lock uv.lock .flake8 mypy.ini .mypy.ini .coveragerc .pylintrc pylintrc .bandit bandit.yaml bandit.yml .gitleaks.toml .gitleaksignore Makefile GNUmakefile .pre-commit-config.yaml package.json package-lock.json npm-shrinkwrap.json yarn.lock pnpm-lock.yaml bun.lock bun.lockb .npmrc .yarnrc .yarnrc.yml jest.config.* vitest.config.* vitest.workspace.* vite.config.* playwright.config.* babel.config.* .babelrc eslint.config.* .eslintrc .eslintrc.* .eslintignore tsconfig.json tsconfig.*.json jsconfig.json .prettierrc .prettierrc.* prettier.config.* .prettierignore .gitattributes .gitmodules .mcp.json .envrc AGENTS.md CLAUDE.md CLAUDE.local.md CODING_STANDARDS.md GLOSSARY.md stations.md .github/ scripts/ standards/ **/.claude/ .devcontainer/ .vscode/ routines/ docs/agents/ skills/ team/ lessons/ corrections/ vitest.setup.* setupTests.* .mocharc* karma.conf.* .nycrc .nycrc.* Justfile justfile Taskfile.yml Taskfile.yaml Dockerfile Dockerfile.* .dockerignore docker-compose*.yml compose.yaml compose.yml render.yaml"

g() { git -c core.fsmonitor= -c core.hooksPath=/dev/null -c core.quotePath=false --no-pager "$@"; }
stop() { echo "$1"; echo "Not clear: the owner merges."; exit 1; }

[ $# -eq 2 ] || stop "Usage: ticket-ship-check.sh <base-sha> <head-sha>"
sha_rx='^([0-9a-f]{40}|[0-9a-f]{64})$'
[[ $1 =~ $sha_rx ]] && [[ $2 =~ $sha_rx ]] || stop "Both arguments must be full commit ids (exact SHAs, not branch names)."
base=$1; head=$2
[ "$(g cat-file -t "$base" 2>/dev/null)" = commit ] || stop "Base $base is not a commit in this clone (fetch it first)."
[ "$(g cat-file -t "$head" 2>/dev/null)" = commit ] || stop "Head $head is not a commit in this clone (fetch it first)."

bases=$(g merge-base --all "$base" "$head" 2>/dev/null) || stop "Base and head share no history."
[ "$(printf '%s\n' "$bases" | grep -c .)" -eq 1 ] || stop "Base and head have more than one merge base: a diff from one of them does not show what the merge would change."
mb=$bases
merges=$(g rev-list --merges "$base..$head" 2>/dev/null) || stop "git rev-list failed."
[ -z "$merges" ] || stop "The pull request contains a merge commit ($(printf '%s' "$merges" | head -n 1)): bring a ticket branch up to date by cutting it again or rebasing, never by merging."

# BEGIN protected-match (the same lines in merge-station.sh and ticket-ship-check.sh; scripts/check-kit.sh compares them)
# is_protected PATH: exit status 0 if PATH matches an entry of the prot array. An entry
# ending in "/" is a folder from the repo root; with "**/" in front it is that folder at
# any depth. An entry with no "/" is a file name anywhere and may hold "*"; "**/" in front
# of one means the same. Any other entry is one exact path. Names are compared without
# regard to case.
is_protected() {
  local lp=${1,,} e le
  for e in "${prot[@]}"; do
    le=${e,,}
    [[ $le == '**/'* && $le != */ ]] && le=${le#'**/'}
    case "$le" in
      '**/'*/) le=${le#'**/'}; [[ $lp == "$le"* || $lp == *"/$le"* ]] || continue ;;
      */) [[ $lp == "$le"* ]] || continue ;;
      */*) [ "$lp" = "$le" ] || continue ;;
      *) [[ ${lp##*/} == $le ]] || continue ;;
    esac
    return 0
  done
  return 1
}
# entry_ok ENTRY: a plain relative path; "*" only in a file-name entry, "**/" only in front of a folder entry or a file name.
entry_ok() {
  local e=$1
  [[ $e =~ ^(\*\*/)?[A-Za-z0-9._/*-]+$ ]] && [[ $e != *..* ]] && [[ $e != /* ]] || return 1
  if [[ $e == '**/'* ]]; then e=${e#'**/'}; [[ $e == */ || $e != */* ]] || return 1; fi
  case "$e" in */*) [[ $e != *'*'* ]] || return 1 ;; esac
  return 0
}
# show PATH: a path as it may be printed. A model reads this output, and a path on a
# ticket branch is outside text, so anything but a plain path is described, never printed.
show() { if [[ $1 =~ ^[A-Za-z0-9._/@+-]{1,200}$ ]]; then printf '%s' "$1"; else printf '(a path with unusual characters, %d bytes)' "${#1}"; fi; }
# END protected-match

# Extra protected paths and the auto-merge switch, both from the base copy of stations.md
# (a code repo has one; the Home Repo has none). Never from the head, never from a working tree.
extra=""
auto=off
if [ "$(g cat-file -t "$base:stations.md" 2>/dev/null)" = blob ]; then
  extra=$(g cat-file blob "$base:stations.md" | grep -E '^protected-paths:' | sed -E 's/^protected-paths:[[:space:]]*//; s/[[:space:]\r]+$//; s/^`(.*)`$/\1/' | tr '\n' ' ') || true
  switch=$(g cat-file blob "$base:stations.md" | grep -E '^auto-merge-tickets:' | sed -E 's/^auto-merge-tickets:[[:space:]]*//; s/[[:space:]\r]+$//; s/^`(.*)`$/\1/') || true
  # Exactly one line, exactly "on". Two lines give two values here, which is not "on".
  [ "$switch" = on ] && auto=on
fi
prot=()
read -r -a prot <<<"$default_protected $extra"
for e in "${prot[@]}"; do
  entry_ok "$e" || stop "stations.md on the base has a protected-paths entry that is not a plain relative path."
done

tmp=$(mktemp -d) || stop "mktemp failed."
trap 'rm -rf "$tmp"' EXIT
g diff-tree -r -z --raw --no-renames --no-ext-diff --no-textconv "$mb" "$head" > "$tmp/diff" || stop "git diff-tree failed."
merged=$(g merge-tree --write-tree "$base" "$head" 2>/dev/null) || stop "The merge of head into base is not clean (or this Git is older than 2.38 and has no 'merge-tree --write-tree')."
merged=$(printf '%s\n' "$merged" | head -n 1)
[[ $merged =~ $sha_rx ]] && [ "$(g cat-file -t "$merged" 2>/dev/null)" = tree ] || stop "git merge-tree did not return a tree."
g diff-tree -r -z --raw --no-renames --no-ext-diff --no-textconv "$base" "$merged" > "$tmp/merged-diff" || stop "git diff-tree failed on the merge result."

# names FILE: the paths of a raw -z diff, one per NUL, sorted.
names() { local meta path; while IFS= read -r -d '' meta && IFS= read -r -d '' path; do printf '%s\0' "$path"; done < "$1" | sort -z; }
names "$tmp/diff" > "$tmp/names"; names "$tmp/merged-diff" > "$tmp/merged-names"
cmp -s "$tmp/names" "$tmp/merged-names" || stop "The merge result changes other files than the pull request's diff shows."

count=0
fail=0
bad() { echo "$1"; fail=1; }
while IFS= read -r -d '' meta && IFS= read -r -d '' path; do
  count=$((count + 1))
  read -r srcmode dstmode _src _dst _status <<<"${meta#:}"
  case "$srcmode$dstmode" in *120000*) bad "Symlink: $(show "$path")"; continue ;; *160000*) bad "Submodule link: $(show "$path")"; continue ;; esac
  if is_protected "$path"; then bad "Protected path: $(show "$path")"; fi
done < "$tmp/merged-diff"

[ $count -gt 0 ] || stop "Empty diff: nothing to merge."
[ $fail -eq 0 ] || stop "The pull request changes a protected path (test, lint or gate configuration, or something agents read)."

echo "Ticket diff clear: $count file(s), no protected path, no merge commit, clean merge into $base."
if [ "$auto" != on ]; then
  echo "auto-merge-tickets: off (stations.md on the base; a missing line means off)."
  echo "Not merged automatically: the owner merges this pull request."
  exit 4
fi
echo "auto-merge-tickets: on (stations.md on the base)."
echo "The other Ship rules still apply: green CI on $head, both reviews carrying 'head: $head', a two-way door."
exit 0
