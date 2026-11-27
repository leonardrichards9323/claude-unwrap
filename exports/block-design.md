---
name: block-design
description: Design anything as plug-in building blocks - deep modules with a small interface, plugged together at seams through adapters, with variation pushed into config. Use before designing or changing any system, app, agent, automation, workflow or project structure, and whenever a new product or client deployment is proposed.
---

# Block design

A **block** is a deep module: a small interface (1 to 4 operations) with a lot of behaviour behind it. Blocks plug together at **seams** through **adapters**. A **product** is blocks plus **tenant config** (per client or per deployment). Think in this shape for code, automations, agent setups and even folder structure.

## Steps
1. **Load the catalog.** Read `blocks/README.md` in the Home Repo, plus `GLOSSARY.md` and the decision records in the area. Done when you can name every existing block the request touches.
2. **Map the request onto blocks.** For each capability pick one: an existing block as is, an existing block plus config, an existing block plus a new adapter, or a new block. Done when every capability has exactly one pick.
3. **Earn every new block.** A new block needs a second product or project that will use it within the plan. Otherwise build it inside the product and note it as a candidate block. Deletion test: if deleting it would only move logic to its callers, it is a pass-through, so merge it.
4. **Draw the interface first.** For each new or changed block write 1 to 4 operations: inputs, outputs, error modes, cost, and which outputs are one-way doors (send, publish, delete, spend, contact). Can you cut an operation, simplify a parameter, hide more behind the seam? Done when a caller could use the block knowing only this.
5. **Push variation into config and adapters.** Branding, rules, schedules, channels and glossary additions are config. Vendors (mail providers, trackers, design tools, model providers) are adapters. One adapter is a hypothetical seam; two make it real, so do not build an adapter layer for a single vendor nobody plans to swap.
6. **State the test surface.** Say how each block is verified from outside: fixtures, golden examples, deterministic checks, evals. Knowledge work is not self-verifying, so name the check.
7. **Route one-way doors through guardrails.** No block sends, publishes, deletes or spends on its own.
8. **Design it twice when it matters.** For a block other products will depend on, sketch two or three radically different interfaces (separate subagents with fresh context if available), then pick on depth, locality and seam placement.
9. **Write it back.** Update the block file, `blocks/README.md` and the product file; add glossary terms; offer a decision record only if the decision is hard to reverse, surprising, and a real trade-off.

## Present the design as
- A table: capability, block, new or existing, adapter, config.
- Each new interface in a short code block.
- Build order with the reason (paid or live product first, shared blocks before the products that fan out from them).
- Open questions for the grill.

## Vocabulary
Use exactly: **block**, **interface**, **seam**, **adapter**, **tenant**, **product**, **depth** (behaviour per unit of interface), **locality** (change and bugs stay in one place), **leverage** (one block pays back across products), **one-way door**, **blast radius**. Say block, not component, service or tool.


---

Exported from claude-unwrap on 2026-11-27. Paths in this file point at the kit or a Home Repo folder; in claude.ai chat, ask for the part you need.
