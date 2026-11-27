---
name: writing-for-agents
description: How to write anything an agent reads - skills, AGENTS.md or CLAUDE.md, project instructions, role files, prompts inside products. Use when creating or editing those.
---

# Writing for agents

- **Pointers decide reach.** A skill description or an `AGENTS.md` line is a pointer: front-load the trigger words, one trigger per distinct case, no identity the body already states.
- **Steps end on a completion criterion** the agent can check ("exactly 5 verified items", not "enough items").
- **Information hierarchy**: steps first, reference next, rarely needed reference in a separate file behind a pointer. Inline what every run needs; disclose what only some runs reach.
- **Leading words**: reuse one strong word (tracer bullet, one-way door, frontier) instead of a sentence restated in many places.
- **State the target, not the ban.** "Write regular hyphens" beats "never use em dashes" in instructions; the CI check still enforces the ban.
- **Single source of truth**: one meaning in one place. Do not restate what the environment already shows (config, folder layout); write down only what cannot be looked up: conventions, reasons, gotchas.
- **Role files** have four sections in a fixed order: Reads, Does (numbered, each step ending on a check), Never, Hands off; plus frontmatter `name`, `description`, `model`, `tools` with the least tools the job needs.
- **Prune**: delete no-ops (instructions the model already follows), merge duplicates, remove stale lines. Sharpening one word often beats adding a rule.
- Always-loaded text (`AGENTS.md`, project instructions) is mostly pointers. Detail lives in skills and docs.
- Date every claim that can go stale. Never write "currently" without a date.


---

Exported from claude-unwrap on 2026-11-27. Paths in this file point at the kit or a Home Repo folder; in claude.ai chat, ask for the part you need.
