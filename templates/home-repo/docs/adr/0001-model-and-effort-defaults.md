# 0001: Model and effort defaults

Date: <date>
Status: accepted (<person>, <date>)

## Decision
- Mechanical work (copy, rename, table fill, bulk reads, summaries): the cheapest model offered, low effort.
- Routine runs (scans, reports, triage, tests, ordinary tickets, scheduled jobs): Sonnet, medium effort.
- Design, architecture, grilling, specs, code review, security review: Opus, medium effort.
- High effort only for verification passes, open-web research and hard debugging.
- Stay inside the plan. No paid extra usage. The plan's usage limit is the brake.

## Context
More effort mostly spends tokens and pushes a session into the dumb zone sooner. One session per project loses quality as its context fills, so work is split into tickets that fit one fresh session (about 150k tokens). The source setup burned a week of credits in four days on Opus-everywhere before adopting these defaults.

## Changed by <person> during unwrap
<effort-changes>
