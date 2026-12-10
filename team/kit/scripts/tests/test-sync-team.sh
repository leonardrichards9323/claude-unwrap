#!/usr/bin/env bash
# Tests for the Home Repo's scripts/sync-team.sh (third adversarial review 2026-11-26, notes):
# it must never write through a symlink that a target repo carries.
# Home Repo only: skipped when scripts/sync-team.sh is not there (a code repo has no copy).
. "$(dirname "$0")/lib.sh"
home_repo="$(cd "$kit_scripts/../../.." && pwd)"
sync="$home_repo/scripts/sync-team.sh"
[ -f "$sync" ] || { echo "$(basename "$0"): skipped (no scripts/sync-team.sh here)"; exit 0; }
new_target() { tgt="$T/t$1"; mkdir -p "$tgt"; git init -q "$tgt"; }

# A repo's own CI jobs must never be lost (2026-11-27: a sync would have deleted a code repo's
# Postgres and front-end jobs). A gates.yml job the kit lacks stops the sync before any write.
new_target g1; mkdir -p "$tgt/.github/workflows"
printf 'name: gates\non: [pull_request]\njobs:\n  repo-checks:\n    runs-on: x\n  postgres:\n    runs-on: x\n' > "$tgt/.github/workflows/gates.yml"
cp "$tgt/.github/workflows/gates.yml" "$T/gates-before"
out=$(bash "$sync" "$tgt" 2>&1); rc=$?; [ $rc -ne 0 ] && ok || no "a gates.yml job the kit lacks did not stop the sync"
expect_has "$out" "postgres" "names the job that would be lost"
cmp -s "$tgt/.github/workflows/gates.yml" "$T/gates-before" && ok || no "the sync overwrote gates.yml anyway"
[ ! -d "$tgt/.claude" ] && ok || no "the sync wrote files before refusing"

# The kit's own jobs from before the fold into one job (repo-checks, secrets, semgrep; 2026-12-07)
# are not a repo's own: a target that still has them syncs, and gets the kit's one job.
new_target g4; mkdir -p "$tgt/.github/workflows"
printf 'name: gates\non: [pull_request]\njobs:\n  repo-checks:\n    runs-on: x\n  secrets:\n    runs-on: x\n  python:\n    runs-on: x\n  semgrep:\n    runs-on: x\n' > "$tgt/.github/workflows/gates.yml"
out=$(bash "$sync" "$tgt" 2>&1); expect_rc 0 $? "a target with the kit's retired jobs syncs"
cmp -s "$tgt/.github/workflows/gates.yml" "$kit_scripts/../.github/workflows/gates.yml" && ok || no "gates.yml is not the kit's after the sync"

# A repo's own dependabot.yml is kept; a missing one is created from the kit.
new_target g2; mkdir -p "$tgt/.github"; echo "version: 2 # mine" > "$tgt/.github/dependabot.yml"
out=$(bash "$sync" "$tgt" 2>&1); expect_rc 0 $? "a target with its own dependabot.yml syncs"
grep -q "# mine" "$tgt/.github/dependabot.yml" && ok || no "the sync overwrote the repo's dependabot.yml"
new_target g3; out=$(bash "$sync" "$tgt" 2>&1); expect_rc 0 $? "a plain target syncs"
[ -f "$tgt/.github/dependabot.yml" ] && ok || no "a missing dependabot.yml was not created"

# Symlinks need a file system and a Git Bash setting that allow them; skip the cases if not.
ln -s "$T" "$T/probe" 2>/dev/null; [ -L "$T/probe" ] || { echo "$(basename "$0"): skipped (this machine cannot make symlinks)"; exit 0; }


new_target 1; out=$(bash "$sync" "$tgt" 2>&1); expect_rc 0 $? "a plain target syncs"
[ -f "$tgt/scripts/merge-station.sh" ] && [ -f "$tgt/routines/learner.md" ] && ok || no "kit files were not copied"

# A file the kit writes is a symlink in the target, pointing outside the repo.
new_target 2; mkdir -p "$tgt/scripts"; echo keep > "$T/victim-file"; ln -s "$T/victim-file" "$tgt/scripts/check-repo.sh"
out=$(bash "$sync" "$tgt" 2>&1); rc=$?; [ $rc -ne 0 ] && ok || no "a symlinked file in the target did not stop the sync"
expect_has "$out" "symlink" "says why"
[ "$(cat "$T/victim-file")" = keep ] && ok || no "the sync wrote through a symlinked file"

# A folder the kit writes into is a symlink in the target.
new_target 3; mkdir -p "$T/victim-dir"; ln -s "$T/victim-dir" "$tgt/routines"
out=$(bash "$sync" "$tgt" 2>&1); rc=$?; [ $rc -ne 0 ] && ok || no "a symlinked folder in the target did not stop the sync"
[ -z "$(ls -A "$T/victim-dir")" ] && ok || no "the sync wrote through a symlinked folder"

# The same for .gitignore and GLOSSARY.md, which are written with a redirect.
new_target 4; echo keep > "$T/victim-ignore"; ln -s "$T/victim-ignore" "$tgt/.gitignore"
out=$(bash "$sync" "$tgt" 2>&1); rc=$?; [ $rc -ne 0 ] && ok || no "a symlinked .gitignore did not stop the sync"
[ "$(cat "$T/victim-ignore")" = keep ] && ok || no "the sync wrote through a symlinked .gitignore"
finish
