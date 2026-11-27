# What every code repo gets

`scripts/sync-kit.sh <repo>` (from the Home Repo) copies the kit: `.claude/skills/`, `.claude/agents/`, `.claude/workflows/`, `routines/`, `docs/agents/`, `docs/templates/`, `scripts/`, `corrections/`, the gates and templates under `.github/`, `CODING_STANDARDS.md`, `standards/`, a read-only `GLOSSARY.md`, and a `stations.md` written once from the template.

The files in this folder are the per-repo pieces the sync does not write, with placeholders the unwrap session fills:

- `CLAUDE.md`: a one-paragraph pointer that tells agents what this repo is and where the rules live.
- `stations.md`: an example filled for a Node project; the Python example is in the kit's `stations.template.md`.
- `.claude/settings.json`: the correction-capture hook for cloud sessions (local sessions get it from the `unwrap` plugin).
