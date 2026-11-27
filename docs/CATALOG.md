# Catalog: every component, with source, licence and verdict

Checked 2026-11-27 unless a row says otherwise. Re-check a row before relying on it. A pinned commit is the one reviewed; update it only after reviewing the diff (`vet-before-install`).

## Shipped in this repo

| Item | Where | Source | Licence | Verdict |
|---|---|---|---|---|
| unwrap plugin: skills, role agents, correction hook | `plugins/unwrap/` | this repo | MIT | use as is |
| Home Repo template | `templates/home-repo/` | this repo; kit scripts generalised from a working setup, with tests under `team/kit/scripts/tests/` | MIT | use as is; fill placeholders from the interview |
| Profiles, code-repo template | `templates/` | this repo | MIT | proposals, confirmed in the Map |
| blast-radius | `mods/blast-radius` | anthropics/claude-code-playground, commit 569c528 (reviewed 2026-11-22) | Apache-2.0 (`mods/LICENSE-anthropic-playground`) | use as is: plain code, no network, no model calls |
| token-weather | `mods/token-weather` | anthropics/claude-code-playground, 569c528 | Apache-2.0 | use as is: reads usage figures only |
| replay-theater | `mods/replay-theater` | anthropics/claude-code-playground, 569c528 | Apache-2.0 | use as is |
| savvy-progress | `mods/savvy-progress` | JohnnyVizz/claude-kit, c871c15 | MIT | use as is: no network found |
| cache-tax | `mods/cache-tax` | karanb192/cache-tax v2.4.2, 535ff33 | MIT | use as is, set Auto keepwarm OFF: keepwarm pings are model requests |
| agent-graph | `mods/agent-graph` | written for the source setup, 2026-11-26 | MIT | use as is: pane only, no network, no model calls |
| retro-band | `mods/retro-band` | written for the source setup, 2026-11-22; tests in `tests/` | MIT | use as is; one Haiku call only when the plain-rule classifier is unsure |
| session-ledger | `mods/session-ledger` | written for the source setup, 2026-11-22; tests in `tests/` | MIT | use as is: no model calls, writes one line to `wiki/log.md` |
| correction capture hook | `plugins/unwrap/scripts/capture-correction.sh` and the kit's `corrections/` | written for the source setup, 2026-11-26, reviewed against claude-reflect and hookify | MIT | use as is: bash only, no model calls, secret filter, 500-character cap |

## Referenced, installed from upstream after vetting (not copied here)

| Item | Upstream | Licence | Pinned commit (source setup) | Why | Notes |
|---|---|---|---|---|---|
| Superpowers | github `obra/superpowers` (marketplace `superpowers-dev`) | see repo | v7.0.0, bb92a77741419a4ab5f06e711a283343f1ada0c3 (installed 2026-10-16) | process discipline: brainstorming, writing-plans, tdd, systematic-debugging, subagent-driven-development, verification-before-completion, writing-skills | markdown skills plus a session-start hook that injects its intro skill |
| Matt Pocock's skills | github `mattpocock/skills` | MIT | 6f7f7831a625f040a8e06a0e7954826b87ce775a (reviewed 2026-11-25) | grilling, grill-me, grill-with-docs, to-spec, to-tickets, implement, implement-spec, tdd, code-review, pr, retro, research, triage, wizard, diagnosing-bugs, domain-modeling, codebase-design, writing-for-agents, handoff, teach, to-questionnaire, wait-what | instruction text only; two bash templates run by a human; vendor into the Home Repo with `scripts/vendor-skills.sh` so cloud sessions see them; `setup-matt-pocock-skills` and `ask-matt` are left out by the sync |
| Anthropic official skills | github `anthropics/skills` | see each skill's LICENSE.txt | pin at install | docx, xlsx, pptx, pdf, doc-coauthoring, internal-comms, mcp-builder, claude-api, frontend-design, theme-factory | markdown plus scripts for document formats; read scripts before use |
| Official plugin marketplace | github `anthropics/claude-plugins-official` | Apache-2.0 | 0fbfda5a91f4adc311daca25acc99132f40f0b6e (reviewed 2026-11-26) | hookify (rule-file hooks), claude-md-management, and more | hookify: use its rule-file format for `hook` lessons; on Windows its hooks need `python3` to resolve; claude-md-management: avoid, writes into CLAUDE.md |
| Claude Code workflows | github `wshobson/agents` (marketplace `claude-code-workflows`) | see repo | 044b4b21f083948e69ec878a7b07c8d0951a6ffa (installed 2026-10-16) | agent-teams, agent-orchestration, llm-application-dev, startup-business-analyst and other packs | large; install only the packs a goal needs |
| Marketing skills | github `coreyhaines31/marketingskills` | see repo | pin at install | copywriting, cold-email, prospecting, seo-audit, ai-seo, content-strategy, social, offers, pricing, lead-magnets, free-tools, video | markdown with references folders; proposed by the marketing-agency profile |
| Context engineering skills | github `muratcankoylan/Agent-Skills-for-Context-Engineering` | see repo | pin at install | multi-agent patterns, memory systems, context compression and optimization, evaluation, harness engineering, tool design, long-horizon prompting | for people building agent systems |
| n8n skills | github `czlonkowski/n8n-skills` | see repo | pin at install | building n8n workflows and agents through the n8n MCP | only with the n8n MCP server; for people who automate for clients |
| Emil Kowalski's skills | github `emilkowalski/skills` | MIT | pin at install | pick-ui-library, design, animation review, worst-case data, taste capture | markdown only; proposed by the designer profile |
| last30days | github `mvanhorn/last30days-skill` | see repo | v3.28.0, 0341304f8ecb307ca0a939e48ecd002761ef23b2 | recent-web research skill | optional; vet its scripts |
| Built-in You Should Know mod | `cc-plugin-you-should-know@builtin` | Anthropic | n/a | flags costs, one-way doors and contradictions | enable with `/plugin enable cc-plugin-you-should-know@builtin` |
| Docs MCP (for example context7) | MCP registry | per server | pin at install | current library docs instead of memory | proposed by the app-developer profile |

## Seen and not adopted (with the reason)

| Item | Reason |
|---|---|
| claude-reflect | Writes every correction into `CLAUDE.md` (sprawl) and calls a model on short prompts. Its pattern list and deny-list idea live on in the capture hook. |
| claude-md-management | Reflects only when asked, output goes into `CLAUDE.md`. The lessons ledger covers the need. |
| Token-saving mod packs that call a model on every prompt or every subagent spawn | Useful ideas (input routing, effort suggestion, model routing, cache clock, handoff at a token count) but each spends tokens silently or changes effort behind the person's back; some store full prompt text on disk. Propose only through Discover with the cost stated, never by default. |
| Terminal browser mods with telemetry on by default | The desktop app has a browser pane; telemetry is a finding. |
| Impeccable and other installers that run `npx` scripts | Scripts need a code review before any use. |
| Agent teams (experimental multi-agent mode) | Not meant to run unattended (checked 2026-11-26). The work graph uses plain subagents. |

## How to add a row

Run `vet-before-install`, write the review in `docs/reviews/`, then add the row here with the full SHA, licence, last push date and verdict. A row without a SHA is not pinned.
