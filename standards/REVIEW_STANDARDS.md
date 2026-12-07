# Review standards (judgement calls)

Read by a reviewer agent with a fresh context, after the work is done. Implementers do not need to load this. Mechanical rules belong in `CHECKS.md` instead.

## Client-facing writing
- Reads like the owner wrote it: short, specific, no filler.
- Branding rule respected for the client.

## Design work
- Reuses an existing block or explains why not.
- New interface has 1-4 operations and a stated test surface.
- One-way doors route through guardrails.
- Anything a browser renders carries an Impeccable audit report (`docs/audits/design/`, `result: pass`, no open P0 or P1) for the commit under review. A pull request without it is a must-fix, whatever the screenshots look like. Spot-check one finding against the page.

## Release gates (read with `standards/GATES.md`)
- A production release, a client deliverable or a public page has all three gates green for its exact commit: design (where it renders), security (Semgrep, plus the ZAP baseline on staging before a deploy), slop (prose and code checks, then a read). `scripts/release-gates.sh check` says which is red.
- A `result: pass` report is believed only with the tool's output behind it. Ask for it when the score or the finding count looks too clean.
- A slop pass means "no obvious tells". Still read client-facing text for generic or padded writing and send it back when it does not sound like the owner.

## UI and UX (the design gate)
- Judged by the Design reviewer against the `ui-design` and `ux-design` skills (team kit), screenshots first. Severity P0-P3; P0 and P1 block (the owner, 2026-11-28).
- Complements the Impeccable audit report above: both must be clean. The Design reviewer carries any open P0 or P1 from that report into its findings.
- Every UI change shows the standing viewport check (3440, 1440, 390, 844 px and a resize, light and dark).

## Code (read with `CODING_STANDARDS.md` in each code repo)
- Does what the ticket's acceptance criteria say, no more.
- Tests hit the public interface of a block, not its internals, and their expected values come from the spec or a worked example, not from the code under test.
- A test must be able to fail: it fails when the behaviour breaks and keeps passing when only the internals change. An assertion on data the test built itself, or an expected value computed by the code under test, is a must-fix.
- A bug fix sits at the first place the code went wrong. A guard, retry, default or swallowed error around the symptom is accepted only when the state it handles is legitimate.
- A claim that something works is `measured` (run, output shown), `inferred` or `guess`. Only measured claims count as evidence; an unmarked claim is read as a guess.
- The shape comes before the logic: a new branch on an if-chain, a second flag that must agree with the first, or the same shape assumption in several files is a note, with the structure that would remove it (the `principles` skill, 1 to 3), or a must-fix when it breaks an acceptance check or makes the next change unsafe.
- Outside data is checked and converted once, where it enters. A step that changes state gives the same result when run twice.
- A number offered as evidence (speed, cost, eval score) comes with its run count, its spread and what limits it.
- No new dependency without a stated reason.
- Security rules live in `standards/SECURITY.md` and are judged by the Security reviewer, not here.
