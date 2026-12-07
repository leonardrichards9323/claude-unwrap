# 0021: pstack and 100x are adopted inside the kit

Date: 2026-12-07
Status: accepted by the owner on a decision card, 2026-12-07 ("Adopt all of it inside my kit"). Replaces the verdict "install neither, port five ideas" in `mods/reviews/2026-12-07-100x-and-pstack-review.md`. Detail: spec 04, amendment 2026-12-07, parts F and G.

## Context
A first review of Lauren Tan's pstack (a Cursor plugin, about 60 skills) and of `DeadInternetStudios/100x-engineer-skill` (built from pstack) recommended porting five ideas and leaving the rest. The owner, 2026-12-07: "I don't think you should leave all those out ... I'm not smarter than Lauren Tan or the person that built the 100x engineer skill. If their setup helps me ship better code faster, then we should use that setup instead."

## Decision
1. **Everything in pstack gets a home in the work graph**, rebuilt in our own words, not installed: pstack is written for Cursor and for one developer leading one thread, and the work graph has separate roles, a Security reviewer, tenant rules and one-way doors that pstack lacks. The mapping, playbook by playbook, is part F of the amendment.
2. **The 25 principle skills are one kit skill, `principles`**, read by the Builder, the Planner, the Tester and the Code reviewer and cited by number in reviews. One file, because every kit skill costs context in every session (lean setup audit, 2026-12-01).
3. **100x is installed on the owner's PC for prototypes and mockups only**, from a pinned release, after its tool code is read and the review file updated. It is not used for tickets in a code repo. Its run modes are built into the kit (part G): polish passes (up to three rounds of improving a screen, each judged on before and after screenshots), must-not-break properties (checks on the few things a product must never get wrong, each shown to fail first), the overnight queue (tickets that run while the owner sleeps), and grind (judge, fix, judge again until a judge says ready).
4. **What stays on top of both:** `standards/SECURITY.md` and the Security reviewer, the threat model step, tenant isolation, the product guardrails, protected paths, one-way doors, Anthropic models only (ADR 0001).
5. **Credit and licence:** both are MIT. The kit holds no copied text; the review file names the commits read.

## Alternatives considered
- Install pstack through a community Claude Code port: a second workflow beside the work graph, unreviewed third-party code in every session, and playbooks that merge on their own.
- Port five ideas only: the first verdict, overruled.

## Consequences
- The kit grows by three skills (`principles`, `bakeoff`, `interrogate`), one routine (overnight queue), the Verifier's before-merge role (ADR 0019) and the decisions log. Each arrives in a pull request with a dated line here or its own record.
- Upstream changes do not arrive by themselves. The review file is the place to note a later re-read of either project.
