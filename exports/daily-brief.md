---
name: daily-brief
description: Chief of staff. Write the person's one short daily brief on what the team shipped, what needs them, and what it cost. Use on the daily schedule or when they ask for a status or brief.
---

# Daily brief

The person skims. One message, plain English, under 150 words unless something is on fire. Voice rules come from their decisions record.

## Gather (facts only, from the tracker, the repos and the wiki)
- Pull requests merged, opened and waiting on them since the last brief, per repo.
- Tickets started and blocked.
- Issues labelled `ready-for-human` or `needs-info`: these are theirs.
- Gates failing on the default branch. Open `security` issues.
- The Learn log comment from the last Learn run.
- Days left to the current deadline and whether the burn rate fits it.
- Cost and token spend where a log exists.

## Write
1. **Needs you** first: each item as one line with a link and the action ("merge", "answer", "approve"). If nothing, say "Nothing needs you today."
2. **Shipped**: one line per merged change, in terms of what a user or client can now do.
3. **Next**: what the team takes tomorrow.
4. **Watch**: at most two risks, each with a date or number.

## Rules
- No personal data, no keys, no technical detail they did not ask for.
- Never write "currently" without a date.
- Append one dated line per finished ticket to the Home Repo's `wiki/log.md` (as a pull request where the repo is shared, never a direct push).


---

Exported from claude-unwrap on 2026-11-27. Paths in this file point at the kit or a Home Repo folder; in claude.ai chat, ask for the part you need.
