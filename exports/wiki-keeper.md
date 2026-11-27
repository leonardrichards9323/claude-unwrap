---
name: wiki-keeper
description: Keep a dated wiki of durable knowledge for a long-running goal, product or client (decisions, recurring problems, corrections, findings). Use when learning something that must outlive the session, before a decision that past knowledge could inform, or on a scheduled lint.
---

# Wiki keeper

The wiki is a folder of interlinked markdown pages (`wiki/` in the Home Repo, or a project's own wiki).

- `index.md` lists every page with a one-line summary, grouped by category.
- One page per subject: a decision, a recurring problem, a client, a tool, a person's preferences. Link related pages.
- Sources (emails, transcripts, tickets, logs) are cited, never copied or edited.

## Operations
- **Ingest**: when something durable is learned, update every page it touches and the index.
- **Query**: before a decision, read `index.md` and the pages it points to. File a worthwhile answer as a page.
- **Lint** (suggest as a weekly scheduled task): find contradictions, orphan pages, missing links, claims newer sources overtook.

## Write history, not the present
Date every claim ("On 2026-11-27, the owner decided..."). When something changes, add a new dated claim and mark the old one superseded. Never write "currently" without a date.

## The working log
`wiki/log.md` gets one dated line per finished step, from every session and every role, as a pull request where the repo is shared. It is the memory that survives compaction.


---

Exported from claude-unwrap on 2026-11-27. Paths in this file point at the kit or a Home Repo folder; in claude.ai chat, ask for the part you need.
