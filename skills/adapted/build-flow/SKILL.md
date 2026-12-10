---
name: build-flow
description: Take an idea from fuzzy to built for the owner - grill, spec, tickets, build, review, retro. Use when the owner wants to build, plan or restructure something non-trivial (app, agent, automation, client deliverable system, project setup), or says grill me.
---

# Build flow

Agents are strong at tactics and weak at strategy. This flow closes the communication gap first, keeps each session in the smart zone, and makes every run improve the next one.

## 0. Size it
- Fits in one session and is easy to redo: skip to step 4.
- Multi-session or expensive to redo: run every step.
- Huge and foggy (a whole new product): run step 1 on the decisions only, record them, and repeat per area before any spec.

## 1. Grill
Build a **design tree** of decisions. The **frontier** is every decision whose prerequisites are settled.
- Use the `grill-first` skill: it runs `grill-with-ui` (visual question boxes on a local page) on the owner's PC, or decision cards in a cloud thread. Ask the frontier in rounds, recommended option first and labelled "(Recommended)". The owner prefers this over walls of text.
- Facts are your job: look them up (memory, Home Repo, files, connectors, subagents) instead of asking. Decisions are the owner's.
- A question that depends on an unanswered one waits for a later round.
- Challenge fuzzy or overloaded words against `GLOSSARY.md` ("by 'lead' do you mean a company or a person?"). Add resolved terms to the glossary as they settle.
- Offer an ADR only when a decision is hard to reverse, surprising without context, and a real trade-off.
- Project setup: the grill always includes the daily ticket count (how many tickets the team may start per day in this project), with a recommendation tied to their Claude plan (`grill-first`, "Setting up a project"). It goes into `stations.md` as `daily-ticket-count:` before step 4.
- Done when the frontier is empty and the owner confirms shared understanding. Do not build before that.

## 2. Spec (multi-session work)
Write it without re-interviewing: problem (their words), solution, a long numbered list of user stories ("As a user, I want..., so that..."), block decisions (use the `block-design` skill), verification decisions (what proves it works), out of scope. Use glossary terms. No file paths or code that will go stale. Save to the Home Repo or a Docs artifact.

## 2b. UX review gate (anything with a GUI)
If the work has a GUI or is about to build one, nothing leaves this phase until a UX review clears it (the owner, 2026-12-10). Make the prototype or mockup of each primary screen, render it at 390, 1440 and 3440 px, and run `ux-design` section 8: UX contract, a walk of each primary job, all 13 gates including behavioural design and the respect line. Write the record (`UX review: CLEARED` or `BLOCKED`, findings P0-P3) into the spec or `docs/audits/ux/`. In a repo with the team kit, the Design reviewer runs it; otherwise do it yourself, gate by gate. BLOCKED goes back to design. No UI tickets until CLEARED.

## 3. Tickets
Split the spec into **tracer bullets**: thin end-to-end slices, each demoable or checkable alone, each sized for one fresh session (~150k tokens). Give each its **blocked by** list. Shared blocks come first so parallel work cannot build them twice in incompatible ways. Show the list (title, blocked by, what it delivers) and iterate with the owner until they approve.

## 4. Build
One ticket per fresh session or subagent. Medium effort. Test-first where there is code: one failing check, make it pass, repeat. A new software repo gets the team kit and its code graph (`scripts/sync-team.sh`, `standards/CODE-GRAPH.md`) before the first ticket; builders find code with `bash scripts/graphify.sh query` before grepping or reading files. For deliverables (reports, docs, media), produce one sample, get their yes, then the batch.

## 5. Review
A separate pass with fresh context, reading only the result, against two axes:
- **Spec**: did it build what was agreed, no more, no less?
- **Standards**: `standards/CHECKS.md` (run the scripts) and `standards/REVIEW_STANDARDS.md`.
- **Release gates**: before anything ships, deploys or goes to a client, `scripts/release-gates.sh check` is green (design audit with Impeccable, security audit, slop audit; `standards/GATES.md`). A red gate is a finding, not a note.
Then classify **merge danger**: one-way or two-way door, and blast radius. One-way doors and wide blast radius get the owner's eyes; small two-way doors can ship.

## 6. Retro
Run `feedback-to-skill-loop` on the session before clearing it.

## Context hygiene
Keep steps 1-3 in one unbroken session. At a phase boundary pick, in order: continue, clear, hand off to a subagent, write a handoff file (new tool, folder or person), or compact. Use high effort only for verification, open-web research and hard debugging.

## Working log
After each finished step, append one line to the project's working log so nothing is lost if the chat is compacted.
