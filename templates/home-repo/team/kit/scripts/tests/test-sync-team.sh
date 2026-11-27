#!/usr/bin/env bash
# Tests for the Home Repo's scripts/sync-team.sh (third adversarial review 2026-11-26, notes):
# it must never write through a symlink that a target repo carries.
# Home Repo only: skipped when scripts/sync-team.sh is not there (a code repo has no copy).
. "$(dirname "$0")/lib.sh"
home_repo="$(cd "$kit_scripts/../../.." && pwd)"
sync="$home_repo/scripts/sync-team.sh"
[ -f "$sync" ] || { echo "$(basename "$0"): skipped (no scripts/sync-team.sh here)"; exit 0; }
# Symlinks need a file system and a Git Bash setting that allow them; skip the cases if not.
ln -s "$T" "$T/probe" 2>/dev/null; [ -L "$T/probe" ] || { echo "$(basename "$0"): skipped (this machine cannot make symlinks)"; exit 0; }

new_target() { tgt="$T/t$1"; mkdir -p "$tgt"; git init -q "$tgt"; }

new_target 1; out=$(bash "$sync" "$tgt" 2>&1); expect_rc 0 $? "a plain target syncs"
[ -f "$tgt/scripts/merge-station.sh" ] && [ -f "$tgt/routines/merger.md" ] && ok || no "kit files were not copied"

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
