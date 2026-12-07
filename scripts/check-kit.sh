#!/usr/bin/env bash
# Deterministic checks on the team kit and the lessons ledger. Exit non-zero on any failure.
# The checks themselves use only bash, grep, sed and awk so they run on Linux CI and in
# Git Bash. The script tests in step 9 also use git, timeout, Python and Node.
set -u
here="$(cd "$(dirname "$0")/.." && pwd)"
cd "$here" || exit 1
kit=team/kit
fail=0
bad() { echo "FAIL [$1] $2"; fail=1; }

# Read the value of a frontmatter key from the first --- block of a file (empty if missing).
fm() { awk -v k="$2" 'NR==1&&$0!="---"{exit} NR>1&&$0=="---"{exit} NR>1&&index($0,k":")==1{sub("^"k":[ ]*","");print;exit}' "$1"; }

# 1. Agent files: frontmatter keys and required sections.
for f in "$kit"/.claude/agents/*; do
  [ -f "$f" ] || continue
  for k in name description model tools; do
    [ -n "$(fm "$f" "$k")" ] || bad agents "$f: missing frontmatter '$k'"
  done
  # Least tools: reviewers read the diff from a file and have no Bash, Write or Edit.
  case "$(basename "$f")" in
    code-reviewer.md|security-reviewer.md|design-reviewer.md)
      [ "$(fm "$f" tools)" = "Read, Grep, Glob" ] || bad agents "$f: tools must be exactly 'Read, Grep, Glob'" ;;
  esac
  grep -q '^Job:' "$f" || grep -q '^#* *Job' "$f" || bad agents "$f: missing section Job"
  for s in Reads Does Never "Hands off"; do
    grep -q "^## $s" "$f" || bad agents "$f: missing section '## $s'"
  done
done

# 2. Skills: frontmatter name and description.
for f in "$kit"/.claude/skills/*/SKILL.md; do
  [ -f "$f" ] || continue
  for k in name description; do
    [ -n "$(fm "$f" "$k")" ] || bad skills "$f: missing frontmatter '$k'"
  done
done

# 3. Routines: each one is listed in the routines README with a one-line pointer prompt.
readme=$kit/routines/README.md
for f in "$kit"/routines/*.md; do
  b=$(basename "$f")
  case "$b" in README.md|run-graph.md) continue;; esac
  grep -q "\`$b\`" "$readme" || bad routines "$b is not listed in $readme"
  grep -q "^- .*\`Read routines/$b in this repo and follow it exactly" "$readme" || bad routines "$b has no one-line pointer prompt in $readme"
done

# 4. Scripts: bash syntax.
for f in "$kit"/scripts/*.sh "$kit"/scripts/tests/*.sh scripts/*.sh; do
  [ -f "$f" ] || continue
  bash -n "$f" 2>/dev/null || bad scripts "$f: bash -n failed"
done

# 5. Workflows: must start with 'export const meta'.
for f in "$kit"/.claude/workflows/*.js; do
  [ -f "$f" ] || continue
  head -1 "$f" | grep -q '^export const meta' || bad workflows "$f: first line is not 'export const meta'"
done

# 6. Lessons: frontmatter keys, kind and status from the allowed sets.
for f in lessons/*.md; do
  b=$(basename "$f")
  case "$b" in README.md|TEMPLATE.md|*-report.md) continue;; esac
  for k in id date kind status target match evidence repo; do
    [ -n "$(fm "$f" "$k")" ] || bad lessons "$f: missing frontmatter '$k'"
  done
  case "$(fm "$f" kind)" in check|hook|rule|ticket) ;; *) bad lessons "$f: kind must be check, hook, rule or ticket";; esac
  case "$(fm "$f" status)" in proposed|applied|worked|no-effect|removed) ;; *) bad lessons "$f: status must be proposed, applied, worked, no-effect or removed";; esac
  # The three body sections the learn skill requires (team/kit/.claude/skills/learn/SKILL.md, Hand off).
  for s in "What kept happening" "The change" "How we will know it worked"; do
    grep -q "^## $s" "$f" || bad lessons "$f: missing section '## $s'"
  done
done

# 7. Learned rules: the kit runner and the Home Repo runner are the same file, every rule
# file is valid (format: standards/CHECKS.md, Learned rules), and no executable learned
# checks exist (the old scripts/checks.d convention is gone).
cmp -s scripts/run-rules.sh "$kit/scripts/run-rules.sh" || bad rules "scripts/run-rules.sh and $kit/scripts/run-rules.sh differ"
out=$(bash scripts/run-rules.sh --validate 2>&1) || bad rules "$out"
[ -z "$(git ls-files -- 'scripts/checks.d' "$kit/scripts/checks.d")" ] || bad rules "scripts/checks.d/ must not exist: learned checks are rule files"

# 8. The protected-path list is one line, and the lines that match a path against it are
# one marked block. Both are the same in the Merge station (graph runs) and
# in the Ship station's structural check (where the merge decision is made).
a=$(grep -m1 '^default_protected=' "$kit/scripts/merge-station.sh")
b=$(grep -m1 '^default_protected=' "$kit/scripts/ticket-ship-check.sh")
[ -n "$a" ] && [ "$a" = "$b" ] || bad protected "default_protected differs between merge-station.sh and ticket-ship-check.sh"
a=$(sed -n '/^# BEGIN protected-match/,/^# END protected-match/p' "$kit/scripts/merge-station.sh")
b=$(sed -n '/^# BEGIN protected-match/,/^# END protected-match/p' "$kit/scripts/ticket-ship-check.sh")
[ -n "$a" ] && [ "$a" = "$b" ] || bad protected "the protected-match block differs between merge-station.sh and ticket-ship-check.sh"

# 9. Script tests (team/kit/scripts/tests/test-*.sh): each attack the adversarial reviews
# proved is kept as a repeatable test. They build throwaway repos under mktemp and need
# git 2.38+, GNU timeout and, for two of them, Python 3.8+ and Node. A test that cannot
# run on this machine says "skipped" and passes. Set KIT_SKIP_TESTS=1 to leave them out.
if [ "${KIT_SKIP_TESTS:-}" != 1 ]; then
  for t in "$kit"/scripts/tests/test-*.sh; do
    [ -f "$t" ] || continue
    if out=$(bash "$t" 2>&1); then echo "  $(printf '%s\n' "$out" | tail -n 1)"; else bad tests "$t"$'\n'"$out"; fi
  done
fi

[ $fail -eq 0 ] && echo "Kit checks passed"
exit $fail
