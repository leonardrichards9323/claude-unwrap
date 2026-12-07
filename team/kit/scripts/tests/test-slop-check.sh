#!/usr/bin/env bash
# Tests for slop-check.sh (standards/GATES.md, 2026-11-28).
. "$(dirname "$0")/lib.sh"
S="$kit_scripts/slop-check.sh"
mkdir "$T/r"; cd "$T/r" || exit 1; git init -q
mkdir -p docs mods/vendor/x
printf 'Plain note.\n\nWe ship on Friday. The list has three names.\n' > docs/clean.md
printf 'In summary, let us delve into the ever-evolving landscape.\n' > docs/slop.md
printf 'Here is a dash \xe2\x80\x94 and a check \xe2\x9c\x85 mark.\n' > docs/dash.md
printf 'It is a game-changer, cutting-edge even.\n' > docs/puff.md
printf 'In conclusion, delve delve delve.\n' > mods/vendor/x/skip.md
printf 'In conclusion, delve.\n' > docs/code.py
git add -A; git commit -qm A

out=$(bash "$S" docs/clean.md); expect_rc 0 $? "clean file passes"
expect_has "$out" "1 file(s), 0 error" "counts the clean file"
out=$(bash "$S" docs/slop.md); expect_rc 1 $? "stock vocabulary fails"
expect_has "$out" "stock-vocabulary" "names the rule"; expect_has "$out" "filler-summary" "catches the summary opener"
expect_has "$out" "scene-setting" "catches ever-evolving"
out=$(bash "$S" docs/dash.md); expect_rc 1 $? "em dash fails"
expect_has "$out" "[error] dash" "dash rule"; expect_has "$out" "[error] emoji" "emoji rule"
out=$(bash "$S" docs/puff.md); expect_rc 0 $? "warning-only hits do not fail"
expect_lacks "$out" "puffery" "warnings hidden by default"
out=$(bash "$S" --warnings docs/puff.md); expect_rc 0 $? "still exit 0 with --warnings"
expect_has "$out" "[warning] puffery" "warnings shown on request"
out=$(bash "$S" --all); expect_rc 1 $? "--all fails on the slop files"
expect_lacks "$out" "mods/vendor" "vendor folders are skipped"
expect_lacks "$out" "code.py" "only text files are checked"
out=$(bash "$S" docs); expect_rc 1 $? "a folder argument is walked"
# Changed-against-default mode: a new slop file on a branch is found; the old ones are not re-listed.
git checkout -q -b feature; printf 'Needless to say, this helps.\n' > docs/new.md; git add -A; git commit -qm B
out=$(bash "$S"); expect_rc 1 $? "changed mode fails on the new file"
expect_has "$out" "docs/new.md" "lists the changed file"; expect_lacks "$out" "docs/slop.md" "does not list unchanged files"
printf 'Clean again.\n' > docs/new.md; git commit -qam C
out=$(bash "$S"); expect_rc 0 $? "changed mode passes when the changed file is clean"
# A regex special in a file name or content is data.
printf 'fine $(touch PWNED) `touch PWNED`\n' > 'docs/odd $(touch PWNED).md'
out=$(bash "$S" docs); [ -z "$(find "$T" -name 'PWNED*')" ] && ok || no "file content or name was executed"
finish
