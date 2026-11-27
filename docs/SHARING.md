# Sharing: how to hand this to someone, and how to publish your own

## Sending it to one person (recommended route)

1. Put this repo on GitHub. Public is simplest; private with the person added as a collaborator also works. From the kit folder:

   ```
   gh repo create <owner>/claude-unwrap --public --source . --push
   ```

2. Send them this message. They paste the second paragraph into a new Claude Code session (desktop app Code tab, or the terminal) opened in an empty folder:

   > I set up my Claude as a team of agents with a learning loop and packaged the whole thing. Open Claude Code in an empty folder and paste this one line. Claude audits what you have, asks what you want, shows you the plan, and installs only what you say yes to. Takes about an hour. It never sees your passwords; it walks you through the few things only you can do.
   >
   > `Clone https://github.com/<owner>/claude-unwrap into this folder, read UNWRAP.md there, and follow it.`

3. That is all. The repo is its own plugin marketplace, so the `unwrap` plugin installs from the clone, and the skill takes over.

Why one line and not a zip: a clone keeps the kit updatable (`git pull` picks up fixes), the marketplace path stays stable, and the person can see every file before anything runs.

## If they cannot clone

Make a zip and send it:

```
bash scripts/make-bundle.sh
```

They unzip it anywhere and paste into Claude Code: `Read UNWRAP.md in <that folder> and follow it.` Everything else is the same.

## If they only use claude.ai chat

The work graph scripts, hooks and mods are Claude Code only. For chat alone:

1. Run `bash scripts/export-skills.sh` here and send them the files in `exports/` they want (at least `unwrap.md`, `build-flow.md`, `goal-grill.md`, `learn.md`, `delegate.md`).
2. They upload each as a skill in claude.ai (skill settings, Upload new version, pick the one file). Claude cannot do this for them.
3. They create a Project and paste `templates/home-repo/projects/claude-ai-project-instructions.md`, filled in by the unwrap chat.
4. They keep their Home Repo on GitHub with the GitHub connector enabled, so chats can read `AGENTS.md`, the glossary and the decisions.

A chat-only unwrap still runs the audit (from what they describe), the goal grill, the Map and the decisions record; it skips the installs it cannot do and writes the human-only list for them.

## Publishing your own fork

1. Fork, change what you want (profiles, standards, the question bank, mods you reviewed). Keep personal values out; the interview fills them.
2. Run `bash scripts/check-text.sh` (no em dashes, frontmatter on every skill). CI runs it on every push.
3. Update `docs/CATALOG.md` for every component you add: source, licence, full commit, verdict. Do not redistribute anything without a licence that allows it; reference it by upstream instead.
4. Tag a release (`git tag v1.1.0`) so `make-bundle.sh` names the zip after it.
5. Share the one line with your fork's URL.

## The landing page (GitHub Pages)

`docs/index.html` is a self-contained landing page with the same diagrams as the README, drawn as inline SVG, light and dark. To publish it: repository Settings, Pages, Source "Deploy from a branch", branch `main`, folder `/docs`. The page appears at `https://<owner>.github.io/claude-unwrap/`. Replace `<owner>` in the page's command line and "Open the repo" link first. The README's Mermaid diagrams render on the repo page itself without any setup.

## Keeping the kit and the person's setup in sync

The kit is a source. Each person's Home Repo is theirs. A later kit version is picked up by re-running `unwrap` in refactor mode: it audits the current state, shows the delta, and changes only what the person approves. Their decisions record is never overwritten.

## What never leaves with the kit

Your own Home Repo, memories, client folders, cookies, keys, chat history, tenant config, or any skill tied to your business. If you built skills on top of this kit that are tied to your work, keep them in your Home Repo; the kit holds only the generic shape.
