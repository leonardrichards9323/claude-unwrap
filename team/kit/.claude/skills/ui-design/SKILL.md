---
name: ui-design
description: Top-tier visual interface design - hierarchy, type, colour, space, layout, depth, motion, states - and how to avoid the patterns that make a screen look AI-generated or vibe coded. Use whenever you design, build, restyle or review any screen, component, dashboard, mockup, artifact, landing page, theme or slide that a person will look at, and whenever someone says make it look good, polish this, premium, not generic, or not vibe coded. Also use as the UI half of a design review.
---

# UI design

The goal is a screen a strong product designer would sign: clear before it is clever, built rather than assembled, and specific to its subject. Most "AI-looking" design is not ugly. It is default: the first choice on every axis, made without looking at the subject. This skill replaces defaults with decisions.

Pair it with `ux-design` (does the person get the job done) for any real product screen. UI is how it looks and reads; UX is whether it works. A design review runs both.

Read `references/house-rules.md` before building. It holds the owner's bar, the stack, the themes and the viewport command, and its rules beat the general advice here.

## 1. Know the job before choosing a look

Write four lines before any pixels (the owner's brief format):

1. **Aesthetic** - a few words and why, taken from the subject's world, not from "modern SaaS".
2. **References** - real products in the same category that do this well.
3. **Intent** - who uses it, what they decide on this screen, how fast, how often.
4. **Never-do list** - the defaults this brief must not fall into (start from `references/ai-tells.md`).

Then name the screen's mode, because it changes almost every rule:

- **Operate** (a tool someone works in all day: queues, tables, dashboards, settings). Familiar navigation and standard controls win. The look contributes only type, palette, density and one signature move. A working screen must never read as a poster, a newspaper or a costume of some other tool.
- **Read** (docs, reports, write-ups). Measure, rhythm and typography carry it.
- **Persuade** (landing pages, decks, pitches). One memorable idea, bigger type, more air, more risk allowed.

A product's work screens are Operate. Its pitch deck is Persuade.

## 2. Plan tokens, then challenge the plan

Make a compact plan: 4-6 named colours with hex values and their jobs, typefaces and their roles, a type scale, a spacing scale, radii, elevation, and a one-sentence layout concept (an ASCII wireframe helps). Then ask of each line: would I have written exactly this for any other product in this category? If yes, it is a default. Change it and say why. Only then build.

Use the project's existing tokens when they are coherent. A new token is a cost; a one-off hard-coded value is a bug.

## 3. Principles that carry the design

**Hierarchy.** One thing per screen is most important, and a squint test shows it. Build hierarchy with size, weight and colour before boxes, borders or icons. De-emphasise secondary content rather than shouting the primary. One primary action per view; secondary actions look secondary.

**Typography.** Type is the personality. One family, or two that clearly differ. A real scale with visible steps (for example 12, 14, 16, 20, 24, 32), two or three weights, not five. Body line length 45-75 characters. Line height about 1.5 for body, tighter (1.1-1.25) for large headings. Tabular figures wherever numbers are compared. Sentence case for labels and buttons. Headings carry their own weight: no label stacked above them.

**Colour.** Build a palette with jobs: ground, surfaces, text levels, one brand accent, and state colours (success, warning, danger, info) that appear only where they mean something. Greys lean toward the brand hue instead of pure neutral. Text on colour is tinted from that colour, never mid-grey. Contrast is checked, not guessed: 4.5:1 for body text, 3:1 for large text and for borders of controls. Status is never colour alone.

**Space.** One spacing scale (4 or 8 based) used everywhere. Related things sit close, groups sit apart, and a heading has more space above than below. Start with too much white space and remove it. Dense is fine for Operate screens if alignment is exact.

**Layout.** Align to a grid and to shared edges; nothing is placed by eye alone. Content sets the width, not the screen: cap reading columns, and let tables and boards use the room. Check the extremes: a 3440 px ultrawide must not stretch a form across the screen or strand an action bar far from what it acts on, and a 390 px phone must not scroll sideways.

**Depth.** Pick one elevation system: either borders or shadows for a given layer, not both stacked. Shadows have offset and soft blur, layered (ambient plus direct). Nested radii are concentric (inner radius = outer minus padding). Cards are a container of last resort; never put a card inside a card.

**Motion.** Motion explains change: what opened, what moved, what was saved. One authored moment per screen at most; everything else is quick (150-250 ms) ease-out. Animate transform and opacity, never layout properties, never `transition: all`. Respect reduced motion.

**Icons and images.** One icon library, one stroke weight, sized to the text it sits with. Icon-only buttons have labels for screen readers and tooltips for sighted users. No emoji or Unicode glyphs standing in for icons. Real images or none; no stock illustration filler.

**Browser surfaces.** Theme what you did not draw: focus rings, text selection, caret, scrollbars, native select colours, `color-scheme` for dark mode, the `theme-color` meta. This is the cheapest sign a page was built, not assembled.

**Copy is design material.** Real, specific content in every mock. Buttons say exactly what happens ("Approve and send", not "Submit"); the same action keeps the same word through the flow. Errors say what happened and how to fix it. Plain hyphens, never em dashes. Read `ux-design` for the full writing rules.

## 4. Build to the floor without announcing it

Every screen ships with: hover, focus, active, disabled, loading, empty, error and success states; real content at short, typical and very long lengths; zero, one and many items; keyboard operation with a visible focus ring; light and dark; phone, laptop and ultrawide. `references/craft-checklist.md` has the measurable checks.

## 5. Look at it, then remove one thing

A picture beats a thousand tokens. Render the screen and look at it at every viewport in the house rules, light and dark. Ask:

- With the logo covered, could this be any other product? Then it has no point of view yet.
- What is the one memorable thing? If there are three, keep one.
- Which element is decoration with no job? Remove it (Chanel: take one accessory off before leaving the house).
- Does anything overlap when optional items appear (a role switcher, a badge, a long name)? Layout scripts miss this; your eyes do not.
- Run the AI-tells list in `references/ai-tells.md` against the render. Each hit is rewritten, not softened.

## 6. Reviewing someone else's UI

When reviewing (a pull request, a mockup, an artifact), judge the rendered screen first and the code second. Report each finding as:

`P<0-3> | <screen or file:line> | <what is wrong, one sentence> | Fix: <smallest change>`

Severity (shared with `ux-design` and the design gate):

- **P0** - broken or unusable: layout breaks at a required viewport, text unreadable, a control cannot be reached or operated, contrast fails badly on core content, content clipped or covered.
- **P1** - clearly wrong to a trained eye: contrast below AA on any text, an AI tell on a primary surface, off-brand or theme tokens bypassed, missing required state, inconsistent component for the same job, overlap of brand or decoration, hierarchy so flat the primary action is not findable.
- **P2** - friction or inconsistency: spacing or alignment off the scale, weak hierarchy in a secondary area, a motion that does not explain anything.
- **P3** - polish: optical alignment, a nicer word, a tighter radius.

P0 and P1 block (the owner, 2026-11-28). Say what is good too, in one line, so the builder keeps it. Never pass a screen you have not seen rendered; if you could not render it, say "visual not verified" and review only what the code proves.

## References

- `references/ai-tells.md` - the patterns that read as AI-generated, and what to do instead. Read before planning and before every review.
- `references/craft-checklist.md` - measurable checks for the build floor.
- `references/house-rules.md` - the owner's bar, the stack, themes and viewport check.
- `references/sources.md` - where this skill's rules come from, with licences.
