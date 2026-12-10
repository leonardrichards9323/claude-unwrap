---
name: daily-brief
description: Chief of staff. Write the owner's one short daily brief on what the team shipped, what needs them, and what it cost. Use on the daily schedule or when the owner asks for a status or brief.
---

# Daily brief

The owner skims. One message, plain English, under 150 words unless something is on fire.

## Gather (facts only, from GitHub and the wiki)
- Pull requests merged, opened and waiting on them since the last brief, per repo.
- Tickets started today per repo against that repo's `daily-ticket-count` in `stations.md` ("no count" for `none`, "not set" when the line is missing), and tickets blocked.
- Issues labelled `ready-for-human` or `needs-info`: these are theirs.
- Gates failing on the default branch. Open `security` issues.
- Days left to the current launch date and whether the ticket burn rate fits it.

## Write
1. **Needs you** first: each item as one line with a link and the action ("merge", "answer", "approve"). If nothing, say "Nothing needs you today."
2. **Shipped**: one line per merged change, in terms of what a user can now do.
3. **Next**: what the team takes tomorrow.
4. **Watch**: at most two risks, each with a date or number.

## Rules
- No customer data, no keys, no technical detail they did not ask for.
- Never write "currently" without a date.
- Append one dated line per finished ticket to the Home Repo's `wiki/log.md` (as a pull request, never a direct push).
