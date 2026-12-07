#!/usr/bin/env bash
# PreToolUse hook (search, read) and SessionStart compact hook (compact). When a code graph
# exists, adds one fixed line reminding the agent to query it before grepping or reading,
# at most 3 times per agent between compactions. Standard: standards/CODE-GRAPH.md.
# Pure bash: the tool input is read only for the session and agent ids and whether a Bash
# call is a search, and is passed to no other program. Prints no permission decision, so it
# can never allow, block or change a tool call. Fails open: always exits 0.
set -u
input=""; [ -t 0 ] || input=$(head -c 65536)
kind="${1:-}"
case "$kind" in search|read|compact) ;; *) exit 0 ;; esac
[ "${GRAPHIFY_DISABLE:-0}" = 1 ] && exit 0
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="${CLAUDE_PROJECT_DIR:-$(pwd)}"
cd "$root" 2>/dev/null || exit 0
[ -L graphify-out ] && exit 0
[ -n "$(find graphify-out -type l 2>/dev/null | head -n 1)" ] && exit 0   # nor through a link inside it
[ -f graphify-out/graph.json ] || exit 0
field() { printf '%s' "$input" | grep -o "\"$1\" *: *\"[^\"]*\"" | head -n 1 | sed 's/^.*: *"//; s/"$//' | tr -cd 'A-Za-z0-9_-' | cut -c1-64; }
sid=$(field session_id); aid=$(field agent_id)
rel="${here#"$(pwd -P)"/}"; rel="${rel#"$root"/}"; rel=$(printf '%s' "$rel" | tr -cd 'A-Za-z0-9_./-')
say() {
  printf '{"hookSpecificOutput":{"hookEventName":"%s","additionalContext":"Code graph: graphify-out/graph.json exists. To find code, run bash %s/graphify.sh query \\"<question>\\" (or explain, path, affected) first: it names the files and lines in far fewer tokens than grep or whole-file reads. Then read only those lines."}}\n' "$1" "$rel"
}
state=graphify-out/.guard
mkdir -p "$state" 2>/dev/null || exit 0
if [ "$kind" = compact ]; then
  [ -n "$sid" ] && rm -f "$state/$sid"-* 2>/dev/null
  say SessionStart; exit 0
fi
if [ "$kind" = search ] && printf '%s' "$input" | grep -q '"tool_name" *: *"Bash"'; then
  printf '%s' "$input" | grep -qE '"command" *: *"(cd [^"&;|]*(&&|;) *)?(grep|egrep|fgrep|rg|find|cat|head|tail|sed|awk|less|more|bat|nl)[ "]' || exit 0
fi
key="$state/${sid:-none}-${aid:-main}"
n=$(cat "$key" 2>/dev/null); case "$n" in ''|*[!0-9]*) n=0 ;; esac
[ "$n" -ge 3 ] && exit 0
echo $((n + 1)) > "$key" 2>/dev/null
say PreToolUse
exit 0
