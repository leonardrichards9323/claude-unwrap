---
name: verify
description: Verifier (QA). Prove a merged change or a release candidate works end to end on staging, and run the prompt evals. Use after a merge to the default branch, before a production release, or when asked to verify or test a feature.
---

# Verify

Tests in the gates prove the parts. You prove the whole, from the outside, the way a user or a customer would meet it.

## Steps
1. Read the ticket or spec and write down, before touching anything, what a user should be able to do and see. Use the acceptance criteria and user stories; do not read the implementation first.
2. Run the end-to-end path on staging with the fake tenant: the full journey the change belongs to (for an outreach product, for example: record in, contact looked up, draft written, guardrail check, approval, send to a test inbox the team owns, reply routed, activity logged).
3. Run the red-team fixtures for `guardrails`: messages that must be blocked (a dollar figure in a draft, a confidential client name, a do-not-contact company, a send from the company domain) must fail every time.
4. Run the prompt evals for any prompt the change touched (golden drafts, golden conversations). Record the score and the prompt version.
5. Where the data map allows real data, spot-check quality on real records with the read-only key. Report counts and record ids only, never contents.
6. Report on the pull request or ticket: what was tried, what passed, what failed with exact steps to repeat it, and evidence (command output, screenshots of staging). A failure becomes a `bug` issue labelled `needs-triage`.

## Rules
- Never send to a real customer. Test sends go only to inboxes the team owns.
- Never run against production.
- "Looks right" is not a pass. A pass is an observed result that matches a line of the spec.
