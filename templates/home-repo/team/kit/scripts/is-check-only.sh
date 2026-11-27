#!/usr/bin/env bash
# Is this pull request rules-only? The Merger's test for the write-back rule (ADR 0011):
# only new declarative rule files may merge without the owner. Code never does.
# Synced from the Home Repo team/kit. Do not edit here.
#
# Usage: is-check-only.sh <base-sha> <head-sha>
#   <base-sha>: the current tip of the default branch. <head-sha>: the pull request's
#   head.sha. Both full hex object ids, both already fetched into this clone.
# Run it from the Merger's own clone (any checkout of the default branch). It never
# checks out the head and never runs a file from the head. Its only Git write is the
# tree object "git merge-tree" stores for the merge result (needs Git 2.38 or newer).
# Run the BASE copy, never the head's copy:
#   bash -c "$(git -c core.fsmonitor= -c core.hooksPath=/dev/null cat-file blob <base-sha>:scripts/is-check-only.sh)" is-check-only.sh <base-sha> <head-sha>
# (in the Home Repo the path is team/kit/scripts/is-check-only.sh).
#
# Exit 0: rules-only, may merge automatically once CI on the pull request is green.
# Exit 1: anything else (the owner merges).
#
# THREAT MODEL
# The head is untrusted: an agent wrote it from signals that hold outside text, so it
# may try to loosen a check, change what agents read, or run code with the Merger's
# token. Three adversarial reviews (2026-11-26) shaped this script. The first two beat
# every version that let a new executable check merge or run on the Merger's machine.
# The third built a head on the two unrelated parents of a merge commit already on the
# default branch: "git merge-base" printed one of the two merge bases, the diff from it
# showed one new rule, and the real merge silently undid the other parent's work. So:
#   - Nothing from the head runs here. The script reads commits with plumbing
#     (merge-base, rev-list, diff-tree, ls-tree, cat-file, merge-tree) on this clone, with
#     core.fsmonitor and core.hooksPath switched off and replace refs ignored on every
#     Git call. No working tree is read.
#   - History shape: base and head have exactly one merge base, that merge base IS the
#     base (the head sits on the current tip of the default branch, so CI ran on exactly
#     the code it merges into), and no commit between base and head is a merge commit.
#   - The diff from base to head may only ADD (status A, no renames) regular files
#     (mode 100644) at standards/rules.d/<name>.rule, at most 3. No other file at all: no
#     script, no CHECKS.md line, no lesson file, no symlink, no mode change, no edit or
#     deletion of an existing rule. An existing check can therefore not be loosened, and
#     nothing executable can arrive.
#   - The merge result itself is checked: "git merge-tree base head" must merge cleanly,
#     and the diff from base to that merged tree must be byte for byte the diff above.
#   - Each new blob passes the rule format check of the BASE copy of
#     scripts/run-rules.sh (--validate-stdin, blob on stdin): printable ASCII, at most
#     10 lines, known keys only, a capped regex. Its id is new across base and head.
#   - Whether the new rule passes on today's code is proven by CI on the pull request,
#     which runs the runner as data (grep -E). The Merger requires green CI.
# Residual risk, accepted: a rule's message is free text other agents read. It is
# printable ASCII, at most 160 characters, and the owner sees it in the merged history.
# A rule can only add a way for CI to fail (a nuisance, reverted by the owner).
set -u
umask 077
export LC_ALL=C
export GIT_NO_REPLACE_OBJECTS=1

g() { git -c core.fsmonitor= -c core.hooksPath=/dev/null -c core.quotePath=false --no-pager "$@"; }
stop() { echo "$1"; echo "Not rules-only: the owner merges."; exit 1; }

[ $# -eq 2 ] || stop "Usage: is-check-only.sh <base-sha> <head-sha>"
sha_rx='^([0-9a-f]{40}|[0-9a-f]{64})$'
[[ $1 =~ $sha_rx ]] && [[ $2 =~ $sha_rx ]] || stop "Both arguments must be full commit ids (exact SHAs, not branch names)."
base=$1; head=$2
[ "$(g cat-file -t "$base" 2>/dev/null)" = commit ] || stop "Base $base is not a commit in this clone (fetch it first)."
[ "$(g cat-file -t "$head" 2>/dev/null)" = commit ] || stop "Head $head is not a commit in this clone (fetch it first)."

# History shape. One merge base, and it is the base tip; no merge commits in between.
bases=$(g merge-base --all "$base" "$head" 2>/dev/null) || stop "Base and head share no history."
[ "$(printf '%s\n' "$bases" | grep -c .)" -eq 1 ] || stop "Base and head have more than one merge base: a diff from one of them does not show what the merge would change."
mb=$bases
[ "$mb" = "$base" ] || stop "The head is not on the current base tip (merge base $mb): its CI ran on older code. Cut the branch again from the default branch."
merges=$(g rev-list --merges "$base..$head" 2>/dev/null) || stop "git rev-list failed."
[ -z "$merges" ] || stop "The pull request contains a merge commit ($(printf '%s' "$merges" | head -n 1)): only plain commits on top of the default branch are allowed."

# The validator is the base copy of the runner, held in memory. Never the head's copy.
runner_path=scripts/run-rules.sh
[ "$(g cat-file -t "$base:$runner_path" 2>/dev/null)" = blob ] || stop "The base has no $runner_path."
runner=$(g cat-file blob "$base:$runner_path") || stop "Cannot read $runner_path from the base."

path_rx='^standards/rules\.d/[a-z0-9][a-z0-9-]{1,60}\.rule$'
tmp=$(mktemp -d) || stop "mktemp failed."
trap 'rm -rf "$tmp"' EXIT
g diff-tree -r -z --raw --no-renames --no-ext-diff --no-textconv "$base" "$head" > "$tmp/diff" || stop "git diff-tree failed."
g ls-tree -r -z --name-only "$base" -- standards/rules.d/ > "$tmp/base-rules" || stop "git ls-tree failed."

# What the merge would really produce, compared with what the diff claims.
merged=$(g merge-tree --write-tree "$base" "$head" 2>/dev/null) || stop "The merge of head into base is not clean (or this Git is older than 2.38 and has no 'merge-tree --write-tree')."
merged=$(printf '%s\n' "$merged" | head -n 1)
[[ $merged =~ $sha_rx ]] && [ "$(g cat-file -t "$merged" 2>/dev/null)" = tree ] || stop "git merge-tree did not return a tree."
g diff-tree -r -z --raw --no-renames --no-ext-diff --no-textconv "$base" "$merged" > "$tmp/merged-diff" || stop "git diff-tree failed on the merge result."
cmp -s "$tmp/diff" "$tmp/merged-diff" || stop "The merge result changes other files than the pull request's diff shows."

# show PATH: a path as it may be printed. The Merger, a model, reads this output, and a
# path in the head is outside text: a newline in it could add a line that reads like a
# result. Anything but a plain path is described, never printed (fourth round, 2026-11-26).
show() { if [[ $1 =~ ^[A-Za-z0-9._/@+-]{1,200}$ ]]; then printf '%s' "$1"; else printf '(a path with unusual characters, %d bytes)' "${#1}"; fi; }
count=0
new_ids=" "
fail=0
bad() { echo "$1"; fail=1; }

while IFS= read -r -d '' meta && IFS= read -r -d '' path; do
  count=$((count + 1))
  read -r srcmode dstmode _src dst status <<<"${meta#:}"
  [ "$status" = A ] || { bad "Not an added file (status $status): $(show "$path")"; continue; }
  [ "$srcmode" = 000000 ] && [ "$dstmode" = 100644 ] || { bad "Not a regular non-executable file (mode $dstmode): $(show "$path")"; continue; }
  [[ $path =~ $path_rx ]] || { bad "Not a rule file (only standards/rules.d/<lowercase-name>.rule): $(show "$path")"; continue; }
  [ "$(g cat-file -t "$dst" 2>/dev/null)" = blob ] || { bad "Not a blob: $(show "$path")"; continue; }
  size=$(g cat-file -s "$dst") || { bad "Cannot size $(show "$path")"; continue; }
  [ "$size" -le 2048 ] || { bad "Rule over 2048 bytes: $(show "$path")"; continue; }
  # The base runner validates the blob from stdin; on success it prints only the id.
  if ! out=$(g cat-file blob "$dst" | bash -c "$runner" run-rules.sh --validate-stdin "$path" 2>&1); then
    bad "Rule format check failed: ${out//$'\n'/; }"; continue
  fi
  id=$out
  [[ $id =~ ^[a-z0-9][a-z0-9-]{1,60}$ ]] || { bad "Rule format check returned no id: $(show "$path")"; continue; }
  case "$new_ids" in *" $id "*) bad "Duplicate id '$id' in this pull request: $(show "$path")"; continue ;; esac
  new_ids="$new_ids$id "
done < "$tmp/diff"

[ $count -gt 0 ] || stop "Empty diff: nothing to merge."
[ $count -le 3 ] || bad "More than 3 rules in one pull request ($count files)."
[ $fail -eq 0 ] || stop "Structural check failed."

# Ids must be new across the base's rules too.
while IFS= read -r -d '' p; do
  oid=$(g rev-parse --verify --quiet "$base:$p") || continue
  old=$(g cat-file blob "$oid" | sed -n 's/^id: //p' | head -n 1)
  [ -n "$old" ] || continue
  case "$new_ids" in *" $old "*) bad "Duplicate id '$old': already used by $p on the base" ;; esac
done < "$tmp/base-rules"
[ $fail -eq 0 ] || stop "Structural check failed."

echo "Rules-only: $count new rule file(s), ids:$new_ids"
echo "May merge automatically once every CI check on $head is green."
exit 0
