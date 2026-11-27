#!/usr/bin/env bash
# Create a person's Home Repo from the template, fill the placeholders that are facts, and leave the
# decision placeholders for the unwrap session to fill from the decisions record.
# Usage: scripts/new-home-repo.sh <home-path> <owner> <home-repo-name> "<person>" [remote-url]
set -euo pipefail
kit="$(cd "$(dirname "$0")/.." && pwd)"
dest="${1:?home-path}"; owner="${2:?owner}"; name="${3:?home-repo name}"; person="${4:?person}"; remote="${5:-https://github.com/$owner/$name}"
today=$(date -u +%Y-%m-%d)
if [ -e "$dest" ] && [ -n "$(ls -A "$dest" 2>/dev/null)" ]; then echo "$dest exists and is not empty; choose an empty folder"; exit 1; fi
mkdir -p "$dest"
cp -r "$kit/templates/home-repo/." "$dest/"
# the kit's role files and standing skills are the single source; copy them into the Home Repo's kit
mkdir -p "$dest/team/kit/.claude/agents" "$dest/team/kit/.claude/skills"
cp "$kit"/plugins/unwrap/agents/*.md "$dest/team/kit/.claude/agents/"
for s in build-flow delegate learn house-design vet-before-install writing-for-agents handoff wiki-keeper block-design daily-brief security-review verify-release cloud-routines video-to-lessons; do
  [ -d "$kit/plugins/unwrap/skills/$s" ] && cp -r "$kit/plugins/unwrap/skills/$s" "$dest/team/kit/.claude/skills/$s"
done
# fact placeholders
python -I - "$dest" "$owner" "$name" "$person" "$remote" "$today" <<'PY'
import sys,pathlib
dest,owner,name,person,remote,today=sys.argv[1:7]
subs={"<owner>":owner,"<home-repo>":name,"<person>":person,"<remote>":remote,"<date>":today,"<home-path>":dest}
n=0
for p in pathlib.Path(dest).rglob("*"):
    if not p.is_file() or ".git/" in p.as_posix(): continue
    try: s=p.read_text(encoding="utf-8")
    except UnicodeDecodeError: continue
    t=s
    for a,b in subs.items(): t=t.replace(a,b)
    if t!=s: p.write_text(t,encoding="utf-8"); n+=1
print(f"filled fact placeholders in {n} files")
PY
chmod +x "$dest"/scripts/*.sh "$dest"/team/kit/scripts/*.sh "$dest"/team/kit/scripts/tests/*.sh "$dest"/team/kit/corrections/*.sh 2>/dev/null || true
cd "$dest"
git init -q -b main 2>/dev/null || git init -q
git add -A
git -c user.useConfigOnly=false commit -q -m "Create Home Repo from claude-unwrap template" || echo "commit skipped (set git user.name and user.email, then commit)"
echo "Home Repo created at $dest"
echo "Decision placeholders left for the unwrap session to fill from docs/decisions/$today-unwrap.md:"
grep -rhoE '<[a-z][a-z0-9-]+>' --include=*.md . | sort | uniq -c | sort -rn | head -20
echo "Next: edit AGENTS.md, GLOSSARY.md, docs/adr/0001, team/TEAM.md from the decisions record, then run bash scripts/check-text.sh"
echo "Remote (when the person says yes): gh repo create $owner/$name --private --source . --push"
