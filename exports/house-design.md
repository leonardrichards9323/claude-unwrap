---
name: house-design
description: Rules for any interface, screen, component or dashboard an agent designs or builds so it looks premium and not machine-made. Use whenever you design or build UI, when the person says "make it look good", "polish this", "not vibe coded", or before a design review. The person's own taste and guardrails come from their decisions record; this is the frame.
---

# House design

The bar: beautiful, fluid and premium, polished in every detail, so it does not read as generated. Fill the person's own taste in from their decisions record and `GLOSSARY.md`; where it says nothing, use the defaults here and say so.

## Stack defaults (confirm with the person once, record the answer)
- A foundation library (shadcn/ui, Base UI or Radix) with the project's own tokens (colour, type, radius, shadow, spacing, motion). Never ship a library's default look; it has become a recognisable machine look.
- Specialists, not hand-built: Sonner (toasts), Vaul (drawers), cmdk (command menu), NumberFlow (animated numbers), or the equivalents the person already uses.
- Free, open-source components only unless the person decides otherwise. Check each licence first; skip paid tiers.
- Light and dark follow the system. Dense lists; roomy approval and decision screens.

## Every screen brief has four inputs
1. **Aesthetic** (a few words and why).
2. **References** (real products or screenshots the person points at).
3. **Intent** (who uses it, what they decide, how fast).
4. **Never-do guardrails** (defaults, extend from the person's taste): purple gradients, glass everywhere, emoji as icons, cards inside cards, one default font everywhere, uniform rounded boxes with equal shadows.

## Process
1. Show several directions on one real screen. The person picks.
2. Make three variations of the winner. The person picks again.
3. Then build. Do not build the whole app in an unchosen look.
4. A theme is a token file plus at most one small signature component. No screen holds theme-specific layout, or four themes become four front ends.

## Quality rules
- One standout animated moment per page. Everything else quick and subtle. Respect reduced motion.
- Every screen has empty, loading, error and waiting-on-you states.
- Full keyboard use, visible focus ring, contrast checked, works at phone width.
- Worst-case data: very long names, 0 items, 1 item, 500 items.
- Screenshots (desktop, phone, dark, light) attached before asking for review.
- Each new dependency has its licence noted and a reason.

## Done when
- The four brief inputs are written and the person picked a direction and a variation.
- Every state renders, with screenshots.
- Keyboard, contrast, focus and phone width pass; worst-case data does not break layout.
- Only one animated highlight exists on the page.


---

Exported from claude-unwrap on 2026-11-27. Paths in this file point at the kit or a Home Repo folder; in claude.ai chat, ask for the part you need.
