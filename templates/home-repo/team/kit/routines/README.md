# Routines

The prompts the claude.ai cloud routines run. Each routine in claude.ai holds one line that points here; everything it does lives in these files, so it has history and the Learner can improve it. Design: `docs/agents/TEAM.md` (sections The graph, Ship, Learn) and ADR 0011 in the Home Repo.

## The routines

One set per repo. Times are the owner's time zone; write the cron with the prefix `CRON_TZ=<IANA time zone>`, or it runs in UTC. Cloud routines fire at most once an hour.

| File | Schedule (the owner's time zone) | Cron | Trigger | Model | What it does |
|---|---|---|---|---|---|
| `dispatcher.md` | Every hour at :07 | `CRON_TZ=<IANA time zone> 7 * * * *` | Schedule | Sonnet | Checks the brakes, claims the next unblocked `ready-for-agent` ticket and runs one graph run on it |
| `merger.md` | Every hour at :37 | `CRON_TZ=<IANA time zone> 37 * * * *` | Schedule | Sonnet | the Merger: merges rules-only pull requests, checks ticket pull requests and hands them to the owner (merges them only where `auto-merge-tickets: on`) |
| `learner.md` | Daily at 05:15 | `CRON_TZ=<IANA time zone> 15 5 * * *` | Schedule | Sonnet | the Learner: collects the day's signals; if any, turns them into lessons |
| `run-graph.md` | none | none | Followed by `dispatcher.md` | | The steps of one graph run. It has no routine of its own |

Why these times: the Merger fires half an hour after the Dispatcher so the two do not start at the same minute. The Learner runs before the Chief of staff's morning brief, which reads its "Learn log" comment.

GitHub event triggers are optional extras, not replacements for the schedule:
- Dispatcher: an issue `labeled` event can start a run sooner when the owner marks a ticket `ready-for-agent`. The brakes still apply.
- Merger: a pull request event fires before the checks finish, so it would mostly skip. Keep it on the schedule.

Roles run inside the graph (Builder, Tester, reviewers) set their own models in `.claude/agents/`. The model above is the routine's own session.

## The one line each routine carries

Replace `<owner/repo>` with the repo, for example `<owner>/aio-user`.

- Dispatcher: `Read routines/dispatcher.md in this repo and follow it exactly. Repo: <owner/repo>.`
- Merger: `Read routines/merger.md in this repo and follow it exactly. Repo: <owner/repo>.`
- Learner: `Read routines/learner.md in this repo and follow it exactly. Repo: <owner/repo>.`

To run the Dispatcher on one ticket by hand, add ` Ticket: #<n>.` to the end of its line for that one run.

In the Home Repo itself the files live one level down: use `team/kit/routines/<name>.md` in the line. Its script paths differ (`team/kit/scripts/is-check-only.sh`, `team/kit/scripts/ticket-ship-check.sh`), so give the Home Repo its own Merger routine. The write-back exception (a rules-only `learn/` pull request may merge without the owner) works the same way in every repo that has `scripts/run-rules.sh`.

## How to create or change a routine

- The routine in claude.ai only ever holds that one line, plus its schedule, repo, model and cloud environment. Never paste instructions into the routine itself.
- Every change to what a routine does is a pull request to these files in the Home Repo (`team/kit/routines/`), which `scripts/sync-team.sh` copies into each code repo. Do not edit `routines/` in a code repo; it is overwritten on the next sync.
- Tokens: the Merger routine's cloud environment is the only one whose GitHub token may be able to merge or push to the default branch. Every other routine's environment must have a token that can do neither. This is a precondition the whole design rests on, it is not automatic, and the pilot tests it with the three commands in `docs/agents/TEAM.md` ("What stays with the owner") before the first real ticket.
- To create one: pick the repo, set the cron from the table with the `CRON_TZ=<IANA time zone>` prefix, the model from the table, and the one line above. The cloud session clones only that repo and loads its `.claude/agents`, `.claude/skills` and hooks, nothing from the owner's machine, so keys go in the cloud environment's secret store.
- Old routines and their prompts are archived in the Home Repo under `team/archive/routines-2026-11/`. Retiring them is the owner's call after the pilot.
