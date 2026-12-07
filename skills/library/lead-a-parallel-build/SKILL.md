---
name: lead-a-parallel-build
description: How a lead session builds a multi-ticket piece of work through parallel subagents without them colliding. Use when the owner says "build this with agents", "fan this out", "run the tickets in parallel", or any build with 3 or more tickets.
---

# Lead a parallel build

You are the lead. Subagents write files; you decide, commit and verify. Based on the 2026-11-26 work-graph build (ADR 0011).

## Steps
1. **Record decisions first**: `docs/redesign/<date>-<topic>-decisions.md` (what the owner chose and why), then an ADR for hard-to-reverse choices, then the spec, then a ticket table with a "blocked by" column first.
2. **Make one clean branch in a separate git worktree**, cut from the remote default branch (`git fetch`, then `git worktree add <path> -b <branch> origin/<default>`). Never build on a dirty checkout.
3. **Define shared formats BEFORE fanning out**: comment headings, file paths, label names, exit codes, frontmatter keys. Put them in each brief. Today's final review found 7 must-fix issues, most from parallel agents making different assumptions about shared formats.
4. **Run agents in parallel only on disjoint files.** Tell each exactly which files it owns and which it must not touch. Anything shared goes to one owner or waits for a later wave.
5. **Write each brief** with: goal; files to read first; deliverables; constraints (style rules, no git writes, nothing outside owned files); tests to run; a word limit for the report (for example 150).
6. **Agents never run git writes** (commit, push, merge, branch). The lead commits, one commit per ticket.
7. **Use a cheaper model for mechanical tickets** (copy, rename, table fill); keep design and review on the stronger one.
8. **Verify before each commit**: read the diff, run the ticket's tests and `scripts/check-repo.sh`. The text check only scans tracked files, so stage first (`git add`) or grep the new files yourself for em dashes, en dashes and undated time words (see AGENTS.md, Write history).
9. **Fresh-context review of the whole branch** at the end, by an agent that has not seen the build. Give it the diff and the spec, not your conclusions. Adversarially test anything that merges or grants access automatically: try to make it merge or grant what it should not.
10. **Fix, re-attack, then open one pull request.** The owner merges it. Never merge it yourself.

## Traps
- A reviewer told your conclusion tends to confirm it. Hand over code.
- An agent that "fixes" a file it does not own creates a conflict you find only at review.
- Reports longer than the word limit fill your context. Enforce it.
- Max 3 fix rounds per ticket, then `ready-for-human`.
- The writer of acceptance tests is not the builder. Do not show the tester the build.
- Never put secrets or personal data in a brief.

## Done when
- Decisions record, ADR, spec and ticket table exist and agree.
- Every ticket has its own commit on the clean worktree branch and passed verification.
- A fresh-context review found no open must-fix, and each attack on auto-merge or access rules was re-run after the fix.
- One pull request is open for the owner, with the ticket table in its description.
- The worktree has no uncommitted changes.
