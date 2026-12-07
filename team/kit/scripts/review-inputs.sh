#!/usr/bin/env bash
# Review inputs for one review pass (ADR 0013). Replaces the helper subagent the graph
# used to start before every review pass.
# Synced from the Home Repo team/kit. Do not edit here.
#
# Usage: review-inputs.sh <owner/repo> <pr-number> <ticket-number> [<acceptance-head-sha>]
#
# Everything comes from GitHub (gh api), never from the local clone: the merge station ran
# the ticket's code in this clone, so a local diff could lie. It reads the pull request's
# head sha, takes the diff for exactly that head, and reads the head again. If the head
# moved in between, it stops, so a review is never stamped with a commit it did not read.
#
# Writes into a fresh mktemp folder: diff.patch, commits.json, ticket.json, files.txt.
# Prints, one per line:
#   folder: <path>
#   head: <40-character sha>
#   design: yes|no      (a changed file matches design-paths from the default branch's
#                        stations.md, or the default list in docs/agents/graph.md)
#   waiver: yes|no      (with the fourth argument: the Tester's red-proof waiver,
#                        <acceptance-folder>/red-proof-waiver-<ticket>.md at that commit,
#                        was written to waiver.md. It is not in the pull request's diff,
#                        so this is how the Code reviewer gets to read it.)
# Exit 0 on success, 2 on any error (nothing printed after the error).
set -u
export LC_ALL=C GH_NO_UPDATE_NOTIFIER=1 GH_PROMPT_DISABLED=1
die() { echo "review-inputs: $1" >&2; exit 2; }
repo=${1:-}; pr=${2:-}; ticket=${3:-}; acc_head=${4:-}
[[ $repo =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] || die "repo must be owner/name"
[[ $pr =~ ^[0-9]+$ ]] || die "pull request must be a number"
[[ $ticket =~ ^[0-9]+$ ]] || die "ticket must be a number"
sha_rx='^[0-9a-f]{40}$'
[ -z "$acc_head" ] || [[ $acc_head =~ $sha_rx ]] || die "the acceptance head must be a full sha"

out=$(mktemp -d) || die "mktemp failed"
head1=$(gh api "repos/$repo/pulls/$pr" --jq .head.sha) || die "could not read the pull request"
base=$(gh api "repos/$repo/pulls/$pr" --jq .base.sha) || die "could not read the base"
[[ $head1 =~ $sha_rx ]] && [[ $base =~ $sha_rx ]] || die "head or base is not a full sha"
gh api "repos/$repo/compare/$base...$head1" -H 'Accept: application/vnd.github.diff' > "$out/diff.patch" || die "could not read the diff"
gh api --paginate "repos/$repo/pulls/$pr/commits" > "$out/commits.json" || die "could not read the commits"
gh api "repos/$repo/issues/$ticket" --jq '{title: .title, body: .body}' > "$out/ticket.json" || die "could not read the ticket"
gh api --paginate "repos/$repo/pulls/$pr/files" --jq '.[].filename' > "$out/files.txt" || die "could not read the changed files"
head2=$(gh api "repos/$repo/pulls/$pr" --jq .head.sha) || die "could not read the head again"
[ "$head1" = "$head2" ] || die "the head moved from $head1 to $head2 during the read; run the pass again"

default=$(gh api "repos/$repo" --jq .default_branch) || die "could not read the default branch"
pat=$(gh api "repos/$repo/contents/stations.md?ref=$default" -H 'Accept: application/vnd.github.raw' 2>/dev/null \
      | tr -d '\r' | sed -n 's/^design-paths:[ ]*//p' | paste -sd'|' -)
[ -n "$pat" ] || pat='(^|/)(web|frontend|ui|templates|static)/|\.(css|scss|tsx|jsx|vue|svelte|html)$'
if grep -qiE -- "$pat" "$out/files.txt"; then design=yes; else design=no; fi

waiver=no
if [ -n "$acc_head" ]; then
  # Same trimming as the merge station's read_key. A folder line that is missing or not a
  # plain path, or a fetch that fails for any reason but "no such file", stops the pass:
  # a waiver the station honoured must never go unread.
  acc_dir=$(gh api "repos/$repo/contents/stations.md?ref=$default" -H 'Accept: application/vnd.github.raw' 2>/dev/null \
        | grep -E '^acceptance-folder:' | head -n 1 | sed -E 's/^acceptance-folder:[[:space:]]*//; s/[[:space:]\r]+$//; s/^`(.*)`$/\1/; s|/$||')
  [[ $acc_dir =~ ^[A-Za-z0-9_./-]+$ ]] && [[ $acc_dir != *..* ]] && [[ $acc_dir != /* ]] || die "acceptance-folder in the default branch's stations.md is missing or not a plain relative path"
  err=$(gh api "repos/$repo/contents/$acc_dir/red-proof-waiver-$ticket.md?ref=$acc_head" -H 'Accept: application/vnd.github.raw' 2>&1 > "$out/waiver.raw") && got=1 || got=0
  if [ "$got" = 1 ]; then
    head -c 2000 "$out/waiver.raw" > "$out/waiver.md"; waiver=yes
  else
    case "$err" in *404*|*"Not Found"*) ;; *) rm -f "$out/waiver.raw"; die "could not check for a red-proof waiver" ;; esac
  fi
  rm -f "$out/waiver.raw"
fi

echo "folder: $out"
echo "head: $head1"
echo "design: $design"
echo "waiver: $waiver"
