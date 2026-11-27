# Profile: generic (the baseline)

Everything here is proposed to the person in the Map and confirmed or changed before install.

## Operating model
- One private Home Repo (the template), with `AGENTS.md`, glossary, decisions, standards, lessons, wiki, team kit.
- Model and effort defaults from ADR 0001. Stay inside the plan.
- The work graph and the learning loop, run by hand first; scheduled routines after the first week if wanted.
- A human merges agent-written code (ADR 0003).

## Roles on day one
Planner, Builder, Code reviewer, Learner, Chief of staff. Tester, Security reviewer and Merger join as soon as there is a code repo with tests. Researcher joins when a decision needs vendor facts.

## Packs (all vetted and pinned)
- Superpowers (`obra/superpowers`): brainstorming, writing-plans, tdd, systematic-debugging, subagent-driven-development, verification-before-completion, writing-skills.
- Matt Pocock's skills (`mattpocock/skills`): grilling, grill-me, grill-with-docs, to-spec, to-tickets, implement, tdd, code-review, pr, retro, research, wizard, writing-for-agents, handoff, wait-what.
- Anthropic's official skills (`anthropics/skills`): docx, xlsx, pptx, pdf, doc-coauthoring, internal-comms, mcp-builder, claude-api.
- The `unwrap` plugin's own standing skills: build-flow, delegate, learn, house-design, vet-before-install, writing-for-agents, handoff, wiki-keeper, block-design, daily-brief, security-review, verify-release, cloud-routines, video-to-lessons.

## Mods (Claude Code only)
token-weather (context meter), blast-radius (holds risky deletes and force pushes), savvy-progress (subagent panel with model and cost), agent-graph (live agent tree), cache-tax (cold-cache cost warning, keepwarm OFF), replay-theater (edit replay), retro-band (correction to lesson), session-ledger (working log), the built-in You Should Know mod.

## Access
Git host login, Home Repo folder, folder access for live projects, the browser extension only if a goal needs websites, connectors only for goals that use them, keys in a secret store.

## Dashboards
The daily brief; token-weather and savvy-progress in every Claude Code session; the `lessons/` ledger and `wiki/log.md` as the written record.

## First real task
Something under an hour that the person did by hand last week, run through grill, three-line spec, build by a subagent, fresh-context review, their merge, then the first lesson.
