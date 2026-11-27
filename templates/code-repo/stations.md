# Stations (filled example: Node project)

The work graph is the same everywhere (`docs/agents/TEAM.md`); this file says what each station means in this repo. Role files point here for commands and folders.

| Station | Meaning in this repo |
|---|---|
| Plan | Spec issue labelled `spec`, tickets labelled `ready-for-agent` with `door:two-way` or `door:one-way`. <person> approves spec and ticket list. |
| Build | Branch `ticket/<number>-<slug>`. Before pushing: `bash scripts/check-repo.sh`, `npm run lint`, `npm test`. |
| Test | Acceptance tests in `tests/acceptance/`, run with `npm run test:acceptance`. Fake data and invented fixtures only. Branch `acceptance/<number>-<slug>`. |
| Merge | In a scratch checkout, merge both branches, then run the gates and tests. Red failures go back to the Builder. |
| Review | `standards/REVIEW_STANDARDS.md` (Code), `CODING_STANDARDS.md`, `standards/SECURITY.md`. Findings are `must-fix` or `note` (code), `blocker`, `should-fix` or `note` (security). |
| Ship | `auto-merge-tickets: off`: the Merger checks each `ticket/` pull request with `scripts/ticket-ship-check.sh`, posts the result and hands it to <person>, who merges. `door:one-way` waits for <person> whatever the switch says. Rules-only `learn/` pull requests may merge automatically. Merged work deploys to staging by <deploy command>. |
| Learn | Signals: review comments and gate failures, fix rounds per ticket, <person>'s corrections queue, <real-world results wired in>. |

Fix rounds: at most 3, then `ready-for-human`. This is not configurable.

## Machine-readable lines (required)

```
test-command: npm test
gate-command: bash scripts/check-repo.sh
gate-command: npm run lint
acceptance-folder: tests/acceptance
protected-paths: tests/helpers/
passed-count-pattern: Tests:\s+([0-9]+) passed
acceptance-test-pattern: ^\s*(test|it)\(
auto-merge-tickets: off
```

`auto-merge-tickets` is off by default and stays off until <person> turns it on (ADR 0003). `protected-paths` adds to the default set in `docs/agents/graph.md` (test, lint and gate configuration, dependency and lock files, `.github/`, `scripts/`, `standards/`, anything agents read). Leave the two pattern lines out if the test runner prints no passed count.
