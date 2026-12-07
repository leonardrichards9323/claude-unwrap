# Glossary

The words we use and what they mean. Use these terms exactly. No implementation details here. Add a term when a word caused a double-take; date the entry.

## Your work

Add your own terms here: the words of your field, your products and your customers.

## Operating model

**Home Repo**: this repo. The single source of truth for how agents work: glossary, decisions, standards, lessons, team kit, wiki.

**Block**: a reusable module with a small interface and a lot of behaviour behind it. Listed in `blocks/`.
_Avoid_: component, service, tool, feature (when you mean a block).

**Interface**: everything a caller must know to use a block: inputs, outputs, error modes, costs, approval needs.

**Seam**: the place where a block's interface lives and where adapters plug in.

**Adapter**: a concrete thing at a seam (a mail provider, a tracker, a design tool).

**Tenant**: one client or deployment. Tenant config holds branding, rules and glossary additions, never code.

**One-way door**: an action that cannot be undone (send, publish, delete, contact, spend). Needs the owner's approval.

**Blast radius**: how many people or records a mistake would touch.

**Mod**: a Claude Code add-on that changes how Claude Code itself looks or works (hooks, bands, panes). Runs only in Claude Code. Listed in `mods/`.

## The team

**Role**: a job on the agent team, a file in `.claude/agents/` run with a fresh context and the least tools it needs. A role never lives long and never remembers; what it must pass on, it writes down.

**Planner**: grills the owner, writes the spec, maps blocks, writes the threat model, cuts tickets.

**Builder**: builds one ticket test-first and fixes what comes back.

**Tester**: writes acceptance tests from the ticket alone and never sees the Builder's work.

**Code reviewer**, **Security reviewer** and **Design reviewer**: read only the diff (the Design reviewer also the screenshots), each in a fresh context.

**Verifier**: in a separate session that wrote none of the code, runs a finished pull request the way a user would and posts one verdict for its exact commit.

**Merger**: runs the merge and ship scripts; hands pull requests to the owner; merges only what `stations.md` allows.

**Learner**: turns signals into lessons at the Learn station.

**Ticket**: one tracker issue sized for one fresh session, with acceptance checks, a blocked-by list and a door label.
_Avoid_: task, story, card.

**Gate**: an automatic check on a pull request that runs the same way every time.

**Work graph**: the one flow every project follows: Plan, Build and Test in parallel, Merge, Review, Ship, Learn.

**Station**: one step of the work graph. A project defines what each station means for it in `stations.md`.

**Graph run**: one pass of one ticket through the work graph, in one session. Only the Tester and the reviewers run as subagents.

**Red proof**: showing that a check fails without the change it guards, before its pass counts.

**Verdict**: the Verifier's PASS, PASS+NOTES or FAIL, tied to one commit.

**Release gate**: one of three audits between built and shipped: design, security, slop. Each ends in an audit report under `docs/audits/<gate>/`.

**Setup manifest**: `SETUP.md`, one row for everything the setup is made of.

**Code graph**: the offline graph of a repo's code that agents query before reading files.

**Signal**: evidence the Learn station reads: review findings, failed gates, fix rounds, the owner's corrections, cost, real-world results.

**Lesson**: one finding from the Learn station, turned into a check, a hook rule, a change to a skill, rule or prompt, or a ticket.

**Kit**: the files in `team/kit/` that `scripts/sync-team.sh` copies into every code repo.

**Design tree** and **frontier**: the decisions a grill works through, and the ones that can be asked now because their prerequisites are settled.

**Tracer bullet**: a thin end-to-end slice that is demoable or checkable alone.
