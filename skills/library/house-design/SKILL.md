---
name: house-design
description: the owner's rules for any interface, screen or component an agent builds. Use whenever you design or build UI, a dashboard, an Approvals screen, or when the owner says "make it look good", "polish this" or "not vibe coded".
---

# House design

The owner's bar, in their words: "beautiful, fluid and premium, polished in every way so it does not look vibe coded."

## Stack
- React, with free open-source components only. Check each licence first. No subscriptions; paid tiers are skipped.
- A foundation library (shadcn/ui, Base UI or Radix) with our own tokens (colour, type, radius, shadow, spacing). Never ship the default shadcn look.
- Specialists, not hand-built: Sonner (toasts), Vaul (drawers), cmdk (command menu), NumberFlow (animated numbers).
- Light and dark follow the system. Dense lists; roomy Approvals.

## Every screen brief has four inputs
1. **Aesthetic** (a few words and why).
2. **References** (real products or screenshots).
3. **Intent** (who uses it, what they decide, how fast).
4. **Never-do guardrails**: purple gradients, glass everywhere, emoji as icons, cards inside cards, one default font everywhere, uniform rounded boxes with equal shadows.

## Process
1. Show several directions on one real screen. The owner picks.
2. Make three variations of the winner. The owner picks again.
3. **UX review gate. Not skippable.** Before building, the chosen design (prototype or mockup) gets the UX review from `ux-design` section 8 and must say CLEARED: no open P0 or P1 across the 13 gates, including behavioural design and the respect line.
4. Then build. Do not build the whole app in an unchosen look.
5. **Audit with Impeccable. Not skippable.** On the real rendered page, run `/impeccable audit <url or path>`. Fix every P0 and P1 (use the Impeccable command it names), run it again, then save the report as `docs/audits/design/<YYYY-MM-DD>-<target>.md` with the header lines from `standards/GATES.md` (`gate: design`, `commit:`, `result: pass`, `score:`). No page is "done", shown to the owner as finished, or put in a pull request without this report. Where the engine is unavailable, run the rubric from the pinned `reference/audit.md` by hand and say so in the `tool:` line.

## Quality rules
- One standout animated moment per page. Everything else quick and subtle. Respect reduced motion.
- Every screen has empty, loading, error and waiting-on-you states.
- Full keyboard use. Visible focus ring. Contrast checked. Works at phone width.
- Test worst-case data: very long names, 0 items, 1 item, 500 items.
- Take screenshots (desktop, phone, dark, light) and attach them before asking for review.

## Traps
- Impeccable is installed as a pinned copy (2026-11-28, `mods/vendor/impeccable/`, review in `mods/reviews/`): use `/impeccable audit`, `critique`, `polish`, `harden`. Never `npx impeccable login`, `install` or `hooks on`. Anthropic `frontend-design` and Emil Kowalski's skills are still to be reviewed and pinned before use.
- "Free" packages with a paid tier for the good bits are skipped.

## Done when
- The four brief inputs are written and the owner picked a direction.
- The UX review record says CLEARED for the design being built.
- Every state (empty, loading, error, waiting) renders, with screenshots.
- Keyboard, contrast, focus and phone width pass; worst-case data does not break layout.
- Each new dependency has its licence noted.
- Only one animated highlight exists on the page.
- The Impeccable audit report is saved under `docs/audits/design/` with `result: pass` for the commit being shown, and `scripts/release-gates.sh status` shows `design: pass`.
