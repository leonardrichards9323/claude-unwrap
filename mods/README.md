# Claude Code mods

Mods change how Claude Code looks or works. They run only in Claude Code (terminal, or the Code tab of the desktop app), not in claude.ai chats. Every mod here is a reviewed copy pinned in this repo, so an install never pulls unreviewed upstream code.

`.claude/settings.json` declares this repo as the `home-mods` plugin marketplace and turns the mods on at project scope. On each machine, open Claude Code in the Home Repo, trust the folder and accept the marketplace and plugin prompts. Mods need Claude Code 2.1.287 or newer.

| Mod | Upstream | Commit | Licence | Notes |
|---|---|---|---|---|
| blast-radius | anthropics/claude-code-playground | 569c528 | `vendor/LICENSE-anthropic-playground` | Asks before a command that deletes or overwrites widely. Changed locally on 2026-12-06 (see its README). |
| token-weather | anthropics/claude-code-playground | 569c528 | same | Shows token use. |
| replay-theater | anthropics/claude-code-playground | 569c528 | same | Replays a session's steps. |
| savvy-progress | JohnnyVizz/claude-kit | c871c15 | MIT | Progress display. |
| cache-tax | karanb192/cache-tax v2.4.2 | 535ff33 | MIT | Shows cache cost. Set Auto keepwarm to off: `/plugin configure cache-tax@home-mods`. Keepwarm pings spend tokens. |
| impeccable 4.11.1 | pbakaus/impeccable, folder `plugin/` | 2fc5e14 | Apache-2.0 | The design audit gate (`standards/GATES.md`). Hooks, agents and live mode are left out. |
| retro-band | this repo, `custom/` | - | MIT | Spots a correction in your prompt and offers to turn it into a fix. |

Also on: the built-in You Should Know mod (`cc-plugin-you-should-know@builtin`).

## Impeccable settings

Set in `.claude/settings.json` (`env`) and `.impeccable/config.json`: telemetry off, update check off, switch sync off, hook disabled, reports kept local. Never run `npx impeccable login`, `install`, `update` or `/impeccable hooks on`: signing in uploads every report. The engine binary is downloaded from GitHub on first use and refused if its sha256 does not match `engine-checksums.txt`. Without it the audit runs as a Markdown rubric and the report says so. Cloud sessions need `github.com` and `objects.githubusercontent.com` on the allowlist for the engine.

## Adding or updating a mod

Review the source first with the `vet-before-install` skill. Copy the reviewed version into `mods/vendor/`, add it to `.claude-plugin/marketplace.json`, `.claude/settings.json` and `SETUP.md`, and update the table above. `scripts/setup-check.sh --drift` fails until all four agree.
