#!/usr/bin/env bash
# Release gates: design audit, security audit, slop audit (standards/GATES.md).
# Synced from the Home Repo team/kit. Do not edit here.
#
# Each gate passes when a dated report under docs/audits/<gate>/ says "result: pass" for a
# commit that is in this branch's history, and nothing the gate covers has changed since.
# This script only reads those reports and Git. It runs no audit tool and calls no model.
#
# Usage:
#   release-gates.sh status [--max-age DAYS]   one line per gate, then "release-gates: ready|not ready". Exit 0.
#   release-gates.sh check  [--max-age DAYS]   the same lines; exit 0 ready, 1 not ready, 2 not a Git repo.
#   release-gates.sh hook                      Claude Code hook (PreToolUse for Bash and Skill, or UserPromptSubmit).
#        When Impeccable is about to run (the Skill tool with its skill, or Bash with its
#        launcher), prints the allowlist reminder for its engine hosts, every time.
#        Reads the hook JSON on stdin. When the command or prompt looks like shipping and a
#        gate is not green, prints one additionalContext note (a recommendation, never a
#        block). At most one note per repo per hour. Always exits 0, so it can never block.
#
# Report header (the first lines of docs/audits/<gate>/<YYYY-MM-DD>-<target>.md, key: value):
#   gate: design | security | slop
#   target: <what was audited>
#   date: YYYY-MM-DD
#   commit: <full commit id the audit ran on>
#   result: pass | fail
#   tool: <tool and version>
# Anything after the header is the tool's own report and is never read here.
# A gate that does not apply to a repo is switched off with docs/audits/<gate>/NOT-APPLICABLE.md,
# whose first line says why (the owner's decision, recorded in the repo, never in a report).
set -u
export LC_ALL=C
export GIT_NO_REPLACE_OBJECTS=1
g() { git -c core.fsmonitor= -c core.hooksPath=/dev/null -c core.quotePath=false --no-pager "$@"; }

max_age=${RELEASE_GATES_MAX_AGE:-30}
gates="design security slop"

# What each gate covers, as git pathspecs (used for "applies" and for "changed since").
ui_rx='\.(tsx|jsx|html|htm|css|scss|less|vue|svelte|astro)$'
code_rx='(^|/)(pyproject\.toml|requirements[^/]*\.txt|package\.json|Dockerfile|Pipfile|poetry\.lock|uv\.lock)$|\.(py|ts|tsx|js|jsx|mjs|cjs|go|rs|rb|php|java|cs|sh|ps1|sql|tf|yml|yaml)$'

files=""
# Tracked files, minus vendored copies and agent configuration (not this repo's own product).
tracked() { [ -n "$files" ] || files=$(g ls-files 2>/dev/null | grep -Ev '(^|/)(node_modules|vendor|[.]claude|[.]agents?)/|^(mods|skills)/vendor/'); printf '%s
' "$files"; }
applies() {
  case "$1" in
    design)   tracked | grep -v '^docs/audits/' | grep -Eq "$ui_rx" ;;
    security) tracked | grep -v '^docs/audits/' | grep -Eq "$code_rx" ;;
    slop)     return 0 ;;
    *) return 1 ;;
  esac
}
# The paths a gate covers, for the "changed since the report" check.
covered() {
  case "$1" in
    design)   tracked | grep -v '^docs/audits/' | grep -E "$ui_rx" ;;
    security) tracked | grep -v -E '^docs/' | grep -E "$code_rx" ;;
    slop)     tracked | grep -v '^docs/audits/' ;;
  esac
}

# header KEY FILE: the value of "KEY:" in the first 12 lines of FILE (CR stripped).
header() { head -n 12 "$2" 2>/dev/null | tr -d '\r' | grep -m1 -E "^$1:[[:space:]]*" | sed -E "s/^$1:[[:space:]]*//; s/[[:space:]]+$//"; }

# days_since YYYY-MM-DD: whole days from that date to today, or 99999 if unreadable.
days_since() {
  local then now
  then=$(date -u -d "$1" +%s 2>/dev/null) || then=$(date -u -j -f %Y-%m-%d "$1" +%s 2>/dev/null) || { echo 99999; return; }
  now=$(date -u +%s)
  echo $(( (now - then) / 86400 ))
}

# newest_report GATE: the report file with the latest date: line (file name as a tie-break).
newest_report() {
  local f best="" bestkey="" key
  for f in docs/audits/"$1"/*.md; do
    [ -f "$f" ] || continue
    key="$(header date "$f") $(basename "$f")"
    if [ -z "$best" ] || [[ "$key" > "$bestkey" ]]; then best=$f; bestkey=$key; fi
  done
  printf '%s' "$best"
}

# gate_state GATE: prints "<state> <detail>" where state is pass, fail, stale, missing or n/a.
gate_state() {
  local gate=$1 f result commit d age changed n head
  if [ -f "docs/audits/$gate/NOT-APPLICABLE.md" ]; then echo "n/a $(head -n 1 "docs/audits/$gate/NOT-APPLICABLE.md" | tr -d '' | cut -c1-120)"; return; fi
  applies "$gate" || { echo "n/a nothing in this repo for this gate"; return; }
  f=$(newest_report "$gate")
  [ -n "$f" ] || { echo "missing no report under docs/audits/$gate/"; return; }
  result=$(header result "$f"); commit=$(header commit "$f"); d=$(header date "$f")
  [[ $d =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] || { echo "stale $f has no date: line"; return; }
  [ "$result" = pass ] || { echo "fail $f ($d) says result: ${result:-unknown}"; return; }
  [[ $commit =~ ^[0-9a-f]{40}$ ]] || { echo "stale $f has no full commit: line"; return; }
  head=$(g rev-parse HEAD 2>/dev/null) || { echo "stale no commits yet"; return; }
  g merge-base --is-ancestor "$commit" "$head" 2>/dev/null || { echo "stale $f was for a commit that is not in this history"; return; }
  age=$(days_since "$d")
  [ "$age" -le "$max_age" ] || { echo "stale $f is $age days old (limit $max_age)"; return; }
  changed=$(covered "$gate" | g diff --name-only "$commit" "$head" -- 2>/dev/null | grep -Fxf /dev/stdin <(covered "$gate") 2>/dev/null | wc -l | tr -d ' ')
  if [ "${changed:-0}" -gt 0 ]; then echo "stale $changed covered file(s) changed since the report commit ($d)"; return; fi
  echo "pass $f ($d)"
}

# status_lines: one line per gate; sets ready=0 (yes) or 1 (no).
ready=0
status_lines() {
  local gate st
  ready=0
  for gate in $gates; do
    st=$(gate_state "$gate")
    printf '%s: %s\n' "$gate" "$st"
    case "${st%% *}" in pass|n/a) ;; *) ready=1 ;; esac
  done
}

in_repo() { g rev-parse --show-toplevel >/dev/null 2>&1; }
goto_root() { cd "$(g rev-parse --show-toplevel)" || exit 2; }

cmd=${1:-status}; shift || true
while [ $# -gt 0 ]; do
  case "$1" in
    --max-age) max_age=${2:-30}; shift 2 ;;
    *) echo "unknown argument: $1"; exit 2 ;;
  esac
done
[[ $max_age =~ ^[0-9]+$ ]] || max_age=30

case "$cmd" in
  status|check)
    in_repo || { echo "release-gates: not a Git repo"; exit 2; }
    goto_root
    status_lines
    if [ $ready -eq 0 ]; then echo "release-gates: ready"; else echo "release-gates: not ready (standards/GATES.md says how each gate passes)"; fi
    [ "$cmd" = status ] && exit 0
    exit $ready
    ;;
  hook) ;;
  *) echo "usage: release-gates.sh status|check [--max-age DAYS] | hook"; exit 2 ;;
esac

# ---- hook mode: never fails, never blocks ----
impeccable_hosts="Reminder for the owner before Impeccable runs: its engine downloads from github.com and objects.githubusercontent.com. In a cloud session, add both hosts to the environment allowlist first (Environment settings), or the audit runs as rubric only with no detector. Pass this on in one line."
main_hook() {
  local payload event text rx_cmd rx_prompt rx_event rx_tool tool=""
  payload="$(cat 2>/dev/null)" || return 0
  payload="${payload//$'\r'/}"
  [ -n "$payload" ] || return 0
  rx_event='"hook_event_name"[[:space:]]*:[[:space:]]*"([A-Za-z]+)"'
  rx_tool='"tool_name"[[:space:]]*:[[:space:]]*"([A-Za-z_]+)"'
  rx_cmd='"command"[[:space:]]*:[[:space:]]*"(([^"\\]|\\.)*)"'
  rx_prompt='"prompt"[[:space:]]*:[[:space:]]*"(([^"\\]|\\.)*)"'
  event=""; [[ $payload =~ $rx_event ]] && event="${BASH_REMATCH[1]}"
  [[ $payload =~ $rx_tool ]] && tool="${BASH_REMATCH[1]}"
  text=""
  shopt -s nocasematch
  case "$event" in
    PreToolUse)
      [[ $payload =~ $rx_cmd ]] && text="${BASH_REMATCH[1]}"
      # Impeccable is about to run (its skill, or its launcher from Bash): remind the owner
      # about the engine's download hosts every time, cloud or local, no stamp.
      local rx_skill='"skill"[[:space:]]*:[[:space:]]*"[^"]*impeccable'
      if { [ "$tool" = Skill ] && [[ $payload =~ $rx_skill ]]; } || { [ "$tool" = Bash ] && [[ $text =~ (scripts/impeccable|impeccable\.cmd|(^|[[:space:]])/impeccable([[:space:]]|$)) ]]; }; then
        printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","additionalContext":"%s"}}\n' "$impeccable_hosts"
        return 0
      fi
      [ "$tool" = Bash ] || return 0
      local ship_cmd='(^|[;&|[:space:]])(gh[[:space:]]+(pr[[:space:]]+(create|merge|ready)|release[[:space:]]+create)|git[[:space:]]+push[[:space:]]+[^;&|]*--tags|vercel([[:space:]]|$)|netlify[[:space:]]+deploy|fly(ctl)?[[:space:]]+deploy|wrangler[[:space:]]+(deploy|publish)|railway[[:space:]]+up|docker[[:space:]]+push|npm[[:space:]]+publish|twine[[:space:]]+upload|gcloud[[:space:]]+run[[:space:]]+deploy|az[[:space:]]+webapp|aws[[:space:]]+(s3[[:space:]]+sync|deploy)|kubectl[[:space:]]+(apply|rollout)|terraform[[:space:]]+apply)'
      [[ $text =~ $ship_cmd ]] || return 0 ;;
    UserPromptSubmit)
      [[ $payload =~ $rx_prompt ]] && text="${BASH_REMATCH[1]}"
      [ "${#text}" -le 2000 ] || return 0
      local ship_words='(^|[^a-z])(ship (it|this|the|them)|ready to (ship|deploy|send|deliver|launch|go live)|deploy|go live|to prod(uction)?|release (it|this|the|them|candidate)|launch (it|this|the)|final version|send (it |this |them )?to the client|hand (it |this |them )?over|publish (it|this|the))([^a-z]|$)'
      [[ $text =~ $ship_words ]] || return 0 ;;
    *) return 0 ;;
  esac
  shopt -u nocasematch

  in_repo || return 0
  goto_root
  # At most one note per repo per hour: a stamp file keyed by the repo's first commit.
  local state_dir stamp id now last
  id=$(g rev-list --max-parents=0 HEAD 2>/dev/null | tail -n 1); id=${id:-norepo}
  state_dir="${RELEASE_GATES_STATE:-${HOME:-.}/.claude/release-gates}"
  mkdir -p "$state_dir" 2>/dev/null || return 0
  stamp="$state_dir/$id.stamp"
  now=$(date -u +%s)
  last=$(cat "$stamp" 2>/dev/null || echo 0)
  [[ $last =~ ^[0-9]+$ ]] || last=0
  [ $((now - last)) -ge 3600 ] || return 0

  local lines
  lines=$(status_lines; echo "READY=$ready")
  case "$lines" in *"READY=1") ;; *) return 0 ;; esac
  lines=${lines%$'
'READY=1}
  printf '%s' "$now" > "$stamp" 2>/dev/null
  # One short note for Claude to pass on. Plain ASCII, no quotes from the repo in it.
  local note
  note="Release gates (standards/GATES.md): this looks like shipping, and not every gate is green. "
  note="$note$(printf '%s' "$lines" | tr '\n' ';' | sed 's/;/; /g; s/"/ /g; s/\\/\//g') "
  note="${note}Recommend running the missing or stale audits first and saving each report under docs/audits/<gate>/. This is a recommendation for the owner, not a block; proceed if they say so."
  case "$lines" in *"design: pass"*|*"design: n/a"*) ;; *) note="$note Design gate: $impeccable_hosts" ;; esac
  printf '{"hookSpecificOutput":{"hookEventName":"%s","additionalContext":"%s"}}\n' "$event" "$note"
  return 0
}
main_hook 2>/dev/null
exit 0
