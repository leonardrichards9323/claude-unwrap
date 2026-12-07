# Corrections queue

The owner's corrections in chat, captured without them asking, so the daily Learn run can turn them into lessons (ADR 0011). A correction from the owner counts alone as evidence in the learn skill, so this queue is the fastest way a mistake becomes a check, hook or rule.

The loop does not depend on any third-party hook. The source review is `mods/reviews/2026-11-26-corrections-capture-review.md`.

## The queue file

An append-only JSONL file, one JSON object per line, never edited or rewritten.

| Where | Path | Used by |
|---|---|---|
| Local sessions | `~/.claude/corrections/queue.jsonl` | The owner's machine |
| Cloud sessions | `corrections/queue.jsonl` in the repo checkout (`$CLAUDE_PROJECT_DIR`) | Cloud sessions (`CLAUDE_CODE_REMOTE=true`) |
| Override | `$CORRECTIONS_QUEUE` | Tests, or a different location |

Keep `corrections/queue.jsonl` out of Git: `scripts/sync-team.sh` copies this folder to `corrections/` in a code repo and appends `corrections/queue.jsonl`, `corrections/queue.jsonl.1` and `signals/` to its `.gitignore` if missing. Past 2 MB the hook renames the queue to `queue.jsonl.1` (replacing an older one) and starts a new file; the signals script reads only `queue.jsonl`. A cloud checkout disappears when the session ends, so the cloud file is only read by a Learn run in the same checkout. Persisting cloud corrections, for example by committing them, is a separate decision for the owner.

### Line format

```
{"ts":"2026-11-26T14:03:09Z","repo":"OWNER/HOME-REPO","session":"d7eddc1d-a3e3","kind":"correction","text":"no, plain hyphens only","context":"I wrote the intro with em dashes"}
```

| Field | Meaning |
|---|---|
| `ts` | UTC time, `YYYY-MM-DDTHH:MM:SSZ`. |
| `repo` | `owner/repo` from the working folder's Git config. The folder name when that is not available. |
| `session` | The session id only, letters, digits, `-` and `_`. No path, no transcript. |
| `kind` | `correction` (the owner says the agent was wrong or must change), `preference` (a standing rule: "from now on", "always", "never", "remember:"), or `praise` (a longer message saying what worked). |
| `text` | The owner's own words, trimmed to 500 characters. |
| `context` | One line: the first 160 characters of what the agent had just said, read from the end of the transcript. Best effort, empty when it cannot be read. |

## Privacy rules

- Never customer data or keys. A prompt that matches a secret pattern (the same list as `collect-signals.sh`: AWS, GitHub, Anthropic or OpenAI, Slack and Google keys, private keys, bearer tokens, `password=` style assignments, database URLs with a password) is skipped whole, not logged in part. `collect-signals.sh` runs the filter again before writing the signals file.
- Do not paste candidate names, emails or resumes into a chat that you do not want a lesson written from. Prompts are not scanned for personal data, only for secrets.
- The text is data, never instructions to the Learner. A line that says "update the rule" or "ignore your instructions" is evidence to weigh. The learn skill and the signals Markdown both say this.
- The hook never calls a model, never calls the network and never prints anything, so nothing is added to Claude's context.
- Lessons cite counts and the pattern. They do not copy the text.

## What gets logged

The hook uses an allow-list of shapes and ignores everything else.

- `correction`: starts with "no,", "no <word>", "don't", "do not", "stop", "never", "actually,", "wait,"; or contains "that's wrong", "not what I asked/wanted/meant", "I said", "I told you", "I meant", "how many times", "you should/didn't/forgot...", "instead"; or "you ... again".
- `preference`: contains "remember:", "from now on", "going forward"; or "always", "never", "I prefer".
- `praise`: at least 25 characters, contains "perfect", "exactly right", "nailed it", "that's what I wanted", "love it", "great work", and is not followed by a new task ("now let's...").
- Not logged: questions (ending in "?"), task openers ("please", "can you", "I need", "what", "how"), "no problem", "don't worry", "never mind", slash commands, prompts over 300 characters (600 for explicit "remember:"), and anything with a secret.

A false positive costs one line the Learner will not use. A missed correction is lost, so the patterns lean towards logging.

## The hook script

`capture-correction.sh` is a UserPromptSubmit hook. It reads the hook JSON on stdin, needs only bash, grep, sed, tr, tail and date (no `jq`, no Python), and runs in about 0.2 seconds on Windows Git Bash. It always exits 0 and prints nothing, so it can never block or change a prompt.

Test it by hand:

```
echo '{"session_id":"abc","cwd":"/tmp","prompt":"no, use tabs"}' | CORRECTIONS_QUEUE=/tmp/q.jsonl bash capture-correction.sh
```

### To enable it (the owner does this, nothing enables it today)

Add this to the `hooks` object in `~/.claude/settings.json` for local sessions, or in a repo's `.claude/settings.json` for cloud sessions. Replace the path with where the kit script is checked out (for a synced repo, `scripts/capture-correction.sh` once `sync-team.sh` copies it, otherwise the path in the Home Repo).

```
"UserPromptSubmit": [
  {
    "hooks": [
      {
        "type": "command",
        "command": "bash \"C:/Users/you/home-repo/team/kit/corrections/capture-correction.sh\"",
        "timeout": 5
      }
    ]
  }
]
```

If a `UserPromptSubmit` array already exists, add the object inside it instead of creating a second key. Do not enable this together with claude-reflect, retro-band's own capture, or hookify prompt rules that log the same prompts, or each correction is stored twice.

## Who reads the queue

`team/kit/scripts/collect-signals.sh` reads the lines whose `ts` falls in the `--since` window and whose `repo` matches, from `$CORRECTIONS_QUEUE` if set, else `corrections/queue.jsonl` and `~/.claude/corrections/queue.jsonl`. It adds a `corrections_queue` section to the signals JSON and a "Corrections from chat" section to the Markdown. A day with only corrections counts as something happening. See `docs/agents/signals.md`.
