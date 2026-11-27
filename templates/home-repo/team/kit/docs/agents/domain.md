# Domain docs

- The glossary, ADRs, block catalog and standards live in the Home Repo: https://github.com/<owner>/<home-repo>. It is the source of truth.
- `GLOSSARY.md` and `standards/` in this repo are read-only copies made by the Home Repo's `scripts/sync-team.sh`. Never edit them here. A glossary or standards change is a pull request on the Home Repo, followed by a re-sync.
- Repo-specific decisions that are hard to reverse go in `docs/adr/` in this repo, numbered from 0001. Platform-wide decisions go in the Home Repo.
- Use glossary terms exactly in issue titles, test names, code and comments. If a concept is missing, note it in the pull request so the glossary can be updated.
- If your work contradicts an ADR, say so explicitly at the top of the pull request instead of silently overriding it.
