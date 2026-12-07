# 100x-engineer-skill and pstack: source review (2026-12-07)

The owner asked (2026-12-07) for a review of `DeadInternetStudios/100x-engineer-skill` and of Lauren Tan's skills and setup, a comparison with the work graph, and an upgrade. Lauren Tan (GitHub `poteto`) publishes her setup as **pstack**, a Cursor plugin in `cursor/plugins`. No Claude Code repo was found under her own account; `michael-denyer/pstack-claude` and others are community ports. 100x says in its own `NOTICE.md` that it was built from pstack.

## Sources read

| Item | Upstream | Commit | Licence | Verdict |
|---|---|---|---|---|
| pstack | cursor/plugins, folder `pstack` | dc596cc050ee187d0a3d67360e764e4c8238f543 | MIT, Copyright (c) 2026 Lauren Tan | Do not install. Port ideas. |
| 100x | DeadInternetStudios/100x-engineer-skill | c14a9a6d9400f3e09e4595332f3e416475c60837 (v0.1.6) | MIT | Do not install. Port ideas. |

Read: every pstack principle skill, the router (`poteto-mode`), the feature, bug-fix and shipping playbooks, the Claude Code harness note; the 100x router skill, its trust, rules, must-not-break, properties and core references, and its design note. Not read line by line at first: the 100x command line tool (read on 2026-12-07, see "100x tool code read" below) and pstack's `watch-pr` scripts (still unread; nothing of pstack is installed). Nothing from either repo was run.

## Why not install

- Both are written for one developer leading one thread. The work graph already separates Builder, Tester and three reviewers, and spec 04 (2026-12-05) says extend the work graph, do not build a second workflow.
- pstack adds about 60 skills and model routing for Cursor, with playbooks that merge stacks on their own. That conflicts with "the owner merges" (ADR 0013) and with Anthropic models only (ADR 0001).
- 100x is a prototype builder: polish passes, looks, overnight runs, a gallery. Its tool installs to the home folder and runs recorded shell commands. First commit 2026-11-24, so there is no track record. Its repo hygiene (pinned actions, fuzzing, Scorecard) is good; that is not a reason to add a second pipeline.
- Neither has a security reviewer, a threat model step, tenant rules or one-way-door labels.

## What the work graph already had

Fresh-context review separate from the author, a human merge, deny rules, a stop hook, pinned CI actions, secret scan, Semgrep, Bandit, dependency audit, outside text as data, a daily Learn station that turns lessons into checks ("encode lessons in structure" in pstack).

## What was missing, and where it went

| Idea | From | Now in |
|---|---|---|
| A check must be shown to fail before it counts | 100x must-not-break step 3; pstack bug-fix playbook step 5 and "Test Behavior, Not Implementation" | `merge-station.sh` red proof, `tester.md`, `REVIEW_STANDARDS.md` |
| Fix the first place it went wrong; a guard is a fix only when the state is legitimate | pstack "Fix Root Causes" | `builder.md`, `code-reviewer.md`, `REVIEW_STANDARDS.md` |
| Two failed fixes on one assumption: test the assumption | pstack "Attack the Premise" | `routines/run-graph.md` |
| Every claim measured, inferred or guess | pstack router; 100x claims rule | `builder.md`, `REVIEW_STANDARDS.md` |
| Check data at the boundary; operations converge when run twice | pstack "Boundary Discipline", "Make Operations Idempotent" | `CODING_STANDARDS.md` |
| A pass verdict only from an agent that ran the change as a user and did not write it, tied to the exact patch | pstack shipping playbook | Planned as a Verify step before hand-off (next pull request; scope is the owner's decision) |
| Property checks on logic that must not break, each shown to fail | 100x properties ledger | Existing tickets a product repo #344, #345, #347 (order is the owner's decision) |

All wording here is our own. The ideas are credited to the two MIT projects above.

## 100x tool code read (2026-12-07, before the PC install)

The owner chose to install 100x on their PC for prototypes once its tool code was read (ADR 0021). Read at commit c14a9a6d (v0.1.6): `bin/`, `lib/` (116 files, about 14,700 lines), `scripts/install.sh`, `companions.json`, and its own `SECURITY.md` section "What the tool does on your machine", checked against the code by search for every network call, every started program, every write outside the project and every environment variable. Nothing was run.

Verdict: **install, with the conditions below.** What the code does matches what its security page says.

| Area | What the code does | Evidence |
|---|---|---|
| Dependencies | None at install. `package.json` has no dependencies. One vendored helper (unslop-text) pinned by commit and folder hash | `package.json`, `companions.json`, `lib/companions.mjs` |
| Downloads | Only on two commands: `100x browsers` (Playwright 1.65.1 and Chromium) and `100x helper setup` (`@cursor/sdk` 1.4.2 with Statsig client packages). Exact versions, SHA-512 per package, npm scripts off | `lib/pins.mjs` |
| Network | No analytics, no server of its own. `fetch` only to its own page on 127.0.0.1. `100x upstream` reads GitHub through `gh`. `100x helper login` and `helper run` talk to Cursor | `lib/morning-server.mjs`, `lib/gallery.mjs`, `lib/commands/upstream.mjs`, `lib/cursor-sdk.mjs` |
| Local page | Listens on 127.0.0.1 only, refuses other Host headers, needs a custom header for actions (run or stop a recorded dev server) | `lib/morning-server.mjs:221,253,268` |
| Writes | The project's `.100x/` and `verify/`, and in the home folder `~/.100x/`, `~/.local/bin/100x`, links in `~/.agents/skills` (and `~/.claude/skills` with `--also claude`). No shell profile, no scheduled task, no service, no app settings or hooks. `--dry-run` previews, `--uninstall` removes only what it made | `lib/install.mjs` |
| Runs | `git`, `npm`, `gh`, Chromium, and through a shell: the commands in the project's `verify/ledger.tsv` (`100x verify run`, `verify mutate`), the run command in `.100x/run.json`, and a global `review.command` if one is set. On Windows, PowerShell with the execution policy bypassed, for fixed process-lookup snippets only | `lib/verify.mjs:201`, `lib/mutate.mjs:446`, `lib/proc.mjs:105` |
| Secrets | No code in `lib/` reads a key. The Cursor SDK would read `CURSOR_API_KEY` or keep its own login | search of `bin/`, `lib/` |
| Prompts it writes for other agents | Say that project text is data and mark it between lines carrying a hash. A marker, not a sandbox (its own words) | `lib/trust.mjs` |

Conditions for the owner's PC:

1. Install from a clone at the pinned commit, `--dry-run` first, for Claude Code only. Not through `npx`.
2. **Never run `100x helper setup` or `100x helper login`.** They install the Cursor SDK and send work to Cursor on a Cursor account: a second company gets the code, against ADR 0001. In Claude Code, judges and children are Claude Code subagents, which is the path 100x uses there anyway.
3. Use it only in prototype and mockup folders, never inside a product repo or the Home Repo: it runs recorded shell commands from the project folder, and its overnight mode works unattended with the account's permissions.
4. `100x browsers` (Playwright and Chromium, pinned) is allowed when a prototype needs screenshots.
5. No global `review.command`.
6. A later version is a new read of the diff before the pin moves, noted here.

## Left out on purpose (superseded 2026-12-07)

The owner overruled this list the same day: both setups are adopted in full inside the kit, with 100x on the PC for prototypes. See the amendment of 2026-12-07 in `docs/redesign/spec-04-factory-gaps-and-baseline-audit.md`. The verdicts in the table above change with it: pstack is rebuilt in the kit, 100x is installed after its tool code is read. The original list, kept as history:

Prototype polish passes and looks, overnight and fill-the-clock runs, model bake-offs and panels on other vendors' models, swarms, "never block on the human" for merges, per-role model slugs, the decisions log (the run record and ticket comments already do this).
