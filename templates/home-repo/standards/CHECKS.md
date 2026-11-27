# Deterministic checks

Mechanical rules become checks that run the same way every time. If a rule here can be a script, it must be. Add new ones from lessons.

## Home Repo (`scripts/check-text.sh`, CI)
- No em dashes in any tracked text file.
- Every `SKILL.md` has `name` and `description` frontmatter.
- Nothing under `signals/` and no `corrections/*.jsonl` is tracked.
- This file is printable ASCII only.
- Every learned rule in `standards/rules.d/` is valid and passes (`scripts/run-rules.sh`).

## Kit (`scripts/check-kit.sh`, CI)
- Every role file in `team/kit/.claude/agents/` has `name`, `description`, `model`, `tools` and the sections Reads, Does, Never, Hands off. Reviewers have exactly `Read, Grep, Glob`.
- Every kit skill has `name` and `description`.
- Every routine file is listed in `team/kit/routines/README.md` with its one-line pointer prompt.
- Every script passes `bash -n`; every workflow starts with `export const meta`.
- Every lesson has the frontmatter keys and the three body sections; `kind` and `status` are from the allowed sets.
- The protected-path list is identical in the merge station and the ship check.
- Every script test under `team/kit/scripts/tests/` passes.

## Code repos (gates, from `team/kit/.github/workflows/gates.yml` and `scripts/check-repo.sh`)
- Tests pass, with no network and no database.
- Lint passes.
- No secrets in the diff or history (secret scan).
- No known vulnerabilities in dependencies (audit).
- No medium or high findings from static security analysis.
- No data files tracked: nothing under `data/` or `out/`, no `.env`, no csv, xlsx, jsonl, parquet, sqlite or db files outside `tests/fixtures/`.
- No em dashes in tracked text files.
- Learned rules pass (`scripts/run-rules.sh`).

## <person>'s checks (added during unwrap and from lessons)
<custom-checks>

## Learned rules (`standards/rules.d/`)
The folder holds only `<name>.rule` files (no README, no other file: the runner rejects them) and does not exist until the first rule lands.
A learned check that one regular expression can express is a rule: data, never code. One file per rule, `standards/rules.d/<name>.rule` (`<name>`: lowercase letters, digits, hyphens), per repo and never synced. Printable ASCII only, at most 10 lines, each `key: value`, exactly these keys:
- `id`: unique across the repo's rules, same characters as `<name>`.
- `message`: what is wrong, at most 160 characters.
- `paths`: one Git glob (`*` stays in one folder, `**/` crosses folders), for example `app/**/*.py`. It may not start with `standards`, and no rule ever reads a file under `standards/`.
- `forbid`: one extended regular expression that must not appear in any matching file, or `require`: one that must appear in each. Exactly one of the two, at most 200 characters, no back-references, repetition counts at most 50 each and 100 in total, never stacked.
- `lesson`: the lesson id, `YYYY-MM-DD-<slug>`.

`scripts/run-rules.sh` validates every rule and applies it with `git ls-files` and `grep -E`; nothing in a rule is evaluated or run. It reads the committed bytes (the index), so stage a change before running it by hand. Every grep runs under a timeout and the whole run has one time budget; a run out of time fails, never passes.

A pull request that only adds up to 3 new rule files may merge automatically: the base copy of `is-check-only.sh` checks it structurally and CI must be green. Any other change, including a learned check that needs a script, is a pull request <person> merges. A rule can only add a way for CI to fail; <person> removes a bad one.
