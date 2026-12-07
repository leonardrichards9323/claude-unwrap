#!/usr/bin/env bash
# Tests for scripts/setup-check.sh and scripts/setup-install.sh. Each drift test plants one
# defect in a small fixture repo and expects the check to fail and name it.
# Usage: bash scripts/tests/test-setup-check.sh    Exit 0 when every test passes.
set -u
src="$(cd "$(dirname "$0")/.." && pwd)"
# A space in the path on purpose: every path in the scripts must be quoted.
tmp="$(mktemp -d "${TMPDIR:-/tmp}/setup check.XXXXXX")" || exit 1
trap 'rm -rf "${tmp:?}"' EXIT
pass=0; fail=0
ok() { pass=$((pass+1)); }
no() { fail=$((fail+1)); echo "FAIL: $1"; [ -z "${2:-}" ] || printf '%s\n' "$2" | sed 's/^/    /' | head -14; }
has() { printf '%s' "$1" | grep -qF -- "$2"; }
unset CLAUDE_CODE_REMOTE
# Only the system folders and our stub folder: tools on the developer's own PATH (render,
# uv, node) must not change a result.
stubs="$tmp/bin"; mkdir -p "$stubs"
pydir="$(dirname "$(command -v python3 || command -v python || echo /usr/bin/python3)")"
export PATH="$stubs:/usr/bin:/bin:$pydir"
stub() { printf '#!/bin/sh\n%s\n' "$2" > "$stubs/$1"; chmod +x "$stubs/$1"; }

H='| id | what | where | source and version | who | scope | record | check |
|---|---|---|---|---|---|---|---|'
row() { echo "| $1 | thing | ${3:-repo} | here | ${4:-script} | ${5:-shared} | ${6:-0001} | \`$2\` |"; }

# A fixture repo that is clean: every real item has a row.
fixture() {
  r="$tmp/repo.$1"
  mkdir -p "$r/scripts/tests" "$r/docs/adr" "$r/.claude/agents" "$r/.claude/skills/retro" "$r/.claude-plugin" \
    "$r/team/kit/.claude/agents" "$r/team/kit/.claude/skills/learn" "$r/team/kit/.claude/workflows" \
    "$r/team/kit/scripts" "$r/team/kit/routines" "$r/team/kit/corrections" \
    "$r/skills/adapted/build-flow" "$r/skills/library/export" "$r/skills/library/vet" \
    "$r/skills/existing/private" "$r/skills/vendor/grill-with-ui"
  cp "$src/setup-check.sh" "$src/setup-install.sh" "$src/link-skills.sh" "$r/scripts/"
  echo one > "$r/skills/adapted/build-flow/SKILL.md"; echo two > "$r/skills/vendor/grill-with-ui/SKILL.md"
  : > "$r/docs/adr/0001-first.md"
  : > "$r/.claude/agents/code-reviewer.md"; : > "$r/team/kit/.claude/agents/builder.md"
  : > "$r/team/kit/.claude/workflows/work-graph.js"; : > "$r/team/kit/scripts/gate.sh"
  : > "$r/team/kit/routines/README.md"; : > "$r/team/kit/routines/learner.md"
  : > "$r/team/kit/corrections/capture.sh"; : > "$r/skills/library/export/vet.md"
  cat > "$r/.claude/settings.json" <<'JSON'
{
  "enabledPlugins": {
    "alpha@mods": true,
    "beta@mods": false
  },
  "hooks": {
    "PreToolUse": [
      { "hooks": [ { "type": "command", "command": "bash \"${CLAUDE_PROJECT_DIR}/team/kit/scripts/gate.sh\" hook" } ] }
    ]
  }
}
JSON
  cat > "$r/.claude-plugin/marketplace.json" <<'JSON'
{
  "name": "mods",
  "owner": {
    "name": "Someone"
  },
  "plugins": [
    {
      "name": "alpha",
      "source": "./mods/alpha"
    },
    { "name": "beta", "source": "./mods/beta" }
  ]
}
JSON
  {
    echo "# Setup manifest"; echo; echo "$H"
    row plugin.alpha plugin:alpha@mods:on; row plugin.beta plugin:beta@mods:off
    row role.builder file:team/kit/.claude/agents/builder.md; row role.cr file:.claude/agents/code-reviewer.md
    row wf file:team/kit/.claude/workflows/work-graph.js; row ks.gate file:team/kit/scripts/gate.sh
    row s.check file:scripts/setup-check.sh; row s.install file:scripts/setup-install.sh
    row s.link file:scripts/link-skills.sh; row s.tests file:scripts/tests
    row routine.learner file:team/kit/routines/learner.md; row corr file:team/kit/corrections/capture.sh
    row export.vet file:skills/library/export/vet.md; row kit.learn file:team/kit/.claude/skills/learn
    row home.retro file:.claude/skills/retro; row skill.build-flow file:skills/adapted/build-flow
    row lib.vet file:skills/library/vet; row ex.private file:skills/existing/private "" "" personal
    row vendor.grill file:skills/vendor/grill-with-ui
    row link.build-flow link:.claude/skills/build-flow=skills/adapted/build-flow machine
    row link.grill link:.claude/skills/grill-with-ui=skills/vendor/grill-with-ui machine
    row pc.proto home:prototypes pc
    row pc.compact userset:autoCompactWindow=240000 pc
    row tool.render cmd:render machine person
    row tool.bash cmd:bash machine person
    row acct ask account person
    row labels ask github agent
    row mine home:only-mine machine agent personal
  } > "$r/SETUP.md"
  echo "$r"
}
drift() { out="$(bash "$1/scripts/setup-check.sh" --drift --root "$1" 2>&1)"; rc=$?; }
# expect_fail <name> <text the output must hold>
expect_fail() { if [ "$rc" -ne 0 ] && has "$out" "$2"; then ok; else no "$1 (exit $rc, wanted a failure naming '$2')" "$out"; fi; }

r="$(fixture clean)"; drift "$r"
[ "$rc" -eq 0 ] && ok || no "clean fixture passes the drift check" "$out"

# One planted item per place the drift check looks.
r="$(fixture p1)"; mkdir "$r/team/kit/.claude/skills/newskill"; drift "$r"; expect_fail "new kit skill" "team/kit/.claude/skills/newskill is not in"
r="$(fixture p2)"; : > "$r/team/kit/.claude/agents/verifier.md"; drift "$r"; expect_fail "new kit role file" "team/kit/.claude/agents/verifier.md is not in"
r="$(fixture p3)"; : > "$r/.claude/agents/extra.md"; drift "$r"; expect_fail "new Home Repo role file" ".claude/agents/extra.md is not in"
r="$(fixture p4)"; mkdir "$r/.claude/skills/extra"; drift "$r"; expect_fail "new Home Repo skill" ".claude/skills/extra is not in"
r="$(fixture p5)"; : > "$r/scripts/new.sh"; drift "$r"; expect_fail "new script" "scripts/new.sh is not in"
r="$(fixture p6)"; : > "$r/team/kit/scripts/new.sh"; drift "$r"; expect_fail "new kit script" "team/kit/scripts/new.sh is not in"
r="$(fixture p7)"; mkdir "$r/team/kit/scripts/tests"; drift "$r"; expect_fail "new folder in a scripts folder" "team/kit/scripts/tests is not in"
r="$(fixture p8)"; : > "$r/team/kit/routines/night.md"; drift "$r"; expect_fail "new routine" "team/kit/routines/night.md is not in"
r="$(fixture p9)"; : > "$r/team/kit/.claude/workflows/other.js"; drift "$r"; expect_fail "new workflow" "team/kit/.claude/workflows/other.js is not in"
r="$(fixture p10)"; : > "$r/team/kit/corrections/other.sh"; drift "$r"; expect_fail "new corrections file" "team/kit/corrections/other.sh is not in"
r="$(fixture p11)"; mkdir "$r/skills/adapted/extra"; drift "$r"; expect_fail "new adapted skill" "skills/adapted/extra is not in"
r="$(fixture p12)"; mkdir "$r/skills/adapted/extra"; row x file:skills/adapted/extra >> "$r/SETUP.md"; drift "$r"; expect_fail "adapted skill without a link row" "the link for extra"
r="$(fixture p13)"; mkdir "$r/skills/library/extra"; drift "$r"; expect_fail "new library skill" "skills/library/extra is not in"
r="$(fixture p14)"; mkdir "$r/skills/existing/extra"; drift "$r"; expect_fail "new account skill snapshot" "skills/existing/extra is not in"
r="$(fixture p15)"; mkdir "$r/skills/vendor/extra"; drift "$r"; expect_fail "new vendored skill" "skills/vendor/extra is not in"
r="$(fixture p16)"; : > "$r/skills/library/export/more.md"; drift "$r"; expect_fail "new export file" "skills/library/export/more.md is not in"
r="$(fixture plug)"; sed -i 's/"alpha@mods": true,/"alpha@mods": true,\n    "gamma@mods": true,/' "$r/.claude/settings.json"; drift "$r"; expect_fail "plugin not in the manifest" "plugin gamma@mods (on in"
r="$(fixture flip)"; sed -i 's/"beta@mods": false/"beta@mods": true/' "$r/.claude/settings.json"; drift "$r"; expect_fail "plugin state flipped" "plugin beta@mods (on in"
r="$(fixture gone-plug)"; row plugin.old plugin:old@mods:on >> "$r/SETUP.md"; drift "$r"; expect_fail "manifest plugin not in settings" "plugin old@mods is in"
r="$(fixture market)"; sed -i 's/"name": "alpha"/"name": "delta"/' "$r/.claude-plugin/marketplace.json"; drift "$r"; expect_fail "marketplace plugin without a row" "marketplace plugin delta"
r="$(fixture market1)"; sed -i 's/{ "name": "beta"/{ "name": "epsilon"/' "$r/.claude-plugin/marketplace.json"; drift "$r"; expect_fail "marketplace plugin on one line without a row" "marketplace plugin epsilon"
r="$(fixture market2)"; sed -i 's/"name": "Someone"/"name": "zeta"/' "$r/.claude-plugin/marketplace.json"; drift "$r"; [ "$rc" -eq 0 ] && ok || no "the owner's name is not taken for a plugin" "$out"
r="$(fixture hook)"; sed -i 's#team/kit/scripts/gate.sh#scripts/other.sh#' "$r/.claude/settings.json"; drift "$r"; expect_fail "hook script without a row" "hook script scripts/other.sh"
r="$(fixture hook2)"; sed -i 's#"command": ".*"#"command": "node mods/x/hook.mjs"#' "$r/.claude/settings.json"; drift "$r"; expect_fail "hook outside a scripts folder without a row" "hook script mods/x/hook.mjs"
r="$(fixture gone)"; rm "$r/team/kit/scripts/gate.sh"; sed -i 's#team/kit/scripts/gate.sh#scripts/setup-check.sh#' "$r/.claude/settings.json"; drift "$r"; expect_fail "row names a file that is gone" "names team/kit/scripts/gate.sh, which is gone"
r="$(fixture record)"; row y ask account person shared 0099 >> "$r/SETUP.md"; drift "$r"; expect_fail "decision record missing" "decision record 0099 is not in"
r="$(fixture record2)"; row y ask account person shared docs/nope.md >> "$r/SETUP.md"; drift "$r"; expect_fail "record path missing" "record 'docs/nope.md' does not exist"
r="$(fixture record3)"; row y ask account person shared /etc/passwd >> "$r/SETUP.md"; drift "$r"; expect_fail "record outside the repo" "is not a path inside the repo"
r="$(fixture record4)"; echo '| y | thing | account | here | person | shared |  | `ask` |' >> "$r/SETUP.md"; drift "$r"; expect_fail "empty record cell" "y: no decision record"
r="$(fixture dup)"; row acct ask account person >> "$r/SETUP.md"; drift "$r"; expect_fail "id used twice" "ids used twice: acct"
r="$(fixture cells)"; echo '| short | thing | repo | here | script | shared | `ask` |' >> "$r/SETUP.md"; drift "$r"; expect_fail "row with 7 cells" "without exactly 8 cells"
r="$(fixture badid)"; row Tool.git ask account person >> "$r/SETUP.md"; drift "$r"; expect_fail "id with a capital letter" "id 'Tool.git'"
r="$(fixture who)"; row z ask account robot >> "$r/SETUP.md"; drift "$r"; expect_fail "unknown who" "who 'robot'"
r="$(fixture where)"; row z ask moon person >> "$r/SETUP.md"; drift "$r"; expect_fail "unknown where" "where 'moon'"
r="$(fixture scope)"; row z ask account person public >> "$r/SETUP.md"; drift "$r"; expect_fail "unknown scope" "scope 'public'"
r="$(fixture kind)"; row z run:rm >> "$r/SETUP.md"; drift "$r"; expect_fail "unknown check kind" "check 'run:rm'"
r="$(fixture abs)"; row z file:/etc/passwd >> "$r/SETUP.md"; drift "$r"; expect_fail "file path outside the repo" "is not a path inside the repo"
r="$(fixture dots)"; row z home:../../etc machine >> "$r/SETUP.md"; drift "$r"; expect_fail "home path with .." "is not a path inside the home folder"
r="$(fixture cmd1)"; row z cmd:rm machine person >> "$r/SETUP.md"; drift "$r"; expect_fail "a tool that is not on the list" "'rm' is not a tool this check may look for"
r="$(fixture cmd2)"; row z 'cmd:git/*' machine person >> "$r/SETUP.md"; drift "$r"; expect_fail "a tool name with a wildcard" "is not a tool this check may look for"
r="$(fixture cmd3)"; row z cmd:git:abc machine person >> "$r/SETUP.md"; drift "$r"; expect_fail "a version that is not a number" "version 'abc'"
r="$(fixture uset)"; row z 'userset:a b=1' pc >> "$r/SETUP.md"; drift "$r"; expect_fail "a setting name with a space" "setting name 'a b'"

# Machine mode and the install script.
r="$(fixture machine)"; h="$tmp/home 1"; mkdir -p "$h"
out="$(bash "$r/scripts/setup-check.sh" --pc --home "$h" 2>&1)"; rc=$?
[ "$rc" -eq 1 ] && ok || no "empty home: exit 1" "$out"
for want in "MISSING  link.build-flow (script)" "MISSING  pc.proto (script)" "MISSING  pc.compact (script)" "MISSING  tool.render (person)" "present    tool.bash" "acct (no script can see it: confirm with the person)" "MISSING  mine (agent)"; do
  has "$out" "$want" && ok || no "empty home reports: $want" "$out"
done
printf '%s' "$out" | sed -n '/^For an agent/,/^$/p' | grep -qx "  labels" && ok || no "an ask row of an agent is listed for the agent" "$out"
printf '%s' "$out" | sed -n '/^Left for the person/,$p' | grep -q "labels" && no "an ask row of an agent is not in the person list" "$out" || ok
out="$(bash "$r/scripts/setup-check.sh" --cloud --home "$h" 2>&1)"
printf '%s' "$out" | sed -n '/^Not checked here/,$p' | grep -qx "  pc.proto" && ok || no "cloud lists PC rows as still owed" "$out"
has "$out" "MISSING  pc.proto" && no "cloud does not check PC rows" "$out" || ok
out="$(bash "$r/scripts/setup-check.sh" --pc --shared --home "$h" 2>&1)"
has "$out" "MISSING  pc.proto (script)" && ! printf '%s' "$out" | grep -q "mine\|ex.private" && ok || no "--shared leaves out personal rows and keeps the rest" "$out"

mkdir -p "$h/.claude/skills"
before="$(find "$h" | sort)"
out="$(bash "$r/scripts/setup-install.sh" --pc --dry-run --shared --home "$h" 2>&1)"; rc=$?
[ "$(find "$h" | sort)" = "$before" ] && ok || no "dry run changes nothing" "$out"
[ "$rc" -eq 0 ] && has "$out" "would: link build-flow" && ! has "$out" "present    " && ok || no "dry run exits 0, says what it would do and does not run the check" "$out"

echo '{"model": "opus", "permissions": {"allow": ["Bash(ls)"]}}' > "$h/.claude/settings.json"; chmod 600 "$h/.claude/settings.json"
out="$(bash "$r/scripts/setup-install.sh" --pc --shared --home "$h" 2>&1)"; rc=$?
[ "$rc" -eq 0 ] && ok || no "install then check: exit 0 with only person items left" "$out"
[ -L "$h/.claude/skills/build-flow" ] && [ -L "$h/.claude/skills/grill-with-ui" ] && ok || no "skills linked" "$out"
[ -d "$h/prototypes" ] && ok || no "prototypes folder made" "$out"
grep -q '"autoCompactWindow": 240000' "$h/.claude/settings.json" && grep -q '"model": "opus"' "$h/.claude/settings.json" && grep -q 'Bash(ls)' "$h/.claude/settings.json" && ok || no "compaction limit set, other settings kept" "$(cat "$h/.claude/settings.json")"
[ -f "$h/.claude/settings.json.before-setup-install" ] && ok || no "old settings file kept beside the new one"
perms="$(ls -l "$h/.claude/settings.json" "$h/.claude/settings.json.before-setup-install" | cut -c1-10 | sort -u)"
[ "$perms" = "-rw-------" ] && ok || no "settings file and its copy stay readable by the owner only" "$perms"
has "$out" "tool.render (MISSING)" && ok || no "person list names the missing tool" "$out"
snap="$(find "$h" | sort; cat "$h/.claude/settings.json")"
out="$(bash "$r/scripts/setup-install.sh" --pc --shared --home "$h" 2>&1)"; rc=$?
[ "$rc" -eq 0 ] && [ "$(find "$h" | sort; cat "$h/.claude/settings.json")" = "$snap" ] && ok || no "second install changes nothing" "$out"
out="$(bash "$r/scripts/setup-install.sh" --pc --home "$h" 2>&1)"; rc=$?
[ "$rc" -eq 1 ] && has "$out" "MISSING  mine (agent)" && ok || no "without --shared a missing personal agent row fails" "$out"
echo '{"autoCompactWindow": 240000, "model": "opus"}' > "$h/.claude/settings.json"
out="$(bash "$r/scripts/setup-check.sh" --pc --shared --home "$h" 2>&1)"
has "$out" "present    pc.compact" && ok || no "a one-line settings file with the right value is present" "$out"

# A folder and a link the person made are kept; a wrong value is reported, not changed.
h="$tmp/home 2"; mkdir -p "$h/.claude/skills/build-flow" "$tmp/fork"; echo mine > "$h/.claude/skills/build-flow/SKILL.md"
ln -s "$tmp/fork" "$h/.claude/skills/grill-with-ui"
echo '{"autoCompactWindow": 100000}' > "$h/.claude/settings.json"
out="$(bash "$r/scripts/setup-install.sh" --pc --shared --home "$h" 2>&1)"; rc=$?
[ ! -L "$h/.claude/skills/build-flow" ] && [ "$(cat "$h/.claude/skills/build-flow/SKILL.md")" = mine ] && [ "$(ls -A "$h/.claude/skills/build-flow")" = SKILL.md ] && ok || no "a folder the person made is kept" "$out"
[ "$(readlink "$h/.claude/skills/grill-with-ui")" = "$tmp/fork" ] && ok || no "a link the person made is kept" "$out"
has "$out" "DIFFERENT  link.grill (script): a link to $tmp/fork" && has "$out" "DIFFERENT  link.build-flow (script): a copy that no longer matches" && ok || no "the person's own link and folder are reported as DIFFERENT" "$out"
grep -q '100000' "$h/.claude/settings.json" && ok || no "an existing compaction value is left alone" "$out"
[ "$rc" -eq 1 ] && has "$out" "DIFFERENT  pc.compact" && ok || no "another compaction value is reported as DIFFERENT" "$out"

h="$tmp/home 3"; mkdir -p "$h/.claude"; echo '{not json' > "$h/.claude/settings.json"
out="$(bash "$r/scripts/setup-install.sh" --pc --shared --home "$h" 2>&1)"
[ "$(cat "$h/.claude/settings.json")" = '{not json' ] && has "$out" "is not valid JSON" && [ ! -e "$h/.claude/settings.json.tmp-setup-install" ] && ok || no "an invalid settings file is not changed" "$out"

h="$tmp/home 4"; mkdir -p "$h/.claude/skills"; ln -s "$tmp/nowhere" "$h/.claude/skills/build-flow"
out="$(bash "$r/scripts/setup-check.sh" --pc --shared --home "$h" 2>&1)"
has "$out" "DIFFERENT  link.build-flow (script): a link that points nowhere" && ok || no "a dead link is DIFFERENT" "$out"
out="$(bash "$r/scripts/link-skills.sh" --home "$h" 2>&1)"
[ "$(readlink "$h/.claude/skills/build-flow")" = "$r/skills/adapted/build-flow" ] && [ ! -d "$h/prototypes" ] && ok || no "link-skills.sh relinks a dead link and does only the links" "$out"

# A system that cannot make links (Git Bash without Developer Mode): marked copies.
h="$tmp/home 5"; mkdir -p "$h"; stub ln 'exit 1'
out="$(bash "$r/scripts/setup-install.sh" --pc --shared --home "$h" 2>&1)"; rc=$?
[ "$rc" -eq 0 ] && [ -d "$h/.claude/skills/build-flow" ] && [ ! -L "$h/.claude/skills/build-flow" ] && [ -f "$h/.claude/skills/build-flow/.copied-by-setup-install" ] && has "$out" "present    link.build-flow" && ok || no "without links the skills are copied, marked and present" "$out"
echo changed > "$r/skills/adapted/build-flow/SKILL.md"
out="$(bash "$r/scripts/setup-check.sh" --pc --shared --home "$h" 2>&1)"
has "$out" "DIFFERENT  link.build-flow (script): a copy that no longer matches" && ok || no "a stale copy is DIFFERENT" "$out"
out="$(bash "$r/scripts/setup-install.sh" --pc --shared --home "$h" 2>&1)"; rc=$?
[ "$rc" -eq 0 ] && [ "$(cat "$h/.claude/skills/build-flow/SKILL.md")" = changed ] && ok || no "the install refreshes its own copies" "$out"
rm "$stubs/ln"

# Versions. Only the stub tools exist under these names.
hasline() { printf '%s\n' "$1" | grep -qxF -- "$2"; }
vrow() { r3="$(fixture "$1")"; { row vv "$2" machine person; row after cmd:bash machine person; } >> "$r3/SETUP.md"; out="$(bash "$r3/scripts/setup-check.sh" --pc --shared --home "$h" 2>&1)"; }
stub node 'echo v20.11.0'; vrow v1 cmd:node:22; hasline "$out" "DIFFERENT  vv (person): node is version 20.11, needs 22 or newer" && ok || no "an old major version is DIFFERENT" "$out"
stub node 'echo v22.3.0'; vrow v2 cmd:node:22; hasline "$out" "present    vv" && ok || no "the wanted major version is present" "$out"
stub git 'echo git version 2.39.5'; vrow v3 cmd:git:2.40; hasline "$out" "DIFFERENT  vv (person): git is version 2.39, needs 2.40 or newer" && ok || no "an old minor version is DIFFERENT" "$out"
stub git 'echo git version 2.43.0'; vrow v4 cmd:git:2.40; hasline "$out" "present    vv" && ok || no "a newer minor version is present" "$out"
stub git 'echo git version 3.1.0'; vrow v5 cmd:git:2.40; hasline "$out" "present    vv" && ok || no "a newer major version with a lower minor is present" "$out"
stub uv 'cat >/dev/null; echo uv 1.0'; vrow v6 cmd:uv:1; hasline "$out" "present    vv" && hasline "$out" "present    after" && ok || no "a tool that reads its input cannot swallow the rest of the rows" "$out"
stub python3 'exit 9'; stub python 'echo Python 3.12.1'; vrow v7 cmd:python3/python:3.10; hasline "$out" "present    vv" && ok || no "a first name with no readable version falls through to the second" "$out"
stub python 'exit 9'; vrow v8 cmd:python3/python:3.10; hasline "$out" "DIFFERENT  vv (person): could not read the version of python" && ok || no "no readable version under any name is DIFFERENT" "$out"

r2="$(fixture badmanifest)"; row z run:rm >> "$r2/SETUP.md"
bash "$r2/scripts/setup-check.sh" --pc --home "$h" >/dev/null 2>&1; [ $? -eq 2 ] && ok || no "machine mode exits 2 on a wrong manifest"

echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
