# Deterministic checks

Mechanical rules become checks that run the same way every time. If a rule here can be a script, it must be. Add new ones from retros.

## Repo
- No em dashes in any tracked text file (`scripts/check-text.sh`, CI).
- Every `SKILL.md` has `name` and `description` frontmatter (`scripts/check-text.sh`).
- Nothing under `signals/` and no `corrections/*.jsonl` is tracked (`scripts/check-text.sh`, `scripts/check-repo.sh`).
- This file is printable ASCII only (`scripts/check-text.sh`).

## Code repos (gates, from `team/kit/.github/workflows/gates.yml`)
- Tests pass (`pytest -q`), with no network and no database.
- Lint passes (`ruff check`).
- No secrets in the diff or history (gitleaks).
- No known vulnerabilities in dependencies (`pip-audit`).
- No medium or high findings from static security analysis (`bandit -ll`).
- No data files tracked (`scripts/check-repo.sh`): nothing under `data/` or `out/`, no `.env`, no csv, xlsx, jsonl, parquet, sqlite or db files outside `tests/fixtures/`.
- No em dashes in tracked text files (`scripts/check-repo.sh`).

## Release gates (`standards/GATES.md`)
- `scripts/release-gates.sh check` exits 0 before a staging deploy or a production release: a `result: pass` report under `docs/audits/<gate>/` for design (repos with UI files), security and slop, each for a commit in the branch's history, with no covered file changed since and not older than 30 days.
- Design: Impeccable audit, no P0 or P1 open. Security: Semgrep exit 0 with `--error` at severity WARNING and above, empty `errors` array; ZAP baseline exit 0 against staging before a production deploy. Slop: `scripts/slop-check.sh` exit 0 on the changed text files, and ruff, vulture, knip, jscpd exit 0 where they apply.
- The reminder hook (`release-gates.sh hook`, PreToolUse on Bash and UserPromptSubmit) prints one note when a ship-like command or prompt meets a red gate, at most once per repo per hour, and never blocks.

## Learned rules (`standards/rules.d/`)
A learned check that one regular expression can express is a rule: data, never code. One file per rule, `standards/rules.d/<name>.rule` (`<name>`: lowercase letters, digits, hyphens), per repo and never synced. Printable ASCII only, at most 10 lines, each `key: value`, exactly these keys:
- `id`: unique across the repo's rules, same characters as `<name>`.
- `message`: what is wrong, at most 160 characters.
- `paths`: one Git glob (`*` stays in one folder, `**/` crosses folders), for example `app/**/*.py`. It may not start with `standards`, and no rule ever reads a file under `standards/`, so one rule file cannot make another fail.
- `forbid`: one extended regular expression that must not appear in any matching file, or `require`: one that must appear in each. Exactly one of the two (a file with both is invalid), at most 200 characters, no back-references. Repetition counts `{n,m}` are at most 50 and may not follow a group `)`, another count or `*`, `+`, `?`: stacked counts make grep compile for minutes. The upper bounds of all counts in one expression add up to at most 100 (2026-11-26: twenty-four counts of 50 passed the other limits and took seconds per file).
- `lesson`: the lesson id, `YYYY-MM-DD-<slug>`.

`scripts/run-rules.sh` validates every rule and applies it with `git ls-files` and `grep -E -e <regex> --`; nothing in a rule is evaluated or run. It reads the committed bytes of each file (the index), not the working copy, so a `.gitattributes` encoding cannot hide text from a rule; stage a change before running it by hand. NUL bytes are removed from a file before it is read, and every file is read as text, so UTF-16 text cannot pass a `forbid` rule unread (keep `forbid` globs narrow: a wide one also reads images). A rule's expression must compile within 1 second or the rule is invalid. Every grep runs under a 5-second `timeout`, and the whole run has one budget of 120 seconds; a rule or a run that is out of time fails, with a message that says so. `scripts/check-text.sh` (Home Repo) and `scripts/check-repo.sh` (code repos) call it, so CI runs it on every pull request.
A pull request that only adds up to 3 new rule files may merge automatically: the base copy of `is-check-only.sh` checks it structurally (plain commits on the current tip of the default branch, no merge commit, and the merge result changes nothing but the new rule files), and CI must be green. Any other change, including a learned check that needs a script, is a pull request the owner merges.
What a rule can still do, accepted: fail on files that do not exist yet (a `require` on a folder that is empty today). It can only add a way for CI to fail; the owner removes such a rule. `require` counts an empty file as missing the text.

## Kit scripts (`scripts/check-kit.sh`, Home Repo CI)
- The protected-path list is the same line in `merge-station.sh` and `ticket-ship-check.sh`, and so is the marked block of lines that match a path against it.
- Every `team/kit/scripts/tests/test-*.sh` passes: the attacks the adversarial reviews proved, kept as tests.
