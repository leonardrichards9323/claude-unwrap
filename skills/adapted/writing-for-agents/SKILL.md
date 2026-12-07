---
name: writing-for-agents
description: How to write anything an agent reads - skills, AGENTS.md, project instructions, prompts inside products. Use when creating or editing those.
---

# Writing for agents

- **Pointers decide reach.** A skill description or an AGENTS.md line is a pointer: front-load the trigger word, one trigger per distinct case, no identity the body already states.
- **Steps end on a completion criterion** the agent can check ("exactly 5 verified candidates", not "enough candidates").
- **Information hierarchy**: steps first, reference next, rarely needed reference in a separate file behind a pointer. Inline what every run needs; disclose what only some runs reach.
- **Leading words**: reuse one strong word (tracer bullet, one-way door, frontier) instead of a sentence restated in many places.
- **State the target, not the ban.** "Write regular hyphens" beats "never use em dashes" in instructions (the CI check still enforces the ban).
- **Single source of truth**: one meaning in one place. Do not restate what the environment already shows (config, folder layout); write down only what cannot be looked up: conventions, reasons, gotchas.
- **Prune**: delete no-ops (instructions the model already follows), merge duplicates, remove stale lines. Sharpening one word often beats adding a rule.
- Always-loaded text (AGENTS.md, project instructions) is mostly pointers. Detail lives in skills and docs.
