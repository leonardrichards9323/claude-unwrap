#!/usr/bin/env bash
# Register this kit as a local plugin marketplace and install the unwrap plugin and chosen mods.
# Prints every change first. Nothing is written without --apply.
# Usage: scripts/unwrap-install.sh [--apply] [mod ...]
#   mods default: none. Example: scripts/unwrap-install.sh --apply blast-radius token-weather savvy-progress agent-graph cache-tax replay-theater retro-band session-ledger
set -euo pipefail
kit="$(cd "$(dirname "$0")/.." && pwd)"
cfg="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
settings="$cfg/settings.json"
apply=0; mods=()
for a in "$@"; do case "$a" in --apply) apply=1;; *) mods+=("$a");; esac; done

echo "Kit folder:      $kit"
echo "Settings file:   $settings"
echo
echo "Planned changes:"
echo "  1. settings.json: extraKnownMarketplaces.unwrap = { source: directory, path: $kit }"
echo "  2. claude plugin install unwrap@unwrap   (skills, role agents, correction-capture hook)"
for m in "${mods[@]:-}"; do [ -n "$m" ] && echo "  3. claude plugin install $m@unwrap"; done
echo "  4. you then run /reload-plugins in Claude Code (and restart the desktop app if it asks)"
echo "  Per-machine options after install: cache-tax Auto keepwarm OFF; session-ledger Home Repo folder."
echo
[ $apply -eq 1 ] || { echo "Dry run. Add --apply to make these changes."; exit 0; }

command -v python >/dev/null 2>&1 || { echo "python is needed to edit settings.json safely"; exit 1; }
mkdir -p "$cfg"
[ -f "$settings" ] || echo '{}' > "$settings"
cp "$settings" "$settings.bak.$(date +%Y%m%d%H%M%S)"
python -I - "$settings" "$kit" <<'PY'
import json,sys
p,kit=sys.argv[1],sys.argv[2]
d=json.load(open(p,encoding='utf-8'))
m=d.setdefault("extraKnownMarketplaces",{})
m["unwrap"]={"source":{"source":"directory","path":kit}}
json.dump(d,open(p,"w",encoding="utf-8"),indent=2)
print("settings.json updated (backup kept beside it)")
PY
if command -v claude >/dev/null 2>&1; then
  claude plugin install unwrap@unwrap || echo "install of unwrap@unwrap failed; run it inside Claude Code: /plugin install unwrap@unwrap"
  for m in "${mods[@]:-}"; do [ -n "$m" ] && { claude plugin install "$m@unwrap" || echo "install of $m failed; try /plugin install $m@unwrap"; }; done
else
  echo "claude CLI not on PATH: inside Claude Code run /plugin install unwrap@unwrap and the same for each mod."
fi
echo "Now run /reload-plugins. Then: /plugin configure cache-tax@unwrap (Auto keepwarm OFF), /plugin configure session-ledger@unwrap (Home Repo folder)."
