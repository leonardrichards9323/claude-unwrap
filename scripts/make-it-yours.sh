#!/usr/bin/env bash
# Write the person's own Home Repo name where the setup needs it, and keep claude-unwrap as "upstream".
# Usage: bash scripts/make-it-yours.sh <owner>/<name>
# Safe to run twice. It changes files in this clone only; it never pushes.
set -euo pipefail
slug="${1:-}"
case "$slug" in
  */*/*|"") echo "usage: bash scripts/make-it-yours.sh <owner>/<name>" >&2; exit 2 ;;
esac
if ! printf '%s' "$slug" | grep -Eq '^[A-Za-z0-9][A-Za-z0-9-]{0,38}/[A-Za-z0-9._-]{1,100}$'; then
  echo "not a GitHub repo name: $slug" >&2; exit 2
fi
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
n=0
while IFS= read -r f; do
  [ "$f" = "scripts/make-it-yours.sh" ] && continue
  if grep -q 'OWNER/HOME-REPO' -- "$f" 2>/dev/null; then
    tmp="$(mktemp)"
    sed "s#OWNER/HOME-REPO#$slug#g" -- "$f" > "$tmp"
    cat "$tmp" > "$f"; rm -f "$tmp"
    n=$((n + 1))
  fi
done < <(git ls-files)
echo "wrote $slug into $n file(s)"
if git remote get-url origin 2>/dev/null | grep -q 'claude-unwrap'; then
  git remote rename origin upstream
  echo "remote 'origin' (claude-unwrap) is now 'upstream'; add your own repo as 'origin'"
fi
