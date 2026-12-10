# Code graph (graphify)

Every software repo gets a code graph, so agents find code by asking a graph instead of grepping and reading whole files. Decided by the owner 2026-12-05 (lean tokens, same quality). Tool: graphify (PyPI `graphifyy`, CLI `graphify`, https://github.com/safishamsi/graphify), pinned to **0.9.127**.

## What it is

graphify parses the repo with tree-sitter (25+ languages, Markdown headings too) into `graphify-out/graph.json`: files, classes, functions, imports, calls and the communities they form. `graphify query "<question>"` returns a small subgraph naming the files and line numbers that matter, capped at a token budget, so an agent reads only those lines.

Measured 2026-12-05 on fresh clones (cloud container, 4 cores):

| Repo | Files | Build | graph.json |
| --- | --- | --- | --- |
| a product repo | 1,093 | 30 s | 31 MB |
| the Home Repo | 475 | 3 s | 2.9 MB |
| a small config repo | 128 | 2 s | 0.6 MB |

A query costs about 800-2,000 tokens. graphify's own benchmark ("974x fewer tokens") compares against reading the whole repo, which no agent does; the real saving is the grep, list and read rounds an agent spends finding code before it changes it. Judge it by the `token-weather` and `savings-proof` mods over the first two weeks (review 2026-12-19).

## The rules

1. **Gitignored, never committed.** `graphify-out/` is in `.gitignore`. The graph is rewritten whole on every build (31 MB in a product repo), would churn every pull request, and cloud sessions start from a fresh clone anyway.
2. **One entry point.** Agents and hooks run graphify only through `scripts/graphify.sh` (`team/kit/scripts/graphify.sh` in the Home Repo). It runs the pinned version from its own install under `~/.cache/graphify/<version>`, forces offline mode, and allows only the read-only subcommands `query`, `explain`, `path`, `affected`, `section`, `god-nodes`, `cycles` and `update .` (the repo itself, nothing else). Anything else (`extract`, `add`, `label`, `clone`, `install`, `hook`, exports) is refused, and so is any flag that picks a backend, model, API or output path. One install is shared by all repos on a machine, guarded by an install lock.
3. **Pinned and hash-locked.** `scripts/graphify-requirements.txt` locks graphifyy and every dependency with sha256 hashes, and the install uses `--require-hashes`. The install takes wheels only (`--no-build`, `--only-binary :all:`), so no unhashed build tools are fetched, and ignores repo and user uv or pip config. A new release of graphify or any dependency is never picked up on its own. Home Repo CI runs pip-audit on the kit lock file; repo copies stay byte-identical through `sync-team.sh`, so that audit covers them.
4. **Built at session start, in the background.** The SessionStart hook `scripts/graphify-session.sh` installs from the lock file if needed (uv, else Python 3.11.5+ with venv and pip) and runs `update`. It always exits 0 at once; the log is `graphify-out/session-build.log`. Until the build finishes, agents work as usual.
5. **Offline only.** Code-only builds make no model or API calls. `GRAPHIFY_BACKEND=none` and `GRAPHIFY_QUERY_LOG_DISABLE=1` are set by the wrapper and in the `env` block of `.claude/settings.json`, so nothing can send file contents to a model backend and queries are not logged. Never use the `/graphify` skill, the hosted MCP server (api.graphify.com) or `graphify install` on a repo.
6. **No data, no secrets.** `.graphifyignore` (from the kit) keeps env files, keys, spreadsheets, email files, PDFs, JSON, text and XML files, archives and data folders out of the graph, on top of `.gitignore`. Add a repo's own data folders to it. The graph never leaves the machine, but real customer data must not be in it either.
7. **No reminder hook (2026-12-09).** The graph is offered, not forced: the CLAUDE.md block says what it is good for, and agents pick it or grep. The old PreToolUse reminder (`scripts/graphify-guard.sh`) added a line to Grep, Read, Glob and search-type Bash calls, including reads that had nothing to do with finding code; Anthropic's "Unhobbling agent harnesses" (2026-12-08) names forcing a narrow tool over general ones as an anti-pattern. The code repos dropped its hook lines and the script was deleted from the kit on 2026-12-10; `sync-team.sh` removes a leftover copy from a repo. No git hooks: a rebuild on every commit would cost 30 s in a product repo.
8. **Fails open.** No uv, no network, no graph: the hooks exit 0 silently and agents work as before. `GRAPHIFY_DISABLE=1` turns them off. A `graphify-out` symlink, or a link inside it, is never written through, and `scripts/check-repo.sh` fails if anything under `graphify-out/` is tracked.
9. **Upgrades are reviewed.** Read the release notes and diff the hook-facing code for new network calls, then regenerate the lock file (command at its top), change `GRAPHIFY_VERSION` in `team/kit/scripts/graphify.sh` and this file, and re-sync.

## Setting up a repo

`scripts/sync-team.sh <repo>` copies `graphify.sh`, `graphify-session.sh`, the lock file, this standard and `.graphifyignore` (once), and adds `graphify-out/` to `.gitignore`. Then, once per repo, by hand:

1. Merge these into `.claude/settings.json` (keep the repo's other hooks and env):

```json
{
  "env": { "GRAPHIFY_BACKEND": "none", "GRAPHIFY_QUERY_LOG_DISABLE": "1" },
  "hooks": {
    "SessionStart": [
      { "matcher": "startup|resume|clear", "hooks": [ { "type": "command", "command": "bash \"${CLAUDE_PROJECT_DIR}/scripts/graphify-session.sh\"", "timeout": 10 } ] }
    ]
  }
}
```

2. Add this block to the repo's `CLAUDE.md` (or `AGENTS.md`):

```markdown
## Code graph

A code graph is built at session start into `graphify-out/` (offline, gitignored; `standards/CODE-GRAPH.md`). When `graphify-out/graph.json` exists:

- To find code across the repo, `bash scripts/graphify.sh query "<question>"` names the files and lines that matter in far fewer tokens than grep-and-read rounds. For one symbol use `explain "<name>"`; for how two connect, `path "<A>" "<B>"`; for what a change breaks, `affected "<name>"`. Grep and Read are fine when you already know where to look.
- Mention it in prompts for subagents that explore code.
- After changing code, run `bash scripts/graphify.sh update .` before the next graph query.
- No graph yet (see `graphify-out/session-build.log`): work as usual. Never commit `graphify-out/`, and never run graphify except through `scripts/graphify.sh`.
```

## Machines

- **Cloud sessions:** nothing to set up. The hook installs graphify on first start (background). The environment must allow pypi.org and files.pythonhosted.org. Where no Python 3.11.5-3.14 is installed, uv downloads a checksum-verified managed Python from github.com, so allow that too.
- **The owner's PC:** install uv once (`winget install astral-sh.uv`). The PC has Python 3.10, so the first session start has uv download Python 3.12 (github.com) and then installs graphify. Hooks run in Git Bash like the other repo hooks.

## Checks

- `team/kit/scripts/tests/test-graphify.sh` (run by `scripts/check-kit.sh`, with a stub graphify) proves: the lock file pins the version with hashes; the wrapper refuses other subcommands and backend, model, API and output flags, allows only `update .`, and passes the offline settings; the session hook exits 0 at once; builds run one at a time, respect `GRAPHIFY_DISABLE` and leave nothing for Git to commit; no link at or inside `graphify-out` is written through.
- Real 0.9.126, checked by hand on 2026-12-05 inside a no-network sandbox (`unshare -rn`): `update .`, `query` and `explain` ran on a small repo, wrote nothing outside `graphify-out/` and left `~/.cache` unchanged. The wheels-only install was checked through both the uv and the pip paths.
- Real 0.9.127, checked on 2026-12-10: release notes read and the wheel diff from 0.9.126 adds no network calls (new terse subcommands (`def`, `callers` and others; `callers` runs local `rg`) stay outside the wrapper's allowlist, and the kit test pins their refusal); installed through the uv path, then `update .`, `query` and `--version` ran on trading-agent inside `unshare -rn` and left `~/.cache` unchanged.
