#!/usr/bin/env bash
# Tests for verdict-check.sh, the Ship station's check that a verifier's PASS covers the
# pull request's head (ADR 0019).
. "$(dirname "$0")/lib.sh"
if ! command -v python3 >/dev/null 2>&1; then echo "$(basename "$0"): skipped (no python3)"; exit 0; fi
mkdir "$T/r"; cd "$T/r" || exit 1; git init -q
gv=$(git --version | sed -E 's/^git version ([0-9]+)\.([0-9]+).*/\1 \2/'); read -r gmaj gmin <<<"$gv"
if ! [[ $gmaj =~ ^[0-9]+$ && $gmin =~ ^[0-9]+$ ]] || [ "$gmaj" -lt 2 ] || { [ "$gmaj" -eq 2 ] && [ "$gmin" -lt 40 ]; }; then
  echo "$(basename "$0"): skipped (git older than 2.40)"; exit 0
fi
mkdir -p scripts app
cp "$kit_scripts/verdict-check.sh" scripts/
printf '%s\n' 'test-command: true' 'acceptance-folder: tests/acceptance' 'verifier-login: darlene-verifier' 'auto-merge-tickets: off' > stations.md
printf '%s\n' 'def f():' '    a = 1' '    return a' > app/core.py
printf '%s\n' one two three four five six seven eight > app/long.txt
# Two blocks with the same surroundings, for the "same lines in another place" attack.
printf '%s\n' 'def first(u):' '    x = load(u)' '    y = check(x)' '    return y' '' 'def second(u):' '    x = load(u)' '    y = check(x)' '    return y' > app/twin.py
printf '\000\001\002A' > app/logo.bin
git add -A; git commit -qm A; A=$(git rev-parse HEAD)
PR=7
# chk <base> <head> <comments-file> [<count>] [<pr>] [<second-file>] [<repo>]: count defaults
# to the file's own, the second fetch to the same file.
chk() {
  local n=${4:-}
  [ -n "$n" ] || n=$(python3 -c 'import json,sys
try:
    d=json.load(open(sys.argv[1])); print(sum(len(p) for p in d) if d and all(isinstance(p,list) for p in d) else len(d))
except Exception: print(0)' "$3" 2>/dev/null)
  bash -c "$(git cat-file blob "$1:scripts/verdict-check.sh")" verdict-check.sh "$1" "$2" "${7:-o/r}" "${5:-$PR}" "${n:-0}" "$3" "${6:-$3}" 2>&1
}

# comments <file> <login,created,updated,body>...: a GitHub-shaped comment list for pull
# request $PR. A login written as "login@<n>" puts the comment on pull request <n>.
comments() {
  local out=$1; shift
  python3 - "$out" "$PR" "$@" <<'PY'
import json, sys
out, pr, rows = sys.argv[1], sys.argv[2], sys.argv[3:]
data = []
for n, row in enumerate(rows):
    login, created, updated, body = row.split(",", 3)
    on = pr
    if "@" in login:
        login, on = login.split("@")
    data.append({"id": 100 + n, "user": {"login": login}, "created_at": created, "updated_at": updated,
                 "issue_url": "https://api.github.com/repos/o/r/issues/" + on,
                 "body": body.replace("\\n", "\n")})
json.dump(data, open(out, "w"))
PY
}
verdict() { printf '## Verdict\\nverdict: %s\\nhead: %s\\nmodel: claude-opus-5-5\\nbuilt-by: claude-fable-5-2\\n\\nRan the path.' "$1" "$2"; }
t1=2026-12-07T10:00:00Z; t2=2026-12-07T11:00:00Z; t3=2026-12-07T12:00:00Z
V=darlene-verifier

new="$T/new.py"; printf '%s\n' 'def f():' '    a = 2' '    return a' > "$new"
h=$(commit_with $A -- "100644,app/core.py,$new")
c="$T/c.json"
pass_on() { comments "$c" "$V,$t1,$t1,$(verdict PASS "$1")"; }

pass_on $h
out=$(chk $A $h "$c"); expect_rc 0 $? "PASS on the head itself"; expect_has "$out" "Verdict holds: PASS by $V" "says it holds"
comments "$c" "$V,$t1,$t1,$(verdict PASS+NOTES $h)"
chk $A $h "$c" >/dev/null; expect_rc 0 $? "PASS+NOTES counts"
comments "$c" "DARLENE-Verifier,$t1,$t1,$(verdict PASS $h)"
chk $A $h "$c" >/dev/null; expect_rc 0 $? "a login is compared without regard to case"
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); json.dump([d,[]],open(sys.argv[1],"w"))' "$c"
chk $A $h "$c" >/dev/null; expect_rc 0 $? "a list of pages, as gh --paginate --slurp writes it"

# Who.
comments "$c" "build-agent,$t1,$t1,$(verdict PASS $h)"
out=$(chk $A $h "$c"); expect_rc 1 $? "a verdict from the build account is refused"; expect_has "$out" "No comment by the verifier account" "says why"
comments "$c" "darlene-verifier-2,$t1,$t1,$(verdict PASS $h)"
chk $A $h "$c" >/dev/null; expect_rc 1 $? "a longer login is another account"
comments "$c"
chk $A $h "$c" >/dev/null; expect_rc 1 $? "no comments"
comments "$c" "$V,$t1,$t1,$(verdict PASS $h)" "build-agent,$t2,$t2,$(verdict FAIL $h)"
chk $A $h "$c" >/dev/null; expect_rc 0 $? "another account's FAIL comment is not a verdict either"

# Newest wins, whatever the newest says; an edited verifier comment stops everything.
comments "$c" "$V,$t1,$t1,$(verdict PASS $h)" "$V,$t2,$t2,$(verdict FAIL $h)"
out=$(chk $A $h "$c"); expect_rc 1 $? "FAIL after PASS"; expect_has "$out" "is FAIL" "says FAIL"
comments "$c" "$V,$t1,$t1,$(verdict FAIL $h)" "$V,$t2,$t2,$(verdict PASS $h)"
chk $A $h "$c" >/dev/null; expect_rc 0 $? "PASS after FAIL"
comments "$c" "$V,$t2,$t2,$(verdict FAIL $h)" "$V,$t1,$t1,$(verdict PASS $h)"
chk $A $h "$c" >/dev/null; expect_rc 1 $? "newest by time, not by place in the file"
comments "$c" "$V,$t1,$t1,$(verdict FAIL $h)" "$V,$t1,$t1,$(verdict PASS $h)"
chk $A $h "$c" >/dev/null; expect_rc 0 $? "same time: the higher comment id is newer (PASS last)"
comments "$c" "$V,$t1,$t1,$(verdict PASS $h)" "$V,$t1,$t1,$(verdict FAIL $h)"
chk $A $h "$c" >/dev/null; expect_rc 1 $? "same time: the higher comment id is newer (FAIL last)"
comments "$c" "$V,$t1,$t2,$(verdict PASS $h)"
out=$(chk $A $h "$c"); expect_rc 1 $? "an edited verdict comment"; expect_has "$out" "edited" "says edited"
comments "$c" "$V,$t1,$t1,$(verdict PASS $h)" "$V,$t2,$t3,nothing to see\\nverdict: FAIL"
out=$(chk $A $h "$c"); expect_rc 1 $? "a newer FAIL edited until it is no verdict does not bring the PASS back"; expect_has "$out" "edited" "says edited"
comments "$c" "$V,$t2,$t2,$(verdict PASS $h)" "$V,$t1,$t3,$(verdict FAIL $h)"
chk $A $h "$c" >/dev/null; expect_rc 1 $? "an older verifier comment that was edited"
for first in '## verdict' ' ## Verdict' '## Verdict ' 'Looks good to me.' "$(printf '\357\273\277')## Verdict"; do
  comments "$c" "$V,$t1,$t1,$(verdict PASS $h)" "$V,$t2,$t2,$first\\nverdict: FAIL\\nhead: $h"
  out=$(chk $A $h "$c"); expect_rc 1 $? "a newest verifier comment that is not a well-formed verdict"; expect_has "$out" "not a verdict" "says not a verdict"
done
python3 - "$c" "$h" <<'PY'
import json, sys
mk = lambda i, t, w: {"id": i, "user": {"login": "darlene-verifier"}, "created_at": t, "updated_at": t,
                      "issue_url": "https://api.github.com/repos/o/r/issues/7", "body": "## Verdict\nverdict: %s\nhead: %s" % (w, sys.argv[2])}
json.dump([mk(1, "2026-12-07T10:00:00Z", "PASS"), mk(2, None, "FAIL")], open(sys.argv[1], "w"))
PY
out=$(chk $A $h "$c"); expect_rc 1 $? "a verifier comment with no time"; expect_has "$out" "not the list of comments" "says unreadable"
# A FAIL whose time is not a time would sort as the oldest and let the PASS stand.
comments "$c" "$V,$t1,$t1,$(verdict PASS $h)" "$V,,,$(verdict FAIL $h)"
out=$(chk $A $h "$c"); expect_rc 1 $? "a verifier comment with an empty time"; expect_has "$out" "not the list of comments" "says unreadable"
# Same time, and the newer comment (higher id) comes first in the file.
python3 - "$c" "$h" <<'PY'
import json, sys
mk = lambda i, w: {"id": i, "user": {"login": "darlene-verifier"}, "created_at": "2026-12-07T10:00:00Z", "updated_at": "2026-12-07T10:00:00Z",
                   "issue_url": "https://api.github.com/repos/o/r/issues/7", "body": "## Verdict\nverdict: %s\nhead: %s" % (w, sys.argv[2])}
json.dump([mk(2, "FAIL"), mk(1, "PASS")], open(sys.argv[1], "w"))
PY
chk $A $h "$c" >/dev/null; expect_rc 1 $? "same time: the id decides, not the place in the file"

# What.
comments "$c" "$V,$t1,$t1,## Verdict\\nverdict: PASS\\nverdict: FAIL\\nhead: $h"
chk $A $h "$c" >/dev/null; expect_rc 1 $? "two verdict lines"
comments "$c" "$V,$t1,$t1,## Verdict\\nverdict: pass\\nhead: $h"
chk $A $h "$c" >/dev/null; expect_rc 1 $? "an unknown verdict word"
comments "$c" "$V,$t1,$t1,## Verdict\\nverdict: PASS\\nhead: ${h:0:12}"
chk $A $h "$c" >/dev/null; expect_rc 1 $? "a short sha"
comments "$c" "$V,$t1,$t1,## Verdict\\nverdict: PASS\\nhead: $h\\nhead: $A"
chk $A $h "$c" >/dev/null; expect_rc 1 $? "two head lines"
comments "$c" "$V,$t1,$t1,## Verdict\\nverdict: PASS\\nhead: 1111111111111111111111111111111111111111"
out=$(chk $A $h "$c"); expect_rc 1 $? "a verdict commit that is not in the clone"; expect_has "$out" "not a commit in this clone" "says fetch"
comments "$c" "$V,$t1,$t1,## Verdict\\nverdict: PASS \$(touch $T/pwned)\\nhead: $h"
out=$(chk $A $h "$c"); expect_rc 1 $? "shell text in a verdict line"; [ ! -e "$T/pwned" ] && ok || no "text from a comment was run"
expect_lacks "$out" "touch" "comment text is never printed"

# The file and the arguments.
echo 'not json' > "$T/bad.json"; chk $A $h "$T/bad.json" 0 >/dev/null; expect_rc 1 $? "a file that is not JSON"
echo '{"a":1}' > "$T/bad.json"; chk $A $h "$T/bad.json" 1 >/dev/null; expect_rc 1 $? "JSON that is not a list"
pass_on $h
{ cat "$c"; cat "$c"; } > "$T/two.json"; out=$(chk $A $h "$T/two.json" 2); expect_rc 1 $? "two pages glued together are not one list"
out=$(chk $A $h "$T/missing.json" 1); expect_rc 1 $? "a missing comments file"; expect_has "$out" "missing or is a link" "says missing"
ln -s "$c" "$T/link.json"; out=$(chk $A $h "$T/link.json" 1); expect_rc 1 $? "a comments file that is a link"; expect_has "$out" "missing or is a link" "says link"
out=$(chk $A $h "$c" 1 $PR "$T/link.json"); expect_rc 1 $? "a second comments file that is a link"; expect_has "$out" "missing or is a link" "says link"
# The paging race: both lists fit the count, but one fetch skipped the verifier's FAIL.
comments "$T/full.json" "$V,$t1,$t1,$(verdict PASS $h)" "$V,$t2,$t2,$(verdict FAIL $h)"
comments "$T/skip.json" "$V,$t1,$t1,$(verdict PASS $h)" "build-agent,$t3,$t3,hello"
out=$(chk $A $h "$T/skip.json" 2 $PR "$T/full.json"); expect_rc 1 $? "two fetches that differ"; expect_has "$out" "two fetches of the comments differ" "says they differ"
out=$(chk $A $h "$T/full.json" 2 $PR "$T/skip.json"); expect_rc 1 $? "two fetches that differ, the other way round"
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); json.dump([d[0],d[0]],open(sys.argv[2],"w"))' "$c" "$T/dup.json"
out=$(chk $A $h "$T/dup.json" 2); expect_rc 1 $? "the same comment id twice"
out=$(chk $A $h "$c" 1 $PR "$c" other/r); expect_rc 1 $? "comments of the same number in another repo"; expect_has "$out" "does not belong to pull request 7 of other/r" "says which"
out=$(chk $A $h "$c" 1 $PR "$c" 'o/r; id'); expect_rc 1 $? "a repo that is not owner/name"; expect_has "$out" "must be owner/name" "says so"
out=$(chk $A main "$c"); expect_rc 1 $? "a branch name is not accepted"; expect_has "$out" "full commit ids" "says full ids"
out=$(chk $A $h "$c" 2); expect_rc 1 $? "fewer comments than GitHub counts (a missing page)"; expect_has "$out" "do not each hold exactly 2" "says the count"
out=$(chk $A $h "$c" 0); expect_rc 1 $? "more comments than GitHub counts"
out=$(chk $A $h "$c" 1 8); expect_rc 1 $? "comments of another pull request"; expect_has "$out" "does not belong to pull request 8" "says which"
comments "$c" "$V@77,$t1,$t1,$(verdict PASS $h)"
chk $A $h "$c" >/dev/null; expect_rc 1 $? "pull request 77 is not pull request 7"
comments "$c" "$V,$t1,$t1,$(verdict PASS $h)" "$V@8,$t2,$t2,$(verdict PASS $h)"
chk $A $h "$c" >/dev/null; expect_rc 1 $? "one comment from another pull request among them"
pass_on $h
out=$(chk $A $h "$c" 1 'x; id'); expect_rc 1 $? "a pull request that is not a number"; expect_has "$out" "pull request must be a number" "says so"
out=$(chk $A $h "$c" abc); expect_rc 1 $? "a count that is not a number"; expect_has "$out" "comment count must be a number" "says so"

# The same change after the default branch moved: a rebase keeps the verdict.
git checkout -q main; echo more > other.txt; git add -A; git commit -qm B; B=$(git rev-parse HEAD)
h2=$(commit_with $B -- "100644,app/core.py,$new")
pass_on $h
out=$(chk $B $h2 "$c"); expect_rc 0 $? "a rebase that changes nothing of the ticket keeps the verdict"
chk $B $h "$c" >/dev/null; expect_rc 0 $? "a head behind the base with the verdict on it"
pass_on $h2
chk $B $h "$c" >/dev/null; expect_rc 0 $? "a verdict on the rebased commit covers the same change on the older base"
# The default branch changed a line right next to the ticket's line, in the same file.
top="$T/top.txt"; printf '%s\n' zero one two three four five six SEVEN eight > "$top"
git checkout -q main; cp "$top" app/long.txt; git commit -qam 'C: lines near the end'; C=$(git rev-parse HEAD)
e1="$T/e1.txt"; printf '%s\n' one two three FOUR five six seven eight > "$e1"
e2="$T/e2.txt"; printf '%s\n' zero one two three FOUR five six SEVEN eight > "$e2"
v=$(commit_with $B -- "100644,app/long.txt,$e1"); r=$(commit_with $C -- "100644,app/long.txt,$e2")
pass_on $v
chk $C $r "$c" >/dev/null; expect_rc 0 $? "a rebase over nearby changes on the default branch keeps the verdict"
e3="$T/e3.txt"; printf '%s\n' zero one two three FOUR five six SEVEN eight nine > "$e3"
r3=$(commit_with $C -- "100644,app/long.txt,$e3")
chk $C $r3 "$c" >/dev/null; expect_rc 1 $? "the rebase slipped one more line in"
# A verdict whose change no longer applies where the head sits.
e4="$T/e4.txt"; printf '%s\n' zero one two three vier five six SEVEN eight > "$e4"
git checkout -q main; cp "$e4" app/long.txt; git commit -qam 'D: the same line'; D=$(git rev-parse HEAD)
r4=$(commit_with $D -- "100644,app/long.txt,$e2")
out=$(chk $D $r4 "$c"); expect_rc 1 $? "the verdict's change conflicts with the new base"; expect_has "$out" "does not apply cleanly" "says so"

# What lands, not only what the head holds. P has a guard, Q (the base) removed it. The
# verified change puts the guard back and adds a feature. A head moved onto P looks like
# the verified change there (the guard is "already present"), but merged into Q it would
# land the feature without the guard.
git checkout -q -b guard $A
gd="$T/guard.py"; printf '%s\n' 'def f():' '    guard()' '    a = 1' '    return a' > "$gd"
cp "$gd" app/core.py; git commit -qam 'P: guard in'; P=$(git rev-parse HEAD)
git checkout -q $A -- app/core.py; git commit -qm 'Q: guard out'; Q=$(git rev-parse HEAD)
feat="$T/feat.py"; echo 'def feature(): pass' > "$feat"
vg=$(commit_with $Q -- "100644,app/core.py,$gd" "100644,app/feature.py,$feat")
hg=$(commit_with $P -- "100644,app/feature.py,$feat")
pass_on $vg
out=$(chk $Q $hg "$c"); expect_rc 1 $? "a head on an older commit that would land without the guard"; expect_has "$out" "would not land the change" "says what would land"
hq=$(commit_with $Q -- "100644,app/core.py,$gd" "100644,app/feature.py,$feat")
chk $Q $hq "$c" >/dev/null; expect_rc 0 $? "the same change on the current base still holds"
git checkout -q main
# A shallow clone cannot answer history questions.
git clone -q --depth 1 "file://$T/r" "$T/shallow" 2>/dev/null
( cd "$T/shallow" && s=$(git rev-parse HEAD) && bash "$kit_scripts/verdict-check.sh" "$s" "$s" o/r 7 1 "$c" "$c" ) > "$T/shallow.out" 2>&1; expect_rc 1 $? "a shallow clone"; expect_has "$(cat "$T/shallow.out")" "shallow" "says shallow"

# A different change needs a new verdict.
pass_on $h
other="$T/other.py"; printf '%s\n' 'def f():' '    a = 3' '    return a' > "$other"
d=$(commit_with $B -- "100644,app/core.py,$other")
out=$(chk $B $d "$c"); expect_rc 1 $? "one changed character"; expect_has "$out" "not the change the verdict" "says the change differs"
# Only the indentation of the changed line differs (plain patch-id ignores whitespace).
ws="$T/ws.py"; printf '%s\n' 'def f():' '        a = 2' '    return a' > "$ws"
d=$(commit_with $B -- "100644,app/core.py,$ws")
chk $B $d "$c" >/dev/null; expect_rc 1 $? "a change in indentation only"
crlf="$T/crlf.py"; printf '%s\r\n' 'def f():' '    a = 2' '    return a' > "$crlf"
d=$(commit_with $B -- "100644,app/core.py,$crlf")
chk $B $d "$c" >/dev/null; expect_rc 1 $? "the same text with other line endings"
d=$(commit_with $B -- "100644,app/core.py,$new" "100644,app/extra.py,$new")
chk $B $d "$c" >/dev/null; expect_rc 1 $? "one more file"
: > "$T/empty"; d=$(commit_with $B -- "100644,app/core.py,$new" "100644,app/__init__.py,$T/empty")
chk $B $d "$c" >/dev/null; expect_rc 1 $? "one more empty file"
d=$(commit_with $B -- "100644,app/core.py,$new" "100644,app/long.txt,DELETE")
chk $B $d "$c" >/dev/null; expect_rc 1 $? "one more deleted file"
d=$(commit_with $B -- "100755,app/core.py,$new")
chk $B $d "$c" >/dev/null; expect_rc 1 $? "the same text with another file mode"
d=$(commit_with $B -- "100644,app/core.py,$new" "120000,app/link,$new")
chk $B $d "$c" >/dev/null; expect_rc 1 $? "one more symlink"
d=$(commit_with $B -- "100644,app/core.py,$new" "100644,app/a b.py,$new")
chk $B $d "$c" >/dev/null; expect_rc 1 $? "one more file with a space in its name"
d2=$(commit_with $h2 -- "100644,app/extra.py,$new")
chk $B $d2 "$c" >/dev/null; expect_rc 1 $? "a commit added on top after the verdict"
# The same added line, with the same lines around it, in another function.
tw1="$T/tw1.py"; printf '%s\n' 'def first(u):' '    x = load(u)' '    audit(x)' '    y = check(x)' '    return y' '' 'def second(u):' '    x = load(u)' '    y = check(x)' '    return y' > "$tw1"
tw2="$T/tw2.py"; printf '%s\n' 'def first(u):' '    x = load(u)' '    y = check(x)' '    return y' '' 'def second(u):' '    x = load(u)' '    audit(x)' '    y = check(x)' '    return y' > "$tw2"
v=$(commit_with $A -- "100644,app/twin.py,$tw1")
pass_on $v
d=$(commit_with $A -- "100644,app/twin.py,$tw2"); chk $A $d "$c" >/dev/null; expect_rc 1 $? "the same lines put in another place, same base"
d=$(commit_with $B -- "100644,app/twin.py,$tw2"); chk $B $d "$c" >/dev/null; expect_rc 1 $? "the same lines put in another place, after a rebase"
d=$(commit_with $B -- "100644,app/twin.py,$tw1"); chk $B $d "$c" >/dev/null; expect_rc 0 $? "the same lines in the same place, after a rebase"
# Binary files.
b1="$T/b1.bin"; printf '\000\001\002B' > "$b1"; b2="$T/b2.bin"; printf '\000\001\002C' > "$b2"
vb=$(commit_with $A -- "100644,app/logo.bin,$b1"); db=$(commit_with $B -- "100644,app/logo.bin,$b2"); sb=$(commit_with $B -- "100644,app/logo.bin,$b1")
pass_on $vb
chk $B $db "$c" >/dev/null; expect_rc 1 $? "another binary file under the same name"
chk $B $sb "$c" >/dev/null; expect_rc 0 $? "the same binary file after a rebase"
# History shape and empty changes.
m=$(git commit-tree "$(git rev-parse "$h2^{tree}")" -p $h2 -p $A -m merge)
pass_on $h
out=$(chk $B $m "$c"); expect_rc 1 $? "a merge commit in the head"; expect_has "$out" "The head has no single merge base" "says the head"
pass_on $m
out=$(chk $B $h2 "$c"); expect_rc 1 $? "a merge commit in the verdict commit"; expect_has "$out" "The verdict commit has no single merge base" "says the verdict commit"
pass_on $h
out=$(chk $B $B "$c"); expect_rc 1 $? "a head that changes nothing"; expect_has "$out" "The head changes nothing" "says nothing changed"
pass_on $A
out=$(chk $B $h2 "$c"); expect_rc 1 $? "a verdict on a commit that changes nothing"; expect_has "$out" "The verdict commit changes nothing" "says so"

# The verifier line comes from the base copy of stations.md, exactly one, a plain login.
st="$T/st.md"
printf '%s\n' 'verifier-login: build-agent' > "$st"; hs=$(commit_with $A -- "100644,app/core.py,$new" "100644,stations.md,$st")
comments "$T/c2.json" "build-agent,$t1,$t1,$(verdict PASS $hs)"
out=$(chk $A $hs "$T/c2.json"); expect_rc 1 $? "the head cannot name its own verifier"; expect_has "$out" "No comment by the verifier account (darlene-verifier)" "the base's verifier is used"
git checkout -q main
none="no verifier is set up"
printf '%s\r\n' 'test-command: true' 'verifier-login: `darlene-verifier`  ' > stations.md; git commit -qam 'backticks and CRLF'; B1=$(git rev-parse HEAD)
hb=$(commit_with $B1 -- "100644,app/core.py,$new"); pass_on $hb
chk $B1 $hb "$c" >/dev/null; expect_rc 0 $? "a verifier-login in backticks with CRLF line ends"
printf '%s\n' 'verifier-login: darlene-verifier' 'verifier-login: build-agent' > stations.md; git commit -qam 'two lines'; B2=$(git rev-parse HEAD)
hb=$(commit_with $B2 -- "100644,app/core.py,$new"); pass_on $hb
out=$(chk $B2 $hb "$c"); expect_rc 1 $? "two verifier-login lines"; expect_has "$out" "$none" "says no verifier"
printf '%s\n' 'verifier-login: a b; rm -rf x' > stations.md; git commit -qam 'bad line'; B3=$(git rev-parse HEAD)
hb=$(commit_with $B3 -- "100644,app/core.py,$new"); pass_on $hb
out=$(chk $B3 $hb "$c"); expect_rc 1 $? "a verifier-login that is not a plain login"; expect_has "$out" "$none" "says no verifier"
printf '%s\n' 'test-command: true' > stations.md; git commit -qam 'no line'; B4=$(git rev-parse HEAD)
hb=$(commit_with $B4 -- "100644,app/core.py,$new"); pass_on $hb
out=$(chk $B4 $hb "$c"); expect_rc 1 $? "no verifier-login line means nothing passes"; expect_has "$out" "$none" "says no verifier"
git rm -q stations.md; git commit -qm 'no stations'; B5=$(git rev-parse HEAD)
hb=$(commit_with $B5 -- "100644,app/core.py,$new"); pass_on $hb
out=$(chk $B5 $hb "$c"); expect_rc 1 $? "no stations.md means nothing passes"; expect_has "$out" "$none" "says no verifier"

finish
