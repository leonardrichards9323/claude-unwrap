# Stations (template)

Copy to `stations.md` in the repo root and fill in each line. The work graph is the same everywhere (`team/TEAM.md`); this file says what each station means in this repo. Role files point here for commands and folders.

| Station | What it means in this repo |
|---|---|
| Plan | Where specs and tickets live, who approves, ticket fields required, and the daily ticket count the owner chose at setup |
| Build | Branch name, gate commands the Builder runs before pushing |
| Test | Test command, folder for the Tester's acceptance tests, fixtures allowed |
| Merge | The command that combines the Builder's and Tester's branches and runs tests and gates. Exit 0 green, 1 red, 2 setup error, 3 needs-human (protected path, merge commit, or Git state changed by the tests) |
| Review | Standards files the reviewers read, how a must-fix is marked |
| Ship | Whether ticket pull requests may merge without the owner at all (`auto-merge-tickets`, off unless they turn it on), which doors always wait for them, how staging deploys |
| Learn | Signals available and how the signals script reads them |

Fix rounds: at most 3, then `ready-for-human`. This is not configurable.

## Filled example: Python code repo

| Station | Meaning |
|---|---|
| Plan | Spec issue labelled `spec`, tickets labelled `ready-for-agent` with `door:two-way` or `door:one-way`. The owner approves spec and ticket list. |
| Build | Branch `ticket/<number>-<slug>`. Before pushing: `scripts/check-repo.sh`, `ruff check .`, `pytest -q`. |
| Test | Acceptance tests in `tests/acceptance/`, run with `pytest tests/acceptance -q`. Fake data only (a fake adapter and invented fixtures). Branch `acceptance/<number>-<slug>`. |
| Merge | In a scratch checkout, merge both branches, then run `scripts/check-repo.sh && pytest -q`. Red failures go back to the Builder. |
| Review | `standards/REVIEW_STANDARDS.md` (Code), `CODING_STANDARDS.md`, `standards/SECURITY.md`. Findings are `must-fix` or `note` (code), `blocker`, `should-fix` or `note` (security). |
| Ship | `auto-merge-tickets: off`: the Merger checks each `ticket/` pull request with `scripts/ticket-ship-check.sh`, posts the result and hands it to the owner, who merges. `door:one-way` waits for the owner whatever the switch says. Rules-only `learn/` pull requests may merge automatically. Merged work deploys to staging. |
| Learn | Signals: GitHub review comments and gate failures, fix rounds per ticket, the owner's corrections queue, cost log. |

## Machine-readable lines (required)

`scripts/merge-station.sh` reads these lines from the default branch, and `scripts/ticket-ship-check.sh` reads the `protected-paths` and `auto-merge-tickets` lines again at Ship, from the default branch commit it is given. Keep them at the start of a line, outside any table. One `test-command`, one `acceptance-folder`, one `gate-command` line per gate, any number of `protected-paths` lines (optional), the two pattern lines (optional, both or neither), one `red-proof-command` line (optional), one `verifier-login` line (optional), and one `auto-merge-tickets` line.

```
test-command: pytest -q
gate-command: scripts/check-repo.sh
acceptance-folder: tests/acceptance
protected-paths: tests/helpers/
passed-count-pattern: ^([0-9]+) passed
acceptance-test-pattern: ^def test_
red-proof-command: pytest -q tests/acceptance
verifier-login: <the repo's verifier GitHub account>
auto-merge-tickets: off
daily-ticket-count: <ask at setup: a number, or none>
design-paths: (^|/)web/|\.(css|tsx)$
design-capture-command: bash web/scripts/design-capture.sh
```

`red-proof-command` is optional: the command that runs only the acceptance tests. With it, the merge station runs it once more without the ticket's code and requires it to fail, so tests that would pass anyway are caught (`docs/agents/graph.md`, "Red proof"). Leave it out for a repo with no acceptance tests yet.

`verifier-login` is optional: the one GitHub account whose `## Verdict` comments count (`docs/agents/graph.md`, "Verdict comment format"). It is a separate Read-role account (it can read and comment, nothing else) that only the verify environment holds a token for; the owner creates it. Without the line no verdict counts in this repo. Read only from the default branch, never from a pull request.

`daily-ticket-count` is required for a new repo: how many tickets may start in this repo in one day, a whole number or `none`. The owner chooses it in the setup grill; agents never set or change it. Until they do, the placeholder counts as missing, which means no count and a reminder in every `run-next-ticket` report. How to help them choose by Claude plan: `docs/agents/daily-ticket-count.md`.

`design-paths` and `design-capture-command` are optional and drive the design gate: which changed files bring in the Design reviewer, and the command that leaves screenshots of the pull request head in `$DESIGN_OUT` (`docs/agents/graph.md`, "The design gate").

`auto-merge-tickets` is `off` or `on`. **It is off by default: a missing line, any other value, or two such lines all mean off.** It is read only from the default branch's copy of this file, never from a pull request (a pull request that changes `stations.md` is refused anyway). While it is off, the Merger never merges a `ticket/` pull request: it runs `scripts/ticket-ship-check.sh`, posts the result, labels the ticket `ready-for-human`, and the owner merges. Why off: four adversarial rounds (2026-11-26) showed that merging a ticket without a human cannot be made mechanically sound while the ticket's code runs in the same session and under the same account as its review. The Merge station runs that code, and a process it leaves behind was shown to replace the diff the reviewers read and the standards they read it against; every agent posts review comments from one shared GitHub account. So until that changes, ticket review rests on the reviewers and on steps a model follows from a prompt, and a human merges. Do not set it to `on` yourself: turning it on is the owner's decision. Since 2026-12-07 it is the switch for the merge rule of ADR 0019 (agents merge `door:two-way` tickets on an independent verdict), and the conditions listed in `docs/agents/TEAM.md`, "What stays with the owner", come first. They grew out of these two: a Merge station that runs in a separate sandbox or session from the review-input step, the reviewers and the hand-off, with no write access outside its own worktree; and a separate GitHub account for review comments, so a review cannot be written by the agent whose code it reviews (`docs/agents/TEAM.md`, "What stays with the owner"). Rules-only `learn/` pull requests are not affected by this line.

`protected-paths` lists, space-separated, what a ticket branch may not change without the owner. It adds to a default set that always applies (full list and the reasons: `docs/agents/graph.md`): test, lint and gate configuration for Python and JavaScript (any `conftest.py`, `pytest.ini`, `tox.ini`, `setup.cfg`, `pyproject.toml`, `ruff.toml`, `.flake8`, `mypy.ini`, `.coveragerc`, `.pylintrc`, `.bandit`, `.gitleaks.toml`, `Makefile`, `GNUmakefile`, `package.json`, `jest.config.*`, `vitest.config.*`, `vite.config.*`, `eslint.config.*`, `.eslintrc*`, `tsconfig.json`, `tsconfig.*.json`, `.prettierrc*` and more, the folders `.github/`, `scripts/` and `standards/`, and `stations.md`), dependency and lock files (`requirements*.txt`, `package-lock.json`, `yarn.lock`, `pnpm-lock.yaml`, `poetry.lock`, `uv.lock`, `.npmrc`), Git behaviour (`.gitattributes`, `.gitmodules`), editor, container and host configuration (`.envrc`, `.devcontainer/`, `.vscode/`, `Dockerfile*`, `.dockerignore`, `docker-compose*.yml`, `compose.yaml`, `render.yaml`), test setup and task runners (`vitest.setup.*`, `setupTests.*`, `.mocharc*`, `karma.conf.*`, `.nycrc*`, `Justfile`, `Taskfile.yml`), and what agents read (any `AGENTS.md`, `CLAUDE.md`, `CLAUDE.local.md`, `CODING_STANDARDS.md`, `GLOSSARY.md`, `.mcp.json`, a `.claude/` folder at any depth, and the folders `routines/`, `docs/agents/`, `skills/`, `team/`, `lessons/`, `corrections/`). An entry ending in `/` is a folder from the repo root; with `**/` in front it is that folder at any depth. An entry with no `/` is a file name anywhere and may hold `*` (for example `*.cfg`); `**/` in front of a file name means the same. `**/` in front of a path with a folder in it is refused. Any other entry is one exact path. Case does not matter. Add shared test helpers here (for example `tests/helpers/` or `tests/fixtures/`), gate scripts and test helpers outside the root `scripts/` folder (for example `web/scripts/`, `web/src/test/`, `evals/`: `scripts/` covers the repo root only), and any test or build configuration of this repo that the default set does not name. Dependency files are protected whole, so a ticket that adds a dependency also stops: it says so, and the owner approves it. A ticket branch touching a protected path gets `RESULT: needs-human` (exit 3) and goes to `ready-for-human`.

The two pattern lines make the merge station count. `acceptance-test-pattern` is an extended regular expression that matches one line per acceptance test in the files of the acceptance folder (for pytest, `^def test_`; a parametrised test counts once, which is fine: the count is a floor). `passed-count-pattern` is one with a single group that captures the number of passed tests from the test command's output (for pytest, `^([0-9]+) passed` with `-q`, or `([0-9]+) passed` for the long summary line). With both set, a test command that exits 0 but reports fewer passed tests than there are acceptance tests is red. Leave both out for a test runner whose output has no such line; the station then trusts the exit code alone.

The limit, stated plainly: the tests import the ticket's own code, in the same process. Code that prints a false summary line and exits 0 can pass both the exit code and the count, and no setting in this file prevents that. The reviewers read the diff for it, CI runs the tests again, and a ticket branch cannot change the test configuration or the gate scripts.

The merge station runs the ticket's code. Run it only in a cloud session whose GitHub token cannot merge or push to the default branch. That is a precondition the owner sets up and the pilot tests (`docs/agents/TEAM.md`, "What stays with the owner"), not something this repo can check. The station kills what the tests leave running in their process group and compares this checkout, its own script and the remote-tracking refs before and after; that narrows what the ticket's code can leave behind, it does not close it (`docs/agents/graph.md`, "What the tests may leave behind").
