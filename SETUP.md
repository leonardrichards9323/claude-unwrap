# Setup manifest

Everything the owner's build and dev setup is made of, one row per item, so a fresh Claude account, a new computer or a new team member can rebuild it from this repo alone. Decision record: ADR 0022.

**To install on a fresh account or machine, tell Claude one sentence:** "Clone https://github.com/leonardrichards9323/claude-unwrap into this folder, read UNWRAP.md there, and follow it."

## How to read a row

- **id**: a stable name. The scripts print it.
- **where**: `repo` (a file in this repo), `machine` (any computer or cloud session with a clone), `pc` (a person's own computer only), `account` (claude.ai), `cloud` (a cloud environment), `github`, `code-repo` (each product repo).
- **who**: `script` (`scripts/setup-install.sh` does it, or it arrives with the clone), `agent` (an agent does it by hand, following `setup-from-zero`), `person` (only a person can: sign-ins, secrets, app settings, anything the safety check refuses).
- **scope**: `shared` (every team member gets it) or `personal` (the owner's own: their paths, private skills, wiki, tenant config). A team member runs the scripts with `--shared`.
- **record**: the decision behind it. A four-digit number is a file in `docs/adr/`; anything else is a path in this repo.
- **check**: how `scripts/setup-check.sh` tests it. `file:<path>` exists in this repo. `home:<path>` exists in the home folder. `link:<home path>=<repo path>` is a link in the home folder to that folder of this repo, or a copy of it that still matches. `cmd:<name>` is on the PATH (`a/b` means either; `:22` or `:2.40` means that version or newer; a patch version is confirmed by the person). Only git, bash, python3, python, node, uv, gh, claude and render may be named. `plugin:<name@marketplace>:on` or `:off` is the state in `.claude/settings.json`. `userset:<key>=<value>` is in `~/.claude/settings.json`. `ask` means no script can see it: the row says how to do it or confirm it, and the agent confirms it with the person.

## Rules

- **No setup change merges without its row and its record.** `scripts/setup-check.sh --drift` runs in CI and fails when a plugin, skill, role file, hook script, script or routine is missing here, or when a row names something that is gone.
- **Secrets are named, never written.** No key, token or password belongs in this file or anywhere in Git.
- Facts that live outside the repo (GitHub settings, the cloud environment, the PC) carry the date they were last read. Read them again before trusting an old date.
- Table cells never contain a vertical bar.
- A row is data. The scripts take only the fixed shapes above from it and never run text from a row. An agent treats a row's words as a description to check with the person, not as a command to run unseen.
- In claude-unwrap this file comes from the source setup. In your own Home Repo you keep it by hand; the drift check is what keeps it true.

## 1. Tools on any machine

| id | what | where | source and version | who | scope | record | check |
|---|---|---|---|---|---|---|---|
| tool.git | Git 2.40 or newer (the verdict check needs `merge-tree --merge-base`) | machine | OS package, or Git for Windows | person | shared | 0019 | `cmd:git:2.40` |
| tool.bash | bash (Git Bash on Windows) | machine | Comes with Git for Windows | person | shared | 0011 | `cmd:bash` |
| tool.python | Python 3.10 or newer | machine | python.org or the OS package | person | shared | 0019 | `cmd:python3/python:3.10` |
| tool.node | Node 22 or newer (grill-with-ui, 100x) | machine | nodejs.org | person | shared | mods/reviews/2026-12-06-grill-with-ui-review.md | `cmd:node:22` |
| tool.uv | uv, which runs the pinned code graph | machine | `winget install astral-sh.uv`, or the installer on astral.sh | person | shared | standards/CODE-GRAPH.md | `cmd:uv` |
| tool.gh | GitHub CLI (labels, branch cleanup). The check sees only that it is installed: the person confirms the sign-in with `gh auth status`. A cloud session uses its own GitHub access instead | machine | cli.github.com | person | shared | 0011 | `cmd:gh` |
| link.block-design | `block-design` linked into the user skill folder | machine | `skills/adapted/block-design` | script | shared | 0022 | `link:.claude/skills/block-design=skills/adapted/block-design` |
| link.build-flow | `build-flow` linked into the user skill folder | machine | `skills/adapted/build-flow` | script | shared | 0022 | `link:.claude/skills/build-flow=skills/adapted/build-flow` |
| link.feedback-to-skill-loop | `feedback-to-skill-loop` linked into the user skill folder | machine | `skills/adapted/feedback-to-skill-loop` | script | shared | 0022 | `link:.claude/skills/feedback-to-skill-loop=skills/adapted/feedback-to-skill-loop` |
| link.grill-first | `grill-first` linked into the user skill folder | machine | `skills/adapted/grill-first` | script | shared | 0022 | `link:.claude/skills/grill-first=skills/adapted/grill-first` |
| link.handoff | `handoff` linked into the user skill folder | machine | `skills/adapted/handoff` | script | shared | 0022 | `link:.claude/skills/handoff=skills/adapted/handoff` |
| link.wiki-keeper | `wiki-keeper` linked into the user skill folder | machine | `skills/adapted/wiki-keeper` | script | shared | 0022 | `link:.claude/skills/wiki-keeper=skills/adapted/wiki-keeper` |
| link.writing-for-agents | `writing-for-agents` linked into the user skill folder | machine | `skills/adapted/writing-for-agents` | script | shared | 0022 | `link:.claude/skills/writing-for-agents=skills/adapted/writing-for-agents` |
| link.grill-with-ui | `grill-with-ui` linked into the user skill folder | machine | `skills/vendor/grill-with-ui` | script | shared | mods/reviews/2026-12-06-grill-with-ui-review.md | `link:.claude/skills/grill-with-ui=skills/vendor/grill-with-ui` |

## 2. A person's own computer

Read on the owner's PC, 2026-12-07.

| id | what | where | source and version | who | scope | record | check |
|---|---|---|---|---|---|---|---|
| tool.claude | Claude Code 2.1.287 or newer (mods need it), signed in. The check tests 2.1; the person confirms the rest with `claude --version` | pc | claude.ai/code | person | shared | mods/README.md | `cmd:claude:2.1` |
| pc.plugins-installed | The plugins in section 4 installed: open Claude Code in this repo, trust the folder, accept the marketplace and plugin prompts, then `/plugin` shows each one | pc | `.claude/settings.json` in this repo | person | shared | mods/README.md | `ask` |
| pc.user-deny-rules | Deny rules in `~/.claude/settings.json`, last read 2026-11-29: `Read(~/.claude/.credentials.json)`, `Read(**/.env)`, `Read(**/.env.*)`, `Bash(git push --force*)`, `Bash(git push -f*)`, `Bash(git reset --hard*)`, `Bash(rm -rf /*)`, `Bash(gh repo delete*)` | pc | setup audit 2026-11-29, finding 7 | person | shared | 0022 | `ask` |
| pc.user-ask-rules | Ask rules in `~/.claude/settings.json`, last read 2026-11-29: `Bash(git push*)`, `Bash(gh pr merge*)`, `Bash(npm publish*)`, `Bash(vercel*)` | pc | setup audit 2026-11-29, finding 7 | person | shared | 0022 | `ask` |
| pc.option.cache-tax | `/plugin configure cache-tax@home-mods`: Auto keepwarm off (options are per user, per machine) | pc | mods/README.md | person | shared | mods/README.md | `ask` |
| pc.compact-window | `autoCompactWindow: 240000` in `~/.claude/settings.json`: any local session compacts at 240k tokens | pc | AGENTS.md, Smart zone | script | shared | 0022 | `userset:autoCompactWindow=240000` |
| pc.100x | 100x-engineer-skill 0.1.6, cloned to `~/tools/100x-engineer-skill` at commit c14a9a6d9400f3e09e4595332f3e416475c60837, then `node bin/100x.mjs install --also claude`. Claude Code's safety check refuses this install to an agent, so the person runs it. Never `100x helper setup` or `helper login`. Judge: Opus, never another vendor (ADR 0023) | pc | github.com/DeadInternetStudios/100x-engineer-skill, pinned commit | person | shared | mods/reviews/2026-12-07-100x-and-pstack-review.md | `home:tools/100x-engineer-skill` |
| pc.tokeneconomizer | On trial until 2026-12-26: TokenEconomizer 0.1.0, cloned to `~/tools/TokenEconomizer` at commit 7993da53b42288263e2837c96707a2fc30f90066, then `claude plugin marketplace add ~/tools/TokenEconomizer` and `claude plugin install tokeneconomizer@tokeneconomizer`. The person runs the install. Settings: `toolprune=propose`, micro-skills off, history import off, loop guard on. It learns nothing in a cloud session | pc | github.com/microsoft/TokenEconomizer, pinned commit | person | shared | mods/reviews/2026-12-07-tokeneconomizer-review.md | `home:tools/TokenEconomizer` |
| pc.prototypes | `~/prototypes`, the only folder 100x is used in | pc | made by the install script | script | shared | 0021 | `home:prototypes` |

## 3. This repo: rules, standards and settings

| id | what | where | source and version | who | scope | record | check |
|---|---|---|---|---|---|---|---|
| repo.agents-md | `AGENTS.md`, the rules every agent reads first | repo | this repo | script | shared | 0022 | `file:AGENTS.md` |
| repo.glossary | `GLOSSARY.md` | repo | this repo | script | shared | 0022 | `file:GLOSSARY.md` |
| repo.adr | Decision records | repo | this repo | script | shared | 0022 | `file:docs/adr` |
| repo.standards | Standards: checks, code graph, gates, review, security | repo | this repo | script | shared | 0011 | `file:standards` |
| repo.team | `team/TEAM.md`, how the team works | repo | this repo | script | shared | 0013 | `file:team/TEAM.md` |
| repo.settings | Project settings: plugins, the marketplace, Impeccable and graphify switches, 7 hooks, 23 deny rules (no force push, no push to main, no merge, no reading `.env` or keys) | repo | this repo | script | shared | 0022 | `file:.claude/settings.json` |
| repo.marketplace | The `home-mods` plugin marketplace: points only at reviewed copies in `mods/` | repo | this repo | script | shared | mods/README.md | `file:.claude-plugin/marketplace.json` |
| repo.ci | CI for this repo: kit checks, text checks, this manifest's drift check, audit of the graphify lock file | repo | this repo | script | shared | 0011 | `file:.github/workflows/checks.yml` |
| repo.labels | The team's GitHub labels as data | repo | this repo | script | shared | 0011 | `file:team/kit/labels.tsv` |
| repo.stations-template | Template for each code repo's `stations.md` | repo | this repo | script | shared | 0011 | `file:team/kit/stations.template.md` |
| repo.workflow | The work graph workflow | repo | this repo | script | shared | 0011 | `file:team/kit/.claude/workflows/work-graph.js` |
| repo.corrections-readme | How corrections are captured for the Learn station | repo | this repo | script | shared | mods/reviews/2026-11-26-corrections-capture-review.md | `file:team/kit/corrections/README.md` |
| repo.corrections-hook | The correction capture hook script | repo | this repo | script | shared | mods/reviews/2026-11-26-corrections-capture-review.md | `file:team/kit/corrections/capture-correction.sh` |
| repo.wiki | The wiki and working log | repo | this repo | script | shared | 0022 | `file:wiki` |
| repo.products | Product pages and tenant notes | repo | this repo | script | shared | 0022 | `file:products` |
| repo.projects | Prompts of the owner's claude.ai projects | repo | this repo | script | shared | 0022 | `file:projects` |

## 4. Plugins and mods

State is what `.claude/settings.json` says. `on` and `off` here must match it.

| id | what | where | source and version | who | scope | record | check |
|---|---|---|---|---|---|---|---|
| plugin.blast-radius | Holds risky deletes and force-pushes and shows what they would change | repo | `mods/vendor/blast-radius` | script | shared | mods/README.md | `plugin:blast-radius@home-mods:on` |
| plugin.token-weather | Context-window meter above the prompt | repo | `mods/vendor/token-weather` | script | shared | mods/README.md | `plugin:token-weather@home-mods:on` |
| plugin.replay-theater | Replays each file edit Claude made in the last turn | repo | `mods/vendor/replay-theater` | script | shared | mods/README.md | `plugin:replay-theater@home-mods:on` |
| plugin.savvy-progress | Progress bar and subagent panel | repo | `mods/vendor/savvy-progress` | script | shared | mods/README.md | `plugin:savvy-progress@home-mods:on` |
| plugin.cache-tax | Warns before a cold-cache send; option Auto keepwarm must be off | repo | `mods/vendor/cache-tax` | script | shared | mods/README.md | `plugin:cache-tax@home-mods:on` |
| plugin.cc-plugin-you-should-know | Built-in You Should Know mod | repo | `built in` | script | shared | mods/README.md | `plugin:cc-plugin-you-should-know@builtin:on` |
| plugin.retro-band | The owner's own band mod | repo | `mods/custom/retro-band` | script | shared | mods/README.md | `plugin:retro-band@home-mods:on` |
| plugin.impeccable | Design audit gate, version 4.11.1, hooks left out | repo | `mods/vendor/impeccable` | script | shared | mods/reviews/2026-11-28-impeccable-review.md | `plugin:impeccable@home-mods:on` |

## 5. Roles (agent files)

| id | what | where | source and version | who | scope | record | check |
|---|---|---|---|---|---|---|---|
| role.builder | Builder (Bubba, Skeeter or Cooter) | repo | this repo | script | shared | 0013 | `file:team/kit/.claude/agents/builder.md` |
| role.code-reviewer | Code reviewer (Earl Pickens) | repo | this repo | script | shared | 0013 | `file:team/kit/.claude/agents/code-reviewer.md` |
| role.design-reviewer | Design reviewer (Loretta Pruett) | repo | this repo | script | shared | 0013 | `file:team/kit/.claude/agents/design-reviewer.md` |
| role.learner | Learner (Randy Coots) | repo | this repo | script | shared | 0013 | `file:team/kit/.claude/agents/learner.md` |
| role.merger | Merger (Tex Hammersmith) | repo | this repo | script | shared | 0013 | `file:team/kit/.claude/agents/merger.md` |
| role.planner | Planner (Chet Buckley grills and writes the spec, Duke Hollister maps blocks, writes the threat model and cuts tickets) | repo | this repo | script | shared | 0013 | `file:team/kit/.claude/agents/planner.md` |
| role.security-reviewer | Security reviewer (Buck Thunderbolt) | repo | this repo | script | shared | 0013 | `file:team/kit/.claude/agents/security-reviewer.md` |
| role.tester | Tester (Dewey Plunkett) | repo | this repo | script | shared | 0013 | `file:team/kit/.claude/agents/tester.md` |
| role.verifier | Verifier (Darlene Pruitt) | repo | this repo | script | shared | 0019 | `file:team/kit/.claude/agents/verifier.md` |
| home-role.code-reviewer | Code reviewer (Earl Pickens) (Home Repo copy) | repo | this repo | script | shared | 0013 | `file:.claude/agents/code-reviewer.md` |
| home-role.security-reviewer | Security reviewer (Buck Thunderbolt) (Home Repo copy) | repo | this repo | script | shared | 0013 | `file:.claude/agents/security-reviewer.md` |

## 6. Kit skills and Home Repo skills

Kit skills reach each code repo through `scripts/sync-team.sh`.

| id | what | where | source and version | who | scope | record | check |
|---|---|---|---|---|---|---|---|
| kit-skill.bakeoff | Build 2 or 3 competing versions of one thing in separate worktrees, judge them against a rubric, keep the best and graft in the strongest parts of the others | repo | this repo | script | shared | 0021 | `file:team/kit/.claude/skills/bakeoff` |
| kit-skill.daily-brief | Chief of staff | repo | this repo | script | shared | 0011 | `file:team/kit/.claude/skills/daily-brief` |
| kit-skill.gates | Run the three release-gate audits (design with Impeccable, security with Semgrep, slop with slop-check and the code linters) on the project or folder you are in, save the dated reports, and show what is green | repo | this repo | script | shared | standards/GATES.md | `file:team/kit/.claude/skills/gates` |
| kit-skill.interrogate | Adversarial pass on a change - agents try to break it, and only findings proven by a run count | repo | this repo | script | shared | 0021 | `file:team/kit/.claude/skills/interrogate` |
| kit-skill.learn | Learner at the Learn station | repo | this repo | script | shared | 0011 | `file:team/kit/.claude/skills/learn` |
| kit-skill.principles | The engineering principles the Builder, Planner, Tester and Code reviewer work by - shape before logic, small proven steps, root causes, tests that can fail, numbers explained | repo | this repo | script | shared | 0021 | `file:team/kit/.claude/skills/principles` |
| kit-skill.release | Release and operations | repo | this repo | script | shared | 0011 | `file:team/kit/.claude/skills/release` |
| kit-skill.run-next-ticket | Implementer entry point | repo | this repo | script | shared | 0011 | `file:team/kit/.claude/skills/run-next-ticket` |
| kit-skill.security-review | Security reviewer | repo | this repo | script | shared | 0011 | `file:team/kit/.claude/skills/security-review` |
| kit-skill.ui-design | Top-tier visual interface design - hierarchy, type, colour, space, layout, depth, motion, states - and how to avoid the patterns that make a screen look AI-generated or vibe coded | repo | this repo | script | shared | 0011 | `file:team/kit/.claude/skills/ui-design` |
| kit-skill.ux-design | Top-tier user experience design and usability review - jobs, flows, information architecture, navigation, forms, feedback, errors, empty states, writing, accessibility, and AI-assistant UX (drafts, review, trust) | repo | this repo | script | shared | 0011 | `file:team/kit/.claude/skills/ux-design` |
| kit-skill.verify | Verifier (QA) | repo | this repo | script | shared | 0011 | `file:team/kit/.claude/skills/verify` |
| home-skill.domain-modeling | Build and sharpen a project's domain model | repo | this repo | script | shared | 0022 | `file:.claude/skills/domain-modeling` |
| home-skill.grilling | Grill the user relentlessly about a plan, decision, or idea | repo | this repo | script | shared | 0022 | `file:.claude/skills/grilling` |
| home-skill.retro | Conduct a retrospective on a coding session | repo | this repo | script | shared | 0022 | `file:.claude/skills/retro` |

## 7. Skill library, account skill sources and pinned third-party skills

`skills/adapted` are linked into the user skill folder (section 1). `skills/library/export` holds the single files a person uploads to claude.ai.

| id | what | where | source and version | who | scope | record | check |
|---|---|---|---|---|---|---|---|
| skill.block-design | Design anything for the owner as plug-in building blocks | repo | this repo | script | shared | 0022 | `file:skills/adapted/block-design` |
| skill.build-flow | Take an idea from fuzzy to built for the owner - grill, spec, tickets, build, review, retro | repo | this repo | script | shared | 0022 | `file:skills/adapted/build-flow` |
| skill.feedback-to-skill-loop | Use in any workflow for the owner - when they give corrective feedback, when a run went sideways, or at the end of a multi-step session - to improve the environment (skills, checks, glossary, standards) so the next run is better, and propose the updated skill | repo | this repo | script | shared | 0022 | `file:skills/adapted/feedback-to-skill-loop` |
| skill.grill-first | First step whenever the owner's decisions are needed, on a project or any part of one | repo | this repo | script | shared | 0022 | `file:skills/adapted/grill-first` |
| skill.handoff | Compact the current session into a handoff file so a fresh agent, another tool, another folder or a colleague can continue | repo | this repo | script | shared | 0022 | `file:skills/adapted/handoff` |
| skill.wiki-keeper | Keep a dated wiki of durable knowledge for a long-running goal or product (decisions, recurring problems, user corrections, findings) | repo | this repo | script | shared | 0022 | `file:skills/adapted/wiki-keeper` |
| skill.writing-for-agents | How to write anything an agent reads - skills, AGENTS.md, project instructions, prompts inside products | repo | this repo | script | shared | 0022 | `file:skills/adapted/writing-for-agents` |
| library.claude-code-mods | Build or debug a mod for the Claude desktop app | repo | this repo | script | shared | 0022 | `file:skills/library/claude-code-mods` |
| library.cloud-routines | Create, change or audit the owner's scheduled cloud agents (routines on claude.ai) | repo | this repo | script | shared | 0022 | `file:skills/library/cloud-routines` |
| library.house-design | The owner's rules for any interface, screen or component an agent builds | repo | this repo | script | shared | 0022 | `file:skills/library/house-design` |
| library.lead-a-parallel-build | How a lead session builds a multi-ticket piece of work through parallel subagents without them colliding | repo | this repo | script | shared | 0022 | `file:skills/library/lead-a-parallel-build` |
| library.setup-from-zero | Rebuild the owner's whole Claude build setup on a fresh account, a new machine, or for a team member | repo | this repo | script | shared | 0022 | `file:skills/library/setup-from-zero` |
| library.vet-before-install | Source review of any plugin, skill, mod, MCP server or installer before the owner uses it | repo | this repo | script | shared | 0022 | `file:skills/library/vet-before-install` |
| library.video-to-lessons | Turn a video or Short link into verified lessons for the owner's setup | repo | this repo | script | shared | 0022 | `file:skills/library/video-to-lessons` |
| export.claude-code-mods | Upload file for the claude.ai account skill `claude-code-mods` | repo | this repo | script | shared | 0022 | `file:skills/library/export/claude-code-mods.md` |
| export.cloud-routines | Upload file for the claude.ai account skill `cloud-routines` | repo | this repo | script | shared | 0022 | `file:skills/library/export/cloud-routines.md` |
| export.house-design | Upload file for the claude.ai account skill `house-design` | repo | this repo | script | shared | 0022 | `file:skills/library/export/house-design.md` |
| export.lead-a-parallel-build | Upload file for the claude.ai account skill `lead-a-parallel-build` | repo | this repo | script | shared | 0022 | `file:skills/library/export/lead-a-parallel-build.md` |
| export.setup-from-zero | Upload file for the claude.ai account skill `setup-from-zero` | repo | this repo | script | shared | 0022 | `file:skills/library/export/setup-from-zero.md` |
| export.vet-before-install | Upload file for the claude.ai account skill `vet-before-install` | repo | this repo | script | shared | 0022 | `file:skills/library/export/vet-before-install.md` |
| export.video-to-lessons | Upload file for the claude.ai account skill `video-to-lessons` | repo | this repo | script | shared | 0022 | `file:skills/library/export/video-to-lessons.md` |
| vendor.grill-with-ui | Pinned third-party copy: grill-with-ui | repo | see `skills/vendor/grill-with-ui/PINNED.md` | script | shared | skills/vendor/grill-with-ui/PINNED.md | `file:skills/vendor/grill-with-ui` |
| vendor.humanizer | Pinned third-party copy: humanizer | repo | see `skills/vendor/humanizer/PINNED.md` | script | shared | skills/vendor/humanizer/PINNED.md | `file:skills/vendor/humanizer` |
| vendor.mattpocock | Pinned third-party copy: mattpocock | repo | see `skills/vendor/mattpocock/PINNED.md` | script | shared | skills/vendor/mattpocock/PINNED.md | `file:skills/vendor/mattpocock` |

## 8. Scripts and routines

| id | what | where | source and version | who | scope | record | check |
|---|---|---|---|---|---|---|---|
| kit-script.check-repo.sh | Deterministic repo checks (a gate) | repo | this repo | script | shared | 0011 | `file:team/kit/scripts/check-repo.sh` |
| kit-script.collect-signals.sh | Collect the day's signals for the Learn station (ticket 5, 20) | repo | this repo | script | shared | 0011 | `file:team/kit/scripts/collect-signals.sh` |
| kit-script.graphify-guard.sh | PreToolUse hook (search, read) and SessionStart compact hook (compact) | repo | this repo | script | shared | standards/CODE-GRAPH.md | `file:team/kit/scripts/graphify-guard.sh` |
| kit-script.graphify-requirements.txt | Hash-locked install list for graphify 0.9.126 | repo | this repo | script | shared | standards/CODE-GRAPH.md | `file:team/kit/scripts/graphify-requirements.txt` |
| kit-script.graphify-session.sh | SessionStart hook | repo | this repo | script | shared | standards/CODE-GRAPH.md | `file:team/kit/scripts/graphify-session.sh` |
| kit-script.graphify.sh | The only way to run graphify in a repo: pinned, offline | repo | this repo | script | shared | standards/CODE-GRAPH.md | `file:team/kit/scripts/graphify.sh` |
| kit-script.is-check-only.sh | Is this pull request rules-only? The Merger's test for the write-back rule (ADR 0011) | repo | this repo | script | shared | 0011 | `file:team/kit/scripts/is-check-only.sh` |
| kit-script.merge-station.sh | Merge station (a gate) | repo | this repo | script | shared | 0018 | `file:team/kit/scripts/merge-station.sh` |
| kit-script.pre-claim.sh | Pre-claim checks for the Dispatcher (ADR 0013) | repo | this repo | script | shared | 0011 | `file:team/kit/scripts/pre-claim.sh` |
| kit-script.release-gates.sh | Release gates | repo | this repo | script | shared | standards/GATES.md | `file:team/kit/scripts/release-gates.sh` |
| kit-script.review-inputs.sh | Review inputs for one review pass (ADR 0013) | repo | this repo | script | shared | 0011 | `file:team/kit/scripts/review-inputs.sh` |
| kit-script.run-rules.sh | Learned rules | repo | this repo | script | shared | 0011 | `file:team/kit/scripts/run-rules.sh` |
| kit-script.slop-check.sh | Slop check for prose | repo | this repo | script | shared | standards/GATES.md | `file:team/kit/scripts/slop-check.sh` |
| kit-script.stop-check.sh | Stop hook | repo | this repo | script | shared | 0011 | `file:team/kit/scripts/stop-check.sh` |
| kit-script.tests | Tests for the kit scripts, run by `scripts/check-kit.sh` | repo | this repo | script | shared | 0018 | `file:team/kit/scripts/tests` |
| kit-script.ticket-ship-check.sh | May the Merger ship this ticket/ pull request without the owner, as far as its files go? The Ship station's structural check (ADR 0011, third adversarial review 2026-11-26) | repo | this repo | script | shared | 0011 | `file:team/kit/scripts/ticket-ship-check.sh` |
| kit-script.verdict-check.sh | Does a verifier's PASS verdict cover the pull request as it stands now? The Ship station's verdict check (ADR 0019) | repo | this repo | script | shared | 0019 | `file:team/kit/scripts/verdict-check.sh` |
| script.check-kit.sh | Deterministic checks on the team kit and the lessons ledger | repo | this repo | script | shared | 0011 | `file:scripts/check-kit.sh` |
| script.check-text.sh | Deterministic repo checks | repo | this repo | script | shared | 0011 | `file:scripts/check-text.sh` |
| script.clean-branches.sh | List, then delete, leftover branches on GitHub | repo | this repo | script | shared | 0011 | `file:scripts/clean-branches.sh` |
| script.link-skills.sh | Old name for step 1 of `scripts/setup-install.sh`; it only calls that script | repo | this repo | script | shared | 0011 | `file:scripts/link-skills.sh` |
| script.make-it-yours.sh | Writes the person's own Home Repo name where the setup needs it and keeps claude-unwrap as the remote `upstream` | repo | this repo | script | shared | 0022 | `file:scripts/make-it-yours.sh` |
| script.run-rules.sh | Learned rules | repo | this repo | script | shared | 0011 | `file:scripts/run-rules.sh` |
| script.setup-check.sh | Does this machine, and this repo, match the setup manifest (SETUP.md)? Decision record 0022 | repo | this repo | script | shared | 0022 | `file:scripts/setup-check.sh` |
| script.setup-install.sh | Install every item of the setup manifest (SETUP.md) that a script may install | repo | this repo | script | shared | 0022 | `file:scripts/setup-install.sh` |
| script.setup-usage.py | Setup audit numbers from Claude Code transcripts | repo | this repo | script | shared | 0011 | `file:scripts/setup-usage.py` |
| script.sync-labels.sh | Create or update the team's labels on a GitHub repo | repo | this repo | script | shared | 0011 | `file:scripts/sync-labels.sh` |
| script.sync-team.sh | Copy the team kit into a code repo | repo | this repo | script | shared | 0011 | `file:scripts/sync-team.sh` |
| script.tests | Tests for the setup scripts, run in CI | repo | this repo | script | shared | 0022 | `file:scripts/tests` |
| routine.learner | Learn station routine (paused, ADR 0013) | repo | this repo | script | shared | 0011 | `file:team/kit/routines/learner.md` |
| routine.overnight-queue | Overnight queue: tickets run to a verdict with no questions | repo | this repo | script | shared | 0021 | `file:team/kit/routines/overnight-queue.md` |
| routine.run-graph | The steps of one graph run for a ticket | repo | this repo | script | shared | 0013 | `file:team/kit/routines/run-graph.md` |
| routine.verify-pr | One verify session for a finished ticket pull request | repo | this repo | script | shared | 0019 | `file:team/kit/routines/verify-pr.md` |

## 9. The claude.ai account

| id | what | where | source and version | who | scope | record | check |
|---|---|---|---|---|---|---|---|
| account.sign-in | Signed in to Claude on a plan that includes Claude Code | account | claude.ai | person | shared | 0001 | `ask` |
| account.skills-shared | Account skills uploaded: `block-design`, `build-flow`, `feedback-to-skill-loop`, `grill-first`, `ui-design`, `ux-design`, and each file in `skills/library/export/`. In a claude.ai or Claude Code session with this repo, Claude reads each `SKILL.md` and proposes it as an account skill on a review card; the person presses save. Without that card: Settings, Skills, upload the single file from `skills/library/export/` | account | `skills/adapted`, `team/kit/.claude/skills`, `skills/library/export` | person | shared | 0022 | `ask` |
| account.github | GitHub connected to Claude at claude.ai/connect-github | account | claude.ai | person | shared | 0013 | `ask` |
| account.connectors | Connectors signed in: the ones the work needs (for example mail, calendar, drive, a tracker), each with the least scope | account | claude.ai connector directory | person | shared | 0022 | `ask` |

## 10. Cloud environments

Read with the environment tool, 2026-12-07. A cloud session cannot keep anything in its home folder: there the install script only proves the scripts work, and the rows that matter are these and the account rows.

| id | what | where | source and version | who | scope | record | check |
|---|---|---|---|---|---|---|---|
| cloud.build-env | Make a build environment (each person makes their own). Wanted: network limited, package managers and MCP servers allowed, only the hosts the product must reach, no environment variables, no setup script, the repos you work in attached | cloud | claude.ai/code, environment settings | person | shared | 0013 | `ask` |
| cloud.impeccable-hosts | Nothing to do by default. `github.com` and `objects.githubusercontent.com` are not on the allowlist, so a cloud session runs the Impeccable audit as the rubric only (`standards/GATES.md`). The person adds both hosts only when a full audit is wanted in the cloud | cloud | environment settings | person | shared | standards/GATES.md | `ask` |
| cloud.verify-env | The verify environment for the Verifier. Not part of a setup yet: the owner creates it once, before the merge rule is switched on (not created as of 2026-12-07) | cloud | ADR 0019, point 6 | person | shared | 0019 | `ask` |

## 11. GitHub

Read with the GitHub API, 2026-12-07. Repos: the Home Repo and each code repo, all private.

| id | what | where | source and version | who | scope | record | check |
|---|---|---|---|---|---|---|---|
| github.app | The Claude GitHub App installed on each repo | github | github.com/apps/claude | person | shared | 0013 | `ask` |
| github.ruleset | Ruleset `Protect main`, active on the default branch of each repo: no deletion, no force push, no direct push, changes only by pull request, 0 required approvals. Bypass: the Repository admin role only, always (this is "bypass rules and merge"). Agents' GitHub access must never hold the admin role | github | repo settings, Rules | person | shared | 0013 | `ask` |
| github.required-checks | Each code repo: its gate checks are required and the branch must be up to date (for example: data and text check; secret scan; tests, lint, audit, security analysis) | github | repo settings, Rules | person | shared | 0013 | `ask` |
| github.merge-settings | Auto-merge off, delete branch on merge on. GitHub allows all three merge methods; the team rule is rebase merges only (`team/TEAM.md`) | github | repo settings, General | person | shared | 0013 | `ask` |
| github.verifier-account | A second GitHub account with the Read role on each repo, named in `stations.md` as `verifier-login`. Not part of a setup yet: the owner creates it once, before the merge rule is switched on (not created as of 2026-12-07) | github | ADR 0019, point 6 | person | shared | 0019 | `ask` |

## 12. Each code repo

| id | what | where | source and version | who | scope | record | check |
|---|---|---|---|---|---|---|---|
| code.routines | Nothing to do today: no cloud routine runs (the Learner is paused, the dispatchers are retired). A routine, when one is wanted, is one line pointing at a file in `routines/` | code-repo | `team/kit/routines/README.md` | person | shared | 0013 | `ask` |
