---
name: cloud-routines
description: Create, change or audit the owner's scheduled cloud agents (routines on claude.ai). Use when they say "schedule this", "make a routine", "change what the dispatcher does", or "why did the routine not run".
---

# Cloud routines

Rule: everything an agent reads lives in a repo. A routine on claude.ai holds one line pointing at a file. Design: ADR 0011 and `team/kit/routines/README.md`.

## Facts (checked 2026-11-26)
- Minimum interval is one hour. Cron in New York time needs the prefix `CRON_TZ=America/New_York`, or it runs in UTC.
- A cloud session clones only the repo it is given. It loads `.claude/agents`, `.claude/skills` and hooks from that clone, and nothing from the user's machine or plugin marketplaces.
- GitHub triggers exist for pull request, issue and release events. A pull request event can fire before checks finish, so keep a merger on the schedule.
- Whether a routine can run a saved workflow (`.claude/workflows/`) is untested. Fallback: GitHub labels plus one routine per station, prompts stored in the kit.
- Keys go in the cloud environment's secret store.

## Steps to create one
1. Write or pick the file in `team/kit/routines/` (copied to `routines/` in each code repo by `scripts/sync-team.sh`).
2. In claude.ai create the routine: repo, cron with the prefix, model (Sonnet for routine runs), cloud environment.
3. Its entire prompt is one line, for example: `Read routines/dispatcher.md in this repo and follow it exactly. Repo: <owner>/<repo>.` In the Home Repo itself use `team/kit/routines/<name>.md`.
4. Run it once by hand and read the run record.

## Steps to change one
1. Edit the file in `team/kit/routines/` in the Home Repo on a branch and open a pull request. Never edit claude.ai, and never edit `routines/` in a code repo (the next sync overwrites it).
2. After merge, re-run `scripts/sync-team.sh` for each code repo.

## Before changing existing routines
Archive their current prompts first: copy each prompt text into `team/archive/routines-2026-11/<name>.md` in the Home Repo (same folder the 2026-11 archive uses), commit, then change. Retiring old routines is the owner's call.

## Traps
- A prompt that holds instructions is invisible to history and to Learn. Keep it one line.
- Never put a key, token or client detail in a prompt or routine file.
- Two routines at the same minute collide; offset them (dispatcher :07, merger :37, learner 05:15).
- Brakes are described in `docs/agents/TEAM.md` and checked by the dispatcher file, not set in claude.ai.

## Done when
- Every routine's claude.ai prompt is one line and points at an existing file.
- The pointed file exists in the repo on the default branch.
- The first run read that file (check the run record).
- Old prompts are archived and no secret is in any prompt.
