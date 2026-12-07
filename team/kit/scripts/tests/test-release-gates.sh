#!/usr/bin/env bash
# Tests for release-gates.sh (standards/GATES.md, 2026-11-28).
. "$(dirname "$0")/lib.sh"
mkdir "$T/r"; cd "$T/r" || exit 1; git init -q
S="$kit_scripts/release-gates.sh"
export RELEASE_GATES_STATE="$T/state"
today=$(date -u +%Y-%m-%d)

mkdir -p app/web docs/audits/design docs/audits/security docs/audits/slop
echo 'export const A = () => <div/>;' > app/web/App.tsx
echo 'print(1)' > app/main.py
echo '# readme' > README.md
git add -A; git commit -qm A; A=$(git rev-parse HEAD)

# report GATE NAME RESULT COMMIT [DATE]
report() { printf 'gate: %s\ntarget: test\ndate: %s\ncommit: %s\nresult: %s\ntool: test\n\nbody\n' "$1" "${5:-$today}" "$4" "$3" > "docs/audits/$1/$2.md"; }

out=$(bash "$S" status); expect_rc 0 $? "status exits 0 with no reports"
expect_has "$out" "design: missing" "design missing"
expect_has "$out" "security: missing" "security missing"
expect_has "$out" "slop: missing" "slop missing"
expect_has "$out" "release-gates: not ready" "not ready"
bash "$S" check >/dev/null; expect_rc 1 $? "check exits 1 when not ready"

report design "$today-approvals" pass "$A"; report security "$today-repo" pass "$A"; report slop "$today-repo" pass "$A"
git add -A; git commit -qm B
out=$(bash "$S" check); expect_rc 0 $? "check exits 0 with three passing reports on an ancestor commit"
expect_has "$out" "design: pass" "design pass"; expect_has "$out" "release-gates: ready" "ready"

# A covered file changed after the report commit: that gate is stale, the others hold.
echo 'export const A = () => <span/>;' > app/web/App.tsx; git commit -qam C
out=$(bash "$S" check); expect_rc 1 $? "a changed tsx makes it not ready"
expect_has "$out" "design: stale" "design stale after a UI change"
expect_has "$out" "security: stale" "security is stale too (tsx is code as well)"
# A failing report fails the gate.
report slop "$today-repo" fail "$A"; git commit -qam D
out=$(bash "$S" status); expect_has "$out" "slop: fail" "a fail result shows as fail"
# A report for a commit outside this history is stale.
report security "$today-repo" pass "0000000000000000000000000000000000000000"; git commit -qam E
out=$(bash "$S" status); expect_has "$out" "security: stale" "unknown commit is stale"
# Too old is stale.
rm docs/audits/design/"$today"-approvals.md; git add -A; git commit -qam F; H=$(git rev-parse HEAD)
report design "2020-01-01-old" pass "$H" 2020-01-01; git add -A; git commit -qam G; H=$(git rev-parse HEAD)
out=$(bash "$S" status); expect_has "$out" "design: stale" "old report is stale"
out=$(bash "$S" status --max-age 99999); expect_has "$out" "design: pass" "max-age lifts the age limit"
# A repo without UI files has no design gate.
mkdir "$T/r2"; (cd "$T/r2" && git init -q && echo x > a.py && git add -A && git commit -qm A)
out=$(cd "$T/r2" && bash "$S" status); expect_has "$out" "design: n/a" "no UI files means design n/a"
out=$(cd "$T" && bash "$S" check); expect_rc 2 $? "outside a repo exits 2"
# NOT-APPLICABLE.md switches a gate off with a reason; vendored folders never make a gate apply.
mkdir -p "$T/r2/docs/audits/security" "$T/r2/mods/vendor/x"; echo 'No product code here (the owner, 2026-11-28)' > "$T/r2/docs/audits/security/NOT-APPLICABLE.md"
echo '<div/>' > "$T/r2/mods/vendor/x/page.html"; (cd "$T/r2" && git add -A && git commit -qm B)
out=$(cd "$T/r2" && bash "$S" status); expect_has "$out" "security: n/a No product code here" "NOT-APPLICABLE switches a gate off with its reason"
expect_has "$out" "design: n/a" "a vendored html file does not make the design gate apply"

# ---- hook mode ----
cd "$T/r" || exit 1
hook() { printf '%s' "$1" | bash "$S" hook; }
out=$(hook '{"hook_event_name":"PreToolUse","tool_name":"Bash","tool_input":{"command":"ls -la"}}'); expect_rc 0 $? "hook exits 0"
[ -z "$out" ] && ok || no "an ordinary command prints nothing"
out=$(hook '{"hook_event_name":"PreToolUse","tool_name":"Bash","tool_input":{"command":"gh pr merge 12 --squash"}}')
expect_has "$out" '"hookEventName":"PreToolUse"' "ship command gets a PreToolUse note"
expect_has "$out" "Release gates" "note names the gates"
expect_has "$out" "design: stale" "note carries the gate lines"
expect_lacks "$out" '"decision"' "never a block decision"
expect_has "$out" "objects.githubusercontent.com" "a red design gate carries the Impeccable allowlist reminder"
out=$(hook '{"hook_event_name":"PreToolUse","tool_name":"Skill","tool_input":{"skill":"impeccable:impeccable","args":"audit http://localhost:5173"}}')
expect_has "$out" "github.com and objects.githubusercontent.com" "the Impeccable skill gets the allowlist reminder"
out=$(hook '{"hook_event_name":"PreToolUse","tool_name":"Skill","tool_input":{"skill":"impeccable:impeccable","args":"audit"}}')
expect_has "$out" "objects.githubusercontent.com" "and again on the next run (no stamp)"
out=$(hook '{"hook_event_name":"PreToolUse","tool_name":"Bash","tool_input":{"command":"bash .claude/skills/impeccable/scripts/impeccable audit-storage write . /tmp/r.md"}}')
expect_has "$out" "objects.githubusercontent.com" "the launcher from Bash gets the reminder"
out=$(hook '{"hook_event_name":"PreToolUse","tool_name":"Skill","tool_input":{"skill":"humanizer","args":"docs/x.md"}}')
[ -z "$out" ] && ok || no "another skill prints nothing"
out=$(hook '{"hook_event_name":"PreToolUse","tool_name":"Bash","tool_input":{"command":"gh pr merge 12 --squash"}}')
[ -z "$out" ] && ok || no "second note inside an hour is suppressed"
rm -rf "$T/state"
out=$(hook '{"hook_event_name":"PreToolUse","tool_name":"Read","tool_input":{"command":"gh pr merge 1"}}')
[ -z "$out" ] && ok || no "only the Bash tool counts"
out=$(hook '{"hook_event_name":"UserPromptSubmit","prompt":"ok lets deploy this to prod now"}')
expect_has "$out" '"hookEventName":"UserPromptSubmit"' "ship words in a prompt get a note"
rm -rf "$T/state"
out=$(hook '{"hook_event_name":"UserPromptSubmit","prompt":"please fix the test"}')
[ -z "$out" ] && ok || no "an ordinary prompt prints nothing"
out=$(hook '{"hook_event_name":"UserPromptSubmit","prompt":"ship it \" } ] $(touch PWNED) `touch PWNED`"}')
expect_rc 0 $? "shell characters in a prompt are data"
[ -z "$(find "$T" -name 'PWNED*')" ] && ok || no "prompt text was executed"
expect_lacks "$out" 'touch' "prompt text never appears in the note"
# When every gate is green the hook stays silent.
rm -rf "$T/state"
H=$(git rev-parse HEAD)
report design "$today-ok" pass "$H"; report security "$today-ok" pass "$H"; report slop "$today-ok" pass "$H"
rm -f docs/audits/*/2020-* docs/audits/*/"$today"-repo.md docs/audits/*/"$today"-approvals.md
git add -A; git commit -qm H; H=$(git rev-parse HEAD)
report design "$today-ok" pass "$H"; report security "$today-ok" pass "$H"; report slop "$today-ok" pass "$H"; git commit -qam I
bash "$S" check >/dev/null; expect_rc 0 $? "all green after fresh reports on HEAD's parent"
out=$(hook '{"hook_event_name":"PreToolUse","tool_name":"Bash","tool_input":{"command":"gh pr merge 12"}}')
[ -z "$out" ] && ok || no "hook is silent when every gate is green"
out=$(hook '{"hook_event_name":"PreToolUse","tool_name":"Skill","tool_input":{"skill":"impeccable:impeccable","args":"polish"}}')
expect_has "$out" "objects.githubusercontent.com" "the Impeccable reminder shows even when every gate is green"
finish
