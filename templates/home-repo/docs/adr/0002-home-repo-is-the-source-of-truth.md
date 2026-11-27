# 0002: The Home Repo is the source of truth, and everything an agent reads lives in a repo

Date: <date>
Status: accepted (<person>, <date>)

## Decision
- This private repo holds how agents work: `AGENTS.md`, the glossary, decisions, standards, lessons, the team kit and the wiki. Code and client work live in their own repos and are reached through pointers.
- Each code repo gets the kit through `scripts/sync-kit.sh`. Kit files in a code repo are never edited there; the change is made here and re-synced.
- Everything an agent reads lives in a repo, so the Learn station can improve any of it with a pull request. A scheduled routine's own prompt is one line pointing at a file in the repo.
- Cloud sessions load only committed repo content, so the kit is self-contained in each repo: role files, skills, scripts, routines, standards.
- Always-loaded text (`AGENTS.md`, `CLAUDE.md`, project instructions) is mostly pointers. Detail lives in skills and docs.

## Alternatives considered
- Rules in each project's `CLAUDE.md`: sprawl, duplicates, no history, and nothing can improve them systematically.
- Rules in chat memory only: not versioned, not shared with cloud sessions, not reviewable.

## Consequences
- A new project is one `sync-kit.sh` run plus a filled `stations.md`.
- A rule that exists in two places is a bug.
