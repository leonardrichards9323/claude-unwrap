# Human-only: what only you can do

Claude walks you through each of these when a goal needs it, waits, and then checks the result from its side. It never sees a password, cookie value, key or token. The order below is the order the setup needs them.

## Before install
1. **Sign in to Claude** (the desktop app or the terminal) and to **GitHub** (`gh auth login`, browser flow) or your Git host.
2. **Pick the Home Repo folder** on disk. A short path without spaces is easiest.
3. **Grant folder access** in the desktop app for the Home Repo folder and each live project folder. Not your whole home directory.

## For browser-driven goals
4. **Install Claude in Chrome** and sign in. Allow only the sites your workflow needs. Every action in it is yours; Claude never signs out or changes account settings.
5. **Import cookies per site**, only for a site the workflow must be signed into, from a browser you are signed into. Untick every other site. Never import "all sites".

## For connected tools
6. **Connect connectors** (mail, calendar, drive or docs, design tool, project tool, analytics, CMS) with the least scope each needs. Claude checks each with one read.
7. **Approve MCP servers** from vetted sources only, after reading the verdict Claude gives you.

## For cloud and keys
8. **Put API keys in the right place**: the cloud environment's secret store, or a local `.env` that the repo ignores. Never paste a key into chat. If you already did, rotate it.
9. **Grant the Claude GitHub App** access to each repo that cloud sessions or routines will use.
10. **Token setup for routines** (only if you turn scheduled runs on): one environment may hold a token that can merge or push to the default branch, and it never runs code from a pull request. Every other environment gets a token that can do neither. Test it with the three refusals in `team/TEAM.md` before the first real ticket.

## Always yours
11. **Approve specs and ticket lists.** Scope and priorities are yours.
12. **Merge.** Agent-written code waits for you by default. Only declarative rule files may land on their own.
13. **Every one-way door**: anything that sends, publishes, deletes, spends, contacts a client or user, changes production or a guardrail rule.
14. **Upload claude.ai skills** yourself: skill settings, Upload new version, one `.md` at a time. Claude cannot do this.
15. **Talk to humans**: clients, vendors, lawyers, team members.
16. **Accounts, billing, passwords.** Agents never hold them.

## At hand-off
Claude gives you this list again with a status per item: done, skipped (no goal needs it), or waiting on you.
