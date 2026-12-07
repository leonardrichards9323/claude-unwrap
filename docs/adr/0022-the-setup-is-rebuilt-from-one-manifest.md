# 0022: The setup is rebuilt from one manifest

Date: 2026-12-07
Status: accepted. The owner asked for it on 2026-12-07 and approved it as part H of the spec 04 amendment (pull request 52).

## Context
The owner, 2026-12-07: "all the decisions about my setup needs to be documented well so that it can be replicated on a fresh claude account ... I need to be able to instruct a fresh claude account to install this whole setup easily on a new account/computer", also for future team members.

Before this, the setup was spread over decision records, the `setup-from-zero` skill (its facts dated 2026-11-26 and overtaken four times since), two scripts, project memory and the owner's PC. Nothing listed all of it, nothing checked a machine against it, and nothing failed when the list fell behind.

## Decision
1. **One manifest, `SETUP.md` at the repo root.** One row per item: what it is, where it lives, its source and pinned version, who can install it, whether it is shared or personal, the decision record behind it, and how it is checked. The spec said "generated from and checked against the real files"; the table is written by hand instead, because most cells (who, scope, record, the words) cannot be derived, and the drift check is what ties it to the real files.
2. **Three kinds of installer.** `script` (the install script does it or it arrives with the clone), `agent` (an agent does it by hand), `person` (sign-ins, secrets, app settings, and anything Claude Code's safety check refuses to an agent, such as the 100x install on 2026-12-07). A refusal by the safety check is never worked around: the item becomes a `person` row with the exact commands.
3. **Two scripts.** `scripts/setup-check.sh` reports each row as present, missing, different, to confirm with the person, or skipped. `scripts/setup-install.sh` links the skills, makes the prototypes folder, sets the compaction limit when it is absent, then runs the check. Where a system cannot make links (Git Bash without Developer Mode) it copies the skills, marks its copies and refreshes them on each run; the check reports a copy that no longer matches. Both are safe to run twice. Neither downloads or installs a program, touches a secret or signs in. Tools such as Node and uv stay `person` rows with the one command each needs, because an installer from the internet is the person's call.
4. **Drift is a failing check.** `setup-check.sh --drift` runs in CI. It fails when a plugin in `.claude/settings.json`, a marketplace plugin, a kit or library skill, a role file, a script, a routine or a script that a hook runs has no row, when a row names a file that is gone, or when a row has no decision record that exists. Test folders have one row per folder. The scripts treat the manifest as data: a row can name only a path inside the repo or the home folder, or one of nine listed tools, and nothing from a row is ever run except `<tool> --version` for those tools.
5. **No setup change merges without its row and its record**: a new decision record, or a dated line in an existing one. The drift check shows red on the pull request; on the Home Repo no check is required by the ruleset today, so this holds because the owner merges on green (merge-next), not because GitHub blocks it.
6. **`setup-from-zero` holds no facts.** It names the manifest and the two scripts and walks the person through the rows only they can do. The instruction for a fresh account is one sentence, printed at the top of `SETUP.md`.
7. **Shared and personal.** A team member runs the scripts with `--shared` and gets the shared rows only. Personal rows are the owner's paths, their private skills, the wiki, tenant config and their own keys.
8. **Secrets are named, never written.** The manifest carries the name and place of each secret and no value.

## Alternatives considered
- Keep the facts in the skill: it went stale within eleven days, and nothing noticed.
- A machine-readable file beside a written page: two files that can disagree. The table is both.
- Let the install script install tools and plugins: it would run installers from the internet and change how every later session behaves, which is what the safety check refused for 100x.

## Consequences
- A row for every skill, script and plugin is long (174 rows on the day it was written). The drift check is what keeps the length honest.
- Rows marked `ask` (the account, the cloud environment, GitHub settings) cannot be seen by a script. They carry the date they were last read and go stale unless re-read; the monthly clean-session run is where that happens.
- User-level settings on the PC (deny and ask rules, plugins turned off, the personal `my-mods` marketplace) are rows the person confirms, with the date they were last read (2026-11-26 and 2026-11-29). They were not read again for this record, and the source of `my-mods` is not in the repo.
- Rows that are done once per repo by its owner (labels, kit sync, `stations.md`) are marked personal, so a team member's setup agent never writes to GitHub.
- What is not done yet: the user-level plugin install on a PC is confirmed by the person, not by the check; the clean-session test has been run once, by hand (see the pull request), and has no schedule yet.
