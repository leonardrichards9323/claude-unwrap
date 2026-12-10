# claude-unwrap

A software factory for Claude Code, installed from one line. A small team of agents builds each ticket test-first, a blind tester writes the acceptance tests, separate code, security and design reviewers read the diff, gates run on every pull request, and nothing that cannot be undone happens without you.

## The one line

Open Claude Code in an empty folder and paste:

```
Clone https://github.com/leonardrichards9323/claude-unwrap into this folder, read UNWRAP.md there, and follow it.
```

Claude makes the folder your own private Home Repo, runs the install script, checks every item against the manifest, and walks you through the few steps only a person can do (sign-ins, secrets, GitHub and cloud settings). It never sees a password.

## What you get

| Part | Where | What it does |
|---|---|---|
| The work graph | `team/TEAM.md`, `team/kit/` | Plan, Build and Test in parallel, Merge, Review, Verify, Ship, Learn. One ticket per fresh session. |
| Roles | `team/kit/.claude/agents/` | Planner, Builder, Tester, Code reviewer, Security reviewer, Design reviewer, Verifier, Merger, Learner. Each has the least tools it needs. |
| Security steps | `standards/SECURITY.md`, `team/kit/scripts/` | A security review on every pull request, a threat model per spec, secret scan, dependency audit, static analysis, protected paths, deny rules for force pushes and merges. |
| Reviewer steps | `team/kit/docs/agents/graph.md` | Reviewers read only the diff in a fresh context. A check must be shown to fail before it counts. An independent verdict is tied to the exact commit. |
| Release gates | `standards/GATES.md` | A UX review that clears every design before it is built, then design, security and slop audits before anything ships. |
| The manifest | `SETUP.md` | One row for everything the setup is made of, with the decision behind it. `scripts/setup-check.sh` tests each row, and CI fails when the repo and the manifest disagree. |
| Skills | `skills/`, `team/kit/.claude/skills/` | Grill first, build flow, block design, principles, bakeoff, interrogate, UI and UX design, and pinned third-party skills. |
| Mods | `mods/` | Reviewed, pinned Claude Code mods. |
| Code graph | `standards/CODE-GRAPH.md` | An offline code graph in every repo, so agents find code without reading whole folders. |

A code repo gets the kit with `bash scripts/sync-team.sh <path to the repo>`.

## How it works

1. You describe what you want. The Planner asks you the open decisions, writes the spec, and cuts tickets after you approve it. Anything with a screen first gets a UX review on its rendered prototype (including behavioural design and a ban on dark patterns), and no UI ticket is cut until it says CLEARED.
2. One session takes one ticket: it builds test-first while the Tester writes acceptance tests from the ticket alone.
3. The merge station runs the tests and gates. Three fix rounds at most, then it stops and tells you why.
4. Code, security and (for UI) design reviewers read the diff. Every blocking finding is fixed before the pull request reaches you.
5. You merge. Agents may merge routine tickets only after you switch that on, and only with an independent pass for that exact commit (`docs/adr/0019`).
6. Once a day the Learner turns review findings, failed gates and your corrections into checks and rules.

## What is yours

Scope, approving specs, merging, secrets, and every one-way door: anything that sends, publishes, deletes, spends or contacts a customer.

## Third-party work in this repo

Each is a pinned, reviewed copy with its licence beside it: Matt Pocock's engineering skills (`skills/vendor/mattpocock`), humanizer (`skills/vendor/humanizer`), grill-with-ui (`skills/vendor/grill-with-ui`), Impeccable (`mods/vendor/impeccable`), Cache Tax, Savvy Progress, and three Anthropic sample mods (`mods/vendor/`). The engineering principles draw on Lauren Tan's pstack and on 100x-engineer-skill (`docs/adr/0021`). See `mods/README.md` and each `PINNED.md`.

## Licence

MIT for this repo's own files (`LICENSE`). Third-party folders keep their own licences.
