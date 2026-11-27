# Lessons: the traps and rules learned the hard way

Generic, dated, from one working setup. Each line is a candidate for the person's own standards; the unwrap interview proposes the ones that fit.

## Writing and output
- **Regular hyphens, never em dashes**, in anything that ships. A CI check (`scripts/check-text.sh`) enforces it; instructions say "write regular hyphens" (the target), not "never use em dashes" (the ban). Machine-written text is recognisable by em dashes, "it's not X, it's Y" reveals, lists of three for rhythm, and trailing comma clauses.
- **Write history, not the present.** Date every claim. Never "currently" without a date. A wiki page or a memory that cannot be dated is a guess.
- **Short sentences, plain words, one idea per sentence.** Briefs under 150 words. Lead with what needs the person.
- **Say who wrote a message and what it said**, never by label or number.

## Sessions and context
- **Smart zone: about 150k tokens per session.** Quality falls as context fills. Hand reading-heavy and per-item work to subagents with fresh contexts and a word limit on their reports; write a handoff file at a phase boundary.
- **Grill, spec and tickets in one unbroken session.** Building happens in fresh ones.
- **Effort**: medium by default; high only for verification, open-web research and hard debugging. More effort mostly spends tokens and reaches the dumb zone sooner. One setup burned a week of credits in four days on Opus-everywhere.
- **Models**: cheapest for mechanical work, Sonnet for routine runs, Opus for grilling, design and review.
- **Append one dated line to the working log after each finished step**, so compaction loses nothing.

## Agents and the graph
- **The agent that writes is never the agent that checks.** Self-graded work passes itself. A fresh-context reviewer that is told your conclusion tends to confirm it: hand it the diff and the spec, not opinions.
- **Shared formats before fan-out.** Most collisions between parallel agents come from each guessing a heading, file name, label or exit code differently. Fix them in every brief.
- **Parallel agents only on disjoint files.** An agent that "fixes" a file it does not own creates a conflict found only at review.
- **Agents never run git writes.** The lead commits, one commit per ticket, after reading the diff.
- **At most 3 fix rounds, then a human.** A run never skips, disables or weakens a test or gate to get green.
- **Role files name the least tools.** Reviewers: Read, Grep, Glob. Planner: no Bash. Tools, not prompts, are the wall where a wall is needed; where two roles share a session and a token, the rule is still an instruction and the design must say so.
- **Reports fill the lead's context.** Enforce the word limit.
- **A subagent that says "done" has not been verified.** Read the diff, run the tests.
- **Determinism wins.** If a script, formula or regular expression can do a step identically every time, use it instead of an agent. Mechanical mistakes become checks; judgement calls become review rules.
- **Controls fail closed.** A guardrail, cap or budget missing an input refuses; it never passes by default.
- **Mark unverified vendor shapes.** Fields taken from docs and never seen live carry a mark and a smoke-test line.

## Merging and trust
- **A human merges agent-written code.** Four adversarial rounds (2026-11-26) showed ticket code run at a merge step could rewrite the diff the reviewers read and the standards they read against, and that comments from one shared account prove nothing about authorship. Only declarative rule files (data applied by `grep`, structurally checked, CI green) land on their own.
- **Branch protection on private repos needs a paid GitHub plan** (checked 2026-11-25). Gates report but cannot block a merge on the free plan, so the human merge is the brake, and the Merger re-checks gates itself.
- **Only one environment may hold a merge-capable token**, and it never runs code from a pull request. Test it before the first real ticket: a push to the default branch, an API merge, and a push of a workflow file must all be refused.
- **No merge commits on agent branches.** They can undo merged work without showing in a diff. Rebase to catch up.
- **A review names the commit it reviewed** (`head: <sha>`). A review carried onto a commit its reviewer never read is worthless.

## Learning
- **Everything an agent reads lives in a repo**, so the learning loop can change it with a pull request. A scheduled routine's prompt is one line pointing at a file; instructions inside a routine's prompt are invisible to history and to Learn.
- **One correction from the person is enough evidence.** Two pull requests otherwise. Two findings on one pull request are one piece of evidence.
- **Each lesson is exactly one kind**: check, hook, rule or ticket. Prefer a rule file over a script, a script over prose.
- **Measure "did it work"** with match terms per merged pull request, before and after. A rule that does nothing twice is proposed for removal. Files are never deleted.
- **Tools that write into `CLAUDE.md` on their own cause sprawl.** Take the idea (pattern list, deny list), not the tool.
- **A lesson from one client changes only that client's config.**

## Installing anything
- **Read the code before it runs.** Pin the commit, read every hook and script, note network and model calls, telemetry, writes outside its folder, last push, licence. Verdict: use as is, use the idea, avoid.
- **A confident number with no link is not evidence.** A video is a pointer to check, never a source. Find the original of a repost.
- **Installers that download binaries, or hooks that survive a permission denial, are a no.**
- **Telemetry on by default is a finding** even when the tool is useful.
- **"Free" with a paid tier for the good part is skipped.**
- **Cloud sessions load only committed repo content.** Nothing from the person's machine or plugin marketplaces reaches them. Vendor pinned copies into the repo.

## Claude Code mechanics (checked 2026-11-26 on Windows 11 with the desktop app)
- **Mods load from a local directory marketplace** registered under `extraKnownMarketplaces`; an environment variable for plugin directories did not load them in the desktop app.
- **Plugin options are per user, per machine** (cache keepwarm, a Home Repo folder). Project-scope plugins must be accepted on each machine.
- **Cache keepwarm pings are model requests.** Set them off; arm by hand before a known short break.
- **Built-in command names are refused** by mods (`/theme`, `/focus`, `/goal`). Register commands in try/catch and use your own names.
- **The status line is not drawn in the desktop app**; mirror it into a band above the prompt.
- **`python3` on Windows is often the Microsoft Store stub** ("Python was not found") while `python` works. Hooks that call a literal `python3` fail silently on every event. Fix with an alias or a vendored edit, and say which.
- **Git Bash has no `jq`.** Scripts that must run on Windows and Linux use Python or pure bash.
- **The text check reads tracked files.** Stage new files (`git add`) before running it, or grep them yourself.
- **Shell commands have a size limit** in some harnesses; long files are written with a file tool, not a heredoc.

## claude.ai
- **Claude cannot upload or update claude.ai skills.** The upload dialog accepts one `.md` at a time, not a zip. Hand the person self-contained single files and the one-line step; check a route works before asking them to do anything for it.
- **Project instructions are mostly pointers** to the Home Repo through the GitHub connector; detail lives in skills.

## Design
- **Never ship a component library's default look**; it reads as machine-made. Own tokens, specialists for toasts, drawers, command menus and animated numbers, one standout animated moment per page.
- **Show directions on one real screen before building anything**, then variations of the winner. Do not build the whole app in an unchosen look.
- **Every screen has empty, loading, error and waiting states**, works with the keyboard, passes contrast, works at phone width, survives worst-case data, and arrives for review with screenshots.
- **A theme is a token file plus one small signature component.** Theme-specific layout turns four themes into four front ends.

## People
- **Ask in rounds of at most four cards, recommended option first.** People prefer this to walls of text and answer better.
- **Options steer.** Get the person describing in their own words before offering choices.
- **A default the person never heard is one they could not reject.** Say every default out loud and record who decided.
- **One-way doors (send, publish, delete, spend, contact) always wait for a human.** Built in from day one, never bolted on.
