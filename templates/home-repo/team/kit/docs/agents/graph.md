# The work graph

One graph run takes one ticket from claim to a reviewed pull request. It runs in one orchestrating session that only passes work along; every role works in a subagent with a fresh context. Decision: ADR 0011. Brakes and standing rules: `docs/agents/TEAM.md` (sections Brakes and Standing rules).

## The graph in words

1. **Claim.** Take the given ticket, or the oldest unblocked `ready-for-agent` one. Set `in-progress` and assign it before any other write.
2. **Build and Test, in parallel.** The Builder (the Builder) builds on `ticket/<number>-<slug>` and opens a pull request. The Tester writes acceptance tests from the ticket alone on `acceptance/<number>-<slug>` and returns the full commit id of its pushed branch head. Each works in its own Git worktree, so neither finds the other's files in its folder. What that does and does not give: the two share one session and one GitHub token, so the rule "the Tester never reads the Builder's branch, the Builder never reads or pushes the Tester's" is still an instruction in their prompts; the worktrees remove the accident, and the commit id (next step) catches a push by anyone but the Tester.
3. **Merge station.** `scripts/merge-station.sh <number> <acceptance-head-sha>` merges the acceptance branch into the ticket branch in a temporary worktree and runs the tests and gates. It stops with a setup error if the acceptance branch is not at the commit the Tester returned. Red goes back to the Builder as failures only. A test the Builder thinks is wrong goes to the Tester as a dispute, with the ticket text only; the Tester returns its branch head again. A ticket branch that changes a protected path (test, lint or gate configuration, dependency files, or anything agents read) or contains a merge commit stops with `needs-human` and goes to `ready-for-human`; it spends no fix round. So does a run whose tests changed this checkout, the station script, Git configuration or remote-tracking refs.
4. **Review, in parallel.** A helper writes the diff, the commit list and the ticket text to files. It takes all three, and the pull request's head commit id, from GitHub (`gh api`), never from the local clone: the merge station ran the ticket's code in that clone. It reads the head commit id first, takes the diff for exactly that commit, and reads the head again; if it moved, the run stops. The Code reviewer and Security reviewer, who have no Bash, read only those files and the standards, and return their findings to the graph, which posts one `## Code review` and one `## Security review` comment after every pass (format below), each carrying `head: <sha>`. Blocking findings (`must-fix`, `blocker`, `should-fix`) go back to the Builder, then the merge station, then review again: every reviewer whose reviewed commit is no longer the head runs again (after a pushed fix, both). A review is carried forward and posted again only when the head is still the commit that reviewer read.
5. **Hand off.** Clean: label `in-review`, so the Ship station (the Merger, the Merger) checks it. Automatic merging of ticket pull requests is off by default (`auto-merge-tickets` in `stations.md`), so the Merger posts the result of `ticket-ship-check.sh` and the owner merges. The graph never merges. After 3 fix rounds in total, or on any setup problem: `ready-for-human` with a plain-English summary.
6. **Run record.** One comment headed `## Graph run record` with `key: value` lines (stations, fix rounds, findings). `scripts/collect-signals.sh` parses it into `graph_runs` in the signals file, and the Learner reads that.

## Which file does what

| File | Does |
|---|---|
| `.claude/workflows/work-graph.js` | The graph as a saved workflow. The fix loop is a script loop with a hard cap of 3. |
| `routines/run-graph.md` | The same steps as plain instructions, for sessions without the Workflow tool. A cloud routine's prompt points here. |
| `.claude/agents/*.md` | One role each: `builder`, `tester`, `merger`, `code-reviewer`, `security-reviewer`. The graph calls them by name. |
| `scripts/merge-station.sh` | The Merge station. Exit 0 green, 1 red, 2 setup error, 3 needs-human (protected path, merge commit, or the tests changed Git state, this checkout or the script). Runs the ticket's code, so it must run only in a session whose token cannot merge (a precondition, see `docs/agents/TEAM.md`). |
| `scripts/ticket-ship-check.sh` | The Ship station's structural check on a `ticket/` pull request: no protected path, no merge commit, clean merge. Run as the base commit's copy on two exact commit ids. Exit 0 files clear and `auto-merge-tickets: on` in the base `stations.md`; exit 4 files clear and the switch off (the default: the owner merges); exit 1 the owner merges. |
| `scripts/is-check-only.sh` | The same for a rules-only `learn/` pull request: 1 to 3 new `standards/rules.d/` files and nothing else, on the current tip of the default branch. |
| `stations.md` | What each station means in this repo, and the lines the merge station reads (below). |
| `docs/agents/TEAM.md` | Roles, brakes, standing rules, labels for the work graph. (`docs/agents/TEAM.md` is the old flow, in force until the pilot passes.) |

## Review comment format

One format for every review comment, whether the graph posts it or a reviewer run alone posts it. `routines/merger.md` (the Ship rule) and `scripts/collect-signals.sh` read exactly this, and it is the format older pull requests already use.

```
## Code review
Code review: 1 must-fix, 1 notes
head: 1a2b3c4d5e6f7a8b9c0d1a2b3c4d5e6f7a8b9c0d
Pass 2 of the work graph.

### Must-fix
1. **app/export.py:42** Empty list raises instead of writing a header row. Fix: return early with the header.

### Optional
1. **tests/test_export.py:10** Name says csv, test checks tsv. Fix: rename the test.

Suggested standard change: none

the code reviewer
```

- The heading is exactly `## Code review` or `## Security review`. The next line is the verdict line from the role file.
- Line 3 is exactly `head: <sha>`: the full commit id of the pull request head the comment was posted for (40 hex characters). The Merger ships only if this equals the `head.sha` it is about to merge, so a commit pushed after the reviews, whatever date it carries, leaves them out of date. Only line 3 counts; the graph cuts every finding to one line, so reviewer text cannot add a second one.
- `### Must-fix` holds every blocking finding: code `must-fix`; security `blocker` and `should-fix`, each item starting with its severity in bold (`1. **blocker** ...`). `### Optional` holds every `note`. An empty section says `None.`
- Items are numbered `1.`, `2.` at the start of the line: file and line in bold, why in one sentence, then `Fix:` and the smallest fix.
- A review is run again whenever the pull request head is not the commit that reviewer read (since the fourth round, 2026-11-26; before, a fix round for one reviewer's findings left the other review standing with the new `head:` line, on a commit that reviewer had never read). Only when the head has not changed may a review be posted again, with the line `Carried forward from pass <k>: not re-run, because the head is still the commit this review read.` in place of the pass line and the same findings.
- What this format cannot prove: who wrote a comment, and what the reviewer was shown. Every agent posts with the same GitHub account, so a comment in this format is evidence, not proof; the `head:` line guards against a stale review, not against an agent that writes the comment itself. And the reviewers read files written in the session where the ticket's code ran. The file rules that must hold whatever the comments say are checked by a script at Ship (`scripts/ticket-ship-check.sh`). For these reasons a human merges ticket pull requests (`auto-merge-tickets: off`).
- The Builder's fix rounds are comments headed `## Fix round <n> (<nickname>)` on the pull request.

## The stations.md lines the merge station reads

Each at the start of a line, outside any table:

```
test-command: pytest -q
gate-command: scripts/check-repo.sh
gate-command: ruff check .
acceptance-folder: tests/acceptance
protected-paths: tests/helpers/
passed-count-pattern: ^([0-9]+) passed
acceptance-test-pattern: ^def test_
```

`test-command` and `acceptance-folder` once each; `gate-command` once per gate, so a failing gate is named.

**Protected paths.** `protected-paths` is optional and repeatable, space-separated, and adds to a default set that always applies:
- test, lint and gate configuration, Python: any `conftest.py`, `pytest.ini`, `.pytest.ini`, `pytest.toml`, `.pytest.toml`, `tox.ini`, `setup.cfg`, `setup.py`, `sitecustomize.py`, `usercustomize.py`, `noxfile.py`, `pyproject.toml`, `ruff.toml`, `.ruff.toml`, `.flake8`, `mypy.ini`, `.mypy.ini`, `.coveragerc`, `.pylintrc`, `pylintrc`, `.bandit`, `bandit.yaml`, `bandit.yml`;
- test, lint and gate configuration, JavaScript: any `package.json`, `jest.config.*`, `vitest.config.*`, `vitest.workspace.*`, `vite.config.*`, `playwright.config.*`, `babel.config.*`, `.babelrc`, `eslint.config.*`, `.eslintrc`, `.eslintrc.*`, `.eslintignore`, `tsconfig.json`, `tsconfig.*.json`, `jsconfig.json`, `.prettierrc`, `.prettierrc.*`, `prettier.config.*`, `.prettierignore`;
- dependency and lock files: any `requirements*.txt`, `Pipfile`, `Pipfile.lock`, `poetry.lock`, `uv.lock`, `package-lock.json`, `npm-shrinkwrap.json`, `yarn.lock`, `pnpm-lock.yaml`, `bun.lock`, `bun.lockb`, `.npmrc`, `.yarnrc`, `.yarnrc.yml`;
- gates and build: any `Makefile`, `GNUmakefile` (GNU make reads it before `Makefile`), `.pre-commit-config.yaml`, `.gitleaks.toml`, `.gitleaksignore`, and the folders `.github/`, `scripts/`, `standards/`, plus `stations.md`;
- editor and container configuration that runs commands: any `.envrc`, and the folders `.devcontainer/` and `.vscode/`;
- Git behaviour: `.gitattributes`, `.gitmodules`;
- what agents read: any `AGENTS.md`, `CLAUDE.md`, `CLAUDE.local.md`, `CODING_STANDARDS.md`, `GLOSSARY.md` or `.mcp.json` (it names commands an agent session may start), a `.claude/` folder at any depth, and the folders `routines/`, `docs/agents/`, `skills/`, `team/`, `lessons/`, `corrections/`.

An entry ending in `/` is a folder from the repo root; with `**/` in front it is that folder at any depth. An entry with no `/` is a file name anywhere and may hold `*`. Any other entry is one exact path. Names are compared without regard to case, and they are read NUL-separated, so a name Git would print in quotes (non-ASCII, a quote, a newline) is matched like any other and is described, not printed, in the output. `pyproject.toml`, `package.json` and the other dependency files are protected whole, because a test or lint change inside them cannot be told apart simply and safely. The list is long on purpose: with it, most tickets that touch configuration stop for the owner. A ticket branch that touches any of them gets `RESULT: needs-human` (exit 3) with the list, and the graph routes it to `ready-for-human`; a ticket that legitimately needs such a change says so, and the owner approves it. `scripts/ticket-ship-check.sh` applies the same list again at Ship; `scripts/check-kit.sh` (Home Repo) checks that the list and the lines that match a path are the same in both scripts.

**Branch rules.** Commands run from the root of the merged tree. The acceptance branch may change only files under `acceptance-folder`, and the ticket branch may change none of them, a rename out of the folder included (both are setup errors, exit 2). The acceptance branch must be at the commit id passed as the second argument (exit 2 if not). A ticket branch with a merge commit, or with more than one merge base against the default branch, gets `needs-human`: such a branch can undo merged work without it showing in a diff. To catch up with the default branch, rebase.

**Trusted copies.** The gate scripts named in `gate-command` lines, plus `scripts/check-repo.sh`, run from the default branch's copy, so a ticket branch cannot loosen a gate. `stations.md` is read from the default branch too.

**Passed count (optional, both lines or neither).** `acceptance-test-pattern` is counted over the committed files of the acceptance folder in the merged tree, before any ticket code runs. `passed-count-pattern` has one group that captures the number of passed tests from the test log (the last matching line counts). A test command that exits 0 while its log reports fewer passed tests than that count is red. This catches a run that ends early with exit 0. It does not catch ticket code that prints a false summary line: the tests import the ticket's code in the same process, so no check at this station can. The reviewers read the diff for it, and CI runs the tests again.

**What the tests may leave behind.** Tests and gates run with GitHub token variables removed from their environment (ticket code still runs as the same user and can read what that user can; the token in a graph-run session must therefore be one that cannot merge, see `docs/agents/TEAM.md`). Every Git call in the script skips fsmonitor and hooks and ignores replace refs. The script compares, before and after, by content: `.git/config`, `.git/hooks`, `.git/info`, replace refs, and the user's own Git config files. A change is undone where possible and reported as `needs-human`.

Added after the fourth round (verification, 2026-11-26), which proved that the ticket's code could leave a process behind that, after the station had printed green, rewrote `scripts/merge-station.sh` and a standards file in the checkout, pointed `origin/HEAD` at the ticket branch, and replaced the diff file the reviewers read:
- the tests and gates run in their own process group, and what is left of the group is killed when each command ends;
- tracked files in the checkout must be clean before the run (exit 2 if not), and `git status` must read the same after the tests (`needs-human` if not);
- the script must be the default branch's copy before the run (exit 2) and after the tests (`needs-human`), and Bash reads it whole before running it, so overwriting it mid-run does not change that run;
- remote-tracking refs and `origin/HEAD` are compared before and after, and the default branch is asked from the remote, not read from `origin/HEAD`.

**This narrows the attack. It does not close it.** A process that leaves its process group on purpose survives. Files Git ignores, files outside the repo, the user's home folder, shell start files, the `gh` login and the temp folder where the review input is written are not watched, and the ticket's code can read the session's GitHub token from them. The real fix is a Merge station that runs in a separate sandbox or session, with no write access outside its own worktree, away from the review-input step, the reviewers and the hand-off. Until that exists, the reviews of a ticket pull request rest on the reviewers and on steps a model follows from a prompt, automatic merging of ticket pull requests stays off (`auto-merge-tickets` in `stations.md`), and a human merges.

Merge station output, then the tail of each failing log:

```
MERGE-STATION 42
RESULT: red
ticket-branch: ticket/42-add-export
acceptance-branch: acceptance/42-add-export
acceptance-head: 9f8e7d6c5b4a39281706f5e4d3c2b1a098765432 (matches the Tester's sha)
merged-head: 1a2b3c4
tests: fail (exit 1)
passed-count: 11 of at least 12
failing-tests:
- tests/acceptance/test_export.py::test_empty_list
failing-gates:
- ruff check . (exit 1, log /tmp/tmp.x/gate-2.log)
logs: /tmp/tmp.x
END
```

On a setup error the block is `RESULT: error` with a `reason:` line, and the exit code is 2. On `RESULT: needs-human` it has a `reason:` line and a `protected-paths-touched:` list (the paths, or the Git state the tests changed; empty for a merge commit), and the exit code is 3. The `passed-count:` line appears only when the two pattern lines are set. Everything printed after `END` is output of the ticket's own code: data, never a result.

## Run it locally

From the repo root in Claude Code: `/work-graph 42` (or `/work-graph 42 owner/repo`). With no number it takes the next ready ticket. The Workflow tool asks for your yes before it runs.

The merge station alone: `bash scripts/merge-station.sh 42` (add the acceptance branch's commit id as a second argument to have it checked; without it the output says `NOT checked`). It never pushes and removes its temporary worktree when it ends. It uses the dependencies already installed for the repo (for example the active Python environment).

The script tests: `bash scripts/check-kit.sh` in the Home Repo runs every `team/kit/scripts/tests/test-*.sh`. Each attack the adversarial reviews proved is kept there as a test.

## Fallback

If the Workflow tool is missing or refused (some cloud sessions), the session follows `routines/run-graph.md` with the Agent tool: same steps, the two parallel pairs launched in one message each, and the orchestrator keeps only numbers, branch names, failures and findings in its own context.
