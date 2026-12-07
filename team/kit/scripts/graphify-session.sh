#!/usr/bin/env bash
# SessionStart hook: build this repo's code graph in the background, so agents can ask
# scripts/graphify.sh where code lives instead of grepping and reading whole files.
# Standard: standards/CODE-GRAPH.md. Never blocks or fails a session (always exits 0).
# Offline: code is parsed locally (tree-sitter), no model or API calls. The graph goes to
# graphify-out/, which is gitignored and never leaves this machine.
# Set GRAPHIFY_DISABLE=1 to turn it off. Output: graphify-out/session-build.log.
set -u
[ -t 0 ] || cat >/dev/null 2>&1  # drain the hook's JSON input
[ "${GRAPHIFY_DISABLE:-0}" = 1 ] && exit 0
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${CLAUDE_PROJECT_DIR:-$(pwd)}" 2>/dev/null || exit 0
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || exit 0
[ -L graphify-out ] && exit 0   # never write through a link
[ -n "$(find graphify-out -type l 2>/dev/null | head -n 1)" ] && exit 0   # nor through a link inside it
mkdir -p graphify-out 2>/dev/null || exit 0
# One build at a time. A lock older than 15 minutes is left from a killed build.
lock=graphify-out/.session-build.lock
if ! mkdir "$lock" 2>/dev/null; then
  [ -n "$(find "$lock" -maxdepth 0 -mmin +15 2>/dev/null)" ] || exit 0
  rmdir "$lock" 2>/dev/null; mkdir "$lock" 2>/dev/null || exit 0
fi
build() {
  echo "start $(date -u +%FT%TZ)"
  bash "$here/graphify.sh" --install || { echo "graphify could not be installed. Working without the graph."; return 0; }
  bash "$here/graphify.sh" update . && echo "done $(date -u +%FT%TZ)"
}
( build; rmdir "$lock" ) >graphify-out/session-build.log 2>&1 </dev/null &
exit 0
