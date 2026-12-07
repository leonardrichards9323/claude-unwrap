#!/usr/bin/env bash
# Install every item of the setup manifest (SETUP.md) that a script may install. Decision record 0022.
#
# Usage: scripts/setup-install.sh [--dry-run] [--links-only] [--shared] [--pc|--cloud] [--home <dir>]
#   --dry-run     Say what would change and change nothing. Does not run the check.
#   --links-only  Do step 1 only (what scripts/link-skills.sh runs).
#   --shared      A team member's machine: passed on to the check, which leaves out personal rows.
#   --pc, --cloud Say which kind of machine this is. Default: cloud when CLAUDE_CODE_REMOTE=true.
#   --home        Use another home folder (for the tests).
# What it does, and nothing else:
#   1. Puts the skills in skills/adapted and skills/vendor/grill-with-ui into ~/.claude/skills,
#      as links. Where the system cannot make links (Git Bash on Windows without Developer
#      Mode) it copies them and marks each copy, and refreshes its own marked copies on every run.
#   2. On a PC: makes ~/prototypes, the only folder 100x is used in.
#   3. On a PC: sets autoCompactWindow to 240000 in ~/.claude/settings.json when the key is
#      absent. A value already there is left alone and the check reports it.
#   4. Runs scripts/setup-check.sh and prints what is left for an agent and for the person.
# Safe to run twice. Downloads nothing, installs no program, never touches secrets, never
# signs in, never writes outside the home folder given. It never replaces a folder or a link
# it did not make, except a link that points nowhere.
set -u
here="$(cd "$(dirname "$0")/.." && pwd)"
home="${HOME:-}"
dry=0; kind=""; pass=""; linksonly=0
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) dry=1 ;;
    --links-only) linksonly=1 ;;
    --shared) pass="$pass --shared" ;;
    --pc) kind=pc ;;
    --cloud) kind=cloud ;;
    --home) home="${2:?--home needs a folder}"; shift ;;
    -h|--help) sed -n '2,21p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
  shift
done
[ -n "$kind" ] || { [ "${CLAUDE_CODE_REMOTE:-}" = "true" ] && kind=cloud || kind=pc; }
[ -n "$home" ] && [ -d "$home" ] || { echo "home folder '$home' not found" >&2; exit 2; }
say() { echo "$1"; }
run() { if [ "$dry" -eq 1 ]; then say "would: $1"; else say "$1"; fi; }
marker=.copied-by-setup-install

# Make $2 a link to $1, or a marked copy where links cannot be made.
place() {
  # Git Bash copies on "ln -s" unless told to make real links; with this it fails instead.
  if MSYS=winsymlinks:nativestrict ln -s "$1" "$2" 2>/dev/null && [ -L "$2" ]; then return 0; fi
  rm -rf "${2:?}"
  cp -R "$1" "$2" && : > "$2/$marker" && say "  (no links on this system: copied; run this script again after each git pull)"
}

# 1. Skills.
dest="$home/.claude/skills"
[ "$dry" -eq 1 ] || mkdir -p "$dest"
for d in "$here"/skills/adapted/*/ "$here"/skills/vendor/grill-with-ui/; do
  [ -d "$d" ] || continue
  d="${d%/}"; name="$(basename "$d")"; target="$dest/$name"
  if [ -L "$target" ]; then
    t="$(readlink "$target")"
    if [ "${t%/}" = "$d" ]; then say "ok: $name already linked"
    elif [ ! -e "$target" ]; then
      run "relink $name (the old link pointed nowhere)"
      [ "$dry" -eq 1 ] || { rm "$target" && place "$d" "$target"; }
    else say "kept: $name is a link to $t, not to this repo. Remove it by hand to take this repo's copy"
    fi
  elif [ -f "$target/$marker" ]; then
    run "refresh the copy of $name"
    [ "$dry" -eq 1 ] || { rm -rf "${target:?}" && place "$d" "$target"; }
  elif [ -e "$target" ]; then
    say "kept: $target exists and this script did not make it. Remove it by hand to take this repo's copy"
  else
    run "link $name"
    [ "$dry" -eq 1 ] || place "$d" "$target"
  fi
done
[ "$linksonly" -eq 0 ] || exit 0

if [ "$kind" = pc ]; then
  # 2. The prototypes folder.
  if [ -d "$home/prototypes" ]; then say "ok: prototypes folder exists"
  else run "make $home/prototypes"; [ "$dry" -eq 1 ] || mkdir -p "$home/prototypes"; fi

  # 3. The compaction limit. Only added when absent, and only when the file is valid JSON.
  #    Python runs isolated (-I) so a file in the current folder cannot be imported.
  f="$home/.claude/settings.json"
  py=""; for c in python3 python; do command -v "$c" >/dev/null 2>&1 && "$c" -I -c 'import sys; sys.exit(0 if sys.version_info[0]==3 else 1)' </dev/null 2>/dev/null && { py="$c"; break; }; done
  if [ -f "$f" ] && grep -q '"autoCompactWindow"[ ]*:' "$f"; then
    say "ok: autoCompactWindow is already set in ~/.claude/settings.json (the check reports its value)"
  elif [ -z "$py" ]; then
    say "left: no Python 3 found, so autoCompactWindow was not set. Add \"autoCompactWindow\": 240000 to $f by hand"
  else
    run "set autoCompactWindow to 240000 in $f (a copy of the old file is kept beside it, readable by you only)"
    if [ "$dry" -eq 0 ]; then
      mkdir -p "$home/.claude"
      "$py" -I - "$f" <<'PY' || say "left: $f is not valid JSON or changed while this ran, so it was not changed. Add \"autoCompactWindow\": 240000 by hand"
import json, os, stat, sys
p = sys.argv[1]
d = {}
mode = 0o600
before = None
if os.path.exists(p):
    st = os.stat(p)
    before = (st.st_mtime_ns, st.st_size)
    mode = stat.S_IMODE(st.st_mode)
    with open(p, "rb") as fh:
        raw = fh.read()
    d = json.loads(raw.decode("utf-8"))
    if not isinstance(d, dict):
        raise SystemExit(1)
    bak = p + ".before-setup-install"
    if os.path.lexists(bak):
        os.remove(bak)
    fd = os.open(bak, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    with os.fdopen(fd, "wb") as fh:
        fh.write(raw)
d["autoCompactWindow"] = 240000
tmp = p + ".tmp-setup-install"
if os.path.lexists(tmp):
    os.remove(tmp)
fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
with os.fdopen(fd, "w", encoding="utf-8") as fh:
    json.dump(d, fh, indent=2)
    fh.write("\n")
os.chmod(tmp, mode)
# Another program (Claude Code itself) may have written the file meanwhile: then do nothing.
if before is not None:
    st = os.stat(p)
    if (st.st_mtime_ns, st.st_size) != before:
        os.remove(tmp)
        raise SystemExit(1)
os.replace(tmp, p)
PY
    fi
  fi
fi

# 4. The check says what is left.
if [ "$dry" -eq 1 ]; then
  echo; say "Dry run: nothing was changed and the check was not run. Run again without --dry-run."
  exit 0
fi
echo
# shellcheck disable=SC2086
bash "$here/scripts/setup-check.sh" "--$kind" --home "$home" $pass
