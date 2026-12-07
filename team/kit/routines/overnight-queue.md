# Overnight queue

The owner names tickets and an end time and goes to bed. Each ticket gets one ticket session that runs to an end state without asking them anything (ADR 0021). State: built 2026-12-07, not yet run.

**Which part is yours.** If your prompt names one ticket, you are its ticket session: follow "Each ticket session" and skip "The coordinator". If your prompt names the queue (several tickets), you are the coordinator: follow "The coordinator" and "Morning report", and build nothing yourself.

## What the owner gives
The repo, the ticket numbers in order, and an end time in New York time. Nothing else is needed. Only they start a queue.

## The coordinator
1. Before each start, run `bash scripts/pre-claim.sh queue <owner/repo>` (the brake: none while 10 or more pull requests wait for the owner) and `bash scripts/pre-claim.sh ticket <owner/repo> <number>`. Count every ticket thread already running, queue or not: at most 5 at a time (`docs/agents/TEAM.md`, Brakes). A ticket that is not ready is reported in the morning, not fixed up. `door:one-way` tickets are never queued.
2. Start one thread per ready ticket with this line: `Read routines/overnight-queue.md in this repo and follow it exactly. Repo: <owner/repo>. Ticket: <number>. End time: <time, New York>.`
3. When a ticket session's hand-off asks for a verify session, start one (`routines/verify-pr.md`). On a `FAIL` verdict with more than an hour left, start a new ticket session for that ticket with the verdict as its next fix round; otherwise report it in the morning.
4. Start nothing new in the last hour before the end time.
5. At the end time, write the morning report.

## Each ticket session
It follows `routines/run-graph.md` with these additions:
- **Done is defined before the first step**: the hand-off of `run-graph.md` step 5, clean (merge station green, reviews clear on the head, and the interrogation where it applies) or stopped with a stated block. The verdict comes after you end; the coordinator sees to it.
- **Never ask.** A choice that can be undone is made and written in the decisions log. Where a rule can be read two ways, take the stricter reading and log it. A one-way door, anything under "What stays with the owner" in `docs/agents/TEAM.md`, a protected path or a missing secret is a block: stop that ticket, say exactly what is needed, and leave everything else as it is. Never merge, deploy, send, spend or delete to get further.
- **Decisions log.** Keep it from the first step (format in `docs/agents/graph.md`, "Decisions log") and post it on the pull request at the end, or on the ticket when there is no pull request.
- **Stop cleanly at the end time.** Finish or back out of the current step and push work in progress to the ticket branch (never to the default branch). Then go through `run-graph.md` step 5 "Stopped" and step 6: label `ready-for-human`, the run record, and a ticket comment that says where it stopped, the first step for whoever picks it up, the Tester's acceptance head commit id and the fix rounds used. Start nothing new.
- **Picking up a stopped ticket** happens only after the owner puts it back to `ready-for-agent` (a ticket that ran out of night is their call to continue). The new session reads the stop comment and the decisions log first. A stop comment after a claim comment releases that claim. The fix rounds already used still count. What the log says was done is not redone; what it says was proven is checked once on the real thing.
- The 3 fix-round cap, the gates and every "never" of the role files hold at night as by day. Nothing is skipped, disabled or weakened to finish in time.

## Morning report
One message from the coordinator to the owner in the project chat, shortest first:
- Finished: ticket, pull request link, verdict or "ready for you", one line on what it does.
- Blocked: ticket, what stopped it, the one thing needed from them.
- Not started: ticket and why.
- Then one "merge this next", checked live at that moment (green checks on the head, 0 commits behind the default branch, mergeable, reviews on that exact head), never a list to merge in order.
