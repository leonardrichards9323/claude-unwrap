---
name: feedback-to-skill-loop
description: Use in any workflow for the owner - when they give corrective feedback, when a run went sideways, or at the end of a multi-step session - to improve the environment (skills, checks, glossary, standards) so the next run is better, and propose the updated skill.
---

# Feedback to skill loop (retro)

The owner wants every repeatable workflow captured as a skill, and wants those skills to keep improving from use, in any project or chat (code, IT, documents, anything). Improve the **environment** the agent works in, not only the output in hand.

## When it applies
- The owner corrects, rejects or criticizes an output ("this looks bad", "don't do X", "always do Y", "too zoomed in").
- A run went sideways: wrong result, many retries, expensive tool calls, a rule missed.
- A multi-step session is ending (run before the chat is cleared or compacted).
- A workflow went well enough to repeat but has no skill yet.

## Steps
1. **Fix the output in hand first.**
2. **Read the primary sources**: the session itself, the governing skill's full SKILL.md, and `standards/` in the Home Repo if reachable.
3. **Find candidates** in these categories, in order of severity:
   - **Checks**: a mechanical mistake (wrong count, format, banned word, branding slip, file size, length) becomes a deterministic check: a script, a regex, a formula, or an assertion in the final verification step. Default to the check over a written rule.
   - **Rules**: a judgement call becomes a short, specific, testable rule ("Never splice two parts of a song together"), not a vague note, in the skill's rules section or in `standards/REVIEW_STANDARDS.md` for the reviewer pass. Generalize only as far as the owner's words support.
   - **Language**: a term that caused confusion goes into `GLOSSARY.md`.
   - **Navigation**: if finding information took long, add a pointer (a path, a doc ID source, a log location).
   - **Tool economy**: if a step burned many calls or tokens, compress it (batch calls, smaller reads, a cheaper model for routine parts).
   - **No-ops and sprawl**: delete instructions that change nothing, merge overlapping rules, remove rules the owner reversed. Sharpening one word often beats adding a rule.
4. **Apply**: edit the skill (or draft a new one with the steps that worked plus the rules). Remove any rule it contradicts.
5. **Propose** the complete updated SKILL.md with propose_skills in the same turn (a saved proposal replaces the whole file, so include everything worth keeping).
6. **Keep the rebuild prompt current**: in the Home Repo, update `skills/existing/<skill>/REBUILD.md` (what the skill is for, its non-negotiable rules, the feedback history) so the skill can be rebuilt from scratch.
7. **Log** the change in the project's working log and `wiki/log.md` with the date.

## Rules
- Do not wait to be asked; propose in the same turn as the fix or right after.
- Keep skills lean. Move reference material a run only sometimes needs into a separate file the skill points to.
- Never record anything the owner did not say as their preference.
