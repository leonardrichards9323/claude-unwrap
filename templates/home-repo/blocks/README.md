# Block catalog

A **block** is a deep module: a small interface with a lot of behaviour behind it. Products are compositions of blocks plus tenant config. Read this before designing anything (`block-design`).

## Rules
1. **Check the catalog first.** New work extends an existing block or adds an adapter. A new block needs a second product that wants it.
2. **Small interface.** A block exposes 1 to 4 operations. If a caller has to know a block's internals, the block is the wrong shape.
3. **Config, not code, per tenant.** Branding, rules, glossary additions, schedules and channels are tenant config. A new client should be a config file.
4. **Adapters at seams.** Anything that varies by vendor is an adapter. One adapter is a hypothetical seam; two make it real.
5. **The interface is the test surface.** Each block lists how to verify it from the outside. Tests and evals hit the interface, never internals.
6. **Every one-way door passes through `guardrails`.** No block sends, publishes, deletes or spends on its own.
7. **Deletion test.** If deleting a block would just move its logic into its callers, it was a pass-through: merge it.

## Catalog

| Block | Interface | Used by | Status |
|---|---|---|---|
| guardrails | `check(action) -> pass or fail with reasons`, `approve(action)` | everything that acts | idea |
| <first block from the first project> | | | |

## Block file template

```
# <block>
Purpose: one sentence.
Interface: operations, inputs, outputs, error modes, cost notes, approval needs.
Behind the seam: what it does that callers never see.
Adapters: built / planned.
Tenant config: what varies per client.
Verify: how to test from outside (fixtures, evals, checks).
Status: idea / designing / built (dated).
```
