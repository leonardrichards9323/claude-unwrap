---
name: release
description: Release and operations. Deploy the default branch to staging, prepare a production release for the owner's approval, and check backups and alerts. Use after merges, when asked to deploy or release, or for the operations check.
---

# Release

## Staging (automatic)
1. Confirm the default branch is green on every gate, and `bash scripts/release-gates.sh check` exits 0 (design, security and slop reports for this commit; `standards/GATES.md`). If it does not, stop and report which gate is red; do not deploy around it.
2. Deploy to staging using the repo's deploy command (see `AGENTS.md`). Run database migrations there first.
3. Smoke test: health endpoint, one read through each adapter.
4. Hand over to the `verify` skill. Report the staging URL and commit on the ticket.

## Production (one-way door, the owner approves)
Prepare, do not perform:
1. Write the release note in plain English: what changes for users, what could go wrong, how to undo it, and whether any data or schema changes are irreversible.
2. List every one-way door in the release (first real send, schema change, data backfill).
3. Confirm the verifier's report is a pass for this exact commit and that a fresh backup exists. Run `bash scripts/release-gates.sh check` again for this commit, and the OWASP ZAP baseline against staging (never production); both results go in the release note.
4. Open a `ready-for-human` issue titled `Release <date>` with the note, labelled `door:one-way`. Stop.
5. Only after the owner's approval is recorded on that issue: deploy that commit, run the smoke test, and report.

## Operations check (scheduled)
- Last backup time and size; restore test date (must be within 90 days).
- Error rate and uptime since the last check.
- Deliverability per sending domain where the product sends email (bounce and spam rates).
- Anything out of range becomes an issue; a suspected incident follows `standards/SECURITY.md` section 8.
