# Skill library

Seven skills that let the owner's Claude setup be rebuilt on a fresh account or handed to someone else. Written 2026-11-26. Each is `skills/library/<name>/SKILL.md` (frontmatter `name` and `description`, under 90 lines) with a single-file copy in `export/<name>.md`.

| Skill | When to use | One line |
|---|---|---|
| `setup-from-zero` | New account, new machine, or setting up a team member | Holds no facts: runs `scripts/setup-install.sh`, walks the person through their rows of `SETUP.md`, runs `scripts/setup-check.sh` until clean (ADR 0022) |
| `video-to-lessons` | They paste a video or Short link | Metadata and transcript, claims checked against primary sources, four-part verdict |
| `vet-before-install` | Before using any plugin, skill, mod or MCP | Pin the SHA, read every hook, give a verdict in the `mods/reviews/` format |
| `lead-a-parallel-build` | A build with 3 or more tickets run by subagents | Clean worktree, shared formats first, disjoint files, lead commits, fresh review, one pull request |
| `claude-code-mods` | Building or debugging a theme, pane, widget or command | Traps from the desktop app, checked against their mods |
| `cloud-routines` | Creating or changing scheduled cloud agents | One-line prompt pointing at a repo file; change by pull request |
| `house-design` | Any interface or screen | Free open-source stack, own tokens, four-input briefs, states, accessibility, screenshot proof |

## Install

- **Claude Code**: copy the folders into `~/.claude/skills/` (user scope), or into a repo's `.claude/skills/` so cloud sessions load them (cloud sessions read only committed repo content). `scripts/sync-team.sh` does not copy this folder; add it by hand or extend the script.
- **claude.ai chat**: Claude cannot upload skills (checked 2026-11-26). Open the skill's settings page, choose "Upload new version" and pick one file from `export/`. It accepts a single `.md`, not a zip. Each export is self-contained: references to repo files are pointers for a Claude Code session, so tell the chat which part you need.

## Where the rest lives

`learn`, the role files (`planner`, `builder`, `tester`, `code-reviewer`, `security-reviewer`, `merger`, `learner`), the routines and the work graph live in `team/kit/` and reach each code repo through `scripts/sync-team.sh`. See ADR 0011.

Proposed edits to existing skills are in `PROPOSED-CHANGES.md` (not applied).
