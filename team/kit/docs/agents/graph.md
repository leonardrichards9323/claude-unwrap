# The work graph

One graph run takes one ticket from claim to a reviewed pull request. It runs in one build session per ticket: that session claims, builds, runs the merge station and does the fix rounds itself, and only the Tester and the reviewers work in subagents with a fresh context. Decision: ADR 0011, changed by ADR 0013. Brakes and standing rules: `docs/agents/TEAM.md` (sections Brakes and Standing rules).

## The graph in words

1. **Claim.** Take the given ticket, or the oldest unblocked `ready-for-agent` one. Set `in-progress` and assign it before any other write.
2. **Build and Test, in parallel.** The build session, as the Builder (Bubba, Skeeter or Cooter), builds on `ticket/<number>-<slug>` and opens a pull request. The Tester (Dewey) writes acceptance tests from the ticket alone on `acceptance/<number>-<slug>` and returns the full commit id of its pushed branch head. Each works in its own Git worktree, so neither finds the other's files in its folder. What that does and does not give: the two share one session and one GitHub token, so the rule "the Tester never reads the Builder's branch, the Builder never reads or pushes the Tester's" is still an instruction in their prompts; the worktrees remove the accident, and the commit id (next step) catches a push by anyone but the Tester.
3. **Merge station.** `scripts/merge-station.sh <number> <acceptance-head-sha>` merges the acceptance branch into the ticket branch in a temporary worktree and runs the tests and gates. It stops with a setup error if the acceptance branch is not at the commit the Tester returned. Red goes back to the Builder as failures only. One red is the Tester's: with a `red-proof-command` line in `stations.md`, the station first runs the acceptance tests without the ticket's code, and on a green run they must have failed there (the red proof, below). A test the Builder thinks is wrong goes to the Tester as a dispute, with the ticket text only; the Tester returns its branch head again. A ticket branch that changes a protected path (test, lint or gate configuration, dependency files, or anything agents read) or contains a merge commit stops with `needs-human` and goes to `ready-for-human`; it spends no fix round. So does a run whose tests changed this checkout, the station script, Git configuration or remote-tracking refs.
4. **Review, in parallel.** The default branch's copy of `scripts/review-inputs.sh` writes the diff, the commit list and the ticket text to files. It takes all three, and the pull request's head commit id, from GitHub (`gh api`), never from the local clone: the merge station ran the ticket's code in that clone. It reads the head commit id first, takes the diff for exactly that commit, and reads the head again; if it moved, the run stops. The Code reviewer (Earl) and Security reviewer (Buck), who have no Bash, read only those files and the standards, and return their findings to the graph, which posts one `## Code review` and one `## Security review` comment after every pass (format below), each carrying `head: <sha>`. When a changed file matches the design paths (below), the Design reviewer (Loretta, no Bash) also reviews, from screenshots of the head that the repo's `design-capture-command` takes in a temporary worktree, and the graph posts a `## Design review` comment too. Blocking findings (`must-fix`, `blocker`, `should-fix`, and design `P0` and `P1`) go back to the Builder, then the merge station, then review again: every reviewer whose reviewed commit is no longer the head runs again (after a pushed fix, both). A review is carried forward and posted again only when the head is still the commit that reviewer read.
5. **Hand off.** Clean: label `in-review`, so the Ship station (the Merger, Tex) checks it. Automatic merging of ticket pull requests is off by default (`auto-merge-tickets` in `stations.md`), so Tex posts the result of `ticket-ship-check.sh` and the owner merges. The graph never merges. After 3 fix rounds in total, or on any setup problem: `ready-for-human` with a plain-English summary.
6. **Run record.** One comment headed `## Graph run record` with `key: value` lines (stations, fix rounds, findings). `scripts/collect-signals.sh` parses it into `graph_runs` in the signals file, and the Learner reads that.

## Which file does what

| File | Does |
|---|---|
| `routines/run-graph.md` | The steps of one run, followed by the build session. A cloud routine's prompt points here. |
| `scripts/pre-claim.sh` | The queue brake and the ticket check the Dispatcher runs before any spend (ADR 0013). |
| `scripts/review-inputs.sh` | Writes the review files and reads the head sha twice (replaces the helper subagent). With the acceptance head as a fourth argument it also writes the Tester's red-proof waiver, if there is one. |
| `.claude/workflows/work-graph.js` | Not used since ADR 0013. Kept so its tests still pass; do not run it. |
| `.claude/skills/principles`, `bakeoff`, `interrogate` | How work is done (read by Builder, Planner, Tester, Code reviewer); competing versions for a new screen or a one-way-door design choice; the adversarial pass at Review for guardrail, sending, sign-in, tenant and money changes. |
| `routines/overnight-queue.md` | A queue of tickets the owner names with an end time: one ticket session each, to a verdict or a stated block, with a decisions log and a morning report. |
| `.claude/agents/*.md` | One role each: `builder`, `tester`, `merger`, `code-reviewer`, `security-reviewer`, `design-reviewer`. The graph calls them by name. |
| `scripts/merge-station.sh` | The Merge station. Exit 0 green, 1 red, 2 setup error, 3 needs-human (protected path, merge commit, or the tests changed Git state, this checkout or the script). Runs the ticket's code, so it must run only in a session whose token cannot merge (a precondition, see `docs/agents/TEAM.md`). |
| `scripts/ticket-ship-check.sh` | The Ship station's structural check on a `ticket/` pull request: no protected path, no merge commit, clean merge. Run as the base commit's copy on two exact commit ids. Exit 0 files clear and `auto-merge-tickets: on` in the base `stations.md`; exit 4 files clear and the switch off (the default: the owner merges); exit 1 the owner merges. |
| `scripts/verdict-check.sh` | The Ship station's verdict check: the newest comment by the repo's verifier account is a verdict that says PASS or PASS+NOTES, none of that account's comments was edited, and the head is exactly the change the verdict was given for. Run as the base commit's copy, where nothing from the pull request has run, with the repo, the pull request number, its comment count and all its comments fetched twice. Exit 0 the verdict holds; exit 1 it waits for a new verdict or for the owner. |
| `routines/verify-pr.md`, `.claude/agents/verifier.md` | One verify session per finished pull request, outside the build session: runs the change the way a user would and posts the verdict. |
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

Earl
```

- The heading is exactly `## Code review` (Earl), `## Security review` (Buck) or `## Design review` (Loretta, only on a pull request that changes UI files). The next line is the verdict line from the role file.
- Line 3 is exactly `head: <sha>`: the full commit id of the pull request head the comment was posted for (40 hex characters). The Merger ships only if this equals the `head.sha` it is about to merge, so a commit pushed after the reviews, whatever date it carries, leaves them out of date. Only line 3 counts; the graph cuts every finding to one line, so reviewer text cannot add a second one.
- `### Must-fix` holds every blocking finding: code `must-fix`; security `blocker` and `should-fix`; design `P0` and `P1`; security and design items start with their severity in bold (`1. **blocker** ...`, `1. **P1** ...`). `### Optional` holds every `note`, and design `P2` and `P3`. A design verdict that ends with "visual not verified" means there were no screenshots. An empty section says `None.`
- Items are numbered `1.`, `2.` at the start of the line: file and line in bold, why in one sentence, then `Fix:` and the smallest fix.
- A review is run again whenever the pull request head is not the commit that reviewer read (since the fourth round, 2026-11-26; before, a fix round for one reviewer's findings left the other review standing with the new `head:` line, on a commit that reviewer had never read). Only when the head has not changed may a review be posted again, with the line `Carried forward from pass <k>: not re-run, because the head is still the commit this review read.` in place of the pass line and the same findings.
- What this format cannot prove: who wrote a comment, and what the reviewer was shown. Every agent except the Verifier posts with the same GitHub account, so a comment in this format is evidence, not proof; the `head:` line guards against a stale review, not against an agent that writes the comment itself. And the reviewers read files written in the session where the ticket's code ran. The file rules that must hold whatever the comments say are checked by a script at Ship (`scripts/ticket-ship-check.sh`). For these reasons a human merges ticket pull requests (`auto-merge-tickets: off`).
- The Builder's fix rounds are comments headed `## Fix round <n> (<nickname>)` on the pull request.

## Verdict comment format

A verdict is the result of a run by someone who did not write the code (ADR 0019). Green checks and review comments are not verdicts. The Verifier posts it from a verify session (`routines/verify-pr.md`); `scripts/verdict-check.sh` reads exactly this.

```
## Verdict
verdict: PASS+NOTES
head: 1a2b3c4d5e6f7a8b9c0d1a2b3c4d5e6f7a8b9c0d
model: claude-opus-5-5
built-by: claude-fable-5-2

### Checks
- An export of an empty list returns a file with only the header row.

### Ran
- Parent 9f8e7d6: `POST /api/exports` with an empty list answers 500.
- Head 1a2b3c4: the same call answers 200 with a header row.
- Edge: a list from another tenant answers 404 on both.

### Notes
1. The export takes 4 seconds for 500 rows.

Darlene
```

- The first line is exactly `## Verdict`. Then one `verdict:` line (`PASS`, `PASS+NOTES` or `FAIL`) and one `head:` line with the full commit id that was run. Two of either line, or any other word, and the comment is not a verdict.
- `model:` is the model the verify session ran on, `built-by:` the model of the build session, from its hand-off comment. `model:` is the same as `built-by:` or a stronger Claude model, never a weaker one (ADR 0023). The script cannot check this; the Verifier stops when its model is weaker, and the owner sees both lines.
- `### Checks` quotes the ticket's acceptance checks the run was judged against. `### Ran` lists what was run on the parent and on the head and what was seen. `FAIL` adds `### Steps to repeat`.
- Only comments by the account in the `verifier-login` line of the default branch's `stations.md` count. The newest one must be a verdict, whatever came before, and if any of them was edited after posting, nothing passes. The build sessions use another account, so they cannot post one that counts. What they can still do with write access is edit or delete another account's comment: an edit is caught, a deletion is not (deleting a `FAIL` brings an older `PASS` back). That gap is one of the conditions in ADR 0019 that must be closed before agents merge on a verdict.
- **A verdict covers a change, not a commit id.** `verdict-check.sh` replays the change from the default branch to the verdict commit onto the default-branch commit the head sits on. It must apply cleanly and give exactly the head's tree: every file, mode and byte. A rebase that changes nothing of the ticket keeps the verdict once CI is green on the new head. One changed character, or the same lines in another place, needs a new verdict. The script also compares what would land: the head merged into the default branch must be the same tree as the verified change merged into it, so a head moved onto an older commit cannot drop a part the default branch has since removed.
- **Running the check** (from a clone where nothing from the pull request has run; numbers and commit ids only, never a branch name or title in a command):
  ```
  git fetch origin <default-branch> <head-sha> <verdict-sha>
  gh api "repos/<owner>/<repo>/issues/<pr>" --jq .comments
  gh api --paginate --slurp "repos/<owner>/<repo>/issues/<pr>/comments?per_page=100" > comments-1.json
  gh api --paginate --slurp "repos/<owner>/<repo>/issues/<pr>/comments?per_page=100" > comments-2.json
  gh api "repos/<owner>/<repo>/issues/<pr>" --jq .comments
  bash -c "$(git cat-file blob <base-sha>:scripts/verdict-check.sh)" verdict-check.sh <base-sha> <head-sha> <owner>/<repo> <pr> <comment-count> comments-1.json comments-2.json
  ```
  The clone must be a full one, and the two counts must be equal, or start over. The list is fetched twice because a comment deleted and another posted between two pages can make one fetch skip a comment while the count still fits.
- State (2026-12-07): in pilot. The verdict is shown to the owner, who still merges every pull request. Agents merge on a verdict only after the steps in `docs/agents/TEAM.md`, "What stays with the owner".

## Decisions log

For a run nobody watches (an overnight queue, or any run the owner reads afterwards), the session keeps one row per decision and posts the table as a comment headed `## Decisions log` on the pull request, or on the ticket when there is none. It is what lets the owner trust a result they did not see being made (from show-me-your-work in pstack).

```
## Decisions log
| When (UTC) | Step | Decision | Why | Evidence | Result |
|---|---|---|---|---|---|
| 02:10 | build | Kept the export as one query, no paging | The ticket caps a list at 500 rows | `app/export.py:40`, ticket check 3 | tests green |
| 02:45 | merge | Reverted the retry around the vendor call | It hid the 429, the real fix is the backoff | commit 7c21e0a | red, then green after the backoff |
| 03:05 | review | Took the stricter reading of "internal only" | The rule could mean staff or tenant | `CLAUDE.md` rule 2 | export limited to staff |
```

- A row for: a choice the ticket left open, a pivot or a revert and what caused it, a rule read two ways (the stricter reading is taken), a block. Not for every action.
- Plain words, one line per cell. Evidence is a pointer (a commit, a `file:line`, a check number, a comment), never a paragraph. No customer data, no keys.
- Rows are only added. A wrong call gets a new row that says so.
- It does not replace the run record (`routines/run-graph.md`, step 6), which the signals script parses.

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
red-proof-command: pytest -q tests/acceptance
```

`test-command` and `acceptance-folder` once each; `gate-command` once per gate, so a failing gate is named.

**Protected paths.** `protected-paths` is optional and repeatable, space-separated, and adds to a default set that always applies:
- test, lint and gate configuration, Python: any `conftest.py`, `pytest.ini`, `.pytest.ini`, `pytest.toml`, `.pytest.toml`, `tox.ini`, `setup.cfg`, `setup.py`, `sitecustomize.py`, `usercustomize.py`, `noxfile.py`, `pyproject.toml`, `ruff.toml`, `.ruff.toml`, `.flake8`, `mypy.ini`, `.mypy.ini`, `.coveragerc`, `.pylintrc`, `pylintrc`, `.bandit`, `bandit.yaml`, `bandit.yml`;
- test, lint and gate configuration, JavaScript: any `package.json`, `jest.config.*`, `vitest.config.*`, `vitest.workspace.*`, `vite.config.*`, `playwright.config.*`, `babel.config.*`, `.babelrc`, `eslint.config.*`, `.eslintrc`, `.eslintrc.*`, `.eslintignore`, `tsconfig.json`, `tsconfig.*.json`, `jsconfig.json`, `.prettierrc`, `.prettierrc.*`, `prettier.config.*`, `.prettierignore`;
- dependency and lock files: any `requirements*.txt`, `Pipfile`, `Pipfile.lock`, `poetry.lock`, `uv.lock`, `package-lock.json`, `npm-shrinkwrap.json`, `yarn.lock`, `pnpm-lock.yaml`, `bun.lock`, `bun.lockb`, `.npmrc`, `.yarnrc`, `.yarnrc.yml`;
- gates and build: any `Makefile`, `GNUmakefile` (GNU make reads it before `Makefile`), `.pre-commit-config.yaml`, `.gitleaks.toml`, `.gitleaksignore`, and the folders `.github/`, `scripts/`, `standards/`, plus `stations.md`;
- editor, container and host configuration that runs commands: any `.envrc`, `Dockerfile`, `Dockerfile.*`, `.dockerignore`, `docker-compose*.yml`, `compose.yaml`, `compose.yml`, `render.yaml`, and the folders `.devcontainer/` and `.vscode/`;
- test setup and task runners: any `vitest.setup.*`, `setupTests.*`, `.mocharc*`, `karma.conf.*`, `.nycrc`, `.nycrc.*`, `Justfile`, `justfile`, `Taskfile.yml`, `Taskfile.yaml`;
- Git behaviour: `.gitattributes`, `.gitmodules`;
- what agents read: any `AGENTS.md`, `CLAUDE.md`, `CLAUDE.local.md`, `CODING_STANDARDS.md`, `GLOSSARY.md` or `.mcp.json` (it names commands an agent session may start), a `.claude/` folder at any depth, and the folders `routines/`, `docs/agents/`, `skills/`, `team/`, `lessons/`, `corrections/`.

An entry ending in `/` is a folder from the repo root; with `**/` in front it is that folder at any depth. An entry with no `/` is a file name anywhere and may hold `*`; `**/` in front of a file name means the same, and `**/` in front of a path with a folder in it is refused. Any other entry is one exact path. The folder `scripts/` is the repo root's only: a repo adds gate scripts and test helpers kept elsewhere (for example `web/scripts/`, `web/src/test/`, `evals/`) to its own `protected-paths`. Names are compared without regard to case, and they are read NUL-separated, so a name Git would print in quotes (non-ASCII, a quote, a newline) is matched like any other and is described, not printed, in the output. `pyproject.toml`, `package.json` and the other dependency files are protected whole, because a test or lint change inside them cannot be told apart simply and safely. The list is long on purpose: with it, most tickets that touch configuration stop for the owner. A ticket branch that touches any of them gets `RESULT: needs-human` (exit 3) with the list, and the graph routes it to `ready-for-human`; a ticket that legitimately needs such a change names the paths on a `Protected paths:` line, and the owner approves it with the `paths-approved` label before the claim (`scripts/pre-claim.sh` checks this, ADR 0013). `scripts/ticket-ship-check.sh` applies the same list again at Ship; `scripts/check-kit.sh` (Home Repo) checks that the list and the lines that match a path are the same in both scripts.

**Branch rules.** Commands run from the root of the merged tree. The acceptance branch may change only files under `acceptance-folder`, and the ticket branch may change none of them, a rename out of the folder included (both are setup errors, exit 2). The acceptance branch must be at the commit id passed as the second argument (exit 2 if not). A ticket branch with a merge commit, or with more than one merge base against the default branch, gets `needs-human`: such a branch can undo merged work without it showing in a diff. To catch up with the default branch, rebase.

**Trusted copies.** The gate scripts named in `gate-command` lines, plus `scripts/check-repo.sh`, run from the default branch's copy, so a ticket branch cannot loosen a gate. `stations.md` is read from the default branch too.

**Passed count (optional, both lines or neither).** `acceptance-test-pattern` is counted over the committed files of the acceptance folder in the merged tree, before any ticket code runs. `passed-count-pattern` has one group that captures the number of passed tests from the test log (the last matching line counts). A test command that exits 0 while its log reports fewer passed tests than that count is red. This catches a run that ends early with exit 0. It does not catch ticket code that prints a false summary line: the tests import the ticket's code in the same process, so no check at this station can. The reviewers read the diff for it, and CI runs the tests again.

**Red proof (optional, 2026-12-07).** A test that has never failed proves nothing. With a `red-proof-command` line (the command that runs only the acceptance tests), the station builds a second temporary worktree before any ticket code runs: the newest default-branch commit the merged tree holds, so only the ticket's own changes are missing, with the acceptance folder of the merged tree on top. It runs the command there first, then the tests and gates on the merged tree as before. The command must fail, because at least one acceptance test has to need the ticket's code. On a green main run the output line is `red-proof: proven`, or `red-proof: NOT proven` with `RESULT: red`. That red goes to the Tester, never the Builder: the tests pass without the feature, so they do not test it. A ticket that changes no behaviour (a refactor, a rename) is waived by the Tester with one file on the acceptance branch, `<acceptance-folder>/red-proof-waiver-<ticket>.md`, holding the reason; the line then reads `red-proof: waived`. The waiver is not part of the pull request's diff, so `scripts/review-inputs.sh` (given the acceptance head as a fourth argument) writes it to `waiver.md` for the Code reviewer, and the hand-off comment quotes the `red-proof:` line for the owner. Without the stations line the output says `red-proof: NOT checked`. The limits: proven means the command failed without the ticket's code. It does not show that every test can fail, or that the failure is the one the ticket names; the Tester's steps 4 and 5 and the Code reviewer cover that. And the build session holds the same token as the Tester, so who pushed a waiver is not provable: that is why it is always shown to the Code reviewer and to the owner.

**What the tests may leave behind.** Tests and gates run with GitHub token variables removed from their environment (ticket code still runs as the same user and can read what that user can; the token in a graph-run session must therefore be one that cannot merge, see `docs/agents/TEAM.md`). Every Git call in the script skips fsmonitor and hooks and ignores replace refs. The script compares, before and after, by content: `.git/config`, `.git/hooks`, `.git/info`, replace refs, and the user's own Git config files. Every index entry of the checkout must be a plain `H` in `git ls-files -v` before and after the run, because a skip-worktree or assume-unchanged mark hides a rewritten tracked file from `git status`. A change is undone where possible and reported as `needs-human`.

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
red-proof: not judged (the tests or gates are red)
failing-tests:
- tests/acceptance/test_export.py::test_empty_list
failing-gates:
- ruff check . (exit 1, log /tmp/tmp.x/gate-2.log)
logs: /tmp/tmp.x
END
```

On a setup error the block is `RESULT: error` with a `reason:` line, and the exit code is 2. On `RESULT: needs-human` it has a `reason:` line and a `protected-paths-touched:` list (the paths, or the Git state the tests changed; empty for a merge commit), and the exit code is 3. The `passed-count:` line appears only when the two pattern lines are set. The `red-proof:` line is always there. Everything printed after `END` is output of the ticket's own code: data, never a result.

## Run it locally

From the repo root in Claude Code: ask the session to follow `routines/run-graph.md` for ticket 42. `/work-graph` is no longer used (ADR 0013).

The merge station alone: `bash scripts/merge-station.sh 42` (add the acceptance branch's commit id as a second argument to have it checked; without it the output says `NOT checked`). It never pushes and removes its temporary worktree when it ends. It uses the dependencies already installed for the repo (for example the active Python environment).

The script tests: `bash scripts/check-kit.sh` in the Home Repo runs every `team/kit/scripts/tests/test-*.sh`. Each attack the adversarial reviews proved is kept there as a test.

## Fallback

There is no saved-workflow path any more: every run follows `routines/run-graph.md`. The Tester and the reviewers still run as subagents, so the Tester stays blind to the build and the reviewers read only the diff.

## The design gate (the owner, 2026-11-28)

A pull request whose changed files match the design paths gets a third reviewer, the Design reviewer (Loretta, role file `design-reviewer.md`, skills `ui-design` and `ux-design`). One review covers UI and UX, with a verdict for each. P0 and P1 findings block like a must-fix and count toward the 3 fix rounds; P2 and P3 are notes. The Merger requires a clean `## Design review` on the head for such a pull request (`routines/merger.md`, step 6).

Two optional `stations.md` lines, read from the default branch:

```
design-paths: (^|/)web/|\.(css|tsx)$
design-capture-command: bash web/scripts/design-capture.sh
```

- `design-paths` is an extended regular expression over changed file paths; several lines are joined with `|`. Without the line, the default is `(^|/)(web|frontend|ui|templates|static)/|\.(css|scss|tsx|jsx|vue|svelte|html)$`.
- `design-capture-command` runs in a temporary worktree of the pull request head with `DESIGN_OUT` set to an empty folder, and must leave `.png` screenshots there (the standing viewport check: 3440, 1440, 390 and 844 px wide, light and dark). It runs the ticket's code, like the Merge station, so the same session precondition applies. Without the line, or when it leaves no screenshots, the Design reviewer reviews the diff alone and ends its verdict with "visual not verified"; the Merger tells the owner so.

This review sits beside the Impeccable design audit release gate (`standards/GATES.md`), not in place of it: the Builder still attaches the audit report, the Code reviewer checks it is there, and the Design reviewer reads it and carries any open P0 or P1 into its own findings.

Outside pull requests the same review is a standing rule (`docs/agents/TEAM.md`, Standing rules): any UI a session shows the owner is checked first and goes out with `Design check: passed, N notes`.
