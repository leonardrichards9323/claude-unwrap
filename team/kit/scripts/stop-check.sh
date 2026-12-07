#!/usr/bin/env bash
# Stop hook: a session cannot say "done" while its own changes fail the fast gates.
# Claude Code runs this when a session is about to stop. Exit 2 sends Claude back with the
# failure on stderr (exit 1 would only warn). Lean setup audit, the owner 2026-12-01.
#
# Cheap by design:
# - Nothing changed against the default branch (a chat turn, a review): exits 0 at once.
# - The same code state passed before: exits 0 at once (a fingerprint of HEAD plus every
#   uncommitted change, stored under $STOP_CHECK_STATE or ~/.claude/stop-check).
# - At most 3 blocks per session, then it lets the session stop and tells the person, so
#   it can never trap a session in a loop.
# Checks, each only where the repo has it: scripts/check-repo.sh, ruff, pytest, and the
# front-end type check when web/ changed. CI still runs every gate; this only stops a
# session from handing over red work.
set -uo pipefail
input=$(cat 2>/dev/null || true)
root="${CLAUDE_PROJECT_DIR:-$(pwd)}"
cd "$root" 2>/dev/null || exit 0
git rev-parse --git-dir >/dev/null 2>&1 || exit 0
g() { git -c core.fsmonitor= -c core.hooksPath=/dev/null --no-pager "$@"; }

sid=$(printf '%s' "$input" | sed -n 's/.*"session_id"[[:space:]]*:[[:space:]]*"\([A-Za-z0-9_-]*\)".*/\1/p' | head -1)
state="${STOP_CHECK_STATE:-$HOME/.claude/stop-check}"
mkdir -p "$state" 2>/dev/null || exit 0

head=$(g rev-parse HEAD 2>/dev/null || echo none)
base=$(g merge-base HEAD origin/main 2>/dev/null || g merge-base HEAD main 2>/dev/null || echo "")
dirty=$(g status --porcelain=v1 -uall 2>/dev/null)
# Nothing of this session's own to check.
if [ -z "$dirty" ] && { [ -z "$base" ] || [ "$head" = "$base" ]; }; then exit 0; fi

fp=$( { echo "$head"; echo "$dirty"; g diff HEAD 2>/dev/null; } | sha256sum | cut -c1-16)
[ -f "$state/pass-$fp" ] && exit 0

out=$(mktemp) || exit 0
trap 'rm -f "$out"' EXIT
ok=1
run() { echo "\$ $*" >>"$out"; "$@" >>"$out" 2>&1 || ok=0; }

[ -f scripts/check-repo.sh ] && run bash scripts/check-repo.sh
if [ -f pyproject.toml ]; then
  command -v ruff >/dev/null 2>&1 && run ruff check .
  if [ -d tests ] && python -c 'import pytest' >/dev/null 2>&1; then
    run python -m pytest -q -x -p no:cacheprovider
  fi
fi
web_changed=$( { [ -n "$base" ] && g diff --name-only "$base" -- web; g status --porcelain -- web; } 2>/dev/null)
if [ -n "$web_changed" ] && [ -f web/package.json ] && [ -d web/node_modules ]; then
  run npm --prefix web run --silent typecheck
fi

if [ $ok -eq 1 ]; then touch "$state/pass-$fp"; exit 0; fi

n=0
[ -n "$sid" ] && n=$(cat "$state/blocks-$sid" 2>/dev/null || echo 0)
case "$n" in ''|*[!0-9]*) n=0 ;; esac
if [ "$n" -ge 3 ]; then
  printf '{"systemMessage":"Stop check still fails after 3 tries. The work is not green; say so plainly in the reply."}\n'
  exit 0
fi
[ -n "$sid" ] && echo $((n + 1)) > "$state/blocks-$sid"
{
  echo "Stop check failed. Fix this before you finish; never skip, disable or weaken a test or gate to pass it."
  tail -n 60 "$out"
} >&2
exit 2
