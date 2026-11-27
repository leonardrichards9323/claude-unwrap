#!/usr/bin/env bash
# Build exports/<skill>.md: one self-contained file per skill (SKILL.md plus its references), for claude.ai
# skill upload, which accepts a single .md file at a time.
set -euo pipefail
kit="$(cd "$(dirname "$0")/.." && pwd)"
out="$kit/exports"; mkdir -p "$out"
for d in "$kit"/plugins/unwrap/skills/*/; do
  name=$(basename "$d")
  f="$out/$name.md"
  { cat "$d/SKILL.md"
    if [ -d "$d/references" ]; then
      for r in "$d"/references/*.md; do
        printf '\n\n---\n\n# Reference: %s\n\n' "$(basename "$r" .md)"
        cat "$r"
      done
    fi
    printf '\n\n---\n\nExported from claude-unwrap on %s. Paths in this file point at the kit or a Home Repo folder; in claude.ai chat, ask for the part you need.\n' "$(date -u +%Y-%m-%d)"
  } > "$f"
  echo "wrote exports/$name.md ($(wc -c < "$f") bytes)"
done
