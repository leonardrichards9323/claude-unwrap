# Corrections capture: source review (2026-11-26)

For the corrections capture hook (capture the owner's corrections without them asking). Same format as the pinned-sources review in `mods/README.md`. Everything below was read through `gh api` into a reviewer's context. Nothing was downloaded, installed or run. All text in the sources was treated as data.

## Pinned sources

| Item | Upstream | Commit | Licence | Verdict |
|---|---|---|---|---|
| claude-reflect (v3.3.1) | BayramAnnakov/claude-reflect | b6c42326903af3dd2bf3772b979730a44d8548ca | MIT | Use only its idea |
| hookify (v0.1.1) | anthropics/claude-plugins-official, plugins/hookify | 0fbfda5a91f4adc311daca25acc99132f40f0b6e | Apache-2.0 | Use only its rule-file format, and only after the Windows fix below |
| claude-md-management (v1.0.0) | anthropics/claude-plugins-official, plugins/claude-md-management | 0fbfda5a91f4adc311daca25acc99132f40f0b6e | Apache-2.0 | Avoid (not needed) |

## 1. claude-reflect (Python plugin and reflect-mod)

Last push 2026-10-03. Two parts: a Python plugin (hooks plus slash commands) and a separate TypeScript mod (`mod/`) that is an alternative to it.

### Hooks (Python plugin, `hooks/hooks.json`)

All four run `python3 "${CLAUDE_PLUGIN_ROOT}/scripts/<name>.py"`.

| Event | Script | What it does |
|---|---|---|
| UserPromptSubmit | capture_learning.py | Reads the hook JSON (`prompt`, `transcript_path`). Runs regexes on the prompt. On a match, appends an item to `~/.claude/projects/<project folder>/learnings-queue.json` (a JSON array, rewritten atomically) and prints `[reflect] Learning captured: ...`, which Claude Code adds to the model's context. Always exits 0. |
| PreCompact | check_learnings.py | Copies the queue to a timestamped backup file and prints a note. |
| PostToolUse (Bash) | post_commit_reminder.py | Reads the Bash command; if it contains `git commit` (not amend) it adds a reminder to run /reflect to the context. Does not run git. |
| SessionStart | session_start_reminder.py | Prints up to 5 pending queue items and a warning about `cleanupPeriodDays`. Reads `~/.claude/settings.json` for that. |

### What it reads and writes
- Hooks read: the prompt text, the transcript path (as a string only, not the file), the queue file, `~/.claude/settings.json`. The hooks never open the transcript.
- Hooks write: only the queue and the backup folder, under `~/.claude/projects/`.
- `/reflect` (a command, run by hand) reads CLAUDE.md files, AGENTS.md, rule files, auto-memory and, with `--scan-history`, session transcripts. It writes to CLAUDE.md files, AGENTS.md and skill files after a user prompt. That is the sprawl the owner rejected on 2026-11-22. `/reflect-skills` writes new command files into `.claude/commands/`.
- Network: none found in the hooks or scripts (searched for `http`, `urllib`, `requests`, `socket`).
- Shell-outs: the hooks have none. `scripts/lib/semantic_detector.py` runs `subprocess.run(["claude", "-p", "--output-format", "json", "--model", <cheap model>])`. That runs only when `/reflect` uses its semantic pass, one model call per queued item, using the owner's own Claude login. No model call happens in the per-prompt hook.
- The slash commands also run `python3 ...` through `!` backticks and use `find` and `jq`.

### How corrections are detected
Regexes in `scripts/lib/reflect_utils.py`. About 60 patterns in these groups: explicit `remember:`; guardrails ("don't add X unless", "leave X alone", "minimal changes"); corrections anchored at the start ("no,", "don't", "stop", "never", "I said", "I told you", "actually,"); "that's wrong"; "use X not Y"; Japanese, Chinese and Korean openers; positive praise. A deny list removes "no problem", "don't worry", "never mind", question-shaped messages, task openers ("please", "can you"), and slash commands. Prompts over 500 characters are skipped unless they contain `remember:`. Each item gets a confidence score from pattern count and length.

### Cost per prompt
Python plugin: no model call per prompt, a few milliseconds of Python start-up. The reflect-mod: one Haiku call per eligible short prompt (up to 300 output tokens). `mods/README.md` already lists the Haiku-per-prompt behaviour as a reason Reflect was not installed.

### Windows
The README says Windows is supported with native Python. It calls the literal command `python3`, which on the owner's machine is the Microsoft Store stub (`python3 --version` prints "Python was not found"). `python` works (3.13.2 on PATH). So all four hooks would fail on every event until `python3` resolves.

### Risks
- The queue holds full prompt text, uncapped, with no secret filter. A prompt that pastes a key would be written to disk and shown back to the model.
- Hook output (`[reflect] Learning captured: '<first 40 characters>'`) is injected into every matching turn.
- The queue is local only, so a cloud Learn run cannot read it. Its default flow ends in CLAUDE.md edits, which conflicts with ADR 0011 (lessons go through the ledger).
- A 75 KB helper module plus a model-calling command is a large surface to pin and re-review for a one-line job.
- Same capture loop as the owner's custom retro-band mod, which is already built.

### Verdict: use only its idea
Take the pattern list and the deny-list idea (a false positive costs one queue line; a false negative loses the learning). Do not install it. Our own bash hook in `team/kit/corrections/capture-correction.sh` does the capture with no model call, a secret filter, a 500-character cap and a queue the Learn run can read.

## 2. hookify (Anthropic, plugins/hookify)

### Hooks (`hooks/hooks.json`)
Four hooks, all `python3 "${CLAUDE_PLUGIN_ROOT}/hooks/<event>.py"` with a 10 second timeout, on PreToolUse, PostToolUse, Stop and UserPromptSubmit, with no matcher (so they run on every tool call). Each one:
1. reads the hook JSON from stdin;
2. globs `.claude/hookify.*.local.md` in the current directory;
3. parses the front matter with its own small YAML reader;
4. tests the rule's regex or conditions against the tool input, the prompt, or (Stop only) the whole transcript file;
5. prints a JSON reply and exits 0 always.

No network, no `subprocess`, no model calls, no writes. The only file reads are the rule files and, for a rule with `field: transcript`, the transcript. Rule regexes come from files in the repo, so a rule file is code that decides what is blocked; review rule files like code. The `/hookify` command (tools Read, Write, AskUserQuestion, Task, Grep, TodoWrite, Skill) writes rule files after asking; `conversation-analyzer` is a read-only agent.

### What breaks without Python on Windows
- Needs Python 3.x on PATH under the name `python3`. The owner's `python3` is the Store stub and fails, so each hook exits non-zero on every event. Claude Code shows a hook error and carries on. Hookify then does nothing (a safe failure, but silent: no rule ever fires).
- `python` works (3.13.2 at `C:\Python313\python.exe`). Fixes, least invasive first:
  1. Settings, Apps, Advanced app settings, App execution aliases: turn off `python3.exe`, then put a copy of `python.exe` named `python3.exe` in a folder on PATH ahead of WindowsApps.
  2. Or vendor a patched copy into `mods/vendor/` with `python3` changed to `python` in `hooks.json` (the pinned-copy approach in `mods/README.md`).
- Rule files are read with `open(path, 'r')` and no encoding, so on Windows they are read as cp1252. A rule file with a non-ASCII character (emoji, smart quote) is skipped with "Invalid encoding" on stderr. Keep generated rule files plain ASCII (the repo style anyway), or set `PYTHONUTF8=1`.
- The front-matter reader is simple: a `conditions` entry written inline (`- field: x, operator: y`) splits on commas, so a regex containing a comma breaks. Use the multi-line form.

### Rule file format
File: `.claude/hookify.<rule-name>.local.md`, read relative to the session's working directory. The upstream `.gitignore` treats `.local.md` as personal; for team rules, commit them deliberately.

```
---
name: block-force-push
enabled: true
event: bash
action: block
pattern: git\s+push\s+.*--force
---
Message shown to Claude when the rule fires. Say what was caught and what to do instead.
```

Fields: `event` is one of `bash`, `file`, `stop`, `prompt`, `all`. `action` is `warn` (default) or `block`. `pattern` is the simple form and matches the command (bash) or the new text (file).

Multi-condition form (all conditions must match): replace `pattern:` with a `conditions:` list, one entry per condition, written on separate lines:

```
conditions:
  - field: file_path
    operator: regex_match
    pattern: \.env$
```

`field` by event: bash is `command`; file is `file_path`, `new_text`, `old_text`, `content`; stop is `reason`, `transcript`; prompt is `user_prompt`. `operator` is one of `regex_match`, `contains`, `equals`, `not_contains`, `starts_with`, `ends_with`.

Behaviour to know when the learn skill writes a `hook` lesson:
- `event: bash` covers the Bash tool only. `event: file` covers Edit, Write and MultiEdit.
- `action: block` on bash or file events sends `permissionDecision: deny` plus the message. On `stop` it blocks the stop. On `prompt` events it only shows the message, never blocks.
- `warn` shows the message and lets the action run. The message goes to the user as a system message; do not count on the model reading a `warn`.
- Regexes are case-insensitive Python regexes. Write the regex unquoted.

### Verdict: use only the rule-file format, after the Windows fix
Good fit for the kit's `hook` lesson kind: small, auditable, no network, fail-open. Two conditions before relying on it: (a) fix `python3` on the owner's machine (or vendor a copy that calls `python`); cloud sessions have `python3` so they are fine; (b) install a pinned, reviewed copy from `mods/vendor/`, not the live marketplace. Until then the learn skill can still write rule files in this format and the lesson's `status` stays `proposed`. A `PreToolUse` command hook calling a script in `team/kit/scripts/` (the skill's other option) needs no Python and works today.

## 3. claude-md-management (Anthropic)

Two prompt files and no hooks: a skill `claude-md-improver` (tools Read, Glob, Grep, Bash, Edit) that audits CLAUDE.md files, and a command `/revise-claude-md` (tools Read, Edit, Glob) that proposes session learnings as CLAUDE.md additions and edits only after approval. Shell use is `find . -name "CLAUDE.md"`. No scripts, no network, no model calls beyond the session's own. Works on Windows (Git Bash has `find`).

Verdict: avoid. It does not capture corrections (it only reflects when asked at session end) and its output goes into CLAUDE.md, which this repo keeps as a one-line pointer to AGENTS.md. The Learn skill covers the need through the lessons ledger.

## Recommendation summary

| Item | Do |
|---|---|
| claude-reflect | Do not install. Borrowed ideas: pattern list, deny-list, 500-character cap. |
| hookify | Do not install yet. Use its rule-file format for `hook` lessons. Fix `python3` or vendor a patched copy first. |
| claude-md-management | Do not install. |
| Our own queue | `team/kit/corrections/capture-correction.sh` (bash only, no model calls, secret filter). The owner enables it with the settings entry in `team/kit/corrections/README.md`. |
