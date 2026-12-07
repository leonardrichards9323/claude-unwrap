#!/usr/bin/env bash
# Tests for ticket-ship-check.sh, the Ship station's structural check on ticket/ pull
# requests (third adversarial review 2026-11-26, finding 2).
. "$(dirname "$0")/lib.sh"
mkdir "$T/r"; cd "$T/r" || exit 1; git init -q
mkdir -p scripts app tests/helpers
cp "$kit_scripts/ticket-ship-check.sh" scripts/ 2>/dev/null || echo 'exit 0' > scripts/ticket-ship-check.sh
printf '%s\n' 'test-command: true' 'gate-command: true' 'acceptance-folder: tests/acceptance' 'protected-paths: tests/helpers/ app/settings.py' 'auto-merge-tickets: on' > stations.md
echo 'x = 1' > app/core.py; echo 'y = 1' > app/settings.py; echo base > README
git add -A; git commit -qm A; A=$(git rev-parse HEAD)
chk() { bash -c "$(git cat-file blob "$1:scripts/ticket-ship-check.sh")" ticket-ship-check.sh "$1" "$2" 2>&1; }
f="$T/f"; echo 'x = 2' > "$f"

h=$(commit_with $A -- "100644,app/core.py,$f" "100644,app/new.py,$f"); out=$(chk $A $h); expect_rc 0 $? "plain product change"
expect_has "$out" "Ticket diff clear" "says clear"
for p in conftest.py tests/unit/conftest.py pytest.ini .pytest.ini pytest.toml pyproject.toml setup.cfg setup.py tox.ini .gitattributes .gitmodules \
         .github/workflows/gates.yml scripts/check-repo.sh stations.md standards/rules.d/x.rule .claude/settings.json .claude/agents/merger.md \
         AGENTS.md CLAUDE.md app/CLAUDE.md routines/merger.md docs/agents/graph.md skills/x/SKILL.md team/TEAM.md lessons/x.md \
         .Claude/settings.json .GITHUB/workflows/x.yml tests/helpers/fake.py app/settings.py corrections/capture-correction.sh; do
  h=$(commit_with $A -- "100644,$p,$f"); out=$(chk $A $h); expect_rc 1 $? "protected path $p"; expect_has "$out" "$p" "names $p"
done
h=$(commit_with $A -- "100644,app/core.py,DELETE"); chk $A $h >/dev/null; expect_rc 0 $? "deleting a plain file"
h=$(commit_with $A -- "100644,stations.md,DELETE"); chk $A $h >/dev/null; expect_rc 1 $? "deleting a protected file"
h=$(commit_with $A -- "120000,app/link,$f"); chk $A $h >/dev/null; expect_rc 1 $? "symlink"

# Criss-cross: the head hides a revert of a protected file from a one-merge-base diff.
git checkout -q -b fix; echo 'hardened' > scripts/check-repo.sh; git add -A; git commit -qm 'S: harden gate'; S=$(git rev-parse HEAD)
git checkout -q main; echo more > other.txt; git add -A; git commit -qm P; P=$(git rev-parse HEAD)
git merge -q --no-ff fix -m merge; B=$(git rev-parse HEAD)
h=$(commit_with $P $S -- "100644,app/core.py,$f"); out=$(chk $B $h); expect_rc 1 $? "criss-cross head is refused"
c1=$(commit_with $B -- "100644,app/core.py,$f"); m=$(git commit-tree "$(git rev-parse "$c1^{tree}")" -p $c1 -p $P -m merge)
out=$(chk $B $m); expect_rc 1 $? "merge commit in the pull request"; expect_has "$out" "merge commit" "says why"
# A head behind the base is fine when the merge is clean and touches nothing protected.
h=$(commit_with $P -- "100644,app/core.py,$f"); chk $B $h >/dev/null; expect_rc 0 $? "head behind the base, clean merge"
# A conflict with the base is refused.
git checkout -q main; echo 'x = 3' > app/core.py; git commit -qam 'main edits core'; B2=$(git rev-parse HEAD)
h=$(commit_with $P -- "100644,app/core.py,$f"); chk $B2 $h >/dev/null; expect_rc 1 $? "merge conflict"
chk $B2 main >/dev/null; expect_rc 1 $? "a branch name is not accepted"

# Fourth round (verification, 2026-11-26): the longer default list, .claude/ at any depth,
# file-name patterns, and names Git would print quoted.
e=$(printf '\303\251')
for p in GNUmakefile .mcp.json CLAUDE.local.md app/.claude/settings.json app/sub/.claude/skills/x/SKILL.md package.json web/package.json \
         web/package-lock.json yarn.lock pnpm-lock.yaml jest.config.js web/vitest.config.ts vite.config.ts .eslintrc .eslintrc.json eslint.config.mjs \
         tsconfig.json tsconfig.build.json .prettierrc prettier.config.js .npmrc requirements.txt requirements-dev.txt app/requirements_test.txt \
         .flake8 mypy.ini .coveragerc .pylintrc .bandit .gitleaks.toml .gitleaksignore .envrc .devcontainer/devcontainer.json .vscode/tasks.json \
         CODING_STANDARDS.md GLOSSARY.md; do
  h=$(commit_with $B2 -- "100644,$p,$f"); out=$(chk $B2 $h); expect_rc 1 $? "protected path $p"; expect_has "$out" "$p" "names $p"
done
for p in ".github/workflows/$e.yml" "scripts/$e.sh" "app/$e/conftest.py"; do
  h=$(commit_with $B2 -- "100644,$p,$f"); out=$(chk $B2 $h); expect_rc 1 $? "protected path with a non-ASCII name"
  expect_has "$out" "unusual characters" "a non-ASCII path is described, not printed"
done
# Near misses stay free: the patterns match file names, not parts of other names.
for p in app/requirements.py app/tsconfig.py docs/claude/notes.md app/package.json.md app/my.claude/x.py app/jest_config.js app/vscode/x.py; do
  h=$(commit_with $B2 -- "100644,$p,$f"); chk $B2 $h >/dev/null; expect_rc 0 $? "not protected: $p"
done
# A protected-paths entry may hold "*" in a file name and "**/" before a folder, nothing else.
git checkout -q main; printf '%s\n' 'protected-paths: *.cfg **/secrets/' 'auto-merge-tickets: on' > stations.md; git commit -qam 'star entries'; B5=$(git rev-parse HEAD)
h=$(commit_with $B5 -- "100644,app/x.cfg,$f"); chk $B5 $h >/dev/null; expect_rc 1 $? "a *.cfg entry protects app/x.cfg"
h=$(commit_with $B5 -- "100644,app/deep/secrets/k.txt,$f"); chk $B5 $h >/dev/null; expect_rc 1 $? "a **/secrets/ entry protects it at any depth"
h=$(commit_with $B5 -- "100644,app/x.py,$f"); chk $B5 $h >/dev/null; expect_rc 0 $? "other files stay free"
# "**/" before a file name means that file name anywhere (fifth review: it used to match nothing).
printf '%s\n' 'protected-paths: **/helpers.py' 'auto-merge-tickets: on' > stations.md; git commit -qam 'deep file entry'; B7=$(git rev-parse HEAD)
h=$(commit_with $B7 -- "100644,app/helpers.py,$f"); chk $B7 $h >/dev/null; expect_rc 1 $? "a **/helpers.py entry protects app/helpers.py"
h=$(commit_with $B7 -- "100644,helpers.py,$f"); chk $B7 $h >/dev/null; expect_rc 1 $? "and helpers.py at the root"
h=$(commit_with $B7 -- "100644,app/my_helpers.py,$f"); chk $B7 $h >/dev/null; expect_rc 0 $? "but not my_helpers.py"
printf '%s\n' 'protected-paths: **/app/helpers.py' 'auto-merge-tickets: on' > stations.md; git commit -qam 'deep path entry'; B8=$(git rev-parse HEAD)
h=$(commit_with $B8 -- "100644,app/x.py,$f"); out=$(chk $B8 $h); expect_rc 1 $? "a **/ before a path with a folder is refused"; expect_has "$out" "plain relative path" "says why"
printf '%s\n' 'protected-paths: app/*.cfg' 'auto-merge-tickets: on' > stations.md; git commit -qam 'bad entry'; B6=$(git rev-parse HEAD)
h=$(commit_with $B6 -- "100644,app/x.py,$f"); out=$(chk $B6 $h); expect_rc 1 $? "a star inside a path entry is refused"; expect_has "$out" "plain relative path" "says why"

# The switch: automatic merging of ticket pull requests is off unless the BASE copy of
# stations.md says "auto-merge-tickets: on" on exactly one line. Off means exit 4, never 0.
sw() { printf '%s\n' 'test-command: true' "$@" > stations.md; git commit -qam "switch $*"; git rev-parse HEAD; }
b=$(sw); h=$(commit_with $b -- "100644,app/x.py,$f"); out=$(chk $b $h); expect_rc 4 $? "no switch line means off"
expect_has "$out" "Ticket diff clear" "still reports the files are clear"; expect_has "$out" "auto-merge-tickets: off" "says the switch is off"
expect_has "$out" "the owner merges" "says who merges"
b=$(sw 'auto-merge-tickets: off'); h=$(commit_with $b -- "100644,app/x.py,$f"); chk $b $h >/dev/null; expect_rc 4 $? "off is off"
b=$(sw 'auto-merge-tickets: ON'); h=$(commit_with $b -- "100644,app/x.py,$f"); chk $b $h >/dev/null; expect_rc 4 $? "ON in capitals is not on"
b=$(sw 'auto-merge-tickets: on please'); h=$(commit_with $b -- "100644,app/x.py,$f"); chk $b $h >/dev/null; expect_rc 4 $? "any other value is off"
b=$(sw 'auto-merge-tickets: on' 'auto-merge-tickets: off'); h=$(commit_with $b -- "100644,app/x.py,$f"); chk $b $h >/dev/null; expect_rc 4 $? "two lines are off"
b=$(sw ' auto-merge-tickets: on'); h=$(commit_with $b -- "100644,app/x.py,$f"); chk $b $h >/dev/null; expect_rc 4 $? "an indented line is not read"
b=$(sw 'auto-merge-tickets: on'); h=$(commit_with $b -- "100644,app/x.py,$f"); out=$(chk $b $h); expect_rc 0 $? "one line saying on is on"
expect_has "$out" "auto-merge-tickets: on" "says the switch is on"
h=$(commit_with $b -- "100644,conftest.py,$f"); chk $b $h >/dev/null; expect_rc 1 $? "on does not clear a protected path"
# The head cannot switch it on for itself: stations.md is read from the base, and changing it is refused.
b=$(sw); echo 'auto-merge-tickets: on' > "$T/on"; h=$(commit_with $b -- "100644,stations.md,$T/on" "100644,app/x.py,$f")
chk $b $h >/dev/null; expect_rc 1 $? "a head that adds the switch line is refused"
# No stations.md at all (the Home Repo): off.
git rm -q stations.md; git commit -qm 'no stations'; b=$(git rev-parse HEAD)
h=$(commit_with $b -- "100644,app/x.py,$f"); chk $b $h >/dev/null; expect_rc 4 $? "no stations.md means off"
finish
