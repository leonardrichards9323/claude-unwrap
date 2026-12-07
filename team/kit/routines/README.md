# Routines

The prompts the claude.ai cloud routines run. Each routine in claude.ai holds one line that points here; everything it does lives in these files, so it has history and the Learner can improve it. Design: `docs/agents/TEAM.md` (sections The graph, Ship, Learn), ADR 0011 and ADR 0013 in the Home Repo.

## The routines

One set per repo. Times are New York; write the cron with the prefix `CRON_TZ=America/New_York`, or it runs in UTC. Cloud routines fire at most once an hour.

| File | Routine | Schedule (New York) | Cron | Model | State | What it does |
|---|---|---|---|---|---|---|
| `dispatcher.md`, `merger.md` | Dispatchers A to D, Tex | none | | | retired (the owner, 2026-12-01) | Lean setup audit: the project coordinator starts one thread per ready ticket, and the owner merges every pull request. Keep the routines paused; do not resume them |
| `learner.md` | Randy | Daily at 05:15 | `CRON_TZ=America/New_York 15 5 * * *` | Sonnet | paused (ADR 0013) | Collects the day's signals and turns them into lessons. Its file also says "Paused", so a firing ends at once |
| `verify-pr.md` | none (started per pull request) | none | none | The build model or a stronger Claude model, never a weaker one (ADR 0023) | pilot (2026-12-07) | One verify session: runs a finished ticket pull request the way a user would and posts the verdict. Runs in the repo's verify environment under the verifier account, never in a build session |
| `overnight-queue.md` | none (started by the owner through the coordinator) | none | none | As a ticket thread | built 2026-12-07, not yet run | The owner names tickets and an end time; one ticket session per ticket runs to a verdict or a stated block, logs its decisions and never asks. Ends with a morning report |
| `run-graph.md` | none | none | none | | | The steps of one graph run (one build session per ticket). Followed by the thread the coordinator starts for a ticket; it has no routine of its own |

The Learner runs before the Chief of staff's morning brief, which reads its "Learn log" comment.

A ticket thread is the build session, so it runs on Opus (ADR 0013). The Tester and the reviewers set their own models in `.claude/agents/`.

## The one line each routine carries

Replace `<owner/repo>` with the repo, for example `OWNER/CODE-REPO`.

- Learner: `Read routines/learner.md in this repo and follow it exactly. Repo: <owner/repo>.`
- Overnight queue, per ticket: `Read routines/overnight-queue.md in this repo and follow it exactly. Repo: <owner/repo>. Ticket: <number>. End time: <time, New York>.`
- Overnight queue, the coordinator: `Read routines/overnight-queue.md in this repo and follow it exactly. Repo: <owner/repo>. Queue: <ticket numbers in order>. End time: <time, New York>.`
- Verify session: `Read routines/verify-pr.md in this repo and follow it exactly. Repo: <owner/repo>. Pull request: <number>.`

In the Home Repo itself the files live one level down: use `team/kit/routines/<name>.md` in the line.

## How to create or change a routine

- The routine in claude.ai only ever holds that one line, plus its schedule, repo, model and cloud environment. Never paste instructions into the routine itself.
- Every change to what a routine does is a pull request to these files in the Home Repo (`team/kit/routines/`), which `scripts/sync-team.sh` copies into each code repo. Do not edit `routines/` in a code repo; it is overwritten on the next sync.
- Tokens: no routine's environment needs a GitHub token that can merge or push to the default branch (the owner merges everything, 2026-12-01). This is a precondition the whole design rests on, it is not automatic, and the pilot tests it with the three commands in `docs/agents/TEAM.md` ("What stays with the owner") before the first real ticket.
- To create one: pick the repo, set the cron from the table with the `CRON_TZ=America/New_York` prefix, the model from the table, and the one line above. The cloud session clones only that repo and loads its `.claude/agents`, `.claude/skills` and hooks, nothing from the owner's machine, so keys go in the cloud environment's secret store.
