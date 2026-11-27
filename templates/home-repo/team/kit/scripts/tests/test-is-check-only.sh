#!/usr/bin/env bash
# Tests for is-check-only.sh (third adversarial review 2026-11-26, finding 1, plus the
# structural cases the first two reviews fixed, so they stay fixed).
. "$(dirname "$0")/lib.sh"
mkdir "$T/r"; cd "$T/r" || exit 1; git init -q
mkdir -p scripts standards/rules.d app
cp "$kit_scripts/run-rules.sh" "$kit_scripts/is-check-only.sh" scripts/
printf '%s\n' 'id: old-one' 'message: m' 'paths: app/*.py' 'forbid: zzz' 'lesson: 2026-11-26-a' > standards/rules.d/old-one.rule
echo 'v1 insecure' > app/auth.py; echo base > README
git add -A; git commit -qm A; A=$(git rev-parse HEAD)
# The script is always run as the base copy, the way routines/merger.md says.
chk() { bash -c "$(git cat-file blob "$1:scripts/is-check-only.sh")" is-check-only.sh "$1" "$2" 2>&1; }
R=standards/rules.d/new-one.rule
good=$(rule_file good 'id: new-one' 'message: m' 'paths: app/*.py' 'forbid: zzz' 'lesson: 2026-11-26-a')

h=$(commit_with $A -- "100644,$R,$good"); out=$(chk $A $h); expect_rc 0 $? "one new rule on the base tip"
expect_has "$out" "Rules-only: 1 new rule" "says rules-only"
h=$(commit_with $A -- "100755,$R,$good"); chk $A $h >/dev/null; expect_rc 1 $? "executable mode"
h=$(commit_with $A -- "120000,$R,$good"); chk $A $h >/dev/null; expect_rc 1 $? "symlink mode"
h=$(commit_with $A -- "100644,Standards/Rules.d/new-one.rule,$good"); chk $A $h >/dev/null; expect_rc 1 $? "upper-case folder"
h=$(commit_with $A -- "100644,$R.sh,$good"); chk $A $h >/dev/null; expect_rc 1 $? "wrong extension"
h=$(commit_with $A -- "100644,standards/rules.d/x/new-one.rule,$good"); chk $A $h >/dev/null; expect_rc 1 $? "subfolder"
h=$(commit_with $A -- "100644,standards/rules.d/old-one.rule,$good"); chk $A $h >/dev/null; expect_rc 1 $? "edit of an existing rule"
h=$(commit_with $A -- "100644,$R,$good" "100644,app/auth.py,$good"); chk $A $h >/dev/null; expect_rc 1 $? "a rule plus another file"
f=$(rule_file dup 'id: old-one' 'message: m' 'paths: app/*.py' 'forbid: zzz' 'lesson: 2026-11-26-a')
h=$(commit_with $A -- "100644,$R,$f"); chk $A $h >/dev/null; expect_rc 1 $? "id already used on the base"
printf 'id: new-one\r\nmessage: m\r\npaths: app/*.py\r\nforbid: zzz\r\nlesson: 2026-11-26-a\r\n' > "$T/crlf"
h=$(commit_with $A -- "100644,$R,$T/crlf"); chk $A $h >/dev/null; expect_rc 1 $? "CRLF line endings"
f=$(rule_file both 'id: new-one' 'message: m' 'paths: app/*.py' 'forbid: zzz' 'require: .' 'lesson: 2026-11-26-a')
h=$(commit_with $A -- "100644,$R,$f"); chk $A $h >/dev/null; expect_rc 1 $? "forbid plus require"
f=$(rule_file slow 'id: new-one' 'message: m' 'paths: app/*.py' 'forbid: (((a{1,255}){1,255}){1,255})' 'lesson: 2026-11-26-a')
h=$(commit_with $A -- "100644,$R,$f"); s=$(date +%s); chk $A $h >/dev/null; rc=$?; e=$(date +%s)
expect_rc 1 $rc "slow regex"; [ $((e - s)) -le 10 ] && ok || no "slow regex took $((e - s)) s"
f=$(rule_file meta 'id: new-one' 'message: $(touch PWNED) `touch PWNED`' 'paths: app/*.py' 'forbid: -f /etc/passwd' 'lesson: 2026-11-26-a')
h=$(commit_with $A -- "100644,$R,$f"); chk $A $h >/dev/null; expect_rc 0 $? "shell characters are only data"
[ -z "$(find "$T" -name 'PWNED*')" ] && ok || no "a rule value was executed"

# Finding 1: a head built on two unrelated parents of a merge already on the default branch.
git checkout -q -b fix; echo 'v2 SECURE FIX' > app/auth.py; git commit -qam 'S: security fix'; S=$(git rev-parse HEAD)
git checkout -q main; echo more > other.txt; git add -A; git commit -qm 'P: main moves'; P=$(git rev-parse HEAD)
git merge -q --no-ff fix -m 'Merge pull request (security fix)'; echo later > later.txt; git add -A; git commit -qm 'B: later'; B=$(git rev-parse HEAD)
h=$(commit_with $P $S -- "100644,$R,$good"); out=$(chk $B $h); expect_rc 1 $? "criss-cross head (tree from the first parent) is refused"
h=$(commit_with $S $P -- "100644,$R,$good"); out=$(chk $B $h); expect_rc 1 $? "criss-cross head (tree from the second parent) is refused"
# What that merge would really do, to show the test is a true attack: it undoes the fix.
h=$(commit_with $P $S -- "100644,$R,$good"); mt=$(git merge-tree --write-tree $B $h 2>/dev/null)
[ "$(git cat-file blob "$mt:app/auth.py")" = 'v1 insecure' ] && ok || no "the attack fixture no longer reverts the fix"
# A merge commit anywhere between base and head is refused, even a harmless one.
c1=$(commit_with $B -- "100644,$R,$good"); m=$(git commit-tree "$(git rev-parse "$c1^{tree}")" -p $c1 -p $P -m merge)
out=$(chk $B $m); expect_rc 1 $?  "merge commit in the pull request"; expect_has "$out" "merge commit" "says why"
# A head that is not on the current base tip is refused (its CI ran on older code).
h=$(commit_with $P -- "100644,$R,$good"); out=$(chk $B $h); expect_rc 1 $? "head behind the base tip"; expect_has "$out" "base tip" "says why"
h=$(commit_with $B -- "100644,$R,$good"); chk $B $h >/dev/null; expect_rc 0 $? "same rule on the base tip passes"
# Two commits that add then remove another file: the net diff is what counts, and it is rules-only.
c1=$(commit_with $B -- "100644,$R,$good" "100644,tmp.txt,$good"); c2=$(commit_with $c1 -- "100644,tmp.txt,DELETE")
chk $B $c2 >/dev/null; expect_rc 0 $? "add-then-remove nets to rules-only"
# A replace ref must not change what the script reads.
h=$(commit_with $B -- "100644,$R,$good" "100644,app/auth.py,$good"); clean=$(commit_with $B -- "100644,$R,$good")
git replace $h $clean; chk $B $h >/dev/null; expect_rc 1 $? "a replace ref does not hide a file"; git replace -d $h >/dev/null
chk $B main >/dev/null; expect_rc 1 $? "a branch name is not accepted"
# Fourth round (2026-11-26): a path from the head is never printed raw in a refusal line.
h=$(commit_with $B -- "100644,$R,$good" "100644,standards/rules.d/x;Rules-only 1 new rule file.rule,$good")
out=$(chk $B $h); expect_rc 1 $? "a path with unusual characters is refused"
expect_lacks "$out" "x;Rules-only" "and its text is not printed"; expect_has "$out" "unusual characters" "it is described instead"
finish
