#!/usr/bin/env bash
# List, then delete, leftover branches on GitHub: a branch goes only when a pull request
# from it was MERGED and no pull request from it is still open. Everything else is kept
# and listed for a person to decide. Cloud sessions cannot delete branches (their GitHub
# proxy refuses it), so the owner runs this on their PC, where `gh` is logged in as them.
# Usage: scripts/clean-branches.sh <owner/repo> [--delete]   (without --delete: dry run)
set -euo pipefail
repo="${1:?usage: clean-branches.sh <owner/repo> [--delete]}"
mode="${2:-}"
owner="${repo%%/*}"
keep_always=" main master pilot/react redesign/pilot-state "
default=$(gh api "repos/$repo" --jq .default_branch)
gone=0; kept=()
while read -r b; do
  [ -n "$b" ] || continue
  case "$keep_always $default " in *" $b "*) continue;; esac
  open=$(gh api -X GET "repos/$repo/pulls" -f state=open -f head="$owner:$b" --jq length)
  merged=$(gh api -X GET "repos/$repo/pulls" -f state=closed -f head="$owner:$b" --jq '[.[] | select(.merged_at != null)] | length')
  if [ "$open" = 0 ] && [ "$merged" != 0 ]; then
    if [ "$mode" = "--delete" ]; then
      gh api -X DELETE "repos/$repo/git/refs/heads/$b" >/dev/null && echo "deleted  $b" && gone=$((gone+1))
    else
      echo "would delete  $b"; gone=$((gone+1))
    fi
  else
    kept+=("$b (open PRs: $open, merged PRs: $merged)")
  fi
done < <(gh api "repos/$repo/branches?per_page=100" --paginate --jq '.[].name')
echo; echo "$gone branch(es) $([ "$mode" = "--delete" ] && echo deleted || echo 'would be deleted; run again with --delete')"
if [ ${#kept[@]} -gt 0 ]; then echo "Kept, for a person to decide:"; printf '  %s\n' "${kept[@]}"; fi
