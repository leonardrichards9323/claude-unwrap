# Release gates

Three audits that stand between "built" and "shipped", in every project, current and future. Decided by the owner on 2026-11-28: the design audit is a non-skippable step for every landing page, screen or other auditable design; the security audit and the slop audit are gates on anything that goes to production, to a client or to the public. Mechanical parts are scripts (`standards/CHECKS.md`); the judgement parts are rules the reviewer reads (`standards/REVIEW_STANDARDS.md`).

## The three gates

| Gate | Applies to | Tool (pinned) | Fixer | Report goes to |
|---|---|---|---|---|
| `design` | Any repo with UI files (tsx, jsx, html, css, vue, svelte): every landing page, screen, component, dashboard or HTML artifact a person will see | Impeccable `/impeccable audit` (pbakaus/impeccable 4.11.1, Apache-2.0, review `mods/reviews/2026-11-28-impeccable-review.md`) | `/impeccable polish`, `critique`, `harden` and the other Impeccable commands it recommends | `docs/audits/design/` |
| `security` | Any repo with code or dependency files | Semgrep Community Edition 1.187.0 (LGPL-2.1-or-later engine; its registry rules are free for internal use, not open source), run with metrics off. Companion before a production deploy: OWASP ZAP baseline (passive) against staging only, `ghcr.io/zaproxy/zaproxy:2.17.0` | The Builder fixes findings; Anthropic's `/security-review` skill is an optional second opinion, never the gate (it spends tokens and is not deterministic) | `docs/audits/security/` |
| `slop` | Every repo and every deliverable (code, copy, docs, pages). Design slop is the design gate's job | Prose: `scripts/slop-check.sh` (ours, grep only) or Vale 3.29.0 (MIT, installed 2026-11-28) with the vendored style `styles/DeSlop/` and `.vale.ini`; the two carry the same rules. Code: `ruff check --select F401,F841,ERA001,BLE001,S110,SIM,PERF,C901` plus `vulture --min-confidence 80` for Python; `knip` plus `jscpd --threshold 3` for TypeScript | Prose: the `humanizer` skill (blader/humanizer v4.0.0, MIT, Markdown only; vet and pin before use) then re-run the check. Code: `/simplify`, then re-run the check | `docs/audits/slop/` |

The existing pull-request gates stay as they are: pytest, ruff, gitleaks, pip-audit, bandit, `check-repo.sh`. These three gates come on top, at release time.

## What "auditable" means

A design is auditable when a browser can render it: a landing page, an app screen, a component library page, a dashboard, an HTML artifact, an email template rendered to HTML. Reels, photos, Word documents and PDFs are not design-gate material (they have their own checks). If it has a URL or an index.html, it gets the design audit before anyone outside the team sees it.

## How a gate passes

Every audit ends in one Markdown report under `docs/audits/<gate>/<YYYY-MM-DD>-<target>.md`. The first lines are `key: value` pairs, the rest is the tool's own report:

```
gate: design
target: app/web Approvals screen (http://localhost:5173/approvals)
date: 2026-11-28
commit: 1a2b3c4d5e6f7a8b9c0d1a2b3c4d5e6f7a8b9c0d
result: pass
tool: impeccable 4.11.1 audit
score: 17/20, P0 0, P1 0, P2 3
```

`result: pass` means: no P0 or P1 (design), no finding at severity WARNING or ERROR and an empty `errors` array (security, Semgrep exit 0 with `--error`), and exit 0 from every slop command. Anything else is `result: fail`, and the report still gets saved: a fail with the findings listed is the input to the fix round.

`team/kit/scripts/release-gates.sh` (synced into every code repo as `scripts/release-gates.sh`) reads the reports and Git, never the tools:

- `release-gates.sh status` prints one line per gate: `pass`, `fail`, `missing`, `stale` or `n/a` (the gate does not apply to this repo), then `release-gates: ready` or `not ready`.
- A report is stale when its commit is not in the branch's history, when a file the gate covers changed after that commit, or when it is older than 30 days (`--max-age` to change).
- `release-gates.sh check` is the same with exit codes (0 ready, 1 not ready), for the Release skill and for CI.
- A gate that truly does not apply to a repo is switched off by a file `docs/audits/<gate>/NOT-APPLICABLE.md` whose first line gives the reason (the owner's call, recorded in the repo). The Home Repo has one for `design`. Vendored copies (`mods/vendor/`, `skills/vendor/`, `node_modules/`) and `.claude/` never make a gate apply.

A gate is never skipped by editing a report. A report is written by running the tool. The Reviewer and the Verifier may ask for the tool's output behind any `result: pass`.

## The command: `/gates`

`/gates` (the `gates` skill, in `team/kit/.claude/skills/gates/`, at user scope in `~/.claude/skills/gates/`, and in the unwrap plugin) runs the audits on the project or folder the session is in: `/gates` for every gate that applies and is not green, `/gates all`, `/gates design <url>`, `/gates security`, `/gates slop [files]`, `/gates status`, and `/gates fix` to apply the fixes gate by gate. It carries its own copies of `release-gates.sh` and `slop-check.sh`, so it works in a folder without the kit. It writes the reports in the format above and ends with the status table.

## When the gates run, and who runs them

| Moment | Who | What |
|---|---|---|
| Prototype or design phase ends, for anything with a GUI (before UI tickets are cut or a UI build starts) | the Design reviewer in a repo; the session itself in a chat | UX review per `ux-design` section 8 on the rendered prototype or mockup: UX contract, every gate including 13 (behavioural design, respect line), at 390, 1440 and 3440 px. Record `UX review: CLEARED` in `docs/audits/ux/<YYYY-MM-DD>-<target>.md`, the spec or the chat. BLOCKED goes back to design. The owner, 2026-12-10 |
| Any screen or page is "done" (house-design step 5) | the agent building it | `/impeccable audit` on the real rendered page, fix P0 and P1, re-run, save the report. Not optional, not deferrable to "later" |
| A pull request is opened for UI work | the Builder | the design report is in the pull request; the Reviewer checks it (`REVIEW_STANDARDS.md`, Design work) |
| Staging deploy and production release (`release` skill) | Release (Hank) | `scripts/release-gates.sh check` must exit 0 for the exact commit, else the release note says which gate is red and the release waits |
| Anything sent to a client or the public from any project (copy, a document, a page) | the agent doing it | slop check on the text; design audit if it renders |
| Ship-like moment in a session | the reminder hook (below) | a one-line recommendation if a gate is not green |

## The reminder (cheap by design)

The owner asked not to have to remember this. The reminder is a Claude Code hook, `release-gates.sh hook`, on two events:

- `PreToolUse` for Bash: when the command looks like shipping (`gh pr create|merge|ready`, `gh release create`, `git push --tags`, `vercel`, `netlify deploy`, `fly deploy`, `wrangler deploy`, `railway up`, `docker push`, `npm publish`, `twine upload`, `gcloud run deploy`, `az webapp`, `aws deploy`, `kubectl apply|rollout`, `terraform apply`).
- `UserPromptSubmit`: when the owner's prompt says ship it, deploy, go live, to prod, release it, launch, final version, send it to the client, hand it over, publish it.

- `PreToolUse` for Skill (and Bash running Impeccable's launcher): every time Impeccable is about to run, it prints one reminder that the engine downloads from `github.com` and `objects.githubusercontent.com`, so in a cloud session the owner adds both hosts to the environment allowlist first. Asked for on 2026-11-28; no stamp, it shows each time.

It then runs `status`. If every gate is green or not applicable it prints nothing. Otherwise it adds one short note to Claude's context (about 80 to 120 tokens) naming the red gates, and Claude passes that on as a recommendation. It never blocks. At most one note per repo per hour (a stamp file under `~/.claude/release-gates/`, or `$RELEASE_GATES_STATE`). It calls no model and no network; the whole thing is bash, grep and Git, and runs in well under a second.

Settings entry (the Home Repo has it in `.claude/settings.json`; a code repo gets the same lines with `scripts/release-gates.sh`):

```
"PreToolUse": [{"matcher": "Bash", "hooks": [{"type": "command", "command": "bash \"${CLAUDE_PROJECT_DIR}/team/kit/scripts/release-gates.sh\" hook", "timeout": 10}]},
                {"matcher": "Skill", "hooks": [{"type": "command", "command": "bash \"${CLAUDE_PROJECT_DIR}/team/kit/scripts/release-gates.sh\" hook", "timeout": 10}]}],
"UserPromptSubmit": [{"hooks": [{"type": "command", "command": "bash \"${CLAUDE_PROJECT_DIR}/team/kit/scripts/release-gates.sh\" hook", "timeout": 10}]}]
```

Not used, and why: a model-based classifier of "is this project nearing completion" (spends tokens on every prompt), a scheduled task that scans repos (spends a session per run).

The Stop hook is separate from this reminder and does block (lean setup audit, the owner 2026-12-01): `scripts/stop-check.sh` runs when a session is about to finish, and exits 2 (Claude goes back and fixes it) while the session's own changes fail check-repo, ruff, pytest or the front-end type check. It skips at once when nothing changed against main or the same code already passed, and gives up after 3 blocks per session with a note to the person, so it cannot loop. A code repo adds it to `.claude/settings.json`:

```
"Stop": [{"hooks": [{"type": "command", "command": "bash \"${CLAUDE_PROJECT_DIR}/scripts/stop-check.sh\"", "timeout": 600}]}]
```

Semgrep also runs in CI on every pull request (kit `gates.yml`, step `Semgrep security scan` of the job `Tests, lint, audit, security analysis`), failing on findings the change adds.

## Running each audit

**Design (Impeccable).** Start the dev server, open the real page, run `/impeccable audit <url or path>`. Impeccable scores five dimensions out of 20 and lists P0 to P3 findings. Fix every P0 and P1 (usually with the Impeccable command it names), run the audit again, then write the report with the final score. Save the full report after the header lines. The first run downloads Impeccable's engine binary (0.1.31) from GitHub into `~/.impeccable/bin/` and refuses it if the sha256 does not match the pinned `engine-checksums.txt`; after that the audit runs offline, needs no dev server for file scans, and a browser (installed Chrome or Edge) only for URL scans. Telemetry, the update check and the hook are off through `.claude/settings.json` (`env`) and `.impeccable/config.json`; never sign in (`npx impeccable login`), which would upload reports and write into `~/.claude/CLAUDE.md`. Where the engine cannot be downloaded (a cloud session whose allowlist lacks `github.com` and `objects.githubusercontent.com`), run the Markdown rubric by hand from the pinned `reference/audit.md` and say so in the `tool:` line (`impeccable 4.11.1 audit, rubric only, no detector`).

**Security (Semgrep).** Install once: `pipx install semgrep==1.187.0` (Windows: native Python; cloud: the same). Run from the repo root, with `audit/` in `.gitignore`:

```
semgrep scan --metrics=off --disable-version-check --oss-only --error --severity WARNING --severity ERROR --config p/security-audit --config p/owasp-top-ten --config p/python --config p/javascript --config p/typescript --config p/react --exclude tests --exclude .venv --exclude node_modules --exclude dist --exclude build --sarif-output=audit/semgrep.sarif --json-output=audit/semgrep.json .
```

Exit 0 is pass, 1 is findings, anything else is a failed run (never a pass). Check that `errors` in the JSON is empty. Drop a `--config` that errors (`p/fastapi` may not exist). Before a production deploy, also run the ZAP baseline against staging, never production: `docker run --rm -v "$(pwd)/audit:/zap/wrk:rw" -t ghcr.io/zaproxy/zaproxy:2.17.0 zap-baseline.py -t <staging url> -J zap.json -r zap.html` (exit 0 pass, 1 fail, 2 warnings only, 3 error). Known limits: Semgrep CE has no cross-file taint; ZAP baseline is passive. Keep `# nosem` comments rare and justified in the report.

**Slop.** Prose: `bash scripts/slop-check.sh` (changed Markdown, text and HTML files against the default branch), `--all` for the whole repo, `--warnings` to see the noisy rules, or pass files and folders. Error-level rules (em dashes, stock AI vocabulary, filler summaries, sycophantic openers, chat leftovers, emoji) fail; warning-level ones (puffery, "not X, it's Y", setup phrases, generic headings) are shown and judged by a person. Export client documents and page copy to Markdown or HTML to check them. Code: the ruff, vulture, knip and jscpd commands in the table, each exit 0. Fixers run, then the check runs again. A regex pass means "no obvious tells", not "good writing": the Reviewer still reads it.

## Where the pieces live

- `team/kit/scripts/release-gates.sh`, `team/kit/scripts/slop-check.sh` and their tests under `team/kit/scripts/tests/` (synced to every code repo by `scripts/sync-team.sh`).
- This file (synced as `standards/GATES.md`).
- The house design skill `skills/library/house-design/SKILL.md` (step 4, the audit).
- `standards/CHECKS.md` (Release gates) and `standards/REVIEW_STANDARDS.md` (Design work, Release).
- The `release` skill in `team/kit/.claude/skills/release/SKILL.md`.
- Pinned tool copies: `mods/vendor/impeccable/` (after the review is accepted), the humanizer skill once vetted. Semgrep, Vale, ruff, vulture, knip and jscpd are installed from their registries at the pinned versions, never from a tag or `latest`.

## Open items (2026-11-28)

- Impeccable: pinned copy installed at project scope on 2026-11-28 (`mods/vendor/impeccable/`, `impeccable@home-mods`). Each machine still accepts the plugin prompt once, and runs `impeccable critiques off` once. Not yet run on a real page.
- Humanizer v4.0.0 vetted and pinned 2026-11-28 (`skills/vendor/humanizer/PINNED.md`), installed at user scope in `~/.claude/skills/humanizer/`. Semgrep 1.187.0 installed with pipx and Vale 3.29.0 with winget on the owner's PC the same day; `vale --config .vale.ini <files>` is the Vale form of the prose check.
- Semgrep rules are fetched from the registry at run time. If a cloud environment blocks that host, vendor the rules into `audit/rules/` and point `--config` at the folder.
