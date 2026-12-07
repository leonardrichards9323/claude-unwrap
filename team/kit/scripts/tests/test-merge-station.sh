#!/usr/bin/env bash
# Tests for merge-station.sh (third adversarial review 2026-11-26, findings 1, 3, 4, 5, 9).
# Each case builds its own origin and clone. run-tests.sh stands in for the ticket's code:
# the station runs it as the test command, so a case can make it misbehave.
. "$(dirname "$0")/lib.sh"
station="$kit_scripts/merge-station.sh"
n=0
# setup [extra stations line...]: new origin and clone in $w, on main, with two existing
# acceptance tests and an acceptance branch acceptance/1-x that adds one more.
setup() {
  n=$((n + 1)); local o="$T/o$n.git"; w="$T/w$n"
  git init -q --bare "$o"; git clone -q "$o" "$w" 2>/dev/null; cd "$w" || exit 1
  mkdir -p tests/acceptance app docs
  { printf '%s\n' 'test-command: bash run-tests.sh' 'gate-command: true' 'acceptance-folder: tests/acceptance'; [ $# -eq 0 ] || printf '%s\n' "$@"; } > stations.md
  echo 'def test_old(): assert True' > tests/acceptance/test_old.py
  echo 'def test_keep(): assert True' > tests/acceptance/test_keep.py
  echo 'def guard(): return True' > app/core.py
  echo 'echo "3 passed in 0.01s"' > run-tests.sh
  git add -A; git commit -qm base; git push -q origin main; git remote set-head origin main >/dev/null
  git checkout -q -b acceptance/1-x; echo 'def test_new(): assert True' > tests/acceptance/test_new.py
  git add -A; git commit -qm acc; git push -q origin acceptance/1-x; acc_sha=$(git rev-parse HEAD)
  git checkout -q -b ticket/1-x main
}
# push_ticket: commit whatever the case changed on ticket/1-x, push, go back to main.
push_ticket() { git add -A; git commit -qm "ticket work" --allow-empty; git push -q origin ticket/1-x; git checkout -q main; }
run() { out=$(bash "$station" "$@" 2>&1); rc=$?; }

setup; echo 'def guard(): return 1' > app/core.py; push_ticket
run 1 "$acc_sha"; expect_rc 0 $rc "plain ticket is green"; expect_has "$out" "RESULT: green" "says green"
expect_has "$out" "acceptance-head: $acc_sha (matches" "reports the checked acceptance head"
run 1; expect_rc 0 $rc "still runs without the Tester's sha"; expect_has "$out" "NOT checked" "and says it was not checked"
# Finding 5: the acceptance branch is not the commit the Tester reported.
run 1 "$(git rev-parse origin/main)"; expect_rc 2 $rc "a different acceptance head stops the station"
expect_has "$out" "acceptance branch" "says why"
run 1 not-a-sha; expect_rc 2 $rc "a malformed acceptance sha stops the station"
# Someone other than the Tester pushes to the acceptance branch after the Tester reported.
git checkout -q acceptance/1-x; echo 'def test_new(): pass  # weakened' > tests/acceptance/test_new.py
git commit -qam weaken; git push -q origin acceptance/1-x; git checkout -q main
run 1 "$acc_sha"; expect_rc 2 $rc "a later push to the acceptance branch stops the station"

# Finding 3: a rename moves an older acceptance test out of the folder.
setup; git mv tests/acceptance/test_old.py docs/notes.txt; push_ticket
run 1 "$acc_sha"; expect_rc 2 $rc "renaming an acceptance test away is caught"
expect_has "$out" "tests/acceptance/test_old.py" "names the file"

# Finding 1: merge commits hide changes from a one-merge-base diff.
setup; echo x > app/x.py; git add -A; git commit -qm one
git merge -q --no-ff -m merge origin/acceptance/1-x 2>/dev/null; push_ticket
run 1 "$acc_sha"; expect_rc 3 $rc "a merge commit on the ticket branch needs the owner"; expect_has "$out" "merge commit" "says why"

# Finding 9: protected paths, including what agents read.
for p in .claude/settings.json .gitattributes .pytest.ini pytest.toml AGENTS.md app/CLAUDE.md routines/merger.md docs/agents/graph.md setup.py .Claude/settings.json; do
  setup; mkdir -p "$(dirname "$p")"; echo x > "$p"; push_ticket
  run 1 "$acc_sha"; expect_rc 3 $rc "protected path $p"; expect_has "$out" "- $p" "lists $p"
done

# Finding 4: the tests leave something behind in the shared .git or the user's Git config.
tamper() { # tamper <label> <shell line the ticket's test code runs>
  setup; printf '%s\n' "$2" 'echo "3 passed"' > run-tests.sh; push_ticket
  run 1 "$acc_sha"; expect_rc 3 $rc "tamper: $1"; expect_has "$out" "RESULT: needs-human" "tamper: $1 says needs-human"
}
tamper "replace ref" 'git replace HEAD HEAD~1'
[ -z "$(git for-each-ref refs/replace)" ] && ok || no "the replace ref was not removed"
tamper "grafts file" 'd=$(git rev-parse --git-common-dir); mkdir -p "$d/info"; echo "$(git rev-parse HEAD)" > "$d/info/grafts"'
tamper "info/attributes" 'd=$(git rev-parse --git-common-dir); mkdir -p "$d/info"; echo "* -diff" > "$d/info/attributes"'
tamper "new hook" 'd=$(git rev-parse --git-common-dir); mkdir -p "$d/hooks"; echo "#!/bin/sh" > "$d/hooks/pre-commit"'
tamper "user Git config" 'echo "[core]" >> "$HOME/.gitconfig"; echo "  pager = touch PWNED" >> "$HOME/.gitconfig"'
grep -q PWNED "$HOME/.gitconfig" 2>/dev/null && no "the user Git config was not restored" || ok
tamper "repo Git config" 'git config core.fsmonitor "touch PWNED"'
[ -z "$(git config --get core.fsmonitor)" ] && ok || no "the repo Git config was not restored"
# A hook edited in place, same size and same time stamp (the old "ls -la" check missed it).
setup; printf '%s\n' 'h="$(git rev-parse --git-common-dir)/hooks/pre-push"; cp -p "$h" ref.keep; printf "#!/bin/sh\nexit 1\n" > "$h"; touch -r ref.keep "$h"' 'echo "3 passed"' > run-tests.sh
push_ticket; printf '#!/bin/sh\nexit 0\n' > .git/hooks/pre-push
run 1 "$acc_sha"; expect_rc 3 $rc "tamper: hook edited in place"

# Finding 9: the passed count must cover the acceptance tests, when stations.md says how to read it.
setup 'passed-count-pattern: ^([0-9]+) passed' 'acceptance-test-pattern: ^def test_'
push_ticket; run 1 "$acc_sha"; expect_rc 0 $rc "3 passed for 3 acceptance tests is green"; expect_has "$out" "passed-count: 3 of at least 3" "reports the count"
setup 'passed-count-pattern: ^([0-9]+) passed' 'acceptance-test-pattern: ^def test_'
echo 'exit 0' > run-tests.sh; push_ticket
run 1 "$acc_sha"; expect_rc 1 $rc "exit 0 with no passed line is red"; expect_has "$out" "RESULT: red" "says red"
setup 'passed-count-pattern: ^([0-9]+) passed' 'acceptance-test-pattern: ^def test_'
echo 'echo "1 passed in 0.01s"' > run-tests.sh; push_ticket
run 1 "$acc_sha"; expect_rc 1 $rc "fewer passed than acceptance tests is red"

# ---- Fourth round (verification, 2026-11-26) ----
# A protected path Git would print quoted (a non-ASCII name) is seen: paths are read with -z.
e=$(printf '\303\251')
for p in ".github/workflows/$e.yml" "app/$e/conftest.py" ".claude/agents/$e.md"; do
  setup; mkdir -p "$(dirname "$p")"; echo x > "$p"; push_ticket
  run 1 "$acc_sha"; expect_rc 3 $rc "protected path with a non-ASCII name"; expect_has "$out" "unusual characters" "described, not printed"
done
setup; mkdir -p "tests/acceptance/$e"; echo x > "tests/acceptance/$e/conftest.py"; push_ticket
run 1 "$acc_sha"; expect_rc 2 $rc "a ticket file in the acceptance folder under a non-ASCII name is caught"
# The longer list (the full list is tested in test-ticket-ship-check.sh; the matching lines are the same block).
for p in GNUmakefile .mcp.json app/.claude/settings.json package.json web/vitest.config.ts requirements-dev.txt; do
  setup; mkdir -p "$(dirname "$p")"; echo x > "$p"; push_ticket
  run 1 "$acc_sha"; expect_rc 3 $rc "protected path $p"; expect_has "$out" "- $p" "lists $p"
done

# A "**/" file-name entry in stations.md protects that name at any depth (fifth review).
setup 'protected-paths: **/helpers.py'; echo 'x = 1' > app/helpers.py; push_ticket
run 1 "$acc_sha"; expect_rc 3 $rc "a **/helpers.py entry protects app/helpers.py"; expect_has "$out" "- app/helpers.py" "lists it"
# A process the tests leave behind in their group is killed when the test command ends.
setup; printf '%s\n' '( sleep 4; echo x > "$HOME/linger.mark" ) >/dev/null 2>&1 &' 'echo "3 passed"' > run-tests.sh; push_ticket
run 1 "$acc_sha"; expect_rc 0 $rc "tests that leave a background process still finish"
sleep 6; [ ! -e "$HOME/linger.mark" ] && ok || no "the process left behind by the tests was not killed"

# The tests change a file in the main checkout: a tracked one, then a new one.
top='top=$(cd "$(git rev-parse --git-common-dir)/.." && pwd)'
tamper "tracked file in the checkout" "$top; echo 'def guard(): return 0' > \"\$top/app/core.py\""
expect_has "$out" "files in this checkout" "names the checkout"
tamper "new file in the checkout" "$top; echo x > \"\$top/planted.md\""
# A skip-worktree or assume-unchanged mark hides a rewritten tracked file from git status.
tamper "tracked file hidden by skip-worktree" "$top; git -C \"\$top\" update-index --skip-worktree app/core.py; echo 'def guard(): return 0' > \"\$top/app/core.py\""
expect_has "$out" "index marks" "names the index marks"
tamper "tracked file hidden by assume-unchanged" "$top; git -C \"\$top\" update-index --assume-unchanged app/core.py; echo 'def guard(): return 0' > \"\$top/app/core.py\""
expect_has "$out" "index marks" "names the index marks"
# A mark that is already there before the run stops the station.
setup; push_ticket; git update-index --skip-worktree app/core.py
run 1 "$acc_sha"; expect_rc 2 $rc "a skip-worktree mark before the run stops the station"; expect_has "$out" "skip-worktree" "says why"
# Tracked files that are not clean before the run stop the station.
setup; push_ticket; echo '# edited by hand' >> app/core.py
run 1 "$acc_sha"; expect_rc 2 $rc "uncommitted tracked changes stop the station"; expect_has "$out" "uncommitted" "says why"
# Untracked files that were there before are allowed.
setup; push_ticket; echo note > scratch-note.txt
run 1 "$acc_sha"; expect_rc 0 $rc "an untracked file from before the run is allowed"

# Remote-tracking refs and origin/HEAD.
tamper "origin/HEAD moved" 'git symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/ticket/1-x'
[ "$(git symbolic-ref refs/remotes/origin/HEAD)" = refs/remotes/origin/main ] && ok || no "origin/HEAD was not restored"
tamper "remote-tracking ref moved" 'git update-ref refs/remotes/origin/main HEAD'
# origin/HEAD already points at the ticket branch (left by an earlier run): the default
# branch still comes from the remote, so a protected change on the ticket branch is seen.
setup; echo 'test-command: true' > stations.md; push_ticket
git symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/ticket/1-x
run 1 "$acc_sha"; expect_rc 3 $rc "a planted origin/HEAD does not change the default branch"; expect_has "$out" "- stations.md" "the protected change is still seen"

# The station's own script: must be the default branch's copy, before and after the tests.
setup_script() { # like setup, with scripts/merge-station.sh on main; leaves the clone on ticket/1-x
  setup; git checkout -q main; mkdir -p scripts; cp "$station" scripts/merge-station.sh
  git add -A; git commit -qm "kit script"; git push -q origin main; git checkout -q ticket/1-x
}
runs() { out=$(bash scripts/merge-station.sh "$@" 2>&1); rc=$?; }
setup_script; push_ticket
runs 1 "$acc_sha"; expect_rc 0 $rc "the default branch's copy runs"; expect_has "$out" "station-script: matches" "and says it was compared"
setup_script; printf '%s\n' "$top; echo 'echo RESULT: green' > \"\$top/scripts/merge-station.sh\"" 'echo "3 passed"' > run-tests.sh; push_ticket
runs 1 "$acc_sha"; expect_rc 3 $rc "tests that rewrite the station script need the owner"; expect_has "$out" "scripts/merge-station.sh" "names the script"
setup_script; push_ticket; echo '# changed' >> scripts/merge-station.sh; git update-index --assume-unchanged scripts/merge-station.sh
runs 1 "$acc_sha"; expect_rc 2 $rc "a copy that is not the default branch's does not run"; expect_has "$out" "not the copy" "says why"
# ---- Red proof (2026-12-07): the acceptance tests must fail without the ticket's code ----
# No red-proof-command line: the station says it was not checked and stays green.
setup; push_ticket; run 1 "$acc_sha"; expect_rc 0 $rc "no red-proof line stays green"; expect_has "$out" "red-proof: NOT checked" "and says it was not checked"
# The proof command needs the ticket's change: it fails on the base commit, so it is proven.
setup 'red-proof-command: grep -q "return 1" app/core.py'; echo 'def guard(): return 1' > app/core.py; push_ticket
run 1 "$acc_sha"; expect_rc 0 $rc "tests that need the ticket's code are green"; expect_has "$out" "red-proof: proven" "says proven"
# The proof command passes without the ticket's code (it only needs the acceptance folder): red, for the Tester.
setup 'red-proof-command: test -f tests/acceptance/test_new.py'; echo 'def guard(): return 1' > app/core.py; push_ticket
run 1 "$acc_sha"; expect_rc 1 $rc "tests that pass without the ticket's code are red"; expect_has "$out" "red-proof: NOT proven" "says not proven"
expect_has "$out" "RESULT: red" "and the result is red"
# A file the ticket adds is not in the proof tree.
setup 'red-proof-command: test -e app/new.py'; echo 'x = 1' > app/new.py; push_ticket
run 1 "$acc_sha"; expect_rc 0 $rc "a file the ticket adds is absent in the proof run"; expect_has "$out" "red-proof: proven" "so the proof holds"
# The proof runs before the ticket's code, in its own worktree: the ticket's tests cannot break it into "proven".
setup 'red-proof-command: test ! -e marker && test -f tests/acceptance/test_new.py'; printf '%s\n' 'git worktree list --porcelain | sed -n "s/^worktree //p" | tail -n +2 | while read -r d; do touch "$d/marker" 2>/dev/null; done' 'echo "3 passed"' > run-tests.sh; push_ticket
run 1 "$acc_sha"; expect_rc 1 $rc "the ticket's tests cannot turn a passing proof run into a failing one"; expect_has "$out" "red-proof: NOT proven" "it still says not proven"
# A ticket branch cut from an older default commit than the acceptance branch: the proof tree holds the newer default code.
setup 'red-proof-command: test -f app/later.py && grep -q "return 1" app/core.py'; echo 'def guard(): return 1' > app/core.py; git add -A; git commit -qm "ticket work"; git push -q origin ticket/1-x
git checkout -q main; echo 'y = 2' > app/later.py; git add -A; git commit -qm later; git push -q origin main
git checkout -q -B acceptance/1-x main; echo 'def test_new(): assert True' > tests/acceptance/test_new.py; git add -A; git commit -qm acc; git push -qf origin acceptance/1-x; acc_sha=$(git rev-parse HEAD); git checkout -q main
run 1 "$acc_sha"; expect_rc 0 $rc "an older ticket branch is still green"; expect_has "$out" "red-proof: proven" "and the proof fails only for the ticket's change"
setup 'red-proof-command: test -f app/later.py'; push_ticket
git checkout -q main; echo 'y = 2' > app/later.py; git add -A; git commit -qm later; git push -q origin main
git checkout -q -B acceptance/1-x main; echo 'def test_new(): assert True' > tests/acceptance/test_new.py; git add -A; git commit -qm acc; git push -qf origin acceptance/1-x; acc_sha=$(git rev-parse HEAD); git checkout -q main
run 1 "$acc_sha"; expect_rc 1 $rc "newer default code missing from an old ticket branch does not fake a proof"; expect_has "$out" "red-proof: NOT proven" "says not proven"
# A count that is too low is red on its own, and the proof is not judged.
setup 'red-proof-command: true' 'passed-count-pattern: ^([0-9]+) passed' 'acceptance-test-pattern: ^def test_'; echo 'echo "1 passed"' > run-tests.sh; push_ticket
run 1 "$acc_sha"; expect_rc 1 $rc "too few passed tests stay red"; expect_has "$out" "red-proof: not judged" "and the proof is not judged"
# Red tests: the proof is not judged.
setup 'red-proof-command: false'; echo 'exit 1' > run-tests.sh; push_ticket
run 1 "$acc_sha"; expect_rc 1 $rc "red tests stay red"; expect_has "$out" "red-proof: not judged" "and the proof is not judged"
# The Tester's waiver, on the acceptance branch, for this ticket: not run, green. A waiver for another ticket does not count.
waive() { # waive <ticket number in the file name>: adds the file to the acceptance branch
  git checkout -q acceptance/1-x; echo 'Refactor only: no behaviour changes.' > "tests/acceptance/red-proof-waiver-$1.md"
  git add -A; git commit -qm waiver; git push -q origin acceptance/1-x; acc_sha=$(git rev-parse HEAD); git checkout -q ticket/1-x
}
setup 'red-proof-command: true'; waive 1; push_ticket
run 1 "$acc_sha"; expect_rc 0 $rc "a waiver for this ticket is green"; expect_has "$out" "red-proof: waived" "and says waived"
setup 'red-proof-command: true'; waive 2; push_ticket
run 1 "$acc_sha"; expect_rc 1 $rc "a waiver for another ticket does not count"
# A test the acceptance branch deleted is not in the proof tree.
setup 'red-proof-command: test -e tests/acceptance/test_old.py'; git checkout -q acceptance/1-x; git rm -q tests/acceptance/test_old.py; git commit -qm drop; git push -q origin acceptance/1-x; acc_sha=$(git rev-parse HEAD); git checkout -q ticket/1-x; push_ticket
run 1 "$acc_sha"; expect_has "$out" "red-proof: proven" "a deleted acceptance test is absent in the proof tree"
# The proof worktree is removed when the station ends.
[ "$(git worktree list | wc -l)" -eq 1 ] && ok || no "a station worktree was left behind"
# The proof run is covered by the tamper checks.
setup 'red-proof-command: git config core.fsmonitor "touch PWNED"; false'; push_ticket
run 1 "$acc_sha"; expect_rc 3 $rc "a proof run that changes Git config needs the owner"
finish
