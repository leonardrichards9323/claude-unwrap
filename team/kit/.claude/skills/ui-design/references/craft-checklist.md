# Craft checklist

Checks on the built result, not intentions. Run them together on one set of renders. Severity hints are for reviews; the reviewer may raise or lower one with a reason.

## Readability
- Body and placeholder text contrast at least 4.5:1; large text (24 px, or 19 px bold) and control borders at least 3:1. Check every theme in light and dark. (Fail on core content: P0; elsewhere P1.)
- Body measure 45-75 characters; body size at least 16 px on phones, 14 px minimum anywhere for reading text. (P2)
- Visible type scale steps; no more than 3 weights in use. (P2)
- Numbers that are compared use tabular figures and right or decimal alignment. (P2)
- Long content (very long names, emails, job titles) truncates or wraps without breaking layout; flex children have `min-width: 0`. (Overlap or clipping that hides content or covers a control: P0)
- Nothing overlaps anything it should not: check headers and toolbars when optional items appear (a role switcher, a badge, a long name). Overlap of brand or decoration only: P1. Layout scripts often miss this, so look at the screenshot.

## Layout and space
- No horizontal page scroll at 390 px; no content clipped at any required viewport. (P0)
- Ultrawide (3440 px): reading columns and forms are capped; actions stay next to what they act on. (P1)
- Spacing values come from the scale; shared edges line up; screens share one page column. (P2)
- Safe areas respected on phones (`env(safe-area-inset-*)`). (P2)

## Controls
- Every interactive element has a visible `:focus-visible` ring, never removed without a replacement. (P0 if focus is invisible)
- Hit targets at least 24 px, 44 px on touch-first screens. (P1)
- Phone inputs at least 16 px font so iOS does not zoom. (P2)
- Native `select` has explicit background and text colours (Windows dark mode). (P2)
- Icon-only buttons have an accessible name. (P1)
- Hover, active, disabled and loading looks exist and differ; loading buttons keep their label. (P1 if missing on a primary action)

## States
- Empty, loading, error and success are designed, not blank or raw. Skeletons match the final layout. (Missing state on a primary view: P1)
- Zero, one, many and 500 items all render sensibly. (P1)

## Depth, radius, motion
- One elevation system per layer; nested radii concentric. (P2)
- Animations use transform and opacity only, no `transition: all`, honour `prefers-reduced-motion`. (No reduced-motion guard on large motion: P1)
- At most one authored animated moment per screen. (P2)

## Theming and browser surfaces
- Colours come from tokens (`var(--...)`), not hard-coded hex in components. (P1 in a themed app)
- Text and alerts stay readable over every part of a picture or decorative ground behind glass. (P1)
- `color-scheme` set for dark; `theme-color` meta matches the ground. (P3)
- Focus ring, selection, scrollbar and caret styled from the palette. (P3)

## Consistency
- Same job, same component, same word, everywhere. (P1 on primary flows)
- One icon set, one stroke weight. (P2)
