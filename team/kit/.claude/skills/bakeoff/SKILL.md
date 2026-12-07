---
name: bakeoff
description: Build 2 or 3 competing versions of one thing in separate worktrees, judge them against a rubric, keep the best and graft in the strongest parts of the others. Use for a new screen, a design choice with no precedent in the repo, or a one-way-door design decision. Not for routine tickets.
---

# Bakeoff

One attempt locks in the first shape that worked. A bakeoff buys a comparison before that happens. It costs 2 or 3 builds, so use it only where the shape matters and nothing in the repo shows the answer: a new screen or flow, a new block's interface, a design choice that is a one-way door. Adapted from the arena skill in Lauren Tan's pstack (MIT), in our own words (ADR 0021).

## Steps
1. **Frame.** Write the task once; every candidate gets exactly this text. Write the rubric separately: 3 to 6 things you can grade on this task (for a screen: the job is done in the fewest steps, every state is covered, it holds at the standing viewports; for an interface: fewest concepts, hardest misuse, cheapest to change). Candidates never see the rubric.
2. **Fan out.** Start 2 or 3 candidates in one message, each a general-purpose subagent in its own Git worktree, each told to produce the thing plus a short note on what it considered and rejected. A candidate that returns nothing is dropped and noted.
3. **Judge.** One read-only judge that built none of them (a subagent with Read, Grep and Glob only), on the candidates' model or a stronger Claude model, never a weaker one (ADR 0023), scores each against the rubric, one line per criterion. For a screen the judge is the Design reviewer with screenshots; its role file fixes its model, and if that is weaker than the candidates' model the result says so.
4. **Pick a base.** Read every candidate fully yourself and score it the same way. If you and the judge disagree, read both reasons before deciding. Between two close ones, take the smaller interface.
5. **Graft.** Go through each loser once for the one or two things worth keeping, and work them into the base by hand so it still reads as one design.
6. **Prove it.** Verify the result like any other output (the `principles` skill, 22). If all candidates agreed on one shape, say so: that is a strong signal and no graft is needed. If they share nothing, the task was underspecified: reframe and run once more. If the second round also shares nothing, take both rounds to the owner.

## When in the flow
At Plan, after the owner approves the spec and before the ticket list is cut, run by the session that started the Planner; or inside a ticket only when the ticket says "bakeoff". The result is committed on that work's own branch (the spec's branch at Plan, the ticket branch in a ticket).

## Hand off
The one result, and a short note: the rubric, the base and why, the judge's scores, each graft and where it came from, what was rejected, and how the result was proven. For a decision that is the owner's (a one-way door, a new screen's direction), the note and the candidates' screenshots go to them with the recommendation first.

## Rules
- Throwaway candidates stay in their worktrees and are removed afterwards. Only the result is committed.
- Candidates and judge are Claude models only (ADR 0001).
- Fake data only. No candidate sends, deploys or touches production.
