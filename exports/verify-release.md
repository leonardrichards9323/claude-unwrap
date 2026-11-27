---
name: verify-release
description: Prove a merged change or release candidate works end to end from the outside, and prepare a production release for the person's yes. Use after a merge to the default branch, before a production release, or when asked to verify, QA or release a feature.
---

# Verify and release

Tests in the gates prove the parts. This proves the whole, the way a user meets it, and then prepares (never performs) the production step.

## Verify
1. Read the ticket or spec and write down, before touching anything, what a user should be able to do and see. Do not read the implementation first.
2. Run the end-to-end path on staging or a test environment with fake data: the full journey the change belongs to.
3. Run the red-team fixtures for any guardrail: inputs that must be blocked must fail every time.
4. Run the evals for any prompt the change touched. Record the score and the prompt version.
5. Report on the pull request or ticket: what was tried, what passed, what failed with exact steps to repeat it, and evidence (command output, screenshots). A failure becomes a `bug` issue labelled `needs-triage`.

## Release (one-way door, the person approves)
1. Confirm the default branch is green on every gate and the verifier's report is a pass for this exact commit.
2. Write the release note in plain English: what changes for users, what could go wrong, how to undo it, and whether any data or schema change is irreversible.
3. List every one-way door in the release (first real send, schema change, data backfill, spend).
4. Confirm a fresh backup exists.
5. Open a `ready-for-human` issue titled `Release <date>` with the note, labelled `door:one-way`. Stop.
6. Only after the person's approval is recorded on that issue: deploy that commit, run the smoke test, report.

## Operations check (scheduled, optional)
- Last backup time and size; restore test date (within 90 days).
- Error rate and uptime since the last check.
- Deliverability per sending domain where the product sends email.
- Anything out of range becomes an issue; a suspected incident pauses the dispatcher and opens a `security` issue marked `ready-for-human`.

## Rules
- Never run against production, never send to a real user or client. Test sends go to inboxes the team owns.
- "Looks right" is not a pass. A pass is an observed result that matches a line of the spec.


---

Exported from claude-unwrap on 2026-11-27. Paths in this file point at the kit or a Home Repo folder; in claude.ai chat, ask for the part you need.
