#!/usr/bin/env bash
# Tests for scripts/stop-check.sh (the Stop hook). Run: bash test-stop-check.sh
source "$(dirname "$0")/lib.sh"
sc="$kit_scripts/stop-check.sh"
export STOP_CHECK_STATE="$T/state"

repo="$T/repo"; mkdir -p "$repo/scripts"; cd "$repo" || exit 1
git init -q
printf '#!/usr/bin/env bash\ngrep -q BAD *.txt 2>/dev/null && { echo "bad text"; exit 1; }\nexit 0\n' > scripts/check-repo.sh
echo ok > a.txt
git add -A && git commit -qm base
git update-ref refs/remotes/origin/main HEAD
hook() { printf '{"session_id":"s1","hook_event_name":"Stop"}' | CLAUDE_PROJECT_DIR="$repo" bash "$sc" 2>"$T/err"; }

# 1. Nothing changed against main: passes without running anything.
hook; expect_rc 0 $? "clean tree passes"

# 2. A good change passes and is remembered.
echo fine > b.txt
hook; expect_rc 0 $? "good change passes"
ls "$STOP_CHECK_STATE"/pass-* >/dev/null 2>&1 && ok || no "pass stamp written"

# 3. A failing change blocks with exit 2 and shows the failure.
echo BAD > c.txt
hook; rc=$?; expect_rc 2 $rc "failing change blocks"
expect_has "$(cat "$T/err")" "bad text" "failure output shown to Claude"

# 4. After 3 blocks it lets the session stop and says so.
hook; hook
out=$(printf '{"session_id":"s1"}' | CLAUDE_PROJECT_DIR="$repo" bash "$sc" 2>/dev/null); rc=$?
expect_rc 0 $rc "fourth try lets the session stop"
expect_has "$out" "still fails" "the person is told it is not green"

# 5. Fixing it passes again.
rm c.txt
hook; expect_rc 0 $? "fixed change passes"

# 6. Outside a Git repo it never blocks.
mkdir -p "$T/plain"
printf '{}' | CLAUDE_PROJECT_DIR="$T/plain" bash "$sc" 2>/dev/null; expect_rc 0 $? "no repo, no block"

echo "stop-check: $pass passed, $failed failed"
[ "$failed" -eq 0 ]
