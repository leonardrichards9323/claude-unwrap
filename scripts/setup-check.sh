#!/usr/bin/env bash
# Does this machine, and this repo, match the setup manifest (SETUP.md)? Decision record 0022.
#
# Usage: scripts/setup-check.sh [--drift] [--shared] [--pc|--cloud] [--root <dir>] [--home <dir>]
#   (no flag)  Check this machine: every manifest row is reported as present, MISSING or
#              DIFFERENT, or listed as one no script can see, or as not for this machine.
#   --drift    Check the repo only (CI): every plugin, skill, role file, hook script, script and
#              routine is in the manifest, and the manifest names nothing that is gone.
#   --shared   A team member's machine: rows marked personal are left out.
#   --pc, --cloud  Say which kind of machine this is. Default: cloud when CLAUDE_CODE_REMOTE=true.
#   --root, --home Use another repo root or home folder (for the tests).
# Exit 0: nothing the install script or an agent can fix is missing or different.
# Exit 1: something is. Exit 2: the manifest itself is wrong.
# Reads only. Never touches secrets, never signs in. The manifest is data: a row can only
# name a path inside the repo or the home folder, or one of the tools listed below.
# Uses bash, awk, grep and sed only, so it runs on Linux CI and in Git Bash.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
home="${HOME:-}"
mode=machine; shared=0; kind=""
while [ $# -gt 0 ]; do
  case "$1" in
    --drift) mode=drift ;;
    --shared) shared=1 ;;
    --pc) kind=pc ;;
    --cloud) kind=cloud ;;
    --root) root="${2:?--root needs a folder}"; shift ;;
    --home) home="${2:?--home needs a folder}"; shift ;;
    -h|--help) sed -n '2,16p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
  shift
done
[ -n "$kind" ] || { [ "${CLAUDE_CODE_REMOTE:-}" = "true" ] && kind=cloud || kind=pc; }
cd "$root" || exit 2
manifest=SETUP.md
[ -f "$manifest" ] || { echo "FAIL [manifest] $root/$manifest not found"; exit 2; }
settings=.claude/settings.json
# The only programs a cmd: row may name. A row is data and never chooses what runs.
tools_allowed=" git bash python3 python node uv gh claude render "
US="$(printf '\037')"

# One line per manifest row: id, where, who, scope, record, check, separated by the unit
# separator so an empty cell stays an empty field. A row is a table line with 8 cells.
rows() {
  awk -F'|' -v s="$US" '
    /^\|/ && NF==10 {
      for (i=2;i<=9;i++) { gsub(/^[ \t]+/,"",$i); gsub(/[ \t]+$/,"",$i) }
      if ($2 == "id" || $2 ~ /^-+$/) next
      c=$9; gsub(/`/,"",c); print $2 s $4 s $6 s $7 s $8 s c
    }' "$manifest"
}
checks() { printf '%s\n' "$all" | awk -F"$US" '{print $6}'; }
# Plugins in the repo settings file, one "name@marketplace<TAB>on|off" per line.
plugins_real() {
  [ -f "$settings" ] || return 0
  awk '/"enabledPlugins"[ ]*:[ ]*\{/{p=1;next} p&&/\}/{p=0} p' "$settings" \
    | sed -n 's/^[ \t]*"\([^"]*\)"[ ]*:[ ]*\(true\|false\).*$/\1 \2/p' \
    | awk '{print $1 "\t" ($2=="true"?"on":"off")}'
}
# A path from a row must stay inside the repo or the home folder.
inside() { case "$1" in ""|/*|*..*|*\\*|[A-Za-z]:*|-*) return 1 ;; esac; return 0; }

merr=0
mbad() { echo "FAIL [manifest] $1"; merr=1; }

# 1. The manifest is well formed. Runs in every mode: a wrong manifest proves nothing.
badlines=$(awk -F'|' '/^\|/ && NF!=10 {printf "%s ", NR}' "$manifest")
[ -z "$badlines" ] || mbad "table line(s) without exactly 8 cells: $badlines"
all="$(rows)"
[ -n "$all" ] || mbad "no rows found"
dups=$(printf '%s\n' "$all" | awk -F"$US" '{print $1}' | sort | uniq -d | tr '\n' ' ')
[ -z "$dups" ] || mbad "ids used twice: $dups"
while IFS="$US" read -r id where who scope record check; do
  [ -n "$id$where$who$scope$record$check" ] || continue
  case "$id" in ""|*[!a-z0-9._-]*|[._-]*) mbad "id '$id' is not lower-case letters, digits, dots and hyphens"; continue ;; esac
  case "$where" in repo|machine|pc|account|cloud|github|code-repo) ;; *) mbad "$id: where '$where' is not one of repo, machine, pc, account, cloud, github, code-repo" ;; esac
  case "$who" in script|agent|person) ;; *) mbad "$id: who '$who' is not script, agent or person" ;; esac
  case "$scope" in shared|personal) ;; *) mbad "$id: scope '$scope' is not shared or personal" ;; esac
  case "$check" in
    ask) ;;
    file:*) inside "${check#file:}" || mbad "$id: '${check#file:}' is not a path inside the repo" ;;
    home:*) inside "${check#home:}" || mbad "$id: '${check#home:}' is not a path inside the home folder" ;;
    link:*=*)
      l="${check#link:}"
      if inside "${l%%=*}" && inside "${l#*=}"; then
        [ -e "${l#*=}" ] || mbad "$id: names ${l#*=}, which is gone"
      else mbad "$id: '$l' is not a home path and a repo path"; fi ;;
    cmd:*)
      spec="${check#cmd:}"; names="${spec%%:*}"
      case "$spec" in *:*) v="${spec#*:}"; case "$v" in ""|*[!0-9.]*|.*|*.|*.*.*) mbad "$id: version '$v' is not a number like 22 or 2.40" ;; esac ;; esac
      [ -n "$names" ] || mbad "$id: cmd: names no tool"
      for c in $(printf '%s' "$names" | tr -c 'a-z0-9._/-' '?' | tr '/' ' '); do
        case "$tools_allowed" in *" $c "*) ;; *) mbad "$id: '$c' is not a tool this check may look for ($tools_allowed)" ;; esac
      done ;;
    plugin:?*@?*:on|plugin:?*@?*:off) ;;
    userset:*=*)
      kv="${check#userset:}"
      case "${kv%%=*}" in ""|*[!A-Za-z0-9_]*) mbad "$id: setting name '${kv%%=*}' is not letters, digits and underscores" ;; esac
      case "${kv#*=}" in ""|*[!A-Za-z0-9_.-]*) mbad "$id: setting value '${kv#*=}' is not letters, digits, dots and hyphens" ;; esac ;;
    *) mbad "$id: check '$check' is not file:, home:, link:, cmd:, plugin:, userset: or ask" ;;
  esac
  case "$record" in
    "") mbad "$id: no decision record" ;;
    [0-9][0-9][0-9][0-9]) ls docs/adr/"$record"-*.md >/dev/null 2>&1 || mbad "$id: decision record $record is not in docs/adr/" ;;
    *) if ! inside "$record"; then mbad "$id: record '$record' is not a path inside the repo"
       elif [ ! -e "$record" ]; then mbad "$id: record '$record' does not exist"; fi ;;
  esac
  case "$check" in file:*) if inside "${check#file:}" && [ ! -e "${check#file:}" ]; then mbad "$id: names ${check#file:}, which is gone"; fi ;; esac
done <<EOF
$all
EOF

if [ "$mode" = drift ]; then
  fail=$merr
  bad() { echo "FAIL [drift] $1"; fail=1; }
  has_check() { checks | grep -qxF -- "$1"; }
  need_file() { has_check "file:$1" || bad "$1 is not in $manifest"; }
  # 2. Every role file, skill, script, routine, workflow and export file has a row.
  #    A folder inside a scripts folder (tests) has one row for the folder.
  for f in team/kit/.claude/agents/* .claude/agents/* team/kit/.claude/workflows/* \
           team/kit/scripts/* scripts/* team/kit/corrections/* skills/library/export/*.md; do
    if [ -f "$f" ] || [ -d "$f" ]; then need_file "$f"; fi
  done
  for f in team/kit/routines/*.md; do
    [ -f "$f" ] || continue
    [ "$(basename "$f")" = README.md ] || need_file "$f"
  done
  for d in team/kit/.claude/skills/*/ .claude/skills/*/ skills/adapted/*/ skills/library/*/ skills/existing/*/ skills/vendor/*/; do
    [ -d "$d" ] || continue
    d="${d%/}"
    [ "$d" = skills/library/export ] || need_file "$d"
  done
  # 3. Every skill the install script links has a row for its link in the home folder.
  for d in skills/adapted/*/ skills/vendor/grill-with-ui/; do
    [ -d "$d" ] || continue
    d="${d%/}"; n="$(basename "$d")"
    has_check "link:.claude/skills/$n=$d" || bad "the link for $n (link:.claude/skills/$n=$d) is not in $manifest"
  done
  # 4. Plugins: the settings file and the manifest agree, both ways.
  real="$(plugins_real)"
  found="$(
    printf '%s\n' "$real" | while IFS="$(printf '\t')" read -r p state; do
      [ -n "$p" ] || continue
      has_check "plugin:$p:$state" || echo "plugin $p ($state in $settings) is not in $manifest with that state"
    done
    checks | sed -n 's/^plugin:\(.*\):\(on\|off\)$/\1/p' | while read -r p; do
      printf '%s\n' "$real" | cut -f1 | grep -qxF -- "$p" || echo "plugin $p is in $manifest but not in $settings"
    done
    # 5. Every plugin the marketplace file offers has a row.
    if [ -f .claude-plugin/marketplace.json ]; then
      awk '/"plugins"[ ]*:/{p=1} p' .claude-plugin/marketplace.json | grep -o '"name"[ ]*:[ ]*"[^"]*"' \
        | sed 's/^"name"[ ]*:[ ]*"\([^"]*\)"$/\1/' | while read -r p; do
        checks | grep -q "^plugin:$p@" || echo "marketplace plugin $p is not in $manifest"
      done
    fi
    # 6. Every script a hook in the settings file runs has a row.
    if [ -f "$settings" ]; then
      grep '"command"' "$settings" | grep -o '[A-Za-z0-9_./-]*\.\(sh\|py\|js\|mjs\|ts\)' | sed 's|^/||' | sort -u | while read -r s; do
        has_check "file:$s" || echo "hook script $s (in $settings) is not in $manifest"
      done
    fi
  )"
  while read -r line; do [ -z "$line" ] || bad "$line"; done <<EOF2
$found
EOF2
  [ "$fail" -eq 0 ] && echo "setup manifest: no drift ($(printf '%s\n' "$all" | wc -l | tr -d ' ') rows)"
  exit "$fail"
fi

[ "$merr" -eq 0 ] || exit 2

# Machine mode.
# Print "major minor" of a tool, from the first number in its --version output.
version_of() { "$1" --version </dev/null 2>/dev/null | head -1 | sed -n 's/^[^0-9]*\([0-9][0-9]*\)\.\{0,1\}\([0-9]*\).*$/\1 \2/p'; }
n_ok=0; n_bad=0; n_person=0; n_ask=0; n_skip=0
left=""; aleft=""; pcleft=""
real="$(plugins_real)"
while IFS="$US" read -r id where who scope record check; do
  [ -n "$id" ] || continue
  if [ "$shared" -eq 1 ] && [ "$scope" = personal ]; then n_skip=$((n_skip+1)); continue; fi
  if [ "$where" = pc ] && [ "$kind" = cloud ]; then n_skip=$((n_skip+1)); pcleft="$pcleft
  $id"; continue; fi
  state=present; note=""
  case "$check" in
    ask) state=ask ;;
    file:*) [ -e "${check#file:}" ] || state=MISSING ;;
    home:*)
      p="$home/${check#home:}"
      if [ ! -e "$p" ] && [ ! -L "$p" ]; then state=MISSING
      elif [ -L "$p" ] && [ ! -e "$p" ]; then state=DIFFERENT; note="a link that points nowhere"
      fi ;;
    link:*)
      l="${check#link:}"; p="$home/${l%%=*}"; src="$root/${l#*=}"
      if [ ! -e "$p" ] && [ ! -L "$p" ]; then state=MISSING
      elif [ -L "$p" ]; then
        t="$(readlink "$p")"
        if [ ! -e "$p" ]; then state=DIFFERENT; note="a link that points nowhere"
        elif [ "${t%/}" != "$src" ]; then state=DIFFERENT; note="a link to $t, not to this repo's copy"; fi
      elif [ -f "$src/SKILL.md" ] && ! cmp -s "$src/SKILL.md" "$p/SKILL.md"; then
        state=DIFFERENT; note="a copy that no longer matches this repo's; run the install script"
      fi ;;
    cmd:*)
      spec="${check#cmd:}"; min=""
      case "$spec" in *:*) min="${spec#*:}"; spec="${spec%%:*}" ;; esac
      state=MISSING
      for c in $(printf '%s' "$spec" | tr '/' ' '); do
        command -v "$c" >/dev/null 2>&1 || continue
        if [ -z "$min" ]; then state=present; break; fi
        v="$(version_of "$c")"
        # No version to read (the Windows Store stub for python3 is one): try the next name.
        [ -n "$v" ] || { state=DIFFERENT; note="could not read the version of $c"; continue; }
        maj="${v%% *}"; mnr="${v#* }"; wmaj="${min%%.*}"; wmnr=0
        case "$min" in *.*) wmnr="${min#*.}" ;; esac
        if [ "$maj" -gt "$wmaj" ] || { [ "$maj" -eq "$wmaj" ] && [ "${mnr:-0}" -ge "$wmnr" ]; }; then state=present; note=""; break; fi
        state=DIFFERENT; note="$c is version $maj.${mnr:-0}, needs $min or newer"
      done ;;
    plugin:*)
      rest="${check#plugin:}"; want="${rest##*:}"; p="${rest%:*}"
      got="$(printf '%s\n' "$real" | awk -F'\t' -v p="$p" '$1==p{print $2}')"
      if [ -z "$got" ]; then state=MISSING; elif [ "$got" != "$want" ]; then state=DIFFERENT; note="is $got in $settings, manifest says $want"; fi ;;
    userset:*)
      kv="${check#userset:}"; k="${kv%%=*}"; v="${kv#*=}"
      f="$home/.claude/settings.json"
      if [ ! -f "$f" ] || ! grep -q "\"$k\"[ ]*:" "$f"; then state=MISSING
      elif ! grep -q "\"$k\"[ ]*:[ ]*\"\{0,1\}$v\"\{0,1\}[ ]*\([,}]\|\$\)" "$f"; then state=DIFFERENT; note="$k is set to another value in ~/.claude/settings.json"; fi ;;
  esac
  case "$state" in
    present) n_ok=$((n_ok+1)); echo "present    $id" ;;
    ask)
      n_ask=$((n_ask+1))
      if [ "$who" = person ]; then left="$left
  $id (no script can see it: confirm with the person)"
      else aleft="$aleft
  $id"; fi ;;
    *)
      if [ "$who" = person ]; then n_person=$((n_person+1)); echo "$state  $id (person)${note:+: $note}"; left="$left
  $id ($state${note:+, $note})"
      else n_bad=$((n_bad+1)); echo "$state  $id ($who)${note:+: $note}"; fi ;;
  esac
done <<EOF
$all
EOF
echo
echo "$kind check: $n_ok present; $n_bad missing or different that the install script or an agent fixes; $n_person missing or different that only the person fixes; $n_ask that no script can see; $n_skip left out"
if [ -n "$aleft" ]; then
  echo
  echo "For an agent to do or confirm (no script can see these; the row in $manifest says how):$aleft"
fi
if [ -n "$left" ]; then
  echo
  echo "Left for the person (the row in $manifest says how):$left"
fi
if [ -n "$pcleft" ]; then
  echo
  echo "Not checked here, this is a cloud session. Still owed on the person's own computer (section 2 of $manifest):$pcleft"
fi
[ "$n_bad" -eq 0 ]
