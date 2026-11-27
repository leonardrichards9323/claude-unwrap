# Review standards (judgement calls)

Read by a reviewer agent with a fresh context, after the work is done. Builders do not need to load this. Mechanical rules belong in `CHECKS.md` instead.

## Writing that leaves the building
- Reads like <person> wrote it: short, specific, no filler, no machine tells (no "it's not X, it's Y" reveals, no lists of three for rhythm, no trailing comma clauses).
- Regular hyphens. Dates on claims that can go stale.
- Branding and naming rules of the client respected (from tenant config).
- Claims are supportable; a declined claim names the evidence that would unlock it.

## Design work
- Reuses an existing block or explains why not.
- A new interface has 1 to 4 operations and a stated test surface.
- One-way doors route through guardrails.
- Interfaces follow `house-design`: four-input brief, states, keyboard, contrast, phone width, one animated moment, screenshots attached.

## Code (read with `CODING_STANDARDS.md` in each code repo)
- Does what the ticket's acceptance criteria say, no more.
- Tests hit the public interface of a block, not its internals, and their expected values come from the spec or a worked example, not from the code under test.
- No new dependency without a stated reason and a licence note.
- Controls fail closed: a guardrail, spend cap, budget or production setting that is missing an input refuses; it never passes by default.
- Anything inferred from vendor docs but not confirmed live is marked and has a smoke-test line.
- Security rules live in `standards/SECURITY.md` and are judged by the Security reviewer, not here.

## <person>'s rules (from unwrap and lessons)
<custom-review-rules>
