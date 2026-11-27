---
name: cloud-routines
description: Create, change or audit scheduled cloud agents (routines) so that everything they do lives in a repo file. Use when the person says "schedule this", "make a routine", "run this every morning", "change what the dispatcher does", or "why did the routine not run".
---

# Cloud routines

Rule: everything an agent reads lives in a repo. A routine holds one line pointing at a file. That way the routine has history, and the Learn station can improve it with a pull request.

## Facts (checked 2026-11-26; re-check before trusting)
- Minimum interval is one hour. A cron in local time needs the prefix `CRON_TZ=<IANA zone>`, or it runs in UTC.
- A cloud session clones only the repo it is given and loads `.claude/agents`, `.claude/skills` and hooks from that clone, nothing from the person's machine or plugin marketplaces.
- Event triggers exist for pull request, issue and release events. A pull request event can fire before checks finish, so keep a merger on the schedule.
- Keys go in the cloud environment's secret store, never in a prompt or file.
- Only `gh api` (REST) is reliable in cloud sessions; `gh issue` and `gh pr` may be refused.

## Steps to create one
1. Write or pick the file in `team/kit/routines/` of the Home Repo (copied to `routines/` in each code repo by `scripts/sync-kit.sh`).
2. Create the routine: repo, cron with the prefix, model (Sonnet for routine runs), cloud environment.
3. Its entire prompt is one line: `Read routines/<name>.md in this repo and follow it exactly. Repo: <owner>/<repo>.`
4. Run it once by hand and read the run record.

## Steps to change one
1. Edit the file in `team/kit/routines/` on a branch and open a pull request. Never edit the routine's prompt, and never edit `routines/` in a code repo (the next sync overwrites it).
2. After merge, re-run `scripts/sync-kit.sh` for each code repo.

## Before changing existing routines
Archive their current prompts first into `team/archive/routines-<YYYY-MM>/<name>.md`, commit, then change. Retiring old routines is the person's call.

## Traps
- A prompt that holds instructions is invisible to history and to Learn. Keep it one line.
- Two routines at the same minute collide; offset them (dispatcher :07, merger :37, learner 05:15).
- Only one environment should hold a token that can merge or push to the default branch, and that environment never runs code from a pull request. This is a precondition the person sets up and tests; no script can check it.
- Brakes live in the routine files and the team doc, not in the routine's settings.

## Done when
- Every routine's prompt is one line and points at an existing file on the default branch.
- The first run read that file (check the run record).
- Old prompts are archived and no secret is in any prompt.


---

Exported from claude-unwrap on 2026-11-27. Paths in this file point at the kit or a Home Repo folder; in claude.ai chat, ask for the part you need.
