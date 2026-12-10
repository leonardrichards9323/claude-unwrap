#!/usr/bin/env bash
# Tests for scripts/graphify.sh and graphify-session.sh (standards/CODE-GRAPH.md).
# A stub graphify in a fake install stands in for the real one, so nothing is downloaded.
# Run: bash test-graphify.sh
source "$(dirname "$0")/lib.sh"
gw="$kit_scripts/graphify.sh"; ss="$kit_scripts/graphify-session.sh"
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
for bad in extract add label clone install hook claude merge-graphs export def callers callees chain importers tests outline ''; do
  PATH="$base_path" bash "$gw" $bad >/dev/null 2>&1; expect_rc 2 $? "'$bad' is refused"
done
PATH="$base_path" bash "$gw" --install; expect_rc 0 $? "install is a no-op when installed"
for bad in "update /" "update" "update . --force" "query x --backend claude" "query x --model m" "query x --out=/tmp" "explain x --output /tmp/x"; do
  PATH="$base_path" bash "$gw" $bad >/dev/null 2>&1; expect_rc 2 $? "'$bad' is refused"
done

# 3. Session start builds the graph in the background and exits 0 at once.
echo '{}' | PATH="$base_path" CLAUDE_PROJECT_DIR="$repo" bash "$ss"; expect_rc 0 $? "session hook exits 0"
wait_for '^done' graphify-out/session-build.log && ok || no "background build finished (log: $(cat graphify-out/session-build.log 2>/dev/null))"
[ -f graphify-out/graph.json ] && ok || no "graph.json written"
[ ! -d graphify-out/.session-build.lock ] && ok || no "build lock removed"
[ -z "$(git status --porcelain)" ] && ok || no "graph output is ignored by Git"

# 4. GRAPHIFY_DISABLE=1 turns the session hook off.
rm -rf graphify-out
echo '{}' | GRAPHIFY_DISABLE=1 PATH="$base_path" CLAUDE_PROJECT_DIR="$repo" bash "$ss"; sleep 0.5
[ ! -e graphify-out ] && ok || no "disabled session hook builds nothing"

# 5. A live lock means a build is running: a second session start does not start another.
mkdir -p graphify-out/.session-build.lock
echo '{}' | PATH="$base_path" CLAUDE_PROJECT_DIR="$repo" bash "$ss"; sleep 0.5
[ ! -f graphify-out/graph.json ] && ok || no "second build skipped while one runs"
rm -rf graphify-out

# 6. A graphify-out link is never written through.
mkdir -p "$T/elsewhere"; ln -s "$T/elsewhere" graphify-out
echo '{}' | PATH="$base_path" CLAUDE_PROJECT_DIR="$repo" bash "$ss"; sleep 0.5
[ -z "$(ls -A "$T/elsewhere")" ] && ok || no "session hook does not write through a link"
rm graphify-out

# 6b. Nor through a link inside graphify-out.
mkdir -p graphify-out; ln -s "$T/elsewhere" graphify-out/.guard; echo '{}' > graphify-out/graph.json
echo '{}' | PATH="$base_path" CLAUDE_PROJECT_DIR="$repo" bash "$ss"; sleep 0.5
[ ! -e graphify-out/session-build.log ] && ok || no "session hook skips a graphify-out with a link inside"
rm -rf graphify-out

# 7. Outside a Git repo the session hook does nothing.
mkdir -p "$T/plain"
echo '{}' | PATH="$base_path" CLAUDE_PROJECT_DIR="$T/plain" bash "$ss"; expect_rc 0 $? "no repo exits 0"
[ ! -e "$T/plain/graphify-out" ] && ok || no "no repo, no graph folder"

echo "test-graphify: $pass passed, $failed failed"
[ "$failed" -eq 0 ]
