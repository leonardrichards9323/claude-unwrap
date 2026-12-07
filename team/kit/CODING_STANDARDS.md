# Coding standards

Read by the Reviewer, not the Implementer. Mechanical rules belong in a gate, not here. Security rules are in `standards/SECURITY.md`.

- Code against a block's interface, never a vendor's API shape. Vendors sit behind adapters.
- An adapter is reached through its registry, never imported from agent or product code.
- Tests hit the public interface. They need no network and no database.
- Anything inferred from vendor docs but not confirmed live is marked `# VERIFY` and has a matching smoke-test step.
- Async HTTP with `httpx`. Python 3.10+ compatible.
- Names come from `GLOSSARY.md`. A new domain word is a glossary change first.
- Check data where it enters the system (a request, a file, a vendor reply, an email) and turn it into a typed value there. Inside, trust the type: no repeated checks.
- An operation that changes state gives the same end state when it runs twice or restarts halfway.
- No speculative abstraction: one adapter is a hypothetical seam, two make it real.
- User-facing text uses regular hyphens, never em dashes.
- A UI change ships with the output of the repo's `design-capture-command` in the pull request body (the standing viewport check: phone, phone held sideways, laptop, ultrawide and a resize). The Reviewer refuses a UI pull request without it.
- Code that turns free text people write (an email reply, a chat message) into an action fails closed: a word it does not understand beside a decision, a question, or a refusal means ask, never act. Its tests list the real phrasings and, for each, a near-miss that must come back unclear. The Reviewer tries to construct a reply that causes a wrong action. Every word on its ignore lists has a test showing it cannot create or widen a decision, and a word that names no rule ("all", "the rest", "the first", a bare yes) resolves only against the waiting rules shown in the one message being answered; if that message cannot be identified, it asks.
