#!/usr/bin/env bash
# Tests for pre-claim.sh ticket-text (ADR 0013). The queue and ticket modes call gh and
# are checked by hand in a real repo.
. "$(dirname "$0")/lib.sh"
pc() { bash "$kit_scripts/pre-claim.sh" "$@" 2>&1; }
body() { printf '%s\n' "$@" > "$T/body"; }
labels() { printf '%s\n' "$@" > "$T/labels"; }
good=('Blocked by: none' '' '## What to build' 'A thing.' '' '## Acceptance criteria' '' '- [ ] The page shows the count' '' '## Merge danger' 'Door: two-way.')

body "${good[@]}"; labels ready-for-agent door:two-way
out=$(pc ticket-text "$T/body" "$T/labels"); expect_rc 0 $? "a good ticket"; expect_has "$out" "READY (1 acceptance checks)" "counts checks"
labels ready-for-agent; pc ticket-text "$T/body" "$T/labels" >/dev/null; expect_rc 1 $? "no door label"
labels door:two-way door:one-way; out=$(pc ticket-text "$T/body" "$T/labels"); expect_rc 1 $? "two door labels"; expect_has "$out" "found 2" "names the count"
labels door:two-way
body 'Blocked by: none' '## Acceptance criteria' '' '- [ ] ' '- [ ]' '## Merge danger'
out=$(pc ticket-text "$T/body" "$T/labels"); expect_rc 1 $? "empty checkboxes"; expect_has "$out" "no checks" "says why"
body '## What to build' '- [ ] this is not in the criteria section' '## Acceptance criteria' '' '## Notes for the run'
pc ticket-text "$T/body" "$T/labels" >/dev/null; expect_rc 1 $? "a check outside the section does not count"
body '## Why' 'x' '## Acceptance' '- A test: one thing' '- A guard: another' '## Door'
out=$(pc ticket-text "$T/body" "$T/labels"); expect_rc 0 $? "## Acceptance with plain bullets"; expect_has "$out" "2 acceptance" "counts plain bullets"
body '### What and why' '- not this' '### Acceptance criteria' '' '- [ ] one' '### Door' '- not this either'
out=$(pc ticket-text "$T/body" "$T/labels"); expect_rc 0 $? "### heading"; expect_has "$out" "(1 acceptance" "only the section's bullets"
body 'Intro.' '' 'Checks:' '- A retried step never writes twice.' '- No network.' '' 'Standing rules (from #179, plus):' '- not a check'
out=$(pc ticket-text "$T/body" "$T/labels"); expect_rc 0 $? "Checks: label line"; expect_has "$out" "(2 acceptance" "stops at the next label line"
body '### Acceptance criteria' '' 'Storing:' '- [ ] a' 'Deciding:' '- [ ] b' '### Door'; out=$(pc ticket-text "$T/body" "$T/labels"); expect_rc 0 $? "sub-labels inside a heading section"; expect_has "$out" "(2 acceptance" "keeps counting past sub-labels"
# Pattern limits (kept when the patterns lost their {n,m} for mawk, 2026-12-07).
body '#### Acceptance criteria' '- [ ] one' '##### Not a heading' '- [ ] two'; out=$(pc ticket-text "$T/body" "$T/labels"); expect_rc 0 $? "#### heading opens the section"; expect_has "$out" "(2 acceptance" "a ##### line is not a heading"
body '# Acceptance criteria' '- [ ] one'; pc ticket-text "$T/body" "$T/labels" >/dev/null; expect_rc 1 $? "a # heading does not open the section"
body 'Checks:' '- one' 'Abbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb:' '- not counted'; out=$(pc ticket-text "$T/body" "$T/labels"); expect_has "$out" "(1 acceptance" "a label of 60 characters after the capital ends a label section"
body 'Checks:' '- one' 'Abbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb:' '- counted'; out=$(pc ticket-text "$T/body" "$T/labels"); expect_has "$out" "(2 acceptance" "a longer line is not a label"
body '## Acceptance' '1. numbered check'; pc ticket-text "$T/body" "$T/labels" >/dev/null; expect_rc 0 $? "numbered list"
body "${good[@]}" 'Protected paths: none'; pc ticket-text "$T/body" "$T/labels" >/dev/null; expect_rc 0 $? "protected paths none"
body "${good[@]}" 'Protected paths: evals/ scripts/run_evals.py'
out=$(pc ticket-text "$T/body" "$T/labels"); expect_rc 1 $? "protected paths without approval"; expect_has "$out" "paths-approved" "names the label"
labels door:two-way paths-approved; pc ticket-text "$T/body" "$T/labels" >/dev/null; expect_rc 0 $? "protected paths approved"
printf 'Blocked by: none\r\n## Acceptance criteria\r\n- [ ] Works on CRLF\r\n' > "$T/body"; labels door:one-way
pc ticket-text "$T/body" "$T/labels" >/dev/null; expect_rc 0 $? "CRLF body"
body '## Acceptance criteria' '- [ ] $(touch PWNED) `touch PWNED`'; labels door:two-way
pc ticket-text "$T/body" "$T/labels" >/dev/null; expect_rc 0 $? "shell characters are only data"
[ -z "$(find "$T" -name 'PWNED*')" ] && ok || no "ticket text was executed"
pc queue 'bad repo; rm' >/dev/null; expect_rc 2 $? "queue refuses a bad repo name"
pc ticket owner/repo 12a >/dev/null; expect_rc 2 $? "ticket refuses a bad number"
finish
