# Why a human merges agent-written code

Short version of ADR 0003 in the Home Repo template (`templates/home-repo/docs/adr/0003-a-human-merges-agent-code.md`).

In the source setup, the Merge station ran a ticket's code (its tests) in the same session that then wrote the review inputs and posted the reviews, under one shared GitHub account. Four adversarial review rounds on 2026-11-26 showed:

1. A "rules-only" head built on the parents of an old merge commit could pass a naive check while the real merge undid merged work. Fixed by checking the shape of history with Git plumbing on exact commits.
2. A planted `core.fsmonitor` in a shared `.git` ran code with the Merger's token on the next `git status`. Fixed by running every Git call with fsmonitor and hooks off, and by never running pull request code where a merge-capable token exists.
3. A process the tests left behind rewrote the merge script, a standards file and the diff file the reviewers read, after the station printed green. Narrowed by process-group kills and before-and-after comparisons; not closed.
4. A review was carried onto a commit its reviewer never read. Fixed by stamping every review with `head: <sha>` and re-running whenever the head moves.

The scripts now catch 1, 2 and 4 and keep each attack as a test. Nothing mechanical can catch 3 while ticket code runs in the same session as the review input, and nothing can prove who wrote a review comment from one shared account. So `auto-merge-tickets` is off by default: the Merger checks and posts, and a human merges with the result in front of them. Only a pull request that adds at most 3 declarative rule files (data applied by `grep`, structurally checked, CI green) lands on its own.

Turning ticket auto-merge on needs two things first: a Merge station in a separate sandbox from the review-input step and the reviewers, with no write access outside its worktree; and a separate account for review comments. Both are the person's call.
