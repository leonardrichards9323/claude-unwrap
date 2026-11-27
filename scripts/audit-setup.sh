#!/usr/bin/env bash
# Read-only audit of a Claude setup. Prints facts; changes nothing; never prints secret values.
# Usage: scripts/audit-setup.sh [folder-with-repos ...]
set -u
say() { printf '\n== %s\n' "$1"; }
have() { command -v "$1" >/dev/null 2>&1; }
cfg="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
redact() { sed -E 's/("?(token|key|secret|password|cookie|authorization)[A-Za-z_]*"?\s*[:=]\s*)"[^"]*"/\1"<redacted>"/Ig'; }

say "machine"
uname -s -r -m 2>/dev/null || ver 2>/dev/null
echo "shell: ${SHELL:-unknown}  user folder: $HOME"
echo "date: $(date -u +%Y-%m-%dT%H:%MZ)  time zone: $(date +%Z)"

say "claude code"
if have claude; then claude --version 2>/dev/null | head -1; else echo "claude CLI not on PATH"; fi
[ -d "$cfg" ] && echo "config folder: $cfg" || echo "no $cfg folder"

say "tools on PATH"
for t in git gh glab node npm python python3 ffmpeg ffprobe docker code; do
  if have "$t"; then
    v=$("$t" --version 2>&1 | head -1 | cut -c1-60)
    case "$t" in python3) case "$v" in *"was not found"*|"") v="store stub or missing (trap: hooks that call python3 fail)";; esac;; esac
    printf '  %-8s %s\n' "$t" "$v"
  else printf '  %-8s missing\n' "$t"; fi
done

say "git host"
if have gh; then gh auth status 2>&1 | grep -E 'Logged in|not logged' | head -3; else echo "gh missing"; fi

say "settings (keys and non-secret values)"
for f in "$cfg/settings.json" "$cfg/settings.local.json"; do
  [ -f "$f" ] || continue
  echo "-- $f"
  if have python; then python -I - "$f" <<'PY'
import json,sys
p=sys.argv[1]
try: d=json.load(open(p,encoding='utf-8'))
except Exception as e: print("  cannot parse:",e); sys.exit()
for k,v in d.items():
    if k=="enabledPlugins": print("  enabledPlugins:", ", ".join(sorted(x for x,on in v.items() if on)))
    elif k=="extraKnownMarketplaces":
        for n,m in v.items(): s=m.get("source",{}); print(f"  marketplace {n}: {s.get('source')} {s.get('repo') or s.get('path') or ''}")
    elif k=="hooks": print("  hooks:", ", ".join(f"{ev} x{len(hs)}" for ev,hs in v.items()))
    elif k=="pluginConfigs": print("  pluginConfigs:", ", ".join(v.keys()))
    elif k in ("env","apiKeyHelper"): print(f"  {k}: <present, values not shown>")
    else: print(f"  {k}: {v if len(str(v))<80 else str(v)[:77]+'...'}")
PY
  else cat "$f" | redact | head -60; fi
done

say "installed plugins (scope, version, commit)"
if [ -f "$cfg/plugins/installed_plugins.json" ] && have python; then python -I - "$cfg/plugins/installed_plugins.json" <<'PY'
import json,sys
d=json.load(open(sys.argv[1],encoding='utf-8'))
for name,inst in sorted(d.get("plugins",{}).items()):
    for i in inst: print(f"  {name:48} {i.get('scope','?'):8} v{i.get('version','?'):10} {str(i.get('gitCommitSha',''))[:12]} {i.get('installedAt','')[:10]}")
PY
else echo "  none recorded"; fi

say "marketplaces known"
[ -f "$cfg/plugins/known_marketplaces.json" ] && have python && python -I - "$cfg/plugins/known_marketplaces.json" <<'PY'
import json,sys
d=json.load(open(sys.argv[1],encoding='utf-8'))
for n,m in d.items(): s=m.get("source",{}); print(f"  {n:28} {s.get('source','?'):10} {s.get('repo') or s.get('path') or ''}  updated {m.get('lastUpdated','')[:10]}")
PY

say "user skills ($cfg/skills)"
if [ -d "$cfg/skills" ]; then find "$cfg/skills" -maxdepth 2 -name SKILL.md 2>/dev/null | sed 's|/SKILL.md||' | sed "s|$cfg/skills/|  |"; [ -z "$(ls -A "$cfg/skills" 2>/dev/null)" ] && echo "  (empty)"; else echo "  none"; fi

say "local mods folders (directory marketplaces)"
for d in "$cfg"/my-mods "$cfg"/mods "$cfg"/dev-mods; do [ -d "$d" ] && { echo "  $d:"; ls "$d" | sed 's/^/    /'; }; done

say "memory"
find "$cfg/projects" -maxdepth 3 -name MEMORY.md 2>/dev/null | while read -r m; do echo "  $m ($(grep -c '^- ' "$m" 2>/dev/null) entries)"; done
[ -z "$(find "$cfg/projects" -maxdepth 3 -name MEMORY.md 2>/dev/null)" ] && echo "  none"

say "mcp servers (names only)"
for f in "$cfg/.mcp.json" "$HOME/.claude.json"; do
  [ -f "$f" ] && have python && python -I - "$f" <<'PY'
import json,sys
try: d=json.load(open(sys.argv[1],encoding='utf-8'))
except Exception: sys.exit()
s=d.get("mcpServers") or {}
if s: print("  "+sys.argv[1]+": "+", ".join(sorted(s.keys())))
PY
done
echo "  (project .mcp.json files are listed per repo below)"

say "sizes under $cfg"
du -sh "$cfg"/* 2>/dev/null | sort -rh | head -12 | sed 's/^/  /'

say "corrections queue"
q="$cfg/corrections/queue.jsonl"; [ -f "$q" ] && echo "  $q: $(wc -l < "$q") lines" || echo "  none (the learn loop's capture hook is not active)"

say "repos and agent instruction files"
for root in "$@" "$HOME"; do
  [ -d "$root" ] || continue
  find "$root" -maxdepth 3 -name .git -type d 2>/dev/null | while read -r g; do
    r=$(dirname "$g"); echo "  $r"
    for f in CLAUDE.md AGENTS.md .mcp.json stations.md; do [ -f "$r/$f" ] && printf '    %-12s %s lines\n' "$f" "$(wc -l < "$r/$f")"; done
    [ -d "$r/.claude" ] && echo "    .claude/: $(ls "$r/.claude" | tr '\n' ' ')"
    [ -f "$r/.env" ] && echo "    .env present (never commit; check .gitignore)"
  done
done | head -80

say "browser extension and desktop app signs"
[ -d "$cfg/chrome" ] && echo "  $cfg/chrome exists (Claude in Chrome has been used)" || echo "  no $cfg/chrome folder"
echo "  (ask the person whether Claude in Chrome is installed; it cannot be read from disk reliably)"

say "done"
echo "Nothing was changed. Secret-shaped values were not printed."
