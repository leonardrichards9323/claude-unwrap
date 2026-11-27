# Design record: claude-unwrap

Written 2026-11-27 from one working setup (a solo operator running recruiting products, reels and a Home Repo with an agent engineering team), generalised so anyone can unwrap the same operating model for their own work. The first recipient is an app developer and UI/UX designer who runs a marketing agency.

## Intent

Let one person hand another a link, and have Claude turn a fresh or messy account into a supercharged, high-quality working setup through one guided session: audit first, goals second, then a workflow the person can see and approve, then installation with consent at every step, then a first real run that seeds the learning loop.

## Goals

- Everything personal comes from the interview. The kit ships placeholders, questions and shapes, never names, paths or preferences.
- The setup that comes out mimics a team: roles with fresh contexts and least tools, a work graph, a daily learning loop, model and effort routing, dashboards, reviewed mods and vetted packs.
- Discovery is part of setup: Claude searches the web, GitHub and the known skill directories for packs, mods, workflows and optimizations that match the person's goals, and vets each before proposing it.
- Works for Claude Code (terminal or desktop app) as the main path, with a claude.ai-only path for people who do not code.
- Shareable: a public repo anyone can point Claude at, plus a zip and single-file skill exports.

## Non-goals and anti-goals

- Not a fork of the source Home Repo. Recruiting terms, reels skills, client names and history stay out.
- Not an installer that runs unattended. Consent and the human-only list are the point.
- Never redistributes material without a known licence. Packs with unclear provenance are referenced by upstream, not copied.
- Never pre-decides the person's tools (issue tracker, language, UI stack). The interview asks; profiles only suggest.

## Constraints

- Cloud sessions load only committed repo content, so the team kit must be self-contained in each repo.
- claude.ai skill upload takes one `.md` file at a time, so chat-side skills ship as single files in `exports/`.
- Mods run only in Claude Code and load reliably from a local directory marketplace, not from an environment variable.
- A mistake that reaches review becomes a check or a rule; mechanical rules become scripts (CI), judgement calls become review standards.
- Automatic merging of agent-written code is off by default; four adversarial rounds in the source setup showed why.

## Approaches considered

1. **One giant prompt file.** Easy to send, fits a chat. Rejected: it cannot carry mods, scripts, templates or a marketplace, and it ages badly.
2. **A stripped fork of the source Home Repo.** Fast. Rejected: it drags personal history, domain terms and products along, and the person would inherit decisions they never made.
3. **A kit repo that is also a plugin marketplace, with a template Home Repo and one guided skill.** Chosen. The repo installs as a plugin (skills, role agents, a prompt hook), serves pinned mods, and carries the Home Repo template the interview fills in. The person ends up with their own repo and their own decisions, and can re-run `unwrap` later to refactor.

## The parts the design fixes

- Phases of the `unwrap` skill: Consent, Audit, Goals, Map, Discover, Access, Install, Team, Verify, First run, Hand-off. Audit before Goals so questions are grounded; Map before Install so nothing is installed into an unapproved design.
- Questions are asked in rounds of at most four cards, recommended option first and labelled, one question per card, dependent questions wait for a later round (the design tree and frontier from the grilling skill).
- Every decision lands in `docs/decisions/<date>-unwrap.md` in the person's Home Repo, with who decided (them, or a default made for them).
- Profiles (`templates/profiles/`) are starting points the interview confirms or changes, never defaults applied silently.
- Discovery (`discover` skill) has a fixed source list, a search recipe per goal, and a vet-before-install step with a verdict format. Results are proposals with effort, cost and source.

## Left to the person unwrapping

Their issue tracker, repo host, languages, UI stack, connectors, schedule, voice rules, role nicknames, which packs and mods to take, whether to run cloud routines at all, and when to turn on any automatic merging.
