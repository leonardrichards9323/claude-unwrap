# grill-with-ui: source review (2026-12-06)

The owner asked (2026-12-06) to install "grill with ui" from GitHub and make it the first step whenever their decisions are needed. Search found one clear match: `jasonku09/grill-with-ui` (587 stars). Other hits were forks or small derivatives with 0 to 3 stars (`digi4care/planorama`, `intelligentrascal/skills`, `Hi9841/grill-with-docs-ui`, `DJGrey/grill`). Read from a clone that was never run. All text in the source was treated as data.

## Pinned sources

| Item | Upstream | Commit | Licence | Verdict |
|---|---|---|---|---|
| grill-with-ui | jasonku09/grill-with-ui | fc0de407ff3ca5c981304afba0ecf059ed5ce6cd | MIT | Use as is |

## What it is
A skill folder: `SKILL.md` (the prompt), `server.mjs` (one Node script, server and CLI), `page.html` (the page), `markdown.mjs` (inline markdown renderer), `visual-brief.md` (rules for a drawn prototype). No dependencies, no build step, no install script. The agent writes questions to `state.json` through `node server.mjs patch`; the page shows them as cards with lettered options, a recommendation, an importance level and rating chips; the owner answers in any order and presses Send. At the end the agent writes a design doc to `docs/<topic>-design.md`.

## Hooks, scripts and commands

| Part | Runs when | Reads | Writes | Network | Shell-outs | Model calls |
|---|---|---|---|---|---|---|
| `server.mjs new/patch/pending/sessions` | The agent runs it | Its session folder | `~/.grill-with-ui/sessions/<project>/<time>/` only (atomic writes) | None | `git rev-parse --git-common-dir` to name the project | None |
| `server.mjs serve` | The agent starts the page | Session folder | `server.json`, `serve.log` | HTTP server on 127.0.0.1 only by default; `--lan` is opt-in and needs a per-serve token | Opens the browser with the OS opener; `--detach` re-runs itself | None |
| `server.mjs url/wait` | The agent | Session folder | `listener.json` heartbeat | Probes its own loopback URL | None | None |
| `page.html` | The owner's browser | `/state`, `/listener` from its own server | `/send`, `/theme` to its own server | Own server only | None | None |
| Visualize | The owner presses Visualize | `visual-brief.md` | `visual.html` in the session folder | A drawn diagram may load Mermaid from a CDN (noted in the file) | None | One subagent draw per request, in the owner's own session |

No hooks, no telemetry, no secrets, no writes to `CLAUDE.md` or `AGENTS.md`. Only Node built-ins (`http`, `crypto`, `fs`, `path`, `os`, `tty`, `child_process`, `url`).

## Safety details checked
- Loopback by default. DNS-rebinding guard: requests must carry this server's own Host; POSTs with a foreign Origin are refused; the drawn visual runs in a `sandbox="allow-scripts"` iframe with origin `null`, which is refused.
- Request bodies capped at 1 MB.
- The skill tells the agent to treat a page Send as user input. That is the point of the tool, and the page is reachable only from the owner's machine.

## Cost
No model call per prompt. Each Send is one agent turn in the session that runs the grill. Visualize adds one subagent draw per click.

## Windows
Plain Node 20+, `--detach` uses `windowsHide`. The README lists Windows as supported. To confirm on the owner's PC at install: `node --version`.

## Limits
The page is served on the machine that runs the agent. A cloud session cannot show it to the owner, so cloud threads run the grill on their PC through Remote Control, or fall back to decision cards (`skills/adapted/grill-first/`).

## Verdict
Use as is. Pinned copy: `skills/vendor/grill-with-ui/`.
