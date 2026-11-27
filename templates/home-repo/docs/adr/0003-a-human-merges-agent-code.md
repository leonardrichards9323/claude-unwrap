# 0003: A human merges agent-written code; only declarative rules may land on their own

Date: <date>
Status: accepted (<person>, <date>)

## Decision
- Automatic merging of ticket pull requests is off by default (`auto-merge-tickets: off` in each repo's `stations.md`; a missing line means off). The Merger runs the ship check, posts the result, labels the ticket `ready-for-human`, and <person> merges.
- The one exception: a `learn/` pull request that adds at most 3 new declarative rule files under `standards/rules.d/` and nothing else, on the current tip of the default branch, passed by the structural check and by green CI. Agent-written code, including a check script, never merges without a human.
- One-way doors (send, publish, delete, spend, contact, production data or schema change, guardrail change) always wait for <person>.
- Turning ticket auto-merge on is <person>'s decision, per repo, and needs first: a Merge station that runs in a separate sandbox from the review-input step and the reviewers, with no write access outside its worktree; and a separate account for review comments, so a review cannot be written by the agent whose code it reviews.

## Context
In the source setup, four adversarial review rounds (2026-11-26) showed that code run at the Merge station could leave a process behind that replaced the diff the reviewers read and the standards they read it against, and that every agent posting from one account means a review comment proves nothing about who wrote it. Scripts can check the shape of history and which files changed; they cannot tell whether product code is honest. So ticket review rests on reviewers and on steps a model follows from a prompt, and that is not enough to merge on without a human.

## Consequences
- The person's merge queue is the brake on throughput. The daily brief lists what waits.
- The Ship routine is the only environment whose token may be able to merge or push to the default branch, and it never checks out or runs anything from a pull request. Every other environment must have a token that can do neither. <person> sets this up and tests it before the first real ticket (three commands in `team/TEAM.md`, "What stays with <person>").
