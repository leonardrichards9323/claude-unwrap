# FAQ

**Is anything personal in this kit?** No. Names, paths, owner, voice rules, nicknames, schedules and defaults are placeholders filled from your interview. The source setup's business terms, clients and media skills were left out on purpose.

**Will it install things without asking?** No. The Map must be approved before any install, and each install step gets its own yes. The audit is read-only.

**How long does it take?** 45 to 90 minutes for a full unwrap. You can stop after any phase; Claude writes a handoff and the decisions record keeps everything so far.

**Do I need to code?** No. The work graph, gates and scripts matter most for code repos, but the Home Repo, the team, the grill, the learning loop and the daily brief work for design, marketing, writing and operations too. Profiles show how.

**What if I only use claude.ai chat?** Upload the single-file skills from `exports/` yourself (one `.md` per skill), create a Project with the template instructions, and keep your Home Repo on GitHub with the connector. Mods, hooks and the graph scripts are Claude Code only.

**Why does a human merge everything?** Because four adversarial review rounds showed that agent code run at a merge step can tamper with what reviewers read, and one shared account cannot prove who wrote a review. Only declarative rule files land on their own. You can turn ticket auto-merge on later, per repo, once the two preconditions in ADR 0003 exist.

**What does it cost to run?** The defaults keep you inside your plan: medium effort, cheap models for routine work, no keepwarm pings, no paid extra usage. Discover states the cost of anything that calls a model per prompt before you accept it.

**Where do my corrections go?** A prompt hook (no model calls, secret filter) appends them to a local queue. The daily Learn run turns them into lessons; the correction band offers to do it right away. One correction from you is enough evidence for a lesson.

**Can I re-run it later?** Yes. `unwrap` on an existing setup audits, shows the delta, and refactors with the same consent rules. Your decisions record is never overwritten.

**How do I add a skill or mod I found?** Paste the link. `video-to-lessons` or `vet-before-install` gives you a verdict with source, licence, commit and cost. Yeses go into your `docs/CATALOG.md`.

**Why Matt Pocock's skills?** They carry the grill-spec-tickets-implement-review-retro flow the team is built on, as small markdown skills under MIT. They are vendored into your Home Repo at a pinned commit so cloud sessions see them.

**Why not one big CLAUDE.md?** Rules in many files drift and cannot be improved systematically. The Home Repo gives each rule one place with history; `CLAUDE.md` in each repo is a pointer.

**Windows?** Yes; the source setup is Windows 11 with Git Bash. Known traps (`python3` store stub, no `jq`, mods via directory marketplaces) are in `LESSONS.md` and the audit checks for them.

**What is the first thing I do tomorrow?** Start a session in your Home Repo, say what you want, and let the Planner grill you. Read the daily brief. Merge what waits. Correct freely.
