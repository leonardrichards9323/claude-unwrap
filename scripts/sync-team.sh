#!/usr/bin/env bash
# Copy the team kit into a code repo: skills, gates, templates, standards, glossary.
# Usage: scripts/sync-team.sh <path-to-target-repo>
# The Home Repo is the source of truth. Run again after any change here, then open a pull request in the target.
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
target="${1:?usage: sync-team.sh <path-to-target-repo>}"
[ -d "$target/.git" ] || { echo "$target is not a git repo"; exit 1; }
[ ! -L "$target" ] && [ ! -L "$target/.git" ] || { echo "Refusing to sync: $target or its .git is a symlink"; exit 1; }

# Never write through a symlink the target carries (third adversarial review, 2026-11-26).
# A merged pull request in the target could turn a path this script writes into a link to
# a file outside the repo, and the copy below would then overwrite that file on this
# machine. So: no symlink may sit at or under any path the kit owns. Checked before the
# first write; nothing is copied if one is found.
kit_owned=".claude .github scripts docs/agents docs/templates standards routines corrections GLOSSARY.md CODING_STANDARDS.md .gitignore .graphifyignore stations.md"
links=$(cd "$target" && { [ ! -L docs ] || echo docs; for p in $kit_owned; do [ -e "$p" ] || [ -L "$p" ] || continue; find "$p" -type l; done; })
if [ -n "$links" ]; then
  echo "Refusing to sync: the target has a symlink where the kit writes. Remove it first (a kit path is never a symlink):"
  printf '%s\n' "$links" | sed 's/^/  /'
  exit 1
fi
kit="$here/team/kit"

# Never drop a repo's own CI job (2026-11-27: a sync would have deleted a code repo's
# Postgres and front-end jobs). The kit owns gates.yml; a repo's own jobs belong in
# .github/workflows/gates-repo.yml, which is never synced. Checked before the first write.
jobs_of() { awk '/^jobs:/{j=1;next} j&&/^[^ #]/{j=0} j&&/^  [A-Za-z0-9_-]+:[ ]*$/{sub(/^  /,"");sub(/:.*/,"");print}' "$1" | sort -u; }
if [ -f "$target/.github/workflows/gates.yml" ]; then
  # Jobs the kit itself once had and folded into its one job (2026-12-07) are not a repo's own jobs.
  retired_kit_jobs="repo-checks secrets semgrep"
  lost=$(comm -23 <(jobs_of "$target/.github/workflows/gates.yml") <(jobs_of "$kit/.github/workflows/gates.yml") | grep -vxF -f <(printf '%s\n' $retired_kit_jobs) || true)
  if [ -n "$lost" ]; then
    echo "Refusing to sync: the target's .github/workflows/gates.yml has jobs the kit's copy lacks, and the sync would delete them:"
    printf '%s\n' "$lost" | sed 's/^/  /'
    echo "Move them to .github/workflows/gates-repo.yml (never synced; give it its own name and concurrency group), then sync again."
    exit 1
  fi
fi
vendor="$here/skills/vendor/mattpocock"

# 1. Skills: Matt Pocock's (pinned copy) plus adapted and team skills.
mkdir -p "$target/.claude/skills"
skip="setup-matt-pocock-skills ask-matt grill-me implement-spec"  # duplicates of grilling and implement (lean setup audit, 2026-12-01)
for d in "$vendor"/engineering/*/ "$vendor"/productivity/*/; do
  name=$(basename "$d")
  case " $skip " in *" $name "*) continue;; esac
  rm -rf "$target/.claude/skills/$name"; cp -r "$d" "$target/.claude/skills/$name"
  rm -rf "$target/.claude/skills/$name/agents"
done
# A skipped skill left over from an earlier sync is removed, so the target lists one skill per job.
for name in $skip; do rm -rf "${target:?}/.claude/skills/$name"; done
for d in "$here"/skills/adapted/*/ "$kit"/.claude/skills/*/; do
  name=$(basename "$d")
  rm -rf "$target/.claude/skills/$name"; cp -r "$d" "$target/.claude/skills/$name"
done
rm -rf "$target/.claude/skills/humanizer"; cp -r "$here/skills/vendor/humanizer" "$target/.claude/skills/humanizer"
cp "$vendor/LICENSE" "$target/.claude/skills/LICENSE-mattpocock-skills"
cat > "$target/.claude/skills/README.md" <<EOT
Synced from the Home Repo by scripts/sync-team.sh. Do not edit here: change the Home Repo and re-sync.
Matt Pocock's skills (MIT) are pinned at the commit recorded in the Home Repo skills/vendor/mattpocock/PINNED.md.
EOT

# 2. Gates, templates, tracker docs, standards, glossary.
mkdir -p "$target/.github/workflows" "$target/.github/ISSUE_TEMPLATE" "$target/scripts" "$target/docs/agents" "$target/docs/templates" "$target/standards"
cp "$kit/.github/workflows/gates.yml" "$target/.github/workflows/gates.yml"
# dependabot.yml is per repo once it exists (a repo adds its own ecosystems, e.g. npm).
[ -f "$target/.github/dependabot.yml" ] || cp "$kit/.github/dependabot.yml" "$target/.github/dependabot.yml"
cp "$kit/.github/pull_request_template.md" "$target/.github/pull_request_template.md"
cp "$kit/.github/ISSUE_TEMPLATE/ticket.md" "$target/.github/ISSUE_TEMPLATE/ticket.md"
cp "$kit/scripts/check-repo.sh" "$target/scripts/check-repo.sh"; chmod +x "$target/scripts/check-repo.sh"
cp "$kit"/docs/agents/*.md "$target/docs/agents/"
cp "$kit"/docs/templates/*.md "$target/docs/templates/"
cp "$kit/CODING_STANDARDS.md" "$target/CODING_STANDARDS.md"
cp "$here/standards/SECURITY.md" "$target/standards/SECURITY.md"
cp "$here/standards/GATES.md" "$target/standards/GATES.md"
cp "$here/standards/CODE-GRAPH.md" "$target/standards/CODE-GRAPH.md"
# Code graph ignore list (standards/CODE-GRAPH.md): written once, then per repo.
[ -f "$target/.graphifyignore" ] || cp "$kit/.graphifyignore" "$target/.graphifyignore"
mkdir -p "$target/styles/DeSlop"; cp "$here"/styles/DeSlop/*.yml "$target/styles/DeSlop/"; [ -f "$target/.vale.ini" ] || cp "$here/.vale.ini" "$target/.vale.ini"
mkdir -p "$target/docs/audits/design" "$target/docs/audits/security" "$target/docs/audits/slop" "$target/docs/audits/ux"
cp "$here/team/TEAM.md" "$target/docs/agents/TEAM.md"
{ echo "<!-- Read-only copy of the Home Repo GLOSSARY.md. Do not edit here. -->"; cat "$here/GLOSSARY.md"; } > "$target/GLOSSARY.md"

# 3. Work graph: roles, workflow, routines, every kit script (including the rule runner
# scripts/run-rules.sh).
# Each path below is owned by the kit. Files are copied over; nothing else in the target is deleted.
mkdir -p "$target/.claude/agents" "$target/.claude/workflows" "$target/routines"
cp "$kit"/.claude/agents/* "$target/.claude/agents/"
cp "$kit"/.claude/workflows/* "$target/.claude/workflows/"
cp "$kit"/routines/* "$target/routines/"
for s in "$kit"/scripts/*; do
  [ -f "$s" ] || continue
  cp "$s" "$target/scripts/$(basename "$s")"; chmod +x "$target/scripts/$(basename "$s")"
done
for f in "$kit"/docs/agents/*; do
  [ -f "$f" ] && cp "$f" "$target/docs/agents/$(basename "$f")"
done
# TEAM-v2.md was promoted to TEAM.md (lean setup audit, 2026-12-01). Remove a stale copy.
rm -f "$target/docs/agents/TEAM-v2.md"
# The graphify reminder hook was retired (standards/CODE-GRAPH.md rule 7, 2026-12-10). Remove a stale copy.
rm -f "$target/scripts/graphify-guard.sh"
# Corrections capture (team/kit/corrections/README.md): the hook script and its README.
mkdir -p "$target/corrections"
cp "$kit"/corrections/* "$target/corrections/"; chmod +x "$target/corrections/capture-correction.sh"
# Raw outside text and the code graph never go into Git: append the ignore lines once, if missing.
touch "$target/.gitignore"
for pat in corrections/queue.jsonl corrections/queue.jsonl.1 signals/ graphify-out/; do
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
echo "  Synced (kit owns these, do not edit in the target):"
echo "    .claude/skills/, .claude/agents/, .claude/workflows/, routines/, docs/agents/ (incl. TEAM.md),"
echo "    docs/templates/, scripts/ (all kit scripts, incl. run-rules.sh), corrections/ (capture hook), .github gates and templates, CODING_STANDARDS.md, standards/SECURITY.md, standards/GATES.md, standards/CODE-GRAPH.md, GLOSSARY.md"
echo "  Release gates: scripts/release-gates.sh and scripts/slop-check.sh (standards/GATES.md); add the hook lines from GATES.md to this repo's .claude/settings.json"
echo "  Code graph: scripts/graphify-session.sh, .graphifyignore (write once); add the SessionStart hook line and the CLAUDE.md block from standards/CODE-GRAPH.md (no reminder hooks)"
echo "  Appended to .gitignore if missing: corrections/queue.jsonl, corrections/queue.jsonl.1, signals/, graphify-out/"
echo "  Never synced: .github/workflows/gates-repo.yml (this repo's own CI jobs), .github/dependabot.yml once it exists, standards/rules.d/ (this repo's learned rules, data applied by scripts/run-rules.sh from scripts/check-repo.sh)"
echo "  Per repo (write once): stations.md ($stations)"
[ "$stations" = "existing, left alone" ] || echo "  REMINDER: fill in stations.md for this repo (commands, folders, what each station means, and the daily-ticket-count the owner chose in the setup grill) before the first graph run."
echo "Not synced (per repo, write once): AGENTS.md or CLAUDE.md 'Agent skills' block, .github/CODEOWNERS, docs/security/*.md"
echo "Labels: scripts/sync-labels.sh <owner>/<repo>"
