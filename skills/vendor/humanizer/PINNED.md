# Pinned: humanizer

Upstream: https://github.com/blader/humanizer, tag v4.0.0, commit b48c832f0f809c1b5658edbb838c2521b72f2413, MIT. Pinned 2026-11-28 for the slop gate (standards/GATES.md): the prose fixer, run only after scripts/slop-check.sh fails, then the check runs again.

Review 2026-11-28 (vet-before-install): Markdown only. SKILL.md (about 5,200 words, 26 patterns from Wikipedia "Signs of AI writing") has no scripts, no allowed-tools line, no network, no hooks. In file mode it reads the named file and writes only the final text back to that file. The repo scripts/validate-package.py is upstream CI only and is not copied. Verdict: use as is. Caveat: it is a rewriter; it can drop a fact or change tone, so read the diff before client text goes out.

Installed for local sessions by copying SKILL.md to ~/.claude/skills/humanizer/. Cloud sessions load it from a repo .claude/skills/ copy (sync-team.sh does not copy skills/vendor/humanizer yet). To update: fetch the new tag, read the diff, replace, update this file.
