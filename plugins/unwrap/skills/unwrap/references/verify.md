# Verify: the checklist before hand-off

Tick each line or write the reason it cannot be ticked. A reason is fine; a silent skip is not.

## Plugins and mods (Claude Code)
- [ ] `/plugin` lists `unwrap` and every accepted mod as enabled.
- [ ] A band or pane paints (token-weather above the prompt, agent-graph pane opens with `/agents-graph show`).
- [ ] cache-tax options: Auto keepwarm is OFF.
- [ ] session-ledger options: the Home Repo folder is set.
- [ ] The built-in You Should Know mod is enabled.

## Home Repo
- [ ] `AGENTS.md` has no placeholder left (search for `<owner>`, `<home-repo>`, `<person>`).
- [ ] `bash scripts/check-text.sh` passes; `bash scripts/check-kit.sh` passes.
- [ ] CI is green on the remote (if pushed).
- [ ] `docs/decisions/<date>-unwrap.md` lists every decision with who made it.
- [ ] `GLOSSARY.md` holds the terms from Round 3; ADR 0001 holds the model and effort defaults they chose.

## Team
- [ ] Each role file in `team/kit/.claude/agents/` has name, description, model, tools and the four sections (Reads, Does, Never, Hands off).
- [ ] Reviewers have `tools: Read, Grep, Glob` only.
- [ ] A new session in one code repo lists the synced skills and agents.
- [ ] `stations.md` in that repo has real commands; the merge station script exits 0 or 1 on a dry run, not 2.

## Learning loop
- [ ] Typing a test correction ("no, use tabs") appends a line to the corrections queue (`~/.claude/corrections/queue.jsonl`).
- [ ] `lessons/README.md` and `lessons/TEMPLATE.md` exist; the first lesson exists after the first run.
- [ ] `bash scripts/collect-signals.sh <owner>/<repo>` exits 0 or 3, not 1.

## Memory and surfaces
- [ ] The memory folder holds the seed files and the index lists them.
- [ ] Each accepted connector answers one read.
- [ ] The browser extension opens a tab on an allowed site (if accepted).
- [ ] claude.ai skills uploaded (if used): the person confirms each shows in their skills list.

## Routines (only if accepted)
- [ ] Each routine's prompt is one line pointing at a file that exists on the default branch.
- [ ] The first run read that file (check the run record).
- [ ] No key or client detail appears in any prompt.

## Hygiene
- [ ] No em dash anywhere in the new repo.
- [ ] No `.env`, key, cookie or personal data in Git.
- [ ] Every pinned pack has its commit in `docs/CATALOG.md`.
