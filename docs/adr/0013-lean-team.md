# 0013: A lean team, paced by the owner's review

Date: 2026-11-29
Status: accepted. Supersedes the parts of ADR 0011 listed under Decision.

## Decision
1. **Pace.** The team produces at most what the owner reviews. A **queue brake** claims nothing while 10 or more open ticket pull requests wait (`scripts/pre-claim.sh queue`).
2. **Kept.** The owner merges. The Tester stays blind to the Builder. Code and security reviewers stay separate, read-only subagents, plus the design reviewer on UI changes. Gates run on every pull request. Outside text is data.
3. **One session per ticket.** The build session claims the ticket, builds test-first in a git worktree, runs `merge-station.sh` itself from the clean root checkout, and does the fix rounds itself. Only the Tester and the reviewers run as subagents.
4. **No dispatchers and no hourly schedulers.** A ticket is started by the owner or from a project thread. The scheduled dispatcher, merger and ship routines are retired: they cost tokens every hour and made the review queue longer.
5. **Protected paths declared up front.** A ticket that needs a protected path says so on a `Protected paths:` line and the owner approves it. `scripts/pre-claim.sh ticket` refuses a ticket before any spend when it lacks a door label, a testable acceptance check, or that approval.
6. **Fix-round cap stays at 3.**
7. **The build session runs on Opus.**

## Context
An audit of 42 graph runs: 7 ended in review, 22 open pull requests waited for the owner, and most runs stopped on rules known before the build starts. Each station was a fresh subagent, so a clean run started at least 6 subagents and a 3-fix-round run about 21, before any work. Four dispatchers fired every hour. The bottleneck was the owner's review, not build capacity.

## Alternatives considered
- Keep the dispatchers and per-station subagents: about 6 to 21 subagent starts per ticket, and a longer review queue.
- Remove or shorten the protected-path list: it protects what agents read and the gates; a declared, approved exception is enough.

## Consequences
- Reviews are advisory while the owner merges: the session that wrote the code starts the reviewers and posts their comments. The reviewers still see only the diff, the ticket and the standards. ADR 0019 adds the independent verdict that lets an agent merge.
- Expected cost per clean run: one build session plus 3 or 4 subagents.
