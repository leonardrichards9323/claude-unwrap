#!/usr/bin/env bash
# Create or update the team's labels on a GitHub repo. Usage: scripts/sync-labels.sh <owner>/<repo>
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
repo="${1:?usage: sync-labels.sh <owner>/<repo>}"
while IFS=$'\t' read -r name color desc; do
  [ -n "$name" ] || continue
  if gh api "repos/$repo/labels/$(printf '%s' "$name" | sed 's/:/%3A/g')" >/dev/null 2>&1; then
    gh api -X PATCH "repos/$repo/labels/$(printf '%s' "$name" | sed 's/:/%3A/g')" -f color="$color" -f description="$desc" >/dev/null && echo "updated $name"
  else
    gh api "repos/$repo/labels" -f name="$name" -f color="$color" -f description="$desc" >/dev/null && echo "created $name"
  fi
done < "$here/team/kit/labels.tsv"
