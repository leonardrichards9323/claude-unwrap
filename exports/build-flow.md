---
name: build-flow
description: Take an idea from fuzzy to built - grill, spec, tickets, build, review, learn. Use when the person wants to build, plan or restructure something non-trivial (an app, a feature, an agent, an automation, a client deliverable system, a project setup), or says "grill me".
---

# Build flow

Agents are strong at tactics and weak at strategy. This flow closes the communication gap first, keeps each session in the smart zone, and makes every run improve the next one.

## 0. Size it
- Fits in one session and is easy to redo: skip to step 4.
- Multi-session or expensive to redo: run every step.
- Huge and foggy (a whole new product): run step 1 on the decisions only, record them, and repeat per area before any spec.

## 1. Grill
Build a **design tree** of decisions. The **frontier** is every decision whose prerequisites are settled.
- Ask the frontier in rounds in the visual question box where it exists (one question per card, at most 4 cards per round, recommended option first and labelled "(Recommended)"). In plain chat, number the questions with the recommended answer under each.
- Facts are your job: look them up (the Home Repo, files, connectors, subagents) instead of asking. Decisions are the person's.
- A question that depends on an unanswered one waits for a later round.
- Challenge fuzzy or overloaded words against `GLOSSARY.md` ("by lead do you mean a company or a person?"). Add resolved terms to the glossary as they settle.
- When the person chooses against the recommendation, state the consequences once, record both, proceed with their choice. Do not re-argue it later without new evidence.
- Write the decision record right after the grill: `docs/decisions/<YYYY-MM-DD>-<topic>.md` (question, decision, who made it, what was checked and when). Offer an ADR only when a decision is hard to reverse, surprising without context, and a real trade-off.
- Done when the frontier is empty and the person confirms shared understanding. Do not build before that.

## 2. Spec (multi-session work)
Write it without re-interviewing: problem in their words, solution, a long numbered list of user stories ("As a <role>, I want ..., so that ..."), block decisions (use `block-design`), verification decisions (what proves it works), out of scope. Use glossary terms. No file paths or code that will go stale. The person approves it.

## 3. Tickets
Split the spec into **tracer bullets**: thin end-to-end slices, each demoable or checkable alone, each sized for one fresh session (about 150k tokens). Give each its **blocked by** list, acceptance checks a test can prove from the ticket text alone, and a door label (`door:two-way` or `door:one-way`). Shared pieces come first so parallel work cannot build them twice in incompatible ways. Show the list (title, blocked by, what it delivers) and iterate until the person approves.

## 4. Build
One ticket per fresh session or subagent (`delegate`). Medium effort. Test-first where there is code: one failing check, make it pass, repeat. For deliverables (reports, docs, designs), produce one sample, get a yes, then the batch.

## 5. Review
A separate pass with fresh context, reading only the result, against two axes:
- **Spec**: did it build what was agreed, no more, no less?
- **Standards**: `standards/CHECKS.md` (run the scripts) and `standards/REVIEW_STANDARDS.md`.
Then classify **merge danger**: one-way or two-way door, and blast radius. One-way doors and wide blast radius get the person's eyes; small two-way doors can ship.

## 6. Learn
Run the `learn` skill on the session before clearing it: mechanical mistakes become checks, judgement calls become rules, confusing words become glossary lines.

## Context hygiene
Keep steps 1 to 3 in one unbroken session. At a phase boundary pick, in order: continue, clear, hand off to a subagent, write a handoff file (`handoff`), or compact. High effort only for verification, open-web research and hard debugging.

## Working log
After each finished step, append one dated line to the project's `wiki/log.md` so nothing is lost if the chat is compacted.


---

Exported from claude-unwrap on 2026-11-27. Paths in this file point at the kit or a Home Repo folder; in claude.ai chat, ask for the part you need.
