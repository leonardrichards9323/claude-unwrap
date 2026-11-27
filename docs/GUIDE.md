# The guide

How to use claude-unwrap, phase by phase, and what you have when it is done. Written 2026-11-27.

## Who this is for

Anyone who works with Claude and wants the setup a careful operator would build over months: a single source of truth, a team of role agents that never share a context, a work graph where the agent that writes is never the agent that checks, a learning loop that turns corrections and review findings into checks and rules, sane model and effort routing, dashboards, and only reviewed third-party material. The first recipient was an app developer and UI/UX designer who runs a marketing agency; the kit is not tied to that.

You do not need to be a developer. You need Claude (the desktop app's Code tab or the terminal is the main path; claude.ai chat alone works with fewer pieces), a GitHub or GitLab login, and an hour.

## The one-line start

In an empty folder, in Claude Code:

```
Clone https://github.com/<owner>/claude-unwrap into this folder, read UNWRAP.md there, and follow it.
```

Claude reads `UNWRAP.md`, installs the `unwrap` plugin from the repo (it is its own marketplace), and runs the `unwrap` skill. Everything after that is a conversation.

## The phases

| # | Phase | What happens | What you do |
|---|---|---|---|
| 0 | Consent | Claude says what it will read, what it will never do without a yes, and what only you can do | Say yes to start and to the read |
| 1 | Audit | A read-only script and a read of your `~/.claude`, settings, plugins, skills, memory, repos and tools. A 10-line summary with the three biggest findings | Confirm or correct the picture |
| 2 | Goals | One open question: what should be true about your work when this is done? Then rounds of at most four cards until your goals, success criteria, failure conditions and constraints are clear | Answer; pick options; say "yes, that is it" |
| 3 | Map | The proposed setup drawn out: Home Repo tree, team, the work graph on one of your tasks, the learning loop, dashboards, access. A profile is the starting point, shown as a proposal | Edit until it is right. Nothing installs before this yes |
| 4 | Discover | Claude searches the web, GitHub and the skill directories for packs, mods, workflows and optimizations that fit your goals, vets each, and shows at most 8 proposals with source, licence, commit, effort, cost, verdict | Yes or no per card |
| 5 | Access | Git login, Home Repo folder, folder access, browser extension and which sites, cookie import per site, connectors, MCP servers, keys. Each: what it is for, how to do it, Claude checks it works | Do the human-only steps as they come |
| 6 | Install | Home Repo from the template with your names; marketplaces and plugins; mods; packs pinned; hooks; memory seed; code repos wired; claude.ai skill files handed over; routines only if you said yes | Say yes per step; upload claude.ai skills yourself |
| 7 | Team | Role files, models, tools, nicknames, brakes checked against the Map; the repo's checks pass | Confirm |
| 8 | Verify | The checklist: plugins show, a band paints, a new session lists skills and agents, the correction hook logs, connectors read, CI green | Watch; help where a tick needs you |
| 9 | First run | One small real task through your own flow, then the first lesson in the ledger | Approve the spec, merge the result, see the loop close |
| 10 | Hand-off | A setup report in your Home Repo, the human-only list with status, the log line, and what you can do tomorrow | Read it |

Expect 45 to 90 minutes. You can stop after any phase and continue later: Claude writes a handoff file and the decisions record holds everything so far.

## What you have afterwards

**A Home Repo** (yours, private). `AGENTS.md` is the one file every agent reads first; everything else is reached by pointer. `GLOSSARY.md` holds your words. `docs/decisions/` holds every grill with who decided. `docs/adr/` holds the hard-to-reverse ones (model and effort defaults, the Home Repo as source of truth, a human merges agent code). `standards/` holds the deterministic checks, the judgement rules and the security standard. `lessons/` is the ledger. `team/` holds the roles and the kit. `wiki/log.md` is the working log that survives every compaction.

**A team**. Planner, Builder, Tester, Code reviewer, Security reviewer, Merger, Learner, Researcher, Chief of staff. Each is a file with the least tools it needs, run with a fresh context. Reviewers cannot run anything. The Tester never sees the Builder's work. The Merger hands you pull requests; it merges only what you have allowed.

**A work graph**. Plan, Build and Test in parallel, Merge, Review, Ship, Learn. Three loops: build until tests pass, fix until review is clean (at most 3 rounds), learn daily. Run by hand first (`/work-graph <ticket>` in a code repo), scheduled later if you want.

**A learning loop**. A hook captures your corrections from chat into a queue (no model calls, secret filter). A script gathers signals daily: review findings, failed gates, fix rounds, corrections, cost, and the real-world results you wired in. The Learner turns them into at most 5 lessons a day, each a check, a hook, a rule or a ticket, each with a "did it work" measure checked weekly. Only a declarative check rule that passes on current code lands on its own; everything else is a pull request you merge.

**Routing**. Medium effort by default. Cheapest model for mechanical work, Sonnet for routine runs, Opus for grilling, design and review. High effort only for verification, open-web research and hard debugging. Inside the plan, no paid extra usage.

**Dashboards and guards** (Claude Code). A context meter above the prompt, a live subagent panel with model and cost, an agent graph pane, holds on risky deletes and force pushes, a cold-cache cost warning, an edit replay, a band that offers to turn a correction into a lesson, a session ledger that writes the working log, and the built-in You Should Know flags.

**Vetted packs**. Superpowers, Matt Pocock's skills, Anthropic's official skills, and whatever Discover found for your goals, each read before install, pinned to a commit, recorded in your `docs/CATALOG.md`.

## Day to day

- Start sessions in the Home Repo or a wired code repo. Say what you want; the Planner grills you when it is not small.
- Correct freely. Every correction is a signal. The band offers to turn it into a lesson right away; the daily run catches the rest.
- Read the daily brief: needs you, shipped, next, watch.
- Merge what waits for you. One-way doors always wait.
- When something looks worth adopting (a video, a repo), paste the link: `video-to-lessons` and `vet-before-install` give you a verdict instead of hype.
- Re-run `unwrap` whenever your goals change. It audits the current state, grills the delta, and refactors with the same consent rules.

## Refactoring an existing setup

The same session works on a messy account. The audit finds sprawl, duplicates, stale pins and secrets in the wrong place and proposes keep, change or remove per item. Nothing is removed without a yes. Your existing `CLAUDE.md` rules are offered a home in the Home Repo (standards, glossary, skills) so each rule has one place.

## claude.ai only

If you do not use Claude Code: the skills ship as single `.md` files in `exports/`. Upload the ones you want (skill settings, Upload new version, pick the file; Claude cannot do this for you). Create a Project with `templates/home-repo/projects/claude-ai-project-instructions.md` filled in, and keep the Home Repo on GitHub with the GitHub connector so chats can read it. Mods, hooks and the work graph scripts are Claude Code only.

## Where to read more

`ARCHITECTURE.md` for the model and why. `CATALOG.md` for every component with source and licence. `LESSONS.md` for the traps. `SHARING.md` to pass this on. `HUMAN-ONLY.md` for the list you will be walked through. `FAQ.md` for the short answers.
