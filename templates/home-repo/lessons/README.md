# Lessons

The ledger of what the team learned. The Learner writes one file per lesson after each Learn run (skill `learn`), and checks once a week whether each one worked.

- One file per lesson: `lessons/<YYYY-MM-DD>-<slug>.md`, from `TEMPLATE.md`.
- Each lesson is exactly one kind: `check` (a rule file in `standards/rules.d/`, or a script), `hook` (blocks an agent action before it happens), `rule` (a line in a skill, role file or standard) or `ticket` (the cause is in the product or the plan).
- It needs evidence from at least 2 separate pull requests or tickets, or 1 correction from <person>.
- Status moves `proposed` to `applied`, then `worked` or `no-effect`. A rule marked `no-effect` twice is proposed for removal and becomes `removed`. Files are never deleted, so the history stays.
- `match` holds the search terms used to count matching findings before and after a lesson landed.

What needs <person>: `rule` and `hook` lessons, check scripts and the lesson files, at most one pull request a day. Only a new declarative rule file (`standards/rules.d/`) merges on its own, after CI proves it passes on the code; agent-written code never does. Tickets join the normal queue. To judge a lesson in a minute, read "What kept happening" and the evidence list.

The first lesson is written at the end of the unwrap session, from the first real run.
