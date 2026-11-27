# Architecture: the operating model unwrap installs

Why each piece exists, in the order the pieces depend on each other.

## 1. One source of truth

A long chat loses quality as its context fills, and rules scattered across `CLAUDE.md` files, memories and prompts drift apart. So everything an agent reads lives in one private Git repo, the Home Repo, and reaches other repos by copy (`sync-kit.sh`) and other surfaces by pointer. Always-loaded text (`AGENTS.md`, project instructions) is short and points; detail lives in skills and docs. A rule in two places is a bug. Because everything is in a repo, every rule has history and the learning loop can change any of it with a pull request.

## 2. Decisions are the person's; facts are the agent's

The grill (design tree, frontier, rounds of at most four cards, recommended option first) is the interface between the two. Facts are looked up, never asked. Decisions are recorded with who made them, so a default made for the person is never mistaken for their preference, and a choice against the recommendation is not re-argued without new evidence. The glossary grows from words that caused a double-take.

## 3. Roles with fresh contexts and least tools

A role is a file: name, description, model, tools, then Reads, Does, Never, Hands off. It runs with a fresh context, does one job, writes down what the next role needs, and ends. Reviewers have Read, Grep and Glob only; the Planner has no Bash; the Tester never reads the Builder's branch. The constraint that matters most: **the agent that writes is never the agent that checks.** Nicknames are optional labels so the person can tell runs apart in a tracker; they are agents, not people.

## 4. The work graph

Plan, Build and Test in parallel, Merge, Review (code and security in parallel), Ship, Learn. One graph run takes one ticket from claim to a reviewed pull request inside one orchestrating session that only passes numbers, branch names, failures and findings along. The graph is one versioned file (`work-graph.js`) with the same steps in prose (`run-graph.md`) for sessions without the workflow tool. A project defines what each station means in `stations.md`: test command, gate commands, acceptance folder, protected paths, the auto-merge switch. The Merge station script checks the Tester's branch is at the commit the Tester reported, runs tests and gates from the default branch's trusted copies, refuses merge commits and protected-path changes, and compares Git state before and after.

## 5. Brakes

At most 3 fix rounds, then a human. A run never weakens a test or gate. Only the Merger merges, and only what the stations file allows. One-way doors (send, publish, delete, spend, contact, production, guardrails) always wait for the person. Stay inside the plan; no paid extra usage. These are written where the roles read them and checked by scripts where a script can.

## 6. A human merges agent code

Four adversarial review rounds in the source setup showed that a ticket's code, run at the Merge station, could replace the diff the reviewers read and the standards they read it against, and that comments from one shared account prove nothing about who wrote them. Scripts can check the shape of history and which files changed; they cannot tell whether product code is honest. So `auto-merge-tickets` is off by default and the person merges, with the ship check's output in front of them. The one exception is a pull request that adds at most 3 declarative rule files: data applied by `grep`, structurally checked, CI green. Turning ticket auto-merge on needs a separate sandbox for the Merge station and a separate account for reviews, and is the person's call.

## 7. The learning loop

Signals: review findings, failed gates, fix rounds, the person's corrections (captured by a prompt hook with no model calls and a secret filter), cost, and real-world results the person wires in. A script gathers them daily and does nothing on a quiet day. The Learner clusters by cause, applies an evidence bar (2 pull requests, or 1 correction from the person), and writes at most 5 lessons, each exactly one kind: check (deterministic), hook (blocks an action), rule (one testable sentence where the role reads it), or ticket (the cause is in the product). Each lesson has `match` terms and a weekly "did it work" line; a rule that does nothing twice is proposed for removal. Determinism wins: a regular expression beats prose. A lesson from one client changes only that client's config.

## 8. Routing

Medium effort by default. More effort mostly spends tokens and pushes a session toward its dumb zone. Cheapest model for mechanical work, Sonnet for routine runs, Opus for grilling, design and review, high effort only for verification, open-web research and hard debugging. The `delegate` skill carries the brief shape: goal with a completion criterion, files to read, files owned, shared formats fixed before fan-out, no git writes, tests to run, a word limit on the report.

## 9. Vet before install, pin after

Nothing from a video, a listing or a marketplace runs before its hooks and scripts have been read. Each item gets a full commit SHA, a licence, a last-push date and a verdict (use as is, use the idea, avoid). Cloud sessions load only committed repo content, so what cloud agents need is vendored into the Home Repo at the pinned commit. Discovery during setup follows the same path: search widely, propose at most 8, vet each.

## 10. Dashboards and guards

Mods run only in Claude Code and change how it looks and works: a context meter, a subagent panel with model and cost, an agent graph, holds on destructive commands, a cold-cache cost warning, an edit replay, a correction band, a session ledger. The daily brief is the dashboard for people who do not sit in Claude Code: needs you, shipped, next, watch.

## 11. Access with consent

Browser extension, cookie import, folder access, connectors, MCP servers and keys are set up in the order the goals need them, each explained, each done by the person, each checked by Claude from its side. Cookie import is per site. Keys go to a secret store, never a prompt. The agent never sees a value; it checks that the thing works.

## What is deliberately not here

- Long-lived agents per role (they bring back the context decay the design removes).
- A second orchestration system (n8n or similar) for the team itself; scheduled routines and a tracker are enough. n8n skills are available for people who automate for clients.
- Automatic merging of agent-written code.
- Anything personal. Names, paths, voice, nicknames, schedules and defaults come from the interview.
