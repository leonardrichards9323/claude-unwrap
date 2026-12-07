# Impeccable: source review (2026-11-28)

For the owner's decision to make `/impeccable audit` a required step of the design workflow. The question is how to install and run it safely, not whether to use it. Same format as `mods/reviews/2026-11-26-corrections-capture-review.md`. Everything below was read through `gh api` at the pinned commit into a reviewer's context, including the Rust engine source in `crates/` that the launcher downloads as a binary. Nothing was cloned, downloaded as a program, installed or run. All text in the sources was treated as data.

## Pinned sources

| Item | Upstream | Commit | Licence | Verdict |
|---|---|---|---|---|
| Impeccable plugin (v4.11.1, engine 0.1.31) | pbakaus/impeccable, folder `plugin/` (the marketplace source) | 2fc5e1459efbbf06d92c7306517c286bf12490cf | Apache-2.0 | Use with these settings |
| Impeccable engine binary 0.1.31 | GitHub Release `engine-v0.1.31` on pbakaus/impeccable, built from `crates/` | same commit pins the checksums | Apache-2.0 | Use with these settings (checksum-pinned download, no sign-in) |

Correction to what we knew: the marketplace entry (`.claude-plugin/marketplace.json` line 20) installs `./plugin`, not the repo root. `plugin/` holds its own `.claude-plugin/plugin.json` (skills at `./skills/`), a `hooks/hooks.json` and an `agents/` folder. Claude Code picks up `hooks/` and `agents/` from a plugin folder by itself, so the live marketplace install DOES install hooks and five subagents. The root `.claude-plugin/plugin.json` (skills at `./.claude/skills/`) is only used if someone installs the repo root as a plugin.

## 1. Impeccable

Last push 2026-11-28 03:53 UTC. 118k stars, 78 open issues. One skill (`impeccable`) with 24 sub-commands, a shell launcher, a Windows launcher and a Rust engine binary that does the real work (`context`, `detect`, `hook`, `audit-storage` and about 60 other verbs).

### Engine download (question 1)

- **From where**: `https://github.com/pbakaus/impeccable/releases/download/engine-v0.1.31/<asset>` (`scripts/impeccable` lines 253-254; `scripts/impeccable.cmd` lines 128 and 158). Asset names: `impeccable-linux-x64`, `impeccable-windows-x64.exe`, and so on. GitHub redirects the download to its asset host (a `*.githubusercontent.com` name). `IMPECCABLE_DOWNLOAD_BASE` overrides the base URL; the checksum still comes from the local manifest.
- **When**: lazily, the first time anything calls the launcher and no verified engine is found. That includes the hooks: the README (line 230) says "the first edit can download the engine", and hooks run even when model commands are denied. Not at plugin install time.
- **Search order before downloading** (`scripts/impeccable` lines 113-181; `.cmd` lines 29-116): `IMPECCABLE_BIN` (run with no check); `scripts/bin/<os>-<arch>/impeccable[.exe]` next to the launcher (version probe only, no hash); `~/.impeccable/bin/impeccable[.exe]` (probe only); the version cache `~/.impeccable/bin/0.1.31/impeccable[.exe]` (hash-checked); any `impeccable` on PATH (probe only).
- **Checksum**: yes, and it fails closed. The launcher refuses to download if `engine-checksums.txt` has no line for the asset (lines 256-260), refuses if no sha256 tool works (lines 293-299), and deletes the file on a mismatch (lines 300-304). Windows uses `certutil -hashfile` (`.cmd` lines 230-242). The digests in `engine-checksums.txt` match the release asset digests GitHub reports for `engine-v0.1.31` (windows-x64 `f6606bbf...7ff47`). A `.verified` stamp (digest plus size) skips rehashing on later runs.
- **Stored at**: `~/.impeccable/bin/0.1.31/` (`IMPECCABLE_HOME` moves it; lines 159-160). On Windows `%USERPROFILE%\.impeccable\bin\0.1.31\impeccable.exe`. About 25 MB.
- **If it fails or is refused**: the launcher prints a setup message and exits 127 (lines 335-337). SKILL.md line 23 then tells the model to say "Context loading did not run" once, read PRODUCT.md and DESIGN.md directly, and carry on. So the audit still runs in a degraded, Markdown-only way: the model checks the code by reading it, but the detector (dimension 5) and the saved report file are lost.

### Hooks (question 3)

Plugin install (`plugin/hooks/hooks.json`) and the repo's own `.claude/settings.json` wire the same three hooks. Each runs `sh "<skill>/scripts/impeccable" hook` (on Windows `cmd /c ... impeccable.cmd hook` through the extra `windows`/`commandWindows` keys, which are for other harnesses; Claude Code runs `command`, through Git Bash on Windows). The hook command is guarded so it does nothing if the launcher file is missing.

| Event | Timeout | What it does |
|---|---|---|
| SessionStart | 5 s | `crates/hook/src/hook.rs` lines 1170-1178: records the session id for comp-build tracking, prints nothing. Still starts the launcher, so a first session can start the engine download (and a 5 s timeout can cut it off). |
| PostToolUse (Edit\|Write) | 5 s | Runs the immediate-tier detector on the edited file if it is a UI file (`.tsx .jsx .html .vue .svelte .astro .css .scss .sass .less`, plus `.ts`/`.js` in a project with PRODUCT.md, DESIGN.md or `.impeccable/`). Prints a system reminder that Claude Code adds to the model's context: findings with a correction prompt, a re-nudge for pending issues, or a short "clean" ack (`reference/hooks.md` line 5). Never blocks the edit (line 114). |
| Stop | 30 s | Deep pass: the full rule set over every UI file touched in the session, deduplicated, surfaced once; silent when nothing is left (`reference/hooks.md` line 7). |

- Reads: the hook JSON on stdin, the edited files, `.impeccable/config.json`, `.impeccable/config.local.json`, PRODUCT.md and DESIGN.md (platform only).
- Writes: `.impeccable/hook.cache.json` and `.impeccable/hook.pending.json` in the project, and an NDJSON log only if `hook.auditLog` is set. No network calls in `crates/hook/src/` (no HTTP client is used there).
- Off switches: `IMPECCABLE_HOOK_DISABLED=1`, or `"hook": {"enabled": false}` in `.impeccable/config.json` (`hook_lib.rs` line 552). `hooks.md` line 113: the hook runs the engine unsandboxed with the agent's environment and network access.
- Who installs hooks: the live marketplace plugin does (auto-discovered `hooks/hooks.json`). `npx impeccable install` and `/impeccable hooks on` write them into `.claude/settings.local.json` (project) or `~/.claude/settings.json` (user scope). `impeccable context`, which the skill runs every session, re-adds missing hook entries only when `hook.consent` is `"accepted"` in `.impeccable/config.local.json` (`hooks.md` line 27); that value is written by `hooks on` or the installer.
- **Can we install without hooks**: yes. Vendor the `plugin/` folder without `hooks/`, never run `/impeccable hooks on` or `npx impeccable install`, and set the hook off in config as a second guard. `impeccable context` then prints a `MANUAL_DETECTOR_REQUIRED` line asking for one detector run at the end of a design task, which the audit does anyway.

### What it reads and writes (question 5)

- Reads: the project's source, PRODUCT.md, DESIGN.md, `.impeccable/` config, surface briefs, the skill folder.
- Writes in the project: PRODUCT.md (`init`), DESIGN.md and `.impeccable/design.json` (`document`), `.impeccable/config.json` and `config.local.json` (`hooks`, `init` writes `buildPath`), `.impeccable/audit/<stamp>__<slug>.md` plus a self-ignoring `.gitignore` there (`audit-storage write`, `crates/context/src/critique_storage.rs` lines 607-722), `.impeccable/critique/`, `.impeccable/live/`. `live` injects a dev-only script tag into your HTML entry files and can propose CSP edits (with a consent prompt, `reference/live-setup.md` lines 43-71). The audit itself only writes `.impeccable/audit/`.
- Writes in the home folder: `~/.impeccable/bin/` (engine), `~/.impeccable/update-check.json` (daily update check), `~/.impeccable/config.json` (`impeccable telemetry off`), `~/.impeccable/critiques.json` (`impeccable critiques off`), sign-in state after `npx impeccable login`.
- **CLAUDE.md / AGENTS.md**: the skill never edits the project's CLAUDE.md or AGENTS.md. But when the user is signed in to an Impeccable account, `impeccable context` spawns a detached "switch sync" at most once a minute that writes a marked block (`<!-- impeccable start -->` ... `<!-- impeccable end -->`) into the user-level `~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md` and others (`crates/cli/src/agent_block.rs` lines 1-7 and 362-384; `crates/cli/src/switch_sync.rs` lines 27-40). Not signed in, or `IMPECCABLE_NO_SWITCH_SYNC=1`, or `CI` set: it does nothing. This is the sprawl the owner rejected; never sign in.
- **settings.json**: only the hook writers above (`hooks on`, the installer, and the consent-gated repair in `context`). The hook admin's `reset` removes its own entries.
- The `UPDATE_AVAILABLE` directive asks the model to offer `npx impeccable update`, which rewrites the skill files. In a vendored copy that would overwrite the pinned review. Turn the check off.

### Network (question 2)

All engine HTTPS uses one client that trusts the OS store plus bundled roots and honors `HTTPS_PROXY`/`NO_PROXY` (`crates/context/src/http.rs` lines 1-25).

| Call | Host | When | Default | Turn off |
|---|---|---|---|---|
| Engine download | github.com, redirected to a `*.githubusercontent.com` asset host | First launcher run with no verified engine (any verb, any hook) | On (needed) | Pre-seed the cache, or set `IMPECCABLE_BIN`. Refusing it gives the Markdown-only fallback. |
| Update check (`GET /api/version`) | impeccable.style | `impeccable context`, at most once per 24 h, 1.2 s timeout (`crates/context/src/context_cli.rs` lines 16-18, 763-838) | On | `IMPECCABLE_NO_UPDATE_CHECK=1` or `"updateCheck": false` in `.impeccable/config.json` |
| Report upload ("Saved to Impeccable"), `POST /cli/v1/critiques` with the full report body, scores, title, repo key, head SHA, branch, PR number | api.impeccable.style (`crates/account/src/config.rs` line 8; `critiques.rs` lines 224-246, 355-383) | After every `audit-storage write` and `critique-storage write` | Sync is on by default (`critiques.rs` line 10) but needs a sign-in, so nothing is sent unless someone runs `npx impeccable login` | Do not sign in. Also: `impeccable critiques off` (writes `{"sync":false}` to `~/.impeccable/critiques.json`), any telemetry opt-out, or `CI` set. `REPORTS OFF` (`"reports": {"enabled": false}`) stops the local file too, so it also stops the upload. |
| Design-health scan upload, `POST /cli/v1/health/scans` and `/cli/v1/foundations` | api.impeccable.style (`crates/account/src/health.rs` lines 3, 69, 99-127) | After a full `impeccable detect` | Off unless signed in | Same as above |
| Setup report, taste fetch, switch sync (background jobs from `context` and `detect`) | api.impeccable.style | `crates/cli/src/router.rs` lines 95-121 | Off unless signed in (`setup.rs` line 69, `taste.rs` line 21, `switch_sync.rs` line 27) | Same; plus `IMPECCABLE_NO_SWITCH_SYNC=1` |
| Telemetry: the direction "roll" and the anonymous choice ping (`/api/roll`, `/api/chosen`) | impeccable.style/api (`crates/context/src/telemetry.rs` lines 43-46) | New-work / shape direction rounds only, never in audit | Ping on by default; the roll itself always runs (README line 234) | `DO_NOT_TRACK=1`, `IMPECCABLE_NO_TELEMETRY=1`, `"telemetry": false` in `~/.impeccable/config.json` or the project's `.impeccable/config.json` (`telemetry.rs` lines 72-112) |
| Image generation fallback | api.openai.com (`crates/context/src/generate_image.rs` line 386) | `generate-image` in comp builds only | Off unless `OPENAI_API_KEY` is set | Do not set the key |
| Font fetch | fonts.googleapis.com, fonts.gstatic.com (`crates/context/src/font_fetch.rs` line 12) | `font-fetch` verb in comp builds only | On when called | Not used by audit |
| Live mode browser script | localhost only (the helper on port 8400 and up) plus the page's own CSS and font URLs | `/impeccable live` only | n/a | Not used by audit |

Bundled JS: `live-browser.js` (566 KB) fetches only `http://localhost:<port>` endpoints of the local helper (EventSource on `/events`), plus the page's own stylesheet and font URLs when it rasterises a screenshot. `modern-screenshot.umd.js` has one generic `fetch(` for page resources; the only literal host is `www.w3.org` (an XML namespace). The three small `live-browser-*.js` files have no network calls. None of them run during an audit.

A side effect of opting out: the first audit save each day prints one line, `Not saved to Impeccable: IMPECCABLE_NO_TELEMETRY is set...` (`critiques.rs` lines 176-204). `audit.md` line 157 tells the model to repeat it word for word. `impeccable critiques off` silences it.

### What the audit needs (question 7)

`reference/audit.md` is a code-level checklist the model works through (accessibility, performance, theming, responsive, implementation integrity), scored 0-4 each, then a P0-P3 report.
- Engine: needed for setup (`impeccable context`, SKILL.md line 19), for dimension 5 ("Run the bundled detector", `audit.md` line 67) and for the save step (`audit-storage write`, lines 148-157). Without it the audit still runs on reading alone (SKILL.md line 23), with dimension 5 based on judgment and no saved copy.
- Dev server: not needed. `detect` on files reads HTML and CSS locally with no browser and no network (`reference/routing.md` line 22). A running site gives better results.
- Browser: only for URL scans (`detect http://localhost:...`) and desktop-app CDP scans. The engine downloads no browser; it looks for Chrome, Chromium, Edge or Brave, or `IMPECCABLE_BROWSER` (`crates/browser/src/discovery.rs` lines 1-24). Edge is on every Windows machine.
- Offline: everything except the first engine download and the update check. Once the engine is cached, an audit is fully offline.

### Cost per run (question 4)

- No model calls of its own. The engine has no Anthropic or `claude -p` calls; the only model API in it is the opt-in OpenAI image fallback.
- The five subagents in `plugin/agents/` (asset-producer, documenter, finish-reviewer, manual-edit-applier, motion-reviewer; all `model: inherit`, effort medium or high, up to 30 turns) belong to build, live and motion flows. `audit.md` uses none of them. `critique` (not audit) can delegate an assessment to a subagent.
- The hooks call no model, but each PostToolUse and Stop reminder adds text to the context.
- One `/impeccable audit` is one long main-session turn: SKILL.md (about 12.7 KB) plus `audit.md` (about 12.4 KB), roughly 6,000 tokens of instructions, plus the `context` output (PRODUCT.md, DESIGN.md, surface brief), the detector JSON and the source files read. Exact cost is unknown; on a mid-size site expect tens of thousands of input tokens and a few thousand output tokens. Zero subagent runs.

### Windows (question 6)

- `impeccable.cmd` needs only built-in Windows tools: `curl.exe`, `certutil`, `where`, `findstr`, `forfiles` (lines 126-135, 198, 235). No Node, Bun, Python or PowerShell. The binary itself needs no runtime.
- The file's own header (lines 6-7) says it "is exercised by dry parsing and string-level tests, not yet on a real Windows machine". Prefer the `sh` launcher in Git Bash.
- Git Bash: the `sh` launcher detects Windows through `OS=Windows_NT` (lines 121-131), uses the `.exe` asset and the same `~/.impeccable` cache as the `.cmd`. It needs `curl` (or `wget`) and `shasum` or `sha256sum`; on the owner's machine Git Bash has `/mingw64/bin/curl`, `/usr/bin/core_perl/shasum` and `/usr/bin/sha256sum`.
- No `python3` or `python` literal anywhere in the launchers, SKILL.md or the references read. The Windows engine is Authenticode-signed (see below), so SmartScreen and antivirus should accept it; the launcher reports an antivirus quarantine instead of retrying (lines 236-247).

### Maintenance and trust (question 8)

- Very active. Last push 2026-11-28. Engine releases: 13 in 19 days (0.1.20 on 2026-11-09 to 0.1.32 on 2026-11-28; 0.1.32 is already out, our pin stays on 0.1.31 because the launcher fetches the version in `VERSION`). Skill releases every 2-5 days (4.9.0 on 2026-11-13 to 4.11.1 on 2026-11-26). Fast churn means re-review on every update.
- Engine builds come from `.github/workflows/release-engine.yml`, run by `github-actions[bot]` on an `engine-v*` tag push. The Windows exe is signed in a separate job through Azure Artifact Signing (account `impeccable-signing`, profile `impeccable-windows`), timestamped, and the job fails unless the publisher is "Renaissance Geek, Inc." (lines 81-135). macOS and Linux binaries are not code-signed or notarised. No GitHub build attestation exists for the assets (the attestations API returns 404). Trust rests on the pinned sha256 list in the repo plus the Windows signature.
- The engine source is in the repo (Rust, `crates/`), so the binary matches public code, but the build is not reproducible from here and was not verified.

### Risks

- Our vet rule says "anything that downloads binaries is a no". This is the owner's explicit exception for the audit. The download is narrow (one host, one pinned version, sha256 fail-closed, signed on Windows), but it is still a 25 MB native program that runs unsandboxed with Claude's environment.
- Launcher trust gaps: `IMPECCABLE_BIN`, a binary in `scripts/bin/`, `~/.impeccable/bin/impeccable[.exe]` and any `impeccable` on PATH are run after a version handshake only, never hash-checked. Do not put an `impeccable` on PATH and do not set `IMPECCABLE_BIN` unless it points at a binary we hashed.
- Hooks run outside model approval and on every Edit/Write; the first one can trigger the download (README line 230). We install none.
- Sign-in turns on report upload (full report text, repo key, branch, head SHA), design-health uploads, and writes into `~/.claude/CLAUDE.md`. Never run `npx impeccable login`.
- `UPDATE_AVAILABLE` nudges toward `npx impeccable update`, which would overwrite the vendored, reviewed copy.
- Telemetry choice pings are on by default (new-work only). A finding even if audit never triggers it.
- Upstream churn: a re-review of the launchers, `engine-checksums.txt` and the account crate is needed on every bump.

### Install routes (question 9)

**(a) Pin the plugin copy into `mods/vendor/impeccable/` (recommended).** Copy from upstream `plugin/` at the pinned SHA, keeping its layout:
- `plugin/.claude-plugin/plugin.json`
- `plugin/skills/impeccable/SKILL.md`
- `plugin/skills/impeccable/reference/` (all files, including `degraded/`; SKILL.md links to many of them and they are Markdown)
- `plugin/skills/impeccable/scripts/impeccable`, `impeccable.cmd`, `VERSION`, `engine-checksums.txt`, `command-metadata.json`

Leave out:
- `plugin/hooks/` (that is what keeps hooks off)
- `plugin/agents/` (audit uses none; the roles run inline from `reference/degraded/` if another command needs them)
- `scripts/data/font-index.json` (1.1 MB) and `font-index-failures.json`: used only by `font-match --rank` in comp builds (`crates/comp/src/font_index.rs`), not by audit
- `scripts/live-browser.js` (566 KB), `live-browser-dom.js`, `live-browser-ignores.js`, `live-browser-session.js`, `modern-screenshot.umd.js`: live mode only; the engine also embeds its own copies at build time (`crates/live/src/browser_assets.rs` lines 14-18)

Then add an entry to `.claude-plugin/marketplace.json` (`"source": "./mods/vendor/impeccable"`) and enable `impeccable@home-mods`. Loses: the hooks, the five subagents, `live`/`generate` and comp font ranking. Keeps: every sub-command's instructions, the engine, `detect`, the saved local report. The engine still downloads once per machine or container.

**(b) Live marketplace (`pbakaus/impeccable`).** Loses: the pin. Every upstream push (several a week) changes what runs, without review. It installs the three hooks and five subagents. Not recommended.

**(c) Markdown-only (SKILL.md and `reference/` only, no scripts).** No binary, no network, no hooks. Loses: `impeccable context`, the detector (dimension 5 becomes judgment only), the saved report in `.impeccable/audit/`, and the model will spend one message on the "Context loading did not run" fallback each session. Use it as the fallback where the engine cannot be fetched.

Optional for cloud sessions: commit `scripts/bin/linux-x64/impeccable` (26.5 MB) from the release after checking its sha256 against `engine-checksums.txt` (`01c64286...89be77`). The launcher runs a sibling binary after a version probe only, so the hash check must happen at commit time. Not recommended by default because of the repo size.

### Verdict: use with these settings
Pinned vendored copy without hooks or agents, never signed in, telemetry and update checks off. The engine download is checksum-pinned and fails closed, and nothing else leaves the machine without a sign-in. The audit itself makes no model calls of its own and writes only `.impeccable/audit/`.

## Recommendation summary

| Item | Do |
|---|---|
| Install route | (a) Vendor `plugin/` at 2fc5e1459efbbf06d92c7306517c286bf12490cf into `mods/vendor/impeccable/` with only `.claude-plugin/plugin.json`, `skills/impeccable/SKILL.md`, `skills/impeccable/reference/`, and `skills/impeccable/scripts/{impeccable, impeccable.cmd, VERSION, engine-checksums.txt, command-metadata.json}`. No `hooks/`, no `agents/`, no `scripts/data/`, no live JS. Add it to `.claude-plugin/marketplace.json`. |
| Env vars (in the committed `.claude/settings.json` `env`, so cloud sessions get them too) | `IMPECCABLE_NO_TELEMETRY=1`, `IMPECCABLE_NO_UPDATE_CHECK=1`, `IMPECCABLE_NO_SWITCH_SYNC=1`, `IMPECCABLE_HOOK_DISABLED=1`. `DO_NOT_TRACK=1` was removed on 2026-12-02: Claude Code reads it too and then refuses every new Remote Control session started from claude.ai. Impeccable stays opted out through `IMPECCABLE_NO_TELEMETRY` and the project config. |
| Project config (`.impeccable/config.json`, committed) | `{"telemetry": false, "updateCheck": false, "hook": {"enabled": false}, "reports": {"enabled": true, "commit": false}}` |
| One-off per machine | Run `impeccable critiques off` once (writes `~/.impeccable/critiques.json` `{"sync":false}`; also silences the daily "Not saved" line). Optionally pre-fetch the engine by hand in Git Bash: `sh mods/vendor/impeccable/skills/impeccable/scripts/impeccable engine-probe`. |
| Never | `npx impeccable login`, `npx impeccable install`, `npx impeccable update`, `/impeccable hooks on`. Do not set `IMPECCABLE_BIN` or put an `impeccable` on PATH. Do not set `OPENAI_API_KEY` for it. |
| Cloud sessions | The engine needs `github.com` and GitHub's release asset host (`*.githubusercontent.com`) on the environment allowlist and a writable `~/.impeccable` in each fresh container. Without that the audit falls back to Markdown-only. URL scans also need a Chromium browser in the container (`IMPECCABLE_BROWSER`); file scans do not. |
| Update | Re-pin by reading the diff of `plugin/skills/impeccable/scripts/`, `engine-checksums.txt`, `crates/account/` and `crates/context/src/telemetry.rs`; replace the folder; update this table. |
