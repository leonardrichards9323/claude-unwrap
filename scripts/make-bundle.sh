#!/usr/bin/env bash
# Make a zip of the committed kit for people who cannot clone. Usage: scripts/make-bundle.sh [out-folder]
set -euo pipefail
kit="$(cd "$(dirname "$0")/.." && pwd)"
out="${1:-$kit/dist}"; mkdir -p "$out"
tag=$(git -C "$kit" describe --tags --always 2>/dev/null || date +%Y%m%d)
f="$out/claude-unwrap-$tag.zip"
git -C "$kit" archive --format=zip --prefix=claude-unwrap/ -o "$f" HEAD
echo "wrote $f ($(du -h "$f" | cut -f1)). Unzip anywhere, then paste into Claude Code: Read UNWRAP.md in <that folder> and follow it."
