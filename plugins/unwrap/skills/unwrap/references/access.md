# Access: dependencies in the right order

Each item: what it is for, which goal needs it, the exact step for the person, how you check it from your side. Skip what no approved goal needs, and say so in the report. You never see a password, cookie value, token or key; you check that the thing works.

| # | Item | Needed when | Person does | You check |
|---|---|---|---|---|
| 1 | Git host login (`gh auth login` or GitLab `glab auth login`) | any repo work | signs in through the browser flow | `gh auth status` prints their login |
| 2 | Home Repo folder on disk | always | names the folder (recommend a short path without spaces) | folder exists, is empty or is a Git checkout |
| 3 | Folder access in the desktop app | desktop app | adds the Home Repo folder and each live project folder to the session's allowed folders | you can list each folder |
| 4 | Claude in Chrome extension | goals that read or act on websites (analytics, CMS, ad platforms, app stores, social) | installs the extension, signs in, allows the sites the goals need | the Chrome tools list a connected browser and open a tab |
| 5 | Cookie import | a site the workflow must be signed into | imports cookies for that one site from a browser they are signed into (the browser pane's menu offers it); unticks every other site | the page loads signed in; you never read the cookie |
| 6 | Connectors | mail, calendar, drive or docs, design, project, analytics | connects each in claude.ai or the app's connector settings and grants the least scope | one read call per connector returns their data |
| 7 | MCP servers | tools not covered by connectors (design tools, databases, local apps) | approves each server, from its vetted source | the server's tools appear and one read works |
| 8 | API keys | products that call paid APIs, cloud routines | puts each key in the cloud environment's secret store or a local `.env` the repo ignores; never in a prompt or file you write | the product's health check passes; `.env` is in `.gitignore` |
| 9 | Repository access for the Claude GitHub App | cloud sessions and routines | grants the app access to each repo | a cloud session can clone it |
| 10 | Phone or push | they want briefs on the move | enables notifications in the app | a test notification arrives |

Order matters: 1 and 2 before any install, 3 before the Home Repo is written, 4 and 5 before any browser-driven first run, 8 last and only for goals that need it.

Traps:
- Cookie import for "all sites" hands over far more than a workflow needs. One site at a time.
- A key pasted into chat is in the transcript forever. Stop the person before they paste; point them at the secret store.
- The extension is for the person's real browser with their real sign-ins; treat every action in it as theirs, and never sign out or change account settings.
