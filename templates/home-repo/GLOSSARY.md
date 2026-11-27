# Glossary

The words we use and what they mean. Use these terms exactly. No implementation details here. Add a term when a word caused a double-take; date the entry.

## <person>'s work

<glossary-terms>

## Operating model

**Home Repo**: this repo. The single source of truth for how agents work: glossary, decisions, standards, lessons, team kit, wiki.

**Block**: a reusable module with a small interface and a lot of behaviour behind it. Listed in `blocks/`.
_Avoid_: component, service, tool, feature (when you mean a block).

**Interface**: everything a caller must know to use a block: inputs, outputs, error modes, costs, approval needs.

**Seam**: the place where a block's interface lives and where adapters plug in.

**Adapter**: a concrete thing at a seam (a mail provider, a tracker, a design tool).

**Tenant**: one client or deployment. Tenant config holds branding, rules and glossary additions, never code.

**One-way door**: an action that cannot be undone (send, publish, delete, contact, spend). Needs <person>'s approval.

**Blast radius**: how many people or records a mistake would touch.

**Mod**: a Claude Code add-on that changes how Claude Code itself looks or works (hooks, bands, panes). Runs only in Claude Code. Listed in `mods/`.

## The team

**Role**: a job on the agent team, a file in `.claude/agents/` run with a fresh context and the least tools it needs. A role never lives long and never remembers; what it must pass on, it writes down.

**Planner**: grills <person>, writes the spec, maps blocks, writes the threat model, cuts tickets.

**Builder**: builds one ticket test-first and fixes what comes back.

**Tester**: writes acceptance tests from the ticket alone and never sees the Builder's work.

**Code reviewer** and **Security reviewer**: read only the diff, each in a fresh context.

**Merger**: runs the merge and ship scripts; hands pull requests to <person>; merges only what `stations.md` allows.

**Learner**: turns signals into lessons at the Learn station.

**Researcher**: answers factual questions from primary sources with cited notes.

**Chief of staff**: one short daily brief.

**Ticket**: one tracker issue sized for one fresh session, with acceptance checks, a blocked-by list and a door label.
_Avoid_: task, story, card.

**Gate**: an automatic check on a pull request that runs the same way every time.

**Work graph**: the one flow every project follows: Plan, Build and Test in parallel, Merge, Review, Ship, Learn.

**Station**: one step of the work graph. A project defines what each station means for it in `stations.md`.

**Graph run**: one pass of one ticket through the work graph, in one orchestrating session with role work in subagents.

**Signal**: evidence the Learn station reads: review findings, failed gates, fix rounds, <person>'s corrections, cost, real-world results.

**Lesson**: one finding from the Learn station, turned into a check, a hook rule, a change to a skill, rule or prompt, or a ticket.

**Kit**: the files in `team/kit/` that `scripts/sync-kit.sh` copies into every code repo.

**Design tree** and **frontier**: the decisions a grill works through, and the ones that can be asked now because their prerequisites are settled.

**Tracer bullet**: a thin end-to-end slice that is demoable or checkable alone.
