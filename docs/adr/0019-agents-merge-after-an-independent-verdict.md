# 0019: Agents merge two-way-door tickets after an independent verdict

Date: 2026-12-07
Status: accepted by the owner on a decision card, 2026-12-07 ("Agents merge after independent pass"). In pilot: not in force in any repo until the steps under Decision, point 6, are done. Changes "the owner merges every pull request" (2026-12-01, ADR 0013) and part D of spec 04 for `door:two-way` tickets only.

## Context
The owner merges every pull request, which makes them the brake on routine work, and a green check has not been enough for them to trust a merge (2026-12-03: features reached them with bugs). Lauren Tan's pstack, reviewed 2026-12-07 (`mods/reviews/2026-12-07-100x-and-pstack-review.md`), lands a change on a verdict: one run of the change by an agent that did not write it. The owner, 2026-12-07: "If their setup helps me ship better code faster, then we should use that setup instead."

Four adversarial rounds (2026-11-26) showed why agents could not merge before: the ticket's code runs in the session and account that also write the reviews, so the code under review can change what the reviewers read, and any agent can write any comment.

## Decision
1. **A verdict lets a pull request land, a green check does not.** One Verifier per pull request runs the change the way a user would, parent against head, and posts `PASS`, `PASS+NOTES` or `FAIL` with the head commit (`team/kit/routines/verify-pr.md`, format in `team/kit/docs/agents/graph.md`).
2. **Only an agent that did not write the code can give one.** The Verifier runs in its own session and cloud environment under its own GitHub account, named in the repo's `stations.md` as `verifier-login`. That account is a Read-role collaborator: it can read and comment, and cannot push, merge, label or edit other accounts' comments. The build sessions hold no token for it, and the verify environment holds no product keys and no real data, because the ticket's code runs there. This is the separate sandbox and the second account part D of spec 04 asked for.
3. **A verdict covers a change, not a commit id.** `team/kit/scripts/verdict-check.sh` looks at the comments of the verifier account only: the newest must be a `PASS` or `PASS+NOTES` verdict and none may have been edited. It replays the verdict commit's change onto the default-branch commit the head sits on and requires exactly the head's tree. It also requires that the head merged into the default branch gives the same tree as the verified change merged into it. A rebase that changes nothing of the ticket keeps the verdict; one changed character, or the same lines in another place, does not. The comment list is fetched twice and must agree, so a page cannot be skipped.
4. **The merge call is made where nothing from the pull request has run**, after `ticket-ship-check.sh` and `verdict-check.sh` both pass as base copies and CI is green on the head, one pull request at a time, and the merge is read back from GitHub. The spec's words are "the ticket session merges"; read together with its own precondition that a build session's token cannot merge, that is a Ship session, not the session that ran the ticket's code. (Reading by Claude, 2026-12-07; the owner to confirm before point 6 is done.)
5. **Still the owner's:** `door:one-way`, any protected path, anything after 3 fix rounds, production releases, any change that loosens a gate, and `learn/` pull requests.
6. **Before it turns on, per repo, one repo first.** Turning it on is the owner setting `auto-merge-tickets: on` in that repo's `stations.md`. First, all of these (found by the security review of the first build, 2026-12-07):
   - The three token tests in `team/TEAM.md` are refused from a build session and from the verify environment.
   - The ticket's code, which the Verifier runs, cannot reach the verifier account's token (no environment variable, no `gh` config, no injected sign-in it can use). Otherwise the code under test can post its own `PASS`.
   - A verdict cannot be undone by the build account. Today an account with write access can delete another account's comment without a trace, so deleting a `FAIL` brings an older `PASS` back. The verdict moves to a record that account cannot edit or delete (for example a commit status on the head, with its author checked), or the build account loses that right.
   - The door label, the ticket's acceptance checks and the fix-round count come from a source the build account cannot change. Today it can relabel a ticket and edit its text.
   - CI is green on the head merged with the current default branch, or the head is up to date with it. A verdict that survived a rebase was run on an older base.
   - The verifier account is pinned by its numeric id as well as its login, and is never the pull request's author.
   - 5 pilot pull requests have run the full path with the owner pressing merge on a verdict the script accepted.

## Alternatives considered
- The owner keeps merging everything: safe, and the reason routine tickets wait.
- Merge on green checks and reviews (the old `auto-merge-tickets: on`): rejected on 2026-11-26, because the reviews can be changed by the code they review.
- A verdict from the build session: the same weakness.

## Consequences
- One more session per ticket pull request, a fresh one on the build model or a stronger one (ADR 0023), and a second GitHub account and cloud environment per repo that the owner sets up once.
- A push after the verdict needs a new verdict unless the patch is unchanged.
- The verdict is as good as the Verifier's run. It cannot see what it did not try, so the Security reviewer, the guardrails and the one-way-door rule stay as they are.
- What is still on trust during the pilot, and why the owner still merges: the verify environment's token being out of reach of the build sessions and of the ticket's code that runs in the verify session; that nobody with write access deleted a verifier comment; that the ticket's text and labels are what the owner approved; and which model wrote a comment (ADR 0023). Each is a condition in point 6.
