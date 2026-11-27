# Coding standards

Read by the reviewers, not the Builder. Mechanical rules belong in a gate, not here. Security rules are in `standards/SECURITY.md`.

- Code against a block's interface, never a vendor's API shape. Vendors sit behind adapters.
- Tests hit the public interface. They need no network and no database.
- Anything inferred from vendor docs but not confirmed live is marked `VERIFY` and has a matching smoke-test step.
- Controls fail closed. A guardrail, spend cap, budget or production setting that is missing an input refuses; it never passes by default. Spend caps default to 0 until <person> sets them. Every paid call goes through one budgeted entry point.
- Names come from `GLOSSARY.md`. A new domain word is a glossary change first.
- No speculative abstraction: one adapter is a hypothetical seam, two make it real.
- User-facing text uses regular hyphens, never em dashes.

## <person>'s stack rules (filled during unwrap)
<stack-rules>
