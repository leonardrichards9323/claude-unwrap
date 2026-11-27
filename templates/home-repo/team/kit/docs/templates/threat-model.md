# Threat model: <spec title>

Written by the Architect with the spec, checked by the Security reviewer. Keep it to one page.

## What is being built
One paragraph, in glossary terms.

## Data touched
| Data | Personal? | Where it flows | Where it rests |
|---|---|---|---|

## Trust boundaries
Where input crosses from outside to inside (webhooks, user replies, vendor APIs, uploads, the browser).

## What could go wrong
| # | Threat | Likelihood | Impact | Mitigation | Verified by |
|---|---|---|---|---|---|

Walk at least these: a leaked key; one tenant reading another's data; a hostile reply or resume steering a model; a wrong send to a user or client; a duplicate send or write; personal data in logs; a vendor outage; a compromised dependency.

## One-way doors in this spec
Each send, publish, delete, spend or production data change, and who approves it.

## Open questions for the owner
