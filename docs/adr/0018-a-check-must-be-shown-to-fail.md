# 0018: A check must be shown to fail

Date: 2026-12-07
Status: proposed (accepted when the owner merges this). Extends ADR 0011 and ADR 0013; changes nothing they lock.

## Context
The owner asked (2026-12-07) to ship without second-guessing quality, after features reached them with bugs (2026-12-03). A review of pstack (Lauren Tan) and 100x-engineer-skill (`mods/reviews/2026-12-07-100x-and-pstack-review.md`) found one rule both rest on and the work graph lacked: a test or check counts only after it has gone red on a broken version. The Tester's role file asked for this in one line of prose; nothing checked it. The Merge station proved that tests pass, never that they could fail.

## Decision
1. **Red proof at the Merge station.** With a `red-proof-command` line in `stations.md`, the station runs the acceptance tests on the default branch's code without the ticket's changes, in its own worktree, before any ticket code runs. They must fail there. If they pass and the main run is green, the result is red and goes to the Tester.
2. **Waiver, by the Tester only.** A ticket that changes no behaviour carries `red-proof-waiver-<ticket>.md` on the acceptance branch with the reason. `review-inputs.sh` hands it to the Code reviewer, and the hand-off comment shows the proof line to the owner; a waiver on a ticket that changes behaviour is a must-fix. Who pushed a waiver is not provable (one shared token), which is why it is always shown.
3. **Review rules.** A test must fail when the behaviour breaks. A bug fix sits at the first place the code went wrong. Claims are marked measured, inferred or guess, and only measured ones are evidence.
4. **Fix rounds.** The same red after two fixes: the shared assumption is written down and tested before a third.
5. **Per repo.** The stations line is optional, so a repo turns the proof on in its own pull request.

## Alternatives considered
- Install pstack or 100x: a second workflow beside the work graph, with defaults that conflict with ADR 0001 and ADR 0013.
- Mutation testing of every changed line in CI: stronger, but slow, and GitHub Actions minutes ran out once already (2026-11-28). It can come later for guardrail modules only.
- Keep it as an instruction to the Tester: that is what existed.

## Consequences
- One more run of the acceptance tests per Merge station run, and a second package install where the repo has a front end. No extra model calls.
- A new way for a run to go red, counted in the 3 fix rounds.
- The proof is coarse: one failing acceptance test is enough. The Tester's own check and the Code reviewer cover the rest.
- The proof runs the Tester's tests in the session, under the same limits as the rest of the Merge station.
