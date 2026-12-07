# grill-with-ui: pinned copy

- Upstream: https://github.com/jasonku09/grill-with-ui (MIT, see LICENSE)
- Commit: fc0de407ff3ca5c981304afba0ecf059ed5ce6cd (2026-10-21)
- Copied unchanged: `SKILL.md`, `server.mjs`, `page.html`, `markdown.mjs`, `visual-brief.md`, `README.md`, `LICENSE`. Not copied: `test/`, `design/`, `docs/` (tests, mockups, screenshots and a demo GIF; nothing the skill reads at run time).
- Review: `mods/reviews/2026-12-06-grill-with-ui-review.md`. Verdict: use as is.

## How it is used
- The owner's skill `grill-first` (`skills/adapted/grill-first/`) decides when it runs: it is the first step whenever the owner's decisions are needed.
- On the owner's PC, `scripts/link-skills.sh` links this folder into `~/.claude/skills/grill-with-ui`, so a `git pull` keeps it current. It needs Node 20 or newer.
- Cloud sessions cannot show the page to the owner (it is served on the session's own loopback), so they run it on their PC through Remote Control, or fall back to decision cards (see `grill-first`).

## Updating
Clone upstream, review the diff since the pinned commit (every change to `server.mjs` and `page.html`), replace the files, update this file and the review.
