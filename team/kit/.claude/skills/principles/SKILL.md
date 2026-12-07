---
name: principles
description: The engineering principles the Builder, Planner, Tester and Code reviewer work by - shape before logic, small proven steps, root causes, tests that can fail, numbers explained. Use before planning or building a ticket, when writing tests, when a fix fails twice, and when reviewing a diff.
---

# Principles

How work is done here, in the order you meet it. Each line is a rule and the test that tells you whether you kept it. Adapted from Lauren Tan's pstack (MIT; `mods/reviews/2026-12-07-100x-and-pstack-review.md` in the Home Repo), in our own words, with the owner's rules on top (ADR 0021). Where a rule here and `standards/SECURITY.md`, a product guardrail or the one-way-door rule disagree, those win.

## Before you write logic
1. **Shape first.** Decide the data structure before the code: the core types, who reads them, who writes them. The right shape makes the code after it obvious. Test: can you name the types and their access paths before the first function?
2. **Model the domain.** A state machine beats scattered booleans; one table or registry beats the same `if` in five files; a typed model beats loose parameters. Do not force it: plain code stays when the shape is clear and local. Sign you skipped it: one more branch on an if-chain, or a second flag that must agree with the first.
3. **Make wrong states impossible.** Give different meanings different types, parse outside data once at the edge, handle every variant. Test: could a caller pass the two arguments in the wrong order and still compile or run?
4. **Redesign, do not bolt on.** For a new requirement ask what you would build if it had been there from the start, then carry the change through every reference in the code the ticket touches. Deliver it in steps. What lies beyond the ticket becomes a new issue.
5. **Subtract first.** In the code the ticket touches, remove dead code, unused checks and one-caller wrappers before adding. No guard, option or parser the spec does not ask for. Access checks, tenant scoping and guardrail checks are never unused or repeat checks and are never removed under this rule.
6. **Smallest change.** The fewest lines that solve the problem. One decision lives in one place.
7. **Try more than one, when it is new.** For a screen or a design choice with no precedent in the repo, 2 or 3 throwaway versions are compared side by side before one is chosen (the `bakeoff` skill, when the spec asks for one; not inside a routine ticket).
8. **The user's experience decides.** When what is easy to build and what is good to use disagree, choose good to use. Fewer finished features beat more rough ones. The user is whoever meets the work: a user, a client, the next agent reading the code.

## While you build
9. **Small units that prove themselves.** Each step ends in a state you can check; check it before the next; commit it. Order: the test and its fix; the removal, then the reshape; the baseline, then the change.
10. **Guard the edges, trust the inside.** Check and convert data where it enters (request, file, vendor API, model output). Inside, no repeat checks of the data's form. (Access checks, tenant scoping and guardrail checks stay wherever `standards/SECURITY.md` puts them, also where another layer repeats them.) Business rules are plain functions with no framework in them.
11. **Run twice, same result.** Every state-changing step reads what exists, compares it with the goal and applies the difference. Test: what if it runs twice, or the last run died at any line?
12. **Separate before you lock.** When two actors might write the same file, row or key, first give each its own and merge where it is read. Lock only when one shared target is truly required. An instruction is not a lock.
13. **Move every caller, then delete the old way.** For an internal interface with no outside users: no compatibility layer, no old and new side by side. (Anything a customer, another repo or stored data depends on is not internal: that is a migration with its own ticket.)
14. **Aim at the end state.** In a planned rewrite, say where things may be broken in between and prove the whole at the end, in place of temporary glue that never leaves.
15. **Build the tool.** For anything beyond a couple of obvious edits, write the script that does it or checks it, prove it on one case, then run it. The script is what a reviewer can run again. A throwaway tool stays out of the commit; `scripts/` is a protected path.
16. **Easy to read.** A new reader should answer "where does this value come from?" and "what can change it?" in half a minute. If not, remove a layer or shrink the state.
17. **Keep your context for thinking.** Send bulk reading to a subagent or a file and keep the conclusion.

## When something is wrong
18. **Fix the first wrong step, not where it showed.** Reproduce it. Ask why until the answer is a wrong decision in the code. A guard, retry or default is a fix only when the state it handles is allowed to exist. Then look for the same fault elsewhere.
19. **Bug fix order.** Reproduce on the real surface (the command, the endpoint, the screen). Split the search in half with evidence from a run, not from reading. Write the failing repro as a test first and paste its red output, then the fix, in one commit that passes. Show the repro passing. Ship only what the evidence asked for; a change that "might help" comes out.
20. **Two failed fixes: test the assumption.** Write the one sentence both fixes took for granted and test that before a third.
21. **A lesson becomes a check.** The second time the same instruction is needed, it should become a lint, a test, a rule file or a script, not more text. The Learn station does this, and the owner merges it. In a ticket, propose it as a `needs-triage` issue or a "Suggested standard change"; add it yourself only when the ticket asks.

## Proof
22. **Prove it on the real thing.** Run the feature, read the value, look at the diff. "It compiles", a self-report or a cached result is not proof. When a check fails, suspect the way you looked before the system.
23. **A test must be able to fail.** It asserts what a user of the code can observe, fails when that behaviour breaks, and survives a change of internals. The expected value comes from the requirement, never from the code under test. (The red proof at the Merge station checks this for acceptance tests; ADR 0018.)
24. **Explain the number.** Before trusting a speed, a cost or an eval score: what decision does it change, how much does it vary run to run, what limits it, and what else could it be measuring (errors, skipped work, a cache)? Keep the run count and the spread with the number.

## How you work
25. **Do not wait on the owner for what can be undone.** Decide, do it, say what you chose and why. They correct after the fact. One-way doors and everything under "What stays with the owner" in `docs/agents/TEAM.md` always wait for them: approvals of specs and ticket lists, every merge until the merge rule of ADR 0019 is on for the repo, production releases, production data or schema changes, send, publish, delete, spend, contact a customer, guardrail changes.

## In a review
Cite a principle by its number when a finding rests on it ("principle 18: the guard hides the bug"). A principle is never a must-fix by itself: the finding is what breaks or what the next reader cannot follow.
