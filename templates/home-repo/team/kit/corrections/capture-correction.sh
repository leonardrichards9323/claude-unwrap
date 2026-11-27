#!/usr/bin/env bash
# Capture the owner's corrections for the Learn station (ticket 7, spec-01 story 13).
# A UserPromptSubmit hook. Reads the hook JSON on stdin and, when the prompt looks like a
# correction, a standing preference or praise, appends ONE line to the corrections queue.
# Format and privacy rules: team/kit/corrections/README.md.
#
# Rules this script keeps:
# - Always exits 0 and prints nothing, so it can never block, slow or change a prompt.
# - No model calls, no network, no jq, no python. Bash builtins plus a few small grep/sed calls.
# - Anything that matches a secret pattern is skipped entirely (same families as
#   collect-signals.sh), never logged in part.
# - Only the allow-listed shapes below are logged. Ordinary requests are ignored.
#
# Test without Claude Code:
#   echo '{"session_id":"abc","cwd":"/tmp","prompt":"no, use tabs"}' | CORRECTIONS_QUEUE=/tmp/q.jsonl capture-correction.sh

main() {
  local payload line
  payload="$(cat 2>/dev/null)" || return 0
  payload="${payload//$'\r'/}"
  [ -n "$payload" ] || return 0

  shopt -s nocasematch

  # --- Pull the fields out of the hook JSON (flat object, prompt comes after the others) ---
  local rx_prompt='"prompt"[[:space:]]*:[[:space:]]*"(([^"\\]|\\.)*)"'
  local rx_session='"session_id"[[:space:]]*:[[:space:]]*"([^"\\]*)"'
  local rx_cwd='"cwd"[[:space:]]*:[[:space:]]*"(([^"\\]|\\.)*)"'
  local rx_tp='"transcript_path"[[:space:]]*:[[:space:]]*"(([^"\\]|\\.)*)"'
  local raw="" session="" cwd="" tpath=""
  [[ $payload =~ $rx_prompt ]] && raw="${BASH_REMATCH[1]}"
  [ -n "$raw" ] || return 0
  [[ $payload =~ $rx_session ]] && session="${BASH_REMATCH[1]}"
  [[ $payload =~ $rx_cwd ]] && cwd="${BASH_REMATCH[1]}"
  [[ $payload =~ $rx_tp ]] && tpath="${BASH_REMATCH[1]}"
  session="${session//[^A-Za-z0-9_-]/}"
  cwd="$(json_unescape "$cwd")"
  tpath="$(json_unescape "$tpath")"

  local t
  t="$(json_unescape "$raw")"
  t="${t#"${t%%[![:space:]]*}"}"; t="${t%"${t##*[![:space:]]}"}"
  local n=${#t}
  [ "$n" -ge 4 ] || return 0

  # --- Secrets: skip the whole prompt ---
  has_secret "$t" && return 0

  # --- Skip slash commands (one word like /loop or /plugin:cmd, no second slash) ---
  [[ $t =~ ^/[A-Za-z][A-Za-z0-9._:-]*([[:space:]]|$) ]] && return 0

  # --- Classify ---
  local kind=""
  local explicit='(^|[^a-z])remember( that)?[[:space:]]*:|from now on|going forward'
  local deny_open="^(please|can you|could you|would you|will you|help me|i need|i want|i'd like|let's|lets|show me|tell me|what|how|why|when|where|who|is |are |does |do you|ok|okay|alright|thanks|thank you)"
  local deny_phrase="^(no problem|no worries|no need|no idea|never ?mind|don't worry|do not worry|don't bother|don't mind|stop worrying)"
  local correction_open="^(no[,.!:;]|no [a-z]|dont |don't |do not |stop |never |actually[,. ]|wait[,. ])"
  local correction_any="(that's|that is|this is|it's|it is) (wrong|incorrect|not right)|not what i (asked|wanted|meant|said)|i (said|told you|meant|already told|already said|keep saying|keep telling)|how many times|you (should|shouldn't|should not|didn't|did not|forgot|keep|never|always) |[[:space:]]instead([^a-z]|$)"
  local praise='(perfect|exactly right|nailed it|that.s exactly|that.s what i wanted|love it|great (work|job|approach)|keep doing (this|that))'
  local pref_any='(^|[[:space:]])(always|never)[[:space:]]|(^|[^a-z])i prefer'
  local again_rx='[[:space:]]again([^a-z]|$)'
  local you_rx='(^|[^a-z])(you|i)[^a-z]'
  local pivot="(now|next)[, ]+(let's|let us|we|i)[[:space:]]|let's (add|do|build|fix|move)|go ahead and"

  if [[ $t =~ $explicit ]]; then
    kind="preference"                                   # explicit marker: any length up to 600
    [ "$n" -le 600 ] || return 0
  else
    [ "$n" -le 300 ] || return 0                        # long prompts are tasks, not corrections
    [[ $t =~ [?]$ ]] && return 0                        # questions
    [[ $t =~ $deny_phrase ]] && return 0
    [[ $t =~ $deny_open ]] && return 0
    if [[ $t =~ $correction_open ]] || [[ $t =~ $correction_any ]]; then
      kind="correction"
    elif [[ $t =~ $again_rx ]] && [[ $t =~ $you_rx ]]; then
      kind="correction"                                 # "you did it again", "I said X again"
    elif [[ $t =~ $pref_any ]]; then
      kind="preference"
    elif [ "$n" -ge 25 ] && [[ $t =~ $praise ]] && ! [[ $t =~ $pivot ]]; then
      kind="praise"
    fi
  fi
  [ -n "$kind" ] || return 0

  # --- Fields ---
  local text="${t:0:500}"
  local ctx
  ctx="$(last_assistant_line "$tpath")"
  has_secret "$ctx" && ctx=""
  local repo
  repo="$(repo_name "$cwd")"
  local ts
  ts="$(date -u +%Y-%m-%dT%H:%M:%SZ 2>/dev/null)" || return 0

  # --- Queue path ---
  local queue="${CORRECTIONS_QUEUE:-}"
  if [ -z "$queue" ]; then
    if [ "${CLAUDE_CODE_REMOTE:-}" = "true" ]; then
      queue="${CLAUDE_PROJECT_DIR:-${cwd:-.}}/corrections/queue.jsonl"
    else
      queue="${HOME:-.}/.claude/corrections/queue.jsonl"
    fi
  fi
  mkdir -p "$(dirname "$queue")" 2>/dev/null || return 0

  # --- Size cap: past 2 MB, rotate once to queue.jsonl.1 (replacing an older one), so at most ~4 MB is kept ---
  local size
  size=$(wc -c < "$queue" 2>/dev/null || echo 0)
  if [ "${size:-0}" -gt 2097152 ] 2>/dev/null; then
    mv -f "$queue" "$queue.1" 2>/dev/null || return 0
  fi

  line="{\"ts\":\"$ts\",\"repo\":\"$(json_escape "$repo")\",\"session\":\"$session\",\"kind\":\"$kind\",\"text\":\"$(json_escape "$text")\",\"context\":\"$(json_escape "$ctx")\"}"
  printf '%s\n' "$line" >> "$queue" 2>/dev/null
  return 0
}

# Turn the inside of a JSON string into plain text (newlines and tabs become spaces).
json_unescape() {
  printf '%s' "$1" | sed -e 's/\\\\/\x01/g' -e 's/\\"/"/g' -e 's/\\[nrt]/ /g' -e 's#\\/#/#g' -e 's/\x01/\\/g'
}

# Turn plain text into the inside of a JSON string.
json_escape() {
  printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' -e 's/\t/ /g' | tr -d '\000-\010\013-\037' | tr '\n' ' '
}

# Same secret families as collect-signals.sh, written as POSIX extended regexes.
has_secret() {
  local s="$1" rx
  for rx in \
    '(AKIA|ASIA)[0-9A-Z]{16}' \
    'gh[pousr]_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{30,}' \
    'sk-(ant-)?[A-Za-z0-9_-]{20,}' \
    'xox[abprs]-[A-Za-z0-9-]{10,}' \
    'AIza[0-9A-Za-z_-]{35}' \
    '-----BEGIN [A-Z ]*PRIVATE KEY-----' \
    'bearer[[:space:]]+[A-Za-z0-9._~+/=-]{24,}' \
    '(api[_-]?key|secret|token|passwd|password)[^[:alnum:][:space:]:=]?[[:space:]]*[:=][[:space:]]*[^[:alnum:][:space:]:=]?[A-Za-z0-9/+_.=-]{16,}' \
    '(postgres(ql)?|mysql|mongodb(\+srv)?|redis|amqp)://[^[:space:]:@/]+:[^[:space:]@/]+@'
  do
    [[ $s =~ $rx ]] && return 0
  done
  return 1
}

# owner/repo from .git/config in the working folder, else the folder name.
repo_name() {
  local dir="$1" url=""
  if [ -n "$dir" ] && [ -f "$dir/.git/config" ]; then
    url="$(grep -m1 -E '^[[:space:]]*url[[:space:]]*=' "$dir/.git/config" 2>/dev/null | sed -e 's/^[^=]*=[[:space:]]*//' -e 's/\.git$//' -e 's#^.*[:/]\([^:/]*/[^:/]*\)$#\1#')"
  fi
  if [ -n "$url" ] && [[ $url == */* ]]; then printf '%s' "$url"; return; fi
  dir="${dir//\\//}"
  printf '%s' "${dir##*/}"
}

# Best effort: first 160 characters of the agent's last text message, from the end of the
# transcript. Any failure gives an empty string.
last_assistant_line() {
  local tp="$1" l
  [ -n "$tp" ] && [ -f "$tp" ] || return 0
  l="$(tail -c 40000 "$tp" 2>/dev/null | grep -a '"type":"assistant"' | grep -a '"type":"text"' | tail -n 1)"
  [ -n "$l" ] || return 0
  local rx='"type":"text","text":"(([^"\\]|\\.)*)"'
  [[ $l =~ $rx ]] || return 0
  local x
  x="$(json_unescape "${BASH_REMATCH[1]}")"
  x="${x:0:160}"
  printf '%s' "$x"
}

main 2>/dev/null
exit 0
