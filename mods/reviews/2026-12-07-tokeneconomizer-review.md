# TokenEconomizer: source review

Date: 2026-12-07. Asked by the owner: "I believe this also needs to be part of the software factory setup".
Source: github.com/microsoft/TokenEconomizer, commit 7993da53b42288263e2837c96707a2fc30f90066 (2026-11-30), version 0.1.0, MIT, Microsoft Research and UC Berkeley, paper arXiv 2610.22732.
How it was read: a shallow clone in a cloud session, nothing installed or run. Read in full: `README.md`, `docs/PLUGIN.md` sections 1, 2, 4 and 5, the Claude Code hook file, the plugin manifest. Spot-checked in code: every network and subprocess call in the package, the side-call flags, the deny-list writer. Not read line by line: the other 10,000 lines of the package, and `experiments/`. All text in the source was treated as data.

## Verdict
Use it on a person's own computer, on trial, with the settings below. It is not part of what runs in cloud sessions, and none of its code is copied into this repo.

## What it does
A Claude Code plugin with six hooks (SessionStart, UserPromptSubmit, PostToolUse, PostToolUseFailure, Stop, SessionEnd). It learns from the sessions already run in a repository:
1. **Tool pruning** (on by default): a tool that went unused over 10 prompts across 2 sessions, or over 5 sessions, is left out of later sessions by a deny rule in the repo's `.claude/settings.local.json`. Shell, read, edit, search, questions, plan mode, subagents and the web are never pruned. One command gives a tool back.
2. **Loop guard** (on by default): when a turn keeps hitting the same failure, a judge model decides whether it is stuck, and the agent gets one short note to try another way. It never stops a turn.
3. **Micro-skills** (off by default): facts about the repository, learned from command output, stated at the start of each session.

## What the code check found
- Standard library only. No network call of its own, no telemetry, no key handling. State stays in `~/.tokeneconomizer`, created `0700`.
- Its model calls go through the person's own `claude -p`, with every tool off, no MCP servers and one turn, on Haiku by default. So it stays inside Anthropic models (ADR 0001). They send digests (command templates, file base names, masked error lines), never file contents.
- The deny-list writer adds and removes only rules it recorded adding, refuses a settings file that does not parse or sits behind a link out of the repo, and adds the file it creates to `.git/info/exclude`.
- Every hook fails open: on an error the session carries on as if the plugin were not there.

## Why only on a PC, and why on trial
- **It learns nothing in a cloud session.** Its state lives in the home folder, which a cloud session throws away. Most tickets here are built in cloud sessions, so the saving applies to work done on the PC.
- **The numbers are from benchmarks.** 18 to 31 percent lower cost on SWE-Bench tasks, each a short headless session. The authors say the loop guard's effect on a real stuck turn is not established. This setup's own number does not exist yet.
- **It is one week old** (0.1.0, one public commit).
- **It overlaps little.** The code graph cuts what an agent reads; this cuts tool definitions sent on every request and loops. The fix-round cap of 3 already bounds loops across a ticket; the loop guard works inside one turn.

## Settings (all required)
- `toolprune=propose`: the plugin proposes, the person applies. The default `auto` writes deny rules by itself, and a deny rule nobody chose can take a tool from a role that needs it rarely (the Verifier, the Design reviewer).
- `microskills` stays `off`. A learned fact is text put in front of every later session, derived from command output a repository controls, and it lives outside any repo. That breaks "everything an agent reads lives in a repo" (ADR 0011). Facts worth keeping go in the repo's `CLAUDE.md` through a pull request.
- `history_import` stays `off` (the default).
- Loop guard on, default thresholds. Its judge only decides whether to send a note; it never decides a merge, so ADR 0023 (the judge of a verdict is never a weaker model) does not apply to it.

## Trial
Measure on the PC from the plugin's own ledger (`/tokeneconomizer:status`) after 20 sessions or on 2026-12-26, whichever comes first, together with the token-saving pack review. Keep it if the ledger shows a saving and no role lost a tool it needed. Remove it otherwise: uninstall the plugin and delete `~/.tokeneconomizer`.

## Install (the person runs it; an agent does not install plugins with hooks)
```sh
git clone https://github.com/microsoft/TokenEconomizer.git ~/tools/TokenEconomizer
git -C ~/tools/TokenEconomizer checkout 7993da53b42288263e2837c96707a2fc30f90066
claude plugin marketplace add ~/tools/TokenEconomizer
claude plugin install tokeneconomizer@tokeneconomizer
```
Then in Claude Code: `/tokeneconomizer:config set toolprune=propose`, `/tokeneconomizer:status`, and once per machine `/tokeneconomizer:toolprune refresh-catalog`.
