#!/usr/bin/env bash
# Learned rules: apply every standards/rules.d/*.rule to the tracked files (a gate).
# Synced from the Home Repo team/kit. Do not edit here. The Home Repo keeps an
# identical copy at scripts/run-rules.sh (scripts/check-kit.sh compares them).
#
# Usage, from the repo root:
#   run-rules.sh                        validate every rule, then apply each one
#   run-rules.sh --validate             validate every rule file only
#   run-rules.sh --validate-stdin NAME  validate one rule read from stdin (no Git, no files
#                                       read); is-check-only.sh pipes a blob in here
# Exit 0: every rule is valid and passes. Exit 1: anything else.
#
# A rule is data, never code. One file per rule, standards/rules.d/<name>.rule, where
# <name> matches [a-z0-9][a-z0-9-]{1,60}. Printable ASCII and newlines only, at most
# 10 lines and 2048 bytes, every line "key: value", each key at most once:
#   id: <same charset as <name>, unique across all rules>
#   message: <what is wrong, at most 160 characters>
#   paths: <one Git glob, for example app/**/*.py; never under standards/>
#   forbid: <one extended regular expression that must NOT appear in any matching file>
#   require: <one that MUST appear in each matching file>   (exactly one of forbid, require)
#   lesson: <the lesson id, YYYY-MM-DD-<slug>>
# The regex is only ever an argument to grep -E -e "$re" --. Nothing in a rule is
# evaluated, sourced or run. Back-references are refused (they can be slow).
#
# Limits added after the third adversarial review (2026-11-26):
#   - A rule with both forbid and require is invalid (before, the forbid was dropped silently).
#   - Rules read the committed bytes (the index blobs), never the working tree, so a
#     .gitattributes encoding or filter cannot hide text from a rule. Stage a change
#     (git add) before running this by hand.
#   - No rule reads standards/: paths may not start there, and files under standards/ are
#     left out of every glob. So one rule file can never make another rule fail.
#   - Repetition counts {n,m} are at most 50 and may not follow a group or another
#     count: nested counts make grep compile for minutes. Every grep call also runs under
#     "timeout" (5 seconds); a rule that runs out of time is invalid or failed, never passed.
#     Needs the "timeout" command (GNU coreutils; Git Bash and Linux have it).
# Limits added after the fourth round (verification, 2026-11-26):
#   - The upper bounds of all repetition counts in one regex add up to at most 100. Twenty-four
#     counts of 50 passed the limits above, took about 4 seconds to compile and 3 seconds
#     per file. The compile check now has 1 second, so a rule near the line is invalid on
#     every machine, not only on a slow one.
#   - One time budget for the whole run (120 seconds). A run that uses it up fails and says
#     so; it never passes. RUN_RULES_BUDGET_SECS may lower the budget, never raise it.
#   - NUL bytes are removed from a file before grep reads it, and grep reads every file as
#     text. So UTF-16 text, or a NUL slipped into a word, no longer passes a forbid rule
#     unread. A forbid rule with a wide glob therefore also reads images and other binary
#     files; keep such globs narrow.
# What a rule can still do, accepted: fail on files that do not exist yet (a rule on
# tests/** that today matches nothing). It can only add a way for CI to fail; the owner
# removes it. "require" counts an empty file as missing the text.
set -u
export LC_ALL=C
max_lines=10
max_bytes=2048
max_re=200
max_count=50
max_count_sum=100
compile_secs=1
grep_secs=5
budget_secs=120
case "${RUN_RULES_BUDGET_SECS:-}" in
  ''|*[!0-9]*|??????*) ;;
  *) [ "$((10#$RUN_RULES_BUDGET_SECS))" -ge $budget_secs ] || budget_secs=$((10#$RUN_RULES_BUDGET_SECS)) ;;
esac
name_rx='^[a-z0-9][a-z0-9-]{1,60}$'
command -v timeout >/dev/null 2>&1 || { echo "run-rules.sh needs the 'timeout' command (GNU coreutils)"; exit 1; }

# counts_ok REGEX: exit status 1 if a repetition count is too large or stacked, 2 if the
# upper bounds of all counts add up to more than max_count_sum.
counts_ok() {
  local rest=$1 n hi sum=0
  local rx_stacked='[)}*+?]\{' rx_count='\{([0-9]*),?([0-9]*)\}'
  [[ $rest =~ $rx_stacked ]] && return 1
  while [[ $rest =~ $rx_count ]]; do
    for n in "${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}"; do
      [ -z "$n" ] && continue
      [ ${#n} -le 3 ] && [ "$((10#$n))" -le $max_count ] || return 1
    done
    hi=${BASH_REMATCH[2]:-${BASH_REMATCH[1]}}
    sum=$((sum + 10#${hi:-0}))
    [ $sum -le $max_count_sum ] || return 2
    rest=${rest#*"${BASH_REMATCH[0]}"}
  done
  return 0
}

# validate_rule FILE LABEL: print each problem as "Invalid rule LABEL: ..."; exit status 1 if any.
# On success sets r_id, r_message, r_paths, r_mode (forbid|require), r_re, r_lesson.
validate_rule() {
  local file=$1 label=$2 bad=0 n line key val seen=" " has_forbid=0 has_require=0 rc
  r_id=""; r_message=""; r_paths=""; r_mode=""; r_re=""; r_lesson=""
  n=$(wc -c < "$file")
  if [ "$n" -eq 0 ] || [ "$n" -gt $max_bytes ]; then
    echo "Invalid rule $label: size $n bytes (1 to $max_bytes allowed)"; return 1
  fi
  if [ "$(tr -d '\n\040-\176' < "$file" | wc -c)" -ne 0 ]; then
    echo "Invalid rule $label: bytes other than printable ASCII and newline"; return 1
  fi
  n=$(awk 'END { print NR }' "$file")
  if [ "$n" -gt $max_lines ]; then echo "Invalid rule $label: $n lines (at most $max_lines)"; return 1; fi
  while IFS= read -r line || [ -n "$line" ]; do
    if [[ ! $line =~ ^([a-z]+):\ (.+)$ ]]; then
      echo "Invalid rule $label: line is not 'key: value'"; bad=1; continue
    fi
    key=${BASH_REMATCH[1]}; val=${BASH_REMATCH[2]}
    case "$seen" in *" $key "*) echo "Invalid rule $label: key '$key' appears twice"; bad=1; continue ;; esac
    seen="$seen$key "
    case "$key" in
      id) r_id=$val ;;
      message) r_message=$val ;;
      paths) r_paths=$val ;;
      forbid) has_forbid=1; r_mode=$key; r_re=$val ;;
      require) has_require=1; r_mode=$key; r_re=$val ;;
      lesson) r_lesson=$val ;;
      *) echo "Invalid rule $label: unknown key '$key'"; bad=1 ;;
    esac
  done < "$file"
  if [ $has_forbid -eq 1 ] && [ $has_require -eq 1 ]; then
    echo "Invalid rule $label: both forbid and require (exactly one is allowed)"; bad=1
  fi
  [[ $r_id =~ $name_rx ]] || { echo "Invalid rule $label: id missing or not [a-z0-9][a-z0-9-]{1,60}"; bad=1; }
  if [ -z "$r_message" ] || [ ${#r_message} -gt 160 ]; then echo "Invalid rule $label: message missing or over 160 characters"; bad=1; fi
  if [[ ! $r_paths =~ ^[A-Za-z0-9._*?/-]{1,200}$ ]] || [[ $r_paths == /* ]] || [[ $r_paths == -* ]] || [[ $r_paths == *..* ]] || [[ $r_paths == ./* ]]; then
    echo "Invalid rule $label: paths missing, or not one relative glob of letters, digits and . _ * ? / -"; bad=1
  elif [[ ${r_paths,,} == standards* ]]; then
    echo "Invalid rule $label: paths may not start with standards (rules never read standards/)"; bad=1
  fi
  if [ -z "$r_mode" ]; then
    echo "Invalid rule $label: needs forbid or require"; bad=1
  elif [ ${#r_re} -gt $max_re ]; then
    echo "Invalid rule $label: regex over $max_re characters"; bad=1
  elif [[ $r_re =~ \\[0-9] ]]; then
    echo "Invalid rule $label: back-references are not allowed"; bad=1
  elif counts_ok "$r_re"; rc=$?; [ $rc -eq 2 ]; then
    echo "Invalid rule $label: the repetition counts {n,m} add up to more than $max_count_sum"; bad=1
  elif [ $rc -ne 0 ]; then
    echo "Invalid rule $label: repetition counts {n,m} must be at most $max_count and may not follow a group, a count or * + ?"; bad=1
  else
    timeout "$compile_secs" grep -E -q -e "$r_re" -- /dev/null 2>/dev/null; rc=$?
    if [ $rc -eq 124 ] || [ $rc -ge 128 ]; then
      echo "Invalid rule $label: the regular expression took too long to compile"; bad=1
    elif [ $rc -gt 1 ]; then
      echo "Invalid rule $label: not a valid extended regular expression"; bad=1
    fi
  fi
  [[ $r_lesson =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}-[a-z0-9-]{1,60}$ ]] || { echo "Invalid rule $label: lesson missing or not YYYY-MM-DD-<slug>"; bad=1; }
  return $bad
}

if [ "${1:-}" = "--validate-stdin" ]; then
  [ $# -eq 2 ] || { echo "Usage: run-rules.sh --validate-stdin NAME"; exit 1; }
  tmp=$(mktemp) || exit 1
  trap 'rm -f "$tmp"' EXIT
  head -c $((max_bytes + 1)) > "$tmp"
  label=$2
  [[ $label =~ ^[A-Za-z0-9._/-]{1,120}$ ]] || label="(stdin)"
  validate_rule "$tmp" "$label" >&2 || exit 1
  echo "$r_id"   # the caller checks ids for duplicates
  exit 0
fi

export GIT_NO_REPLACE_OBJECTS=1
g() { git -c core.fsmonitor= -c core.hooksPath=/dev/null -c core.quotePath=false "$@"; }
fail=0
ids=" "
rules=()
tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT
# Rules are read from the index (the committed bytes, whatever the checkout's line endings).
while IFS= read -r -d '' entry; do
  f=${entry#*$'\t'}; meta=${entry%%$'\t'*}
  b=${f#standards/rules.d/}
  if [[ ! $b =~ ^[a-z0-9][a-z0-9-]{1,60}\.rule$ ]]; then
    echo "Invalid rule file name: $f (only <name>.rule, lowercase letters, digits, hyphens)"; fail=1; continue
  fi
  read -r mode oid _stage <<<"$meta"
  [ "$mode" = 100644 ] || { echo "Invalid rule $f: mode $mode (only a regular 100644 file)"; fail=1; continue; }
  g cat-file blob "$oid" > "$tmp/${#rules[@]}.rule" 2>/dev/null || { echo "Invalid rule $f: cannot read it"; fail=1; continue; }
  if ! validate_rule "$tmp/${#rules[@]}.rule" "$f"; then fail=1; continue; fi
  case "$ids" in *" $r_id "*) echo "Invalid rule $f: duplicate id '$r_id'"; fail=1; continue ;; esac
  ids="$ids$r_id "
  rules+=("$f")
done < <(g ls-files -s -z -- standards/rules.d/)

if [ "${1:-}" = "--validate" ]; then
  [ $fail -eq 0 ] && echo "Rules valid (${#rules[@]})"
  exit $fail
fi
[ $# -eq 0 ] || { echo "Usage: run-rules.sh [--validate | --validate-stdin NAME]"; exit 1; }

# Each rule is applied to the index blob of every matching file: the committed bytes,
# not the working copy, with NUL bytes removed and read as text (grep -a). Symlinks and
# submodule links are skipped. standards/ is never read. The whole loop has one time
# budget; SECONDS counts from the start of this script.
out_of_time=0
for i in "${!rules[@]}"; do
  [ $out_of_time -eq 0 ] || break
  validate_rule "$tmp/$i.rule" "${rules[$i]}" >/dev/null || { fail=1; continue; }
  hits=""
  while IFS= read -r -d '' entry; do
    p=${entry#*$'\t'}
    read -r mode oid _stage <<<"${entry%%$'\t'*}"
    case "$mode" in 100644|100755) ;; *) continue ;; esac
    if [ "$SECONDS" -ge "$budget_secs" ]; then out_of_time=1; break; fi
    g cat-file blob "$oid" 2>/dev/null | tr -d '\000' > "$tmp/blob"
    [ "${PIPESTATUS[0]}" -eq 0 ] || { hits="$hits  $p: cannot read the committed file"$'\n'; continue; }
    timeout "$grep_secs" grep -E -q -a -e "$r_re" -- "$tmp/blob" 2>/dev/null; rc=$?
    if [ $rc -gt 1 ]; then
      hits="$hits  $p: the check did not finish in $grep_secs seconds"$'\n'
    elif [ "$r_mode" = forbid ] && [ $rc -eq 0 ]; then
      hits="$hits  $p:$(timeout "$grep_secs" grep -E -n -a -e "$r_re" -- "$tmp/blob" 2>/dev/null | cut -d: -f1 | head -n 5 | tr '\n' ' ')"$'\n'
    elif [ "$r_mode" = require ] && [ $rc -eq 1 ]; then
      hits="$hits  $p"$'\n'
    fi
  done < <(g ls-files -s -z -- ":(glob)$r_paths" ":(exclude,top)standards")
  if [ -n "$hits" ]; then
    echo "Rule $r_id failed ($r_mode, lesson $r_lesson): $r_message"
    printf '%s' "$hits"
    fail=1
  fi
done
if [ $out_of_time -eq 1 ] || [ "$SECONDS" -ge "$budget_secs" ]; then
  echo "Rules did not finish: the run used up its time budget of $budget_secs seconds, so not every rule was applied to every file. This is a failure, not a pass. Look for a rule with a slow regular expression or a very wide paths glob in standards/rules.d/."
  exit 1
fi
[ $fail -eq 0 ] && echo "Rules passed (${#rules[@]})"
exit $fail
