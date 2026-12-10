# Daily ticket count

How many tickets the team may start in this repo in one day. It is chosen by the person when the project is set up, never assumed by an agent (the owner, 2026-12-10). It lives in one line of `stations.md`:

```
daily-ticket-count: 5
```

- A whole number from 1 up: the most tickets that may get the `in-progress` label in this repo in one day (America/New_York). `run-next-ticket` stops with "daily ticket count reached" at that number, and the coordinator starts no more ticket threads that day.
- `none`: no count. The plan's own usage limit is the only brake.
- Missing line, or anything other than a number or `none` (such as the template's placeholder): treated as `none`, so older repos keep running, but `run-next-ticket` says in its report that the line is missing and the person should choose. Agents never write or change this line on their own: it is the person's choice, through a pull request they merge.

Read only from the default branch's `stations.md`, never from a pull request.

## Who asks, and when

- Setting up a new project (`build-flow` step 1, `grill-first`): the grill always asks it, with this page's table as the guidance. The answer goes into `stations.md` before the first ticket.
- Installing the setup on a new account (`setup-from-zero`, also the claude-unwrap install): asked once. The answer goes into the `daily-ticket-count:` line of `team/kit/stations.template.md` in the person's Home Repo, so every new project starts from it and its grill recommends it. Each project can still pick its own number.
- Changing it later: the person says the new number, and a pull request changes the one line.

## Helping the person choose

Ask which Claude plan they use first, then recommend from this table. Say plainly that the numbers are starting points, not measurements: Anthropic publishes the plans' limits only as multiples of Pro, and a ticket's cost depends on its size, the model and how many fix rounds it needs.

What the plans say (claude.com/pricing and the Claude Code help article, read 2026-12-10):

- **Pro** ($20 a month): a five-hour session limit and a weekly limit.
- **Max** ($100 a month): 5x Pro, in both the five-hour and the weekly window.
- **Ultra** ($200 a month): 10x Pro weekly, and no five-hour limit for verified accounts.
- **Team**: standard seats get somewhat more than Pro; premium seats get 5x standard.
- Claude chat, Claude Code and every agent run share the same limits. The person's own Claude use that day comes out of the same pool.
- Usage credits (extra usage at API rates) keep work going past a limit, but cost real money. The owner's setup uses none.

| Plan | Recommended start | Why |
|---|---|---|
| Pro | 1 a day | One ticket runs a Builder, a Tester and two or three reviewers, each in a fresh session. More than one a day can use the five-hour window up and leave nothing for the person's own chats. |
| Max | 3 to 5 a day | 5x Pro. Start at 3, raise it after a week if the weekly meter (`/status`) still has room on day 5. |
| Ultra | 8 to 10 a day, or `none` | 10x Pro weekly with no five-hour limit. `none` is fine for a person who accepts that a heavy build day can use up the week early. |
| Team | Standard seat: 1. Premium seat: 3 to 5 | Seat limits as above, per person running the team. |

Keep about a third of the week for the person's own use. After the first week, read the weekly meter with `/status`: if it ran out before the week ended, lower the count; if more than half was left, raise it. A count that keeps running the week out early is wrong even when every ticket shipped.
