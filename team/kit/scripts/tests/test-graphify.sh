#!/usr/bin/env bash
# Tests for scripts/graphify.sh, graphify-session.sh and graphify-guard.sh (standards/CODE-GRAPH.md).
# A stub graphify in a fake install stands in for the real one, so nothing is downloaded.
# Run: bash test-graphify.sh
source "$(dirname "$0")/lib.sh"
gw="$kit_scripts/graphify.sh"; ss="$kit_scripts/graphify-session.sh"; gg="$kit_scripts/graphify-guard.sh"
export GRAPHIFY_HOME="$T/ghome"
ver=$(sed -n 's/^GRAPHIFY_VERSION="\([^"]*\)".*/\1/p' "$gw")
fake_install() {
  mkdir -p "$GRAPHIFY_HOME/$ver/bin"
  cat > "$GRAPHIFY_HOME/$ver/bin/graphify" <<'STUB'
#!/usr/bin/env bash
[ "$GRAPHIFY_BACKEND" = none ] && [ "$GRAPHIFY_QUERY_LOG_DISABLE" = 1 ] || { echo "not offline"; exit 1; }
case "$1" in
  update) mkdir -p graphify-out && echo '{}' > graphify-out/graph.json && echo built ;;
  *) echo "ran:$*" ;;
esac
STUB
  chmod +x "$GRAPHIFY_HOME/$ver/bin/graphify"; : > "$GRAPHIFY_HOME/$ver/.installed"
}
base_path="/usr/bin:/bin"
wait_for() { local i; for i in $(seq 1 50); do grep -q "$1" "$2" 2>/dev/null && return 0; sleep 0.2; done; return 1; }
guard() { printf '%s' "$2" | PATH="$base_path" CLAUDE_PROJECT_DIR="$repo" bash "$gg" "$1"; }

repo="$T/repo"; mkdir -p "$repo"; cd "$repo" || exit 1
git init -q; printf 'graphify-out/\n' > .gitignore; echo 'x = 1' > a.py
git add -A && git commit -qm base

# 1. The pin and the hash lock agree, and every locked line carries a hash.
grep -q "^graphifyy==$ver " "$kit_scripts/graphify-requirements.txt" && ok || no "lock file pins graphifyy==$ver"
grep -q -- '--hash=sha256:' "$kit_scripts/graphify-requirements.txt" && ok || no "lock file has hashes"

# 2. Wrapper: not installed yet says so; only allowlisted subcommands run, always offline.
out=$(PATH="$base_path" bash "$gw" query x 2>&1); expect_rc 1 $? "not installed exits 1"
expect_has "$out" "not installed yet" "not installed is explained"
fake_install
out=$(PATH="$base_path" bash "$gw" query "where is x" 2>&1); expect_rc 0 $? "query runs"
expect_has "$out" "ran:query where is x" "query reaches graphify offline"
for bad in extract add label clone install hook claude merge-graphs export ''; do
  PATH="$base_path" bash "$gw" $bad >/dev/null 2>&1; expect_rc 2 $? "'$bad' is refused"
done
PATH="$base_path" bash "$gw" --install; expect_rc 0 $? "install is a no-op when installed"
for bad in "update /" "update" "update . --force" "query x --backend claude" "query x --model m" "query x --out=/tmp" "explain x --output /tmp/x"; do
  PATH="$base_path" bash "$gw" $bad >/dev/null 2>&1; expect_rc 2 $? "'$bad' is refused"
done

# 3. Guard with no graph yet: silent, exit 0.
out=$(guard read '{"tool_name":"Read","session_id":"s1"}'); expect_rc 0 $? "guard without a graph exits 0"
[ -z "$out" ] && ok || no "guard without a graph is silent"

# 4. Session start builds the graph in the background and exits 0 at once.
echo '{}' | PATH="$base_path" CLAUDE_PROJECT_DIR="$repo" bash "$ss"; expect_rc 0 $? "session hook exits 0"
wait_for '^done' graphify-out/session-build.log && ok || no "background build finished (log: $(cat graphify-out/session-build.log 2>/dev/null))"
[ -f graphify-out/graph.json ] && ok || no "graph.json written"
[ ! -d graphify-out/.session-build.lock ] && ok || no "build lock removed"
[ -z "$(git status --porcelain)" ] && ok || no "graph output is ignored by Git"

# 5. Guard: fixed reminder, no permission decision, 3 per agent, only for searches.
out=$(guard read '{"tool_name":"Read","session_id":"s1","tool_input":{"file_path":"a.py"}}')
expect_has "$out" '"hookEventName":"PreToolUse"' "read gets the reminder"
expect_has "$out" "graphify.sh query" "reminder names the wrapper"
expect_lacks "$out" "permissionDecision" "reminder never decides permission"
expect_lacks "$out" "a.py" "tool input is not echoed"
out=$(guard search '{"tool_name":"Bash","session_id":"s1","tool_input":{"command":"git status"}}')
[ -z "$out" ] && ok || no "a non-search Bash call gets nothing"
out=$(guard search '{"tool_name":"Bash","session_id":"s1","tool_input":{"command":"grep -rn foo app"}}')
expect_has "$out" "Code graph" "a Bash grep gets the reminder"
out=$(guard search '{"tool_name":"Grep","session_id":"s1"}'); expect_has "$out" "Code graph" "third reminder"
out=$(guard search '{"tool_name":"Grep","session_id":"s1"}'); [ -z "$out" ] && ok || no "fourth call is silent (cap 3)"
out=$(guard read '{"tool_name":"Read","session_id":"s1","agent_id":"sub1"}'); expect_has "$out" "Code graph" "a subagent gets its own budget"
out=$(guard compact '{"session_id":"s1","source":"compact"}'); expect_has "$out" '"hookEventName":"SessionStart"' "compact restates the graph"
out=$(guard read '{"tool_name":"Read","session_id":"s1"}'); expect_has "$out" "Code graph" "compact resets the budget"
out=$(guard rm '{}'); expect_rc 0 $? "unknown kind exits 0"; [ -z "$out" ] && ok || no "unknown kind is silent"
out=$(guard read '{"session_id":"../../x"}'); [ ! -e "$T/x-main" ] && ok || no "session id cannot escape the state folder"

# 6. GRAPHIFY_DISABLE=1 turns both hooks off.
rm -rf graphify-out
echo '{}' | GRAPHIFY_DISABLE=1 PATH="$base_path" CLAUDE_PROJECT_DIR="$repo" bash "$ss"; sleep 0.5
[ ! -e graphify-out ] && ok || no "disabled session hook builds nothing"

# 7. A live lock means a build is running: a second session start does not start another.
mkdir -p graphify-out/.session-build.lock
echo '{}' | PATH="$base_path" CLAUDE_PROJECT_DIR="$repo" bash "$ss"; sleep 0.5
[ ! -f graphify-out/graph.json ] && ok || no "second build skipped while one runs"
rm -rf graphify-out

# 8. A graphify-out link is never written through, by either hook.
mkdir -p "$T/elsewhere"; ln -s "$T/elsewhere" graphify-out
echo '{}' | PATH="$base_path" CLAUDE_PROJECT_DIR="$repo" bash "$ss"; sleep 0.5
[ -z "$(ls -A "$T/elsewhere")" ] && ok || no "session hook does not write through a link"
echo '{}' > "$T/elsewhere/graph.json"
out=$(guard read '{"session_id":"s9"}'); [ -z "$out" ] && ok || no "guard ignores a linked graph"
rm graphify-out

# 8b. Nor through a link inside graphify-out.
mkdir -p graphify-out; ln -s "$T/elsewhere" graphify-out/.guard; echo '{}' > graphify-out/graph.json
out=$(guard read '{"session_id":"s9"}'); [ -z "$out" ] && ok || no "guard skips a graphify-out with a link inside"
echo '{}' | PATH="$base_path" CLAUDE_PROJECT_DIR="$repo" bash "$ss"; sleep 0.5
[ ! -e graphify-out/session-build.log ] && ok || no "session hook skips a graphify-out with a link inside"
rm -rf graphify-out

# 9. Outside a Git repo the session hook does nothing.
mkdir -p "$T/plain"
echo '{}' | PATH="$base_path" CLAUDE_PROJECT_DIR="$T/plain" bash "$ss"; expect_rc 0 $? "no repo exits 0"
[ ! -e "$T/plain/graphify-out" ] && ok || no "no repo, no graph folder"

echo "test-graphify: $pass passed, $failed failed"
[ "$failed" -eq 0 ]
