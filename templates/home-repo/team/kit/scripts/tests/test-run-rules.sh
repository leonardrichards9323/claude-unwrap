#!/usr/bin/env bash
# Tests for run-rules.sh (third adversarial review 2026-11-26, findings 6, 7, 8).
. "$(dirname "$0")/lib.sh"
runner="$kit_scripts/run-rules.sh"
v() { bash "$runner" --validate-stdin standards/rules.d/x.rule < "$1" 2>&1; }

good=$(rule_file good 'id: new-one' 'message: m' 'paths: app/*.py' 'forbid: zzz' 'lesson: 2026-11-26-a')
out=$(v "$good"); expect_rc 0 $? "a plain rule is valid"; expect_has "$out" "new-one" "valid rule prints its id"

# Finding 7: forbid and require in one rule, in either order, adjacent or not.
f=$(rule_file both1 'id: both' 'message: m' 'paths: docs/*.md' 'forbid: password' 'require: .' 'lesson: 2026-11-26-a')
out=$(v "$f"); expect_rc 1 $? "forbid then require is rejected"; expect_has "$out" "both forbid and require" "says why"
f=$(rule_file both2 'id: both' 'message: m' 'require: .' 'forbid: password' 'paths: docs/*.md' 'lesson: 2026-11-26-a')
v "$f" >/dev/null; expect_rc 1 $? "require then forbid is rejected"
f=$(rule_file both3 'id: both' 'forbid: password' 'message: m' 'require: .' 'paths: docs/*.md' 'lesson: 2026-11-26-a')
v "$f" >/dev/null; expect_rc 1 $? "forbid and require apart are rejected"

# Finding 6: a rule may not point at standards/, and slow regular expressions are refused.
f=$(rule_file std 'id: std' 'message: m' 'paths: standards/rules.d/*.rule' 'forbid: bbb[-]token' 'lesson: 2026-11-26-a')
out=$(v "$f"); expect_rc 1 $? "paths under standards/ is rejected"; expect_has "$out" "standards" "says why"
for re in '(((a{1,255}){1,255}){1,255})' '((a{1,100}){1,100}){1,100}' 'a{32767}' 'a{51}' 'a{1,999}' '(ab){3}' 'a{2}{2}' '(((((a{1,9}){1,9}){1,9}){1,9}){1,9}){1,9}'; do
  f=$(rule_file slow 'id: slow' 'message: m' 'paths: app/*.py' "forbid: $re" 'lesson: 2026-11-26-a')
  s=$(date +%s); out=$(v "$f"); rc=$?; e=$(date +%s)
  expect_rc 1 $rc "regex $re is rejected"
  [ $((e - s)) -le 8 ] && ok || no "regex $re took $((e - s)) s to reject"
done
f=$(rule_file fine 'id: fine' 'message: m' 'paths: app/*.py' 'forbid: [0-9]{3}-[0-9]{2,4}' 'lesson: 2026-11-26-a')
v "$f" >/dev/null; expect_rc 0 $? "small repetition counts are allowed"

# Applying rules: a repo with the runner, read from the index (blobs), never the working tree.
mkdir "$T/r"; cd "$T/r" || exit 1; git init -q
mkdir -p scripts standards/rules.d docs tests
cp "$runner" scripts/run-rules.sh
echo 'hello' > docs/a.md
printf '%s\n' 'id: nopw' 'message: no passwords in docs' 'paths: docs/*.md' 'forbid: password' 'lesson: 2026-11-26-a' > standards/rules.d/nopw.rule
git add -A; out=$(bash scripts/run-rules.sh 2>&1); expect_rc 0 $? "clean repo passes"
echo 'password = "hunter2"' > docs/a.md; git add -A
out=$(bash scripts/run-rules.sh 2>&1); expect_rc 1 $? "forbidden text fails"; expect_has "$out" "docs/a.md:1" "names file and line"
# Finding 8: .gitattributes re-encodes the working copy; the committed bytes still count.
git commit -qm one; echo 'docs/a.md working-tree-encoding=UTF-16LE' > .gitattributes; git add -A; git commit -qm attr
git clone -q "$T/r" "$T/fresh" 2>/dev/null
out=$(cd "$T/fresh" && bash scripts/run-rules.sh 2>&1); expect_rc 1 $? "a .gitattributes encoding does not hide the text"
# The working copy alone does not count either way: only what is in the index.
echo 'clean now' > docs/a.md; out=$(bash scripts/run-rules.sh 2>&1); expect_rc 1 $? "an unstaged fix does not pass"
git add -A; out=$(bash scripts/run-rules.sh 2>&1); expect_rc 0 $? "the staged fix passes"

# Finding 6: files under standards/ are never matched, whatever the glob (two rules cannot fail each other).
printf '%s\n' 'id: wide' 'message: bbb-token' 'paths: **' 'forbid: bbb[-]token' 'lesson: 2026-11-26-a' > standards/rules.d/wide.rule
git add -A; out=$(bash scripts/run-rules.sh 2>&1); expect_rc 0 $? "a wide glob does not read standards/"
# A rule file already in the repo that breaks the new limits fails the run (fail closed).
printf '%s\n' 'id: old-both' 'message: m' 'paths: docs/*.md' 'forbid: zzz' 'require: .' 'lesson: 2026-11-26-a' > standards/rules.d/old-both.rule
git add -A; out=$(bash scripts/run-rules.sh 2>&1); expect_rc 1 $? "an invalid rule in the repo fails the run"

# Fourth round (verification, 2026-11-26): many small counts add up. This regex passed every
# limit of the third round and took about 4 seconds to compile and 3 seconds per file.
heavy="[ab]*a$(printf '[ab]{50}%.0s' 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24)"
f=$(rule_file heavy 'id: heavy' 'message: m' 'paths: app/*.txt' "forbid: $heavy" 'lesson: 2026-11-26-a')
s=$(date +%s); out=$(v "$f"); rc=$?; e=$(date +%s)
expect_rc 1 $rc "24 counts of 50 are rejected"; expect_has "$out" "add up" "says the counts add up"
[ $((e - s)) -le 3 ] && ok || no "the heavy regex took $((e - s)) s to reject"
for re in 'a{50}b{50}c{1}' 'a{40,}b{40,}c{40,}' '.{30}.{30}.{30}.{30}'; do
  f=$(rule_file sum 'id: sum' 'message: m' 'paths: app/*.py' "forbid: $re" 'lesson: 2026-11-26-a')
  v "$f" >/dev/null; expect_rc 1 $? "counts adding up to more than 100 are rejected: $re"
done
f=$(rule_file sumok 'id: sumok' 'message: m' 'paths: app/*.py' 'forbid: a{50}b{50}' 'lesson: 2026-11-26-a')
v "$f" >/dev/null; expect_rc 0 $? "counts adding up to exactly 100 are allowed"

# A committed file with NUL bytes (UTF-16, or a NUL slipped into a text file) is still read.
cd "$T/r" || exit 1
git rm -q -f standards/rules.d/old-both.rule
out=$(bash scripts/run-rules.sh 2>&1); expect_rc 0 $? "repo is clean again before the NUL cases"
printf 'p\0a\0s\0s\0w\0o\0r\0d\0 \0=\0 \0x\0\n\0' > docs/utf16.md; git add -A
out=$(bash scripts/run-rules.sh 2>&1); expect_rc 1 $? "UTF-16 text does not hide from a forbid rule"; expect_has "$out" "docs/utf16.md" "names the UTF-16 file"
printf 'pass\0word = 1\n' > docs/utf16.md; git add -A
out=$(bash scripts/run-rules.sh 2>&1); expect_rc 1 $? "a NUL inside the word does not hide it"
printf 'fine\0\n' > docs/utf16.md; git add -A
out=$(bash scripts/run-rules.sh 2>&1); expect_rc 0 $? "a file with NUL bytes and no forbidden text passes"
printf '%s\n' 'id: needs' 'message: m' 'paths: docs/utf16.md' 'require: fine' 'lesson: 2026-11-26-a' > standards/rules.d/needs.rule; git add -A
out=$(bash scripts/run-rules.sh 2>&1); expect_rc 0 $? "require reads a file with NUL bytes as text"

# One time budget for the whole run: out of time is a failure with a clear message, never a pass.
out=$(RUN_RULES_BUDGET_SECS=0 bash scripts/run-rules.sh 2>&1); expect_rc 1 $? "a run over its time budget fails"
expect_has "$out" "time budget" "says the time budget ran out"
out=$(RUN_RULES_BUDGET_SECS=99999 bash scripts/run-rules.sh 2>&1); expect_rc 0 $? "the budget variable cannot raise the limit (and a normal run passes)"
expect_lacks "$out" "99999" "the raised budget is not used"
finish
