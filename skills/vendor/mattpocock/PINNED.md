# Matt Pocock's skills: pinned copy

- Upstream: https://github.com/mattpocock/skills (MIT, see LICENSE)
- Commit: 6f7f7831a625f040a8e06a0e7954826b87ce775a (2026-11-25)
- Copied: `skills/engineering/` and `skills/productivity/` unchanged. Not copied: `skills/in-progress/`, `skills/misc/`.

## Review (2026-11-25)
- Read in full: implement, tdd, code-review, pr, research, to-spec, to-tickets, retro, grilling, grill-with-docs, wait-what, triage, setup-matt-pocock-skills and its tracker docs, plus `in-progress/software-factory` (used for the team design, not copied).
- Scanned for scripts and network use, not read line by line: diagnosing-bugs, domain-modeling, codebase-design, wizard, improve-codebase-architecture, prototype, wayfinder, implement-spec, handoff, teach, to-questionnaire, writing-for-agents, grill-me, ask-matt.
- Findings: instruction text only. Two shell templates (`diagnosing-bugs/scripts/hitl-loop.template.sh`, `wizard/template.sh`) are run by a human, prompt for input, and call only `gh secret set` and the system URL opener. `improve-codebase-architecture` writes an HTML report that loads Tailwind and Mermaid from public CDNs when opened in a browser.

## How they are used
`scripts/sync-team.sh` copies them into each code repo's `.claude/skills/`, leaving out `setup-matt-pocock-skills` and `ask-matt` (the kit's `docs/agents/*.md` replaces the setup step) and the `agents/openai.yaml` files (not used by Claude Code).

Where a skill tells the agent to use `gh issue` or `gh pr`, the repo's `docs/agents/issue-tracker.md` overrides it with `gh api` calls, because cloud sessions only allow `gh api`.

## Updating
Clone upstream, review the diff since the pinned commit, replace the two folders, update this file, re-sync each code repo.
