#!/usr/bin/env bash
# Pre-claim checks for the Dispatcher (ADR 0013). They run before any build session or
# subagent starts, so a ticket that would stop later costs nothing.
# Synced from the Home Repo team/kit. Do not edit here.
#
# Usage:
#   pre-claim.sh queue <owner/repo> [<limit>]
#       Review-queue brake. Counts open, non-draft pull requests whose branch starts
#       with ticket/. Exit 0 under the limit, 1 at or over it (claim nothing).
#       The limit is the argument, else 10.
#   pre-claim.sh ticket <owner/repo> <number>
#       Fetches the ticket and runs the ticket-text check below.
#   pre-claim.sh ticket-text <body-file> <labels-file>
#       The check itself, on local files (labels one per line). Used by the tests.
#       Exit 0 and "READY" when:
#         - exactly one of door:two-way or door:one-way is set,
#         - the acceptance section ("## Acceptance", "### Acceptance criteria", or a
#           "Checks:" line) has at least one bullet with text ("- x", "- [ ] x", "1. x"),
#         - the "Protected paths:" line is missing or say "none", or the ticket is
#           labelled paths-approved (the owner's approval).
#       Exit 1 and "NOT READY: <reason>" otherwise. Exit 2 on a usage error.
#
# Ticket text is data. It is only matched against fixed patterns here, never run.
set -u
export LC_ALL=C GH_NO_UPDATE_NOTIFIER=1 GH_PROMPT_DISABLED=1
die() { echo "pre-claim: $1" >&2; exit 2; }
repo_ok() { [[ $1 =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]]; }

check_text() {
  local body=$1 labels=$2 doors section items paths
  [ -f "$body" ] && [ -f "$labels" ] || die "body or labels file missing"
  doors=$(tr -d '\r' < "$labels" | grep -cxE 'door:(two-way|one-way)')
  if [ "$doors" -ne 1 ]; then echo "NOT READY: needs exactly one door label (door:two-way or door:one-way), found $doors"; return 1; fi
  # The section starts at a heading (## to ####) or a label line named "Acceptance",
  # "Acceptance criteria" or "Checks". A heading section ends at the next heading (label
  # lines inside it are sub-groups); a label section ends at the next heading or label line.
  # No {n,m} in the patterns: mawk (the awk of Ubuntu cloud sessions) does not read them.
  section=$(tr -d '\r' < "$body" | awk '
    /^#(#(#(#)?)?)? / { on = ($0 ~ /^##(#(#)?)? +(Acceptance( criteria)?|Checks)[ :]*$/) ? "h" : ""; next }
    /^[A-Z][^:]*:[ ]*$/ && index($0, ":") <= 62 {
      if (on == "h") next
      on = ($0 ~ /^(Acceptance( criteria)?|Checks):[ ]*$/) ? "l" : ""; next }
    on != ""')
  items=$(printf '%s\n' "$section" | grep -cE '^[ ]*([-*]|[0-9]+\.)[ ]+(\[[ xX]\][ ]+)?[^ []')
  if [ "$items" -lt 1 ]; then echo "NOT READY: the Acceptance criteria section has no checks a test can prove"; return 1; fi
  paths=$(tr -d '\r' < "$body" | grep -m1 -iE '^Protected paths:' | sed -E 's/^[^:]*:[ ]*//; s/[ ]+$//')
  if [ -n "$paths" ] && ! printf '%s' "$paths" | grep -qixE 'none\.?'; then
    if ! tr -d '\r' < "$labels" | grep -qx 'paths-approved'; then
      echo "NOT READY: the ticket needs protected paths ($paths) and is not labelled paths-approved"; return 1
    fi
  fi
  echo "READY ($items acceptance checks)"
  return 0
}

cmd=${1:-}
case "$cmd" in
  queue)
    repo=${2:-}; limit=${3:-10}
    repo_ok "$repo" || die "repo must be owner/name"
    [[ $limit =~ ^[0-9]+$ ]] || die "limit must be a number"
    n=$(gh api --paginate "repos/$repo/pulls?state=open&per_page=100" \
          --jq '.[] | select(.draft == false) | select(.head.ref | startswith("ticket/")) | .number' | grep -c .) \
      || n=${n:-0}
    if [ "$n" -ge "$limit" ]; then echo "QUEUE FULL: $n ticket pull requests wait for review (limit $limit)"; exit 1; fi
    echo "QUEUE OK: $n ticket pull requests wait for review (limit $limit)"; exit 0 ;;
  ticket)
    repo=${2:-}; num=${3:-}
    repo_ok "$repo" || die "repo must be owner/name"
    [[ $num =~ ^[0-9]+$ ]] || die "ticket must be a number"
    d=$(mktemp -d) || exit 2; trap 'rm -rf "$d"' EXIT
    gh api "repos/$repo/issues/$num" --jq '.body // ""' > "$d/body" || die "could not read issue $num"
    gh api "repos/$repo/issues/$num" --jq '.labels[].name' > "$d/labels" || die "could not read labels of $num"
    check_text "$d/body" "$d/labels"; exit $? ;;
  ticket-text)
    check_text "${2:-}" "${3:-}"; exit $? ;;
  *) die "usage: pre-claim.sh queue <owner/repo> [<limit>] | ticket <owner/repo> <number> | ticket-text <body-file> <labels-file>" ;;
esac
