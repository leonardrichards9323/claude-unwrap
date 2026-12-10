# The Home Repo

This is the home base for every agent working for the owner. Start sessions here. Code and client work live in their own repos and folders, reached through the pointers below.

## How we work

- **Building blocks first.** Every design reuses or extends a block in `blocks/` before anything new is built. A new block is earned only when a second product needs it (one adapter = hypothetical seam, two = real seam). Read `blocks/README.md` before designing anything.
- **Grill first.** Whenever the owner's decisions are needed, on a project or any part of one, the first step is the `grill-first` skill: visual question boxes with `grill-with-ui` (recommended answer first), on their PC or through Remote Control, with decision cards as the cloud fallback (the owner, 2026-12-06). Non-trivial work then goes to `to-spec` and `to-tickets`. Small work with no open decisions goes straight to building.
- **Software is built by the team.** Code changes follow `team/TEAM.md`: one ticket per fresh cloud session, gates on every pull request, a separate review and security review, and the owner merges (ADR 0013).
- **Speak the glossary.** Use the terms in `GLOSSARY.md` exactly, in chat, docs, prompts and code. Hard-to-reverse decisions live in `docs/adr/`; do not re-litigate them without new evidence.
- **Smart zone.** The session limit is enforced by settings, not by agents: `autoCompactWindow: 240000` in `~/.claude/settings.json` (set 2026-11-29) compacts any local session at 240k tokens. Agents cannot see their own token count, so do not rely on judging it. Keep sessions small by design: hand exploration and per-item work to subagents with a fresh context, and size each ticket to fit one fresh session.
- **Subagents earn their place.** A fresh subagent starts at ~60k tokens (measured 2026-11-29). Spawn one only when (a) the main session would carry context it never needs again, (b) independent jobs run side by side and are thrown away, or (c) a job needs different tools. Use a fork when the job needs what this session knows, and Explore for searches. Steps that depend on each other stay in the main session. Reviews stay separate: use the `code-reviewer` and `security-reviewer` agent types (read-only, in `.claude/agents/`, copied from `team/kit/`), never general-purpose. Check every subagent's answer against the real files before acting on it.
- **Effort.** Medium by default. High only for verification, open-web research and debugging. Routine runs (scans, reports, inbox triage) on Sonnet; design work on Opus.
- **Find code through the graph.** Every software repo has a code graph (graphify, `standards/CODE-GRAPH.md`), built offline at session start into the gitignored `graphify-out/`. When `graphify-out/graph.json` exists, `bash scripts/graphify.sh query "<question>"` (`team/kit/scripts/graphify.sh` here) names the files and lines behind a question in far fewer tokens than grep-and-read rounds: use it when finding code across a repo, and mention it in prompts for subagents that explore code. Grep and Read are fine when you already know where to look. Run `update .` after changing code. Never run graphify any other way. Every new software project gets this setup from `scripts/sync-team.sh` on day one.
- **Determinism wins.** If a script, formula or rule can do a step identically every time, use it instead of an agent. Mechanical mistakes become checks in `standards/CHECKS.md`; judgement calls become rules in `standards/REVIEW_STANDARDS.md`.
- **One-way doors get a human.** Anything that sends, publishes, deletes, spends or contacts a customer is a one-way door: the owner approves it. Two-way doors with a small blast radius can proceed.
- **You Should Know.** The heads-up side agent should flag: costs and token spend, one-way doors (send, publish, delete, spend, contact), and anything that contradicts `GLOSSARY.md` or an ADR.
- **Design gate.** Anything with a user interface (a screen, mockup, artifact, dashboard, deck, theme) is built and checked with the `ui-design` and `ux-design` skills, and a pull request that changes UI passes a design review before it merges: P0 and P1 findings block (decided 2026-11-28). Pull requests get the Design reviewer (`team/kit/.claude/agents/design-reviewer.md`). Work shown in chat is built with the same skills and checked by looking at its own rendered screenshots before the owner sees it; no separate review subagent and no `Design check` line (2026-12-09, unhobbling audit).
- **UX review gate.** Any project, ticket or chat that has a GUI or is about to build one gets a UX review (`ux-design` skill, section 8) that says CLEARED before it leaves the prototype or design phase: no UI tickets are cut, no UI build starts and nothing is shown as final until then. The review runs on the rendered prototype or mockup at 390, 1440 and 3440 px, walks all 13 UX gates including behavioural design and the respect line (no dark patterns), and is written down (`docs/audits/ux/` in a repo, the spec or the chat otherwise). In a repo the Design reviewer clears it; in a chat the session does, gate by gate (the owner, 2026-12-10).
- **Write history.** The wiki records dated claims. Never write "currently" without a date.

## Map

- `GLOSSARY.md`: domain language
- `docs/adr/`: decision records
- `blocks/`: the block catalog, one file per block with its interface
- `products/`: each product as a composition of blocks
- `standards/`: `CHECKS.md` (deterministic) and `REVIEW_STANDARDS.md` (judgement, read by reviewers); `CODE-GRAPH.md` (the graphify code graph every software repo gets)
- `team/kit/.claude/skills/ui-design/` and `ux-design/`: the design standard (UI craft and AI tells, UX heuristics and gates), used by builders and the Design reviewer
- `skills/adapted/`: process skills (grill-first, block-design, build-flow, feedback-to-skill-loop, handoff, writing-for-agents, wiki-keeper)
- `wiki/`: dated history, open questions, working log
- `projects/`: instructions to paste into claude.ai Projects
- `mods/`: approved Claude Code mods (pinned reviewed copies, install plan, custom mod specs); `.claude-plugin/marketplace.json` makes this repo the install source
- `team/`: the agent engineering team: `TEAM.md` (roles, flow, brakes) and `kit/` (skills, gates and templates copied into every code repo by `scripts/sync-team.sh`)
- `skills/vendor/grill-with-ui/`: pinned, reviewed copy of Jason Ku's grill-with-ui (see `PINNED.md`), run by `grill-first`.
- `skills/vendor/mattpocock/`: pinned, reviewed copy of Matt Pocock's engineering skills (see `PINNED.md`), including grilling, domain-modeling, to-spec, to-tickets and retro. Grilling, domain-modeling and retro are installed here in `.claude/skills/`. To-spec and to-tickets run in the target code repo, where `scripts/sync-team.sh` installs them.
- `standards/SECURITY.md`: the security standard every pull request is reviewed against
- `SETUP.md`: the setup manifest, one row for everything this setup is made of; `scripts/setup-install.sh` and `scripts/setup-check.sh` install and check it, and the `setup-from-zero` skill in `skills/library/` walks a fresh account through it (ADR 0022). No setup change merges without its row

## Other repos and folders

Format: `<name> (<what it is>): <path>. Clone from <remote> if missing.`

- <project> (<what it is>): <path>. Clone from <remote> if missing.

## Style

Plain English. Regular hyphens, never em dashes (CI enforces this).
