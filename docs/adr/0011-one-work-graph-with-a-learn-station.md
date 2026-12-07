# 0011: One work graph with a Learn station

Date: 2026-11-26
Status: accepted. Amended by ADR 0013 (one session per ticket) and ADR 0019 (who merges).

## Decision
- Every project follows one **work graph**: Plan, Build and Test in parallel, Merge, Review (code and security in parallel, design for UI changes), Ship, Learn. A project only defines what each **station** means for it, in a `stations.md` at the repo root.
- **The agent that writes is never the agent that checks.** The Tester writes acceptance tests from the ticket alone and never sees the Builder's work. Reviewers read only the diff.
- A role is a file in `.claude/agents/` run with a fresh context.
- **Everything an agent reads lives in a repo.** A cloud routine's own prompt is one line that points at a file in `team/kit/routines/`.
- **Learn** runs once a day and only if a script finds new **signals**: review findings, failed gates, fix rounds, the owner's corrections, cost and real-world results. Each **lesson** becomes exactly one of: a check, a hook rule, a change to a skill, review rule or prompt, or a ticket.
- **Write-back rule.** Only a declarative rule may merge automatically: a pull request that adds at most 3 new `standards/rules.d/<name>.rule` files and nothing else, passed by `is-check-only.sh` and green CI. Agent-written code, including a check script, never merges without the owner.
- **Tenant rule.** A lesson from one customer's product changes only that customer's config. It reaches shared code only as a rule with customer details removed.
- **Brakes.** At most 3 fix rounds per ticket, then `ready-for-human`. A run never weakens a test or a gate. One-way doors always wait for the owner.
- Locked: `standards/SECURITY.md`, the one-way-door rule, tenant isolation, Anthropic models only (ADR 0001).

## Context
Roles, a ticket loop and gates worked, but review was one linear pass, nothing turned a review finding into a check without the owner doing it by hand, and the prompts that drove the team lived only in scheduled routines where no agent could read or improve them.

## Alternatives considered
- One scheduled routine per station with labels as the only state: routines fire at most hourly, so a ticket needs many hours to cross the stations, and parallel stations cannot join.

## Consequences
- The ticket's code runs at the Merge station in the build session, so it can change what the reviewers read. That is why ticket pull requests wait for the owner (`auto-merge-tickets: off`) until ADR 0019's conditions hold.
