# Question bank and design tree

Rounds of at most 4 cards. Recommended option first, labelled "(Recommended)". A question appears in a round only when everything it depends on is settled. The person can always answer "Other".

## Round 0: consent (before any reading)

- Q0.1 May I read your Claude setup (settings, plugins, skills, memory, hooks) and list the repos and tools on this machine? Nothing is changed. **Yes (Recommended)** / Only the folder I say / No, describe what you would read first.
- Q0.2 Where will decisions be recorded? **A decisions file in your new Home Repo (Recommended)** / In this chat only.

## Round 1: the end (after the audit summary is confirmed)

- Q1.1 Open, no options: "When this is set up, what should be true about your work that is not true today?"
- Q1.2 What kinds of work will Claude do with you? Multi-select: software (apps, sites, APIs) / interface and product design / marketing (copy, SEO, outreach, content, offers) / writing and documents / operations and automation (schedules, inboxes, reports) / research / data and spreadsheets / media (video, photo, audio).
- Q1.3 In 90 days, what is the one result you would point at? Open, then confirm as a sentence.
- Q1.4 What would make this a failure even if everything technically works? Open. Typical answers to offer as examples only: "it costs more than it saves", "I spend my day approving", "the output sounds like a robot", "it touches clients without me".

## Round 2: shape of the work (unlocked by Q1.2)

- Q2.1 Which projects are live right now? List them with a folder or repo each. Facts you looked up go in as pre-filled options.
- Q2.2 Where does work get tracked? **GitHub Issues (Recommended if their repos are on GitHub)** / GitLab / Linear or Jira / Local markdown files / Nowhere yet.
- Q2.3 Who else touches the work? Just me / A small team (names and roles) / Clients see the output.
- Q2.4 How much do you want to approve by hand? **Specs, ticket lists and anything that sends, publishes, deletes or spends (Recommended)** / Everything / Only the one-way doors.

## Round 3: voice and standards (unlocked by Q1.2)

- Q3.1 How should Claude write for you and your clients? **Plain English, short sentences, regular hyphens, no filler (Recommended)** / Formal / Match samples I will give you (they point at files).
- Q3.2 Which of these are rules for everything that ships? Multi-select, all recommended: no em dashes / dates on every claim, never "currently" without a date / no secrets or personal data in Git, issues or chats / a stated reason for every new dependency / screenshots before asking for a design review.
- Q3.3 Glossary: which words in your work mean something specific (client, lead, brief, sprint, ticket)? Open; each answer becomes a glossary line.

## Round 4: the team (unlocked by Q2.1 and Q2.4)

- Q4.1 Which roles do you want on day one? Multi-select, recommended set first: Planner (grills you, writes the spec, cuts tickets) / Builder / Tester (writes acceptance tests from the ticket alone) / Code reviewer / Security reviewer / Merger (checks and hands you pull requests) / Learner (daily lessons) / Researcher / Chief of staff (one short daily brief). Design-heavy people also get a Designer role (house-design skill). Marketing people get a Marketer role (marketing packs plus the review standards).
- Q4.2 Nicknames for roles so you can tell them apart? **Yes, I will give a theme (Recommended)** / Plain role names.
- Q4.3 Models and effort. **Medium effort by default; Sonnet for routine runs; Opus for grilling, design and review; high effort only for verification, open-web research and hard debugging (Recommended, ADR 0001)** / Opus everywhere / Cheapest everywhere.
- Q4.4 Brakes. **At most 3 fix rounds per ticket then to you; a run never weakens a test or gate; only the Merger merges and only what you allow; no paid extra usage (Recommended)** / Change one of these (say which).

## Round 5: the learning loop (unlocked by Q4.1)

- Q5.1 Capture your corrections from chat into a queue the daily Learn run reads? **Yes, local hook, no model calls, secret filter (Recommended)** / No.
- Q5.2 How often should Learn run? **Daily, only if something happened (Recommended)** / Weekly / Only when I ask.
- Q5.3 What may a lesson change on its own? **Only declarative check rules that pass on current code; everything else is a pull request you merge (Recommended)** / Nothing on its own / Also skill text.
- Q5.4 Which real-world results should feed it? Open with examples from their goals: app store reviews, analytics, campaign replies, client feedback, revenue.

## Round 6: surfaces and access (unlocked by Q2.1)

- Q6.1 Where do you work with Claude? Multi-select: Claude Code desktop app / terminal / claude.ai chat / cloud sessions and routines / phone.
- Q6.2 Which folders may Claude read and write? Pre-fill from the audit. Recommend: the Home Repo folder and each live project folder, nothing under the home directory root.
- Q6.3 Browser. **Install Claude in Chrome and allow the sites your workflow needs; import cookies only for those sites, from a browser you are signed into (Recommended)** / Built-in browser pane only / No browser automation.
- Q6.4 Connectors and MCP. Pre-fill from goals: mail, calendar, drive or docs, design tool (Figma), project tool (Linear, Jira, GitHub), analytics, ad platforms, CMS. Multi-select.

## Round 7: packs and mods (unlocked by Q1.2, Q6.1)

- Q7.1 Core packs. **Superpowers (process discipline), Matt Pocock's engineering and productivity skills (grill-me, to-spec, to-tickets, tdd, code-review, retro), Anthropic's official skills (Recommended)** / Pick individually.
- Q7.2 Dashboards and guards (Claude Code only). **Context meter, blast radius guard, subagent panel, agent graph, cache cost warning, edit replay, correction band, session ledger (Recommended)** / Pick individually / None.
- Q7.3 Discover results: one card per proposal from the `discover` skill (name, what it adds, source, licence, effort, cost, verdict). Yes / No / Later.

## Round 8: schedule and budget (unlocked by Q4.1, Q6.1)

- Q8.1 Scheduled runs (dispatcher, merger, learner, daily brief) in the cloud? **Not yet; run the graph by hand first, schedule after the first week (Recommended)** / Yes, now / Never.
- Q8.2 Time zone and quiet hours. Pre-fill from the machine.
- Q8.3 Budget. **Stay inside the plan, no paid extra usage; the plan limit is the brake (Recommended)** / A monthly cap in dollars (say it).

## Round 9: first run (unlocked by everything above)

- Q9.1 Which small real task do we run first through your new flow? Offer three from their goals, each under an hour and a two-way door.

## When the person is unclear

- Ask for an example of a good week and a bad week.
- Ask what they did last week that they wish Claude had done.
- Offer three concrete pictures of the setup (minimal, standard, full team) with cost and approval load for each, and let them pick one to react to.
- Pull facts from their own files: a README, a client folder, a recent chat export. Questions grounded in their material get real answers.
- Never ask two things in one card. Never ask what the audit already answered.
