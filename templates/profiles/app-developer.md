# Profile: app developer

Adds to `generic.md`. Proposed in the Map, confirmed or changed by the person.

## Roles on day one
The full graph: Planner, Builder, Tester, Code reviewer, Security reviewer, Merger, Learner, Chief of staff. Researcher for vendor APIs.

## Code repo wiring
- `sync-kit.sh` into each live repo; `stations.md` filled with the real test command, lint command, acceptance folder and protected paths for the stack (JavaScript and Python defaults are in the merge station's protected list).
- Gates: tests, lint, secret scan, dependency audit, static security analysis, data check, text check. The kit's `gates.yml` is a Python-flavoured starting point; the interview swaps in the stack's commands (for Node: the test runner, eslint, `npm audit`, a secret scanner).
- Issue tracker: GitHub Issues through `gh api` unless the person uses another (the interview asks; `docs/agents/issue-tracker.md` records it).
- Labels from `team/kit/labels.tsv` through `sync-labels.sh`.

## Packs to propose
- Matt Pocock's engineering set in full (implement, implement-spec, tdd, diagnosing-bugs, code-review, pr, codebase-design, domain-modeling, triage, wayfinder, prototype).
- Superpowers (tdd, systematic-debugging, using-git-worktrees, finishing-a-development-branch).
- Anthropic's mcp-builder and claude-api if they build agents or integrations.
- Context engineering skills (`muratcankoylan/Agent-Skills-for-Context-Engineering`) if they build agent systems.
- Framework docs through an MCP docs server (context7 or equivalent) so library answers come from current docs.
- Discover adds stack-specific skills (framework, testing, deployment) found for their goals.

## Standards to confirm
- `CODING_STANDARDS.md` stack rules: language version, async style, test layout, dependency policy.
- `standards/SECURITY.md` sections 2 to 4 matter if the apps hold user data; the data map and threat model templates in `team/kit/docs/templates/`.
- Controls fail closed; `VERIFY` marks on vendor shapes not seen live.

## Dashboards
agent-graph and savvy-progress during graph runs; the ship check output on each pull request; CI on every push; the daily brief with merged, waiting and red.

## Access
Git host login with repo access, folder access per repo, the browser extension for staging checks and app store or hosting consoles, keys in the cloud environment's secret store for staging only.

## First real task
A small two-way-door ticket in a live repo (a test gap, a lint fix, a small feature) through Build and Test in parallel, Merge station, both reviews, their merge, then the first lesson from the review findings.
