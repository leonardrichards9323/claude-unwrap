---
name: grill-first
description: First step whenever the owner's decisions are needed, on a project or any part of one. Asks them as visual question boxes with grill-with-ui (recommended answer first) before any plan, spec or build. Use before asking the owner to choose anything.
---

# Grill first

The owner's rule (2026-12-06): whenever their decisions are needed, on a project or a subunit of one (a feature, screen, workflow, spec section, ticket list, pricing, launch plan), the first step is a grill with visual question boxes. No plan, spec, ticket or build comes before it, and no decision is asked as a wall of text.

## 1. Facts first
Look up facts yourself (memory, Home Repo, repo files, connectors) instead of asking. Only decisions go to the owner. Challenge fuzzy words against `GLOSSARY.md`.

## 2. Pick the surface
- **On the owner's PC** (Claude Code CLI or desktop, or a Remote Control session): run the `grill-with-ui` skill. It opens a local page with every question as a card. If it is missing from `~/.claude/skills/`, run `scripts/link-skills.sh` from their Home Repo clone (pinned copy in `skills/vendor/grill-with-ui/`). Needs Node 20+.
- **In a cloud thread, full grill** (more than 3 decisions, or a design tree with rounds): start a Remote Control session on their PC in their Home Repo folder (or the project's folder), with instructions to run `grill-with-ui` on the topic, the context and facts you gathered, and the doc path. It writes the design doc and reports back. One approval prompt at most.
- **In a cloud thread, 1 to 3 quick decisions, or their PC is off or unreachable**: use decision cards (`request_decision`, or `AskUserQuestion` where that is the tool), one question per card, in the same format as below.

## 3. Question format (both surfaces)
- Build a design tree. Ask only the frontier: questions whose prerequisites are settled. Up to 3 per round when independent, else 1.
- Each question: a short title, what hangs on it, 2 to 4 lettered options, and one recommended option first, labelled "(Recommended)", with a one-sentence why that names its weakest point.
- Give each question an importance level: Skim (low stakes), Check (high stakes, clear answer), Decide carefully (high stakes, close call), Your call (taste). On cards, put the level at the start of the reason.
- Keep working on the recommended option while they answer, unless the step is a one-way door.
- Stop when the tree is walked. Do not pad.

## Setting up a project: always ask the daily ticket count
When a project is being set up (a new repo, a new product, or the team kit synced into a repo for the first time), the grill always asks: how many tickets may the team start per day in this project? Ask which Claude plan they are on only if memory and the Home Repo do not say. Recommend from the table in `team/kit/docs/agents/daily-ticket-count.md` (copied to `docs/agents/` in every code repo), with the Home Repo's `team/kit/stations.template.md` value as the default and the plan facts read again from claude.com/pricing. Options: the recommended number, a lower one, a higher one, and `none` (the plan's limit is the only brake). The answer goes into the repo's `stations.md` line `daily-ticket-count:` before the first ticket. Never assume a number or carry one over from another project.

## 4. Record
Write every answer where the next session finds it: the design doc (`grill-with-ui` writes `docs/<topic>-design.md`), the spec, project memory, or the Home Repo wiki. Then continue the calling skill (build-flow step 2, block-design, or the task).

## Not a grill
- A one-way door approval (send, publish, delete, spend, merge) is a single decision card, not a grill.
- Facts, status updates and results are replies, not questions.
