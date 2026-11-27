#!/usr/bin/env bash
# Copy the team kit into a code repo: skills, role files, gates, templates, standards, glossary, routines, scripts.
# Usage: scripts/sync-kit.sh <path-to-target-repo>
# The Home Repo is the source of truth. Run again after any change here, then open a pull request in the target.
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
target="${1:?usage: sync-kit.sh <path-to-target-repo>}"
[ -d "$target/.git" ] || { echo "$target is not a git repo"; exit 1; }
[ ! -L "$target" ] && [ ! -L "$target/.git" ] || { echo "Refusing to sync: $target or its .git is a symlink"; exit 1; }

# Never write through a symlink the target carries: a merged pull request in the target could turn a
# path this script writes into a link to a file outside the repo. No symlink may sit at or under any
# path the kit owns. Checked before the first write; nothing is copied if one is found.
kit_owned=".claude .github scripts docs/agents docs/templates standards routines corrections GLOSSARY.md CODING_STANDARDS.md .gitignore stations.md"
links=$(cd "$target" && { [ ! -L docs ] || echo docs; for p in $kit_owned; do [ -e "$p" ] || [ -L "$p" ] || continue; find "$p" -type l; done; })
if [ -n "$links" ]; then
  echo "Refusing to sync: the target has a symlink where the kit writes. Remove it first:"
  printf '%s\n' "$links" | sed 's/^/  /'
  exit 1
fi
kit="$here/team/kit"

# 1. Skills: the kit's own skills, plus every vendored pack under skills/vendor/<pack>/.
mkdir -p "$target/.claude/skills"
for d in "$kit"/.claude/skills/*/; do
  [ -d "$d" ] || continue
  name=$(basename "$d")
  rm -rf "$target/.claude/skills/$name"; cp -r "$d" "$target/.claude/skills/$name"
done
for pack in "$here"/skills/vendor/*/; do
  [ -d "$pack" ] || continue
  # a vendored pack keeps upstream layout; copy every folder that holds a SKILL.md, skipping setup-only skills
  while IFS= read -r -d '' sk; do
    name=$(basename "$(dirname "$sk")")
    case "$name" in setup-matt-pocock-skills|ask-matt) continue;; esac
    rm -rf "$target/.claude/skills/$name"; cp -r "$(dirname "$sk")" "$target/.claude/skills/$name"
    rm -rf "$target/.claude/skills/$name/agents"
  done < <(find "$pack" -name SKILL.md -print0)
  [ -f "$pack/LICENSE" ] && cp "$pack/LICENSE" "$target/.claude/skills/LICENSE-$(basename "$pack")"
done
cat > "$target/.claude/skills/README.md" <<EOT
Synced from the Home Repo by scripts/sync-kit.sh. Do not edit here: change the Home Repo and re-sync.
Vendored packs keep their own licence files beside this README and are pinned at the commits recorded in the Home Repo's skills/vendor/<pack>/PINNED.md.
EOT

# 2. Gates, templates, tracker docs, standards, glossary.
mkdir -p "$target/.github/workflows" "$target/.github/ISSUE_TEMPLATE" "$target/scripts" "$target/docs/agents" "$target/docs/templates" "$target/standards"
cp "$kit/.github/workflows/gates.yml" "$target/.github/workflows/gates.yml"
cp "$kit/.github/dependabot.yml" "$target/.github/dependabot.yml"
cp "$kit/.github/pull_request_template.md" "$target/.github/pull_request_template.md"
cp "$kit/.github/ISSUE_TEMPLATE/ticket.md" "$target/.github/ISSUE_TEMPLATE/ticket.md"
cp "$kit"/docs/agents/*.md "$target/docs/agents/"
cp "$kit"/docs/templates/*.md "$target/docs/templates/"
cp "$kit/CODING_STANDARDS.md" "$target/CODING_STANDARDS.md"
cp "$here/standards/SECURITY.md" "$target/standards/SECURITY.md"
cp "$here/standards/REVIEW_STANDARDS.md" "$target/standards/REVIEW_STANDARDS.md"
cp "$here/standards/CHECKS.md" "$target/standards/CHECKS.md"
cp "$here/team/TEAM.md" "$target/docs/agents/TEAM.md"
{ echo "<!-- Read-only copy of the Home Repo GLOSSARY.md. Do not edit here. -->"; cat "$here/GLOSSARY.md"; } > "$target/GLOSSARY.md"

# 3. Work graph: roles, workflow, routines, every kit script, the corrections hook.
mkdir -p "$target/.claude/agents" "$target/.claude/workflows" "$target/routines" "$target/corrections"
cp "$kit"/.claude/agents/* "$target/.claude/agents/"
cp "$kit"/.claude/workflows/* "$target/.claude/workflows/"
cp "$kit"/routines/* "$target/routines/"
for s in "$kit"/scripts/*; do
  [ -f "$s" ] || continue
  cp "$s" "$target/scripts/$(basename "$s")"; chmod +x "$target/scripts/$(basename "$s")"
done
cp "$kit"/corrections/* "$target/corrections/"; chmod +x "$target/corrections/capture-correction.sh"
# Raw outside text never goes into Git: append the ignore lines once, if missing.
touch "$target/.gitignore"
for pat in corrections/queue.jsonl corrections/queue.jsonl.1 signals/; do
  tr -d '\r' < "$target/.gitignore" | grep -qxF "$pat" || {
    [ -s "$target/.gitignore" ] && [ -n "$(tail -c 1 "$target/.gitignore")" ] && echo >> "$target/.gitignore"
    echo "$pat" >> "$target/.gitignore"
  }
done

# 4. stations.md is per repo: written once from the template, never overwritten.
stations="existing, left alone"
if [ ! -f "$target/stations.md" ]; then
  cp "$kit/stations.template.md" "$target/stations.md"; stations="CREATED from template"
fi

echo "Synced kit into $target"
echo "  Kit owns (do not edit in the target): .claude/skills/, .claude/agents/, .claude/workflows/, routines/, docs/agents/,"
echo "    docs/templates/, scripts/, corrections/, .github gates and templates, CODING_STANDARDS.md, standards/, GLOSSARY.md"
echo "  Never synced: standards/rules.d/ (this repo's learned rules)"
echo "  Per repo (write once): stations.md ($stations)"
[ "$stations" = "existing, left alone" ] || echo "  REMINDER: fill in stations.md (test command, gate commands, acceptance folder) before the first graph run."
echo "Not synced (per repo, write once): AGENTS.md or CLAUDE.md, .github/CODEOWNERS, docs/security/*.md"
echo "Labels: scripts/sync-labels.sh <owner>/<repo>"
