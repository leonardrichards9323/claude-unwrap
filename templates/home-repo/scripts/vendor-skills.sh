#!/usr/bin/env bash
# Vendor a third-party skills repo at a pinned commit into skills/vendor/<name>/, with its licence and a PINNED.md.
# Usage: scripts/vendor-skills.sh <name> <github owner/repo> <full commit sha> [subfolder ...]
# Example: scripts/vendor-skills.sh mattpocock mattpocock/skills 6f7f7831a625f040a8e06a0e7954826b87ce775a skills/engineering skills/productivity
# Nothing is run from the download. Review the result with vet-before-install before the first sync.
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
name="${1:?name}"; repo="${2:?owner/repo}"; sha="${3:?full commit sha}"; shift 3
[[ $sha =~ ^[0-9a-f]{40}$ ]] || { echo "commit must be a full 40-character sha"; exit 1; }
[[ $name =~ ^[a-z0-9-]+$ ]] || { echo "name must be lowercase letters, digits, hyphens"; exit 1; }
dest="$here/skills/vendor/$name"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
git -c core.hooksPath=/dev/null clone --quiet --no-checkout "https://github.com/$repo.git" "$tmp/src"
git -C "$tmp/src" -c core.hooksPath=/dev/null checkout --quiet "$sha"
mkdir -p "$dest"
if [ $# -eq 0 ]; then set -- .; fi
for sub in "$@"; do
  [ -e "$tmp/src/$sub" ] || { echo "no such folder in the repo: $sub"; exit 1; }
  mkdir -p "$dest/$(basename "$sub")"
  cp -r "$tmp/src/$sub"/. "$dest/$(basename "$sub")/"
done
for lic in LICENSE LICENSE.md LICENSE.txt; do [ -f "$tmp/src/$lic" ] && cp "$tmp/src/$lic" "$dest/LICENSE" && break; done
[ -f "$dest/LICENSE" ] || echo "WARNING: no licence file found upstream; check before redistributing"
cat > "$dest/PINNED.md" <<EOT
# $name: pinned copy

- Upstream: https://github.com/$repo
- Commit: $sha (vendored $(date -u +%Y-%m-%d))
- Copied: $*
- Review: see docs/reviews/ for the vet-before-install record of this commit.

## Updating
Clone upstream, review the diff since the pinned commit, run this script again with the new sha, update docs/reviews/, re-sync each code repo.
EOT
echo "Vendored $repo@$sha into skills/vendor/$name ($*)"
