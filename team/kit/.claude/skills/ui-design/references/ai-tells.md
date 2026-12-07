# AI tells: patterns that make a screen look generated

Each item below is a default, not a sin. A brief that asks for it by name can have it. When an axis is free and you reach for one of these, you were not deciding. On a hit, rewrite the element; do not soften it.

Severity in a review: a tell on a primary surface (the main view, the first viewport, a hero, a primary card) is **P1**. Elsewhere it is **P2**. The two marked **ban** are P1 anywhere.

## Layout scaffolds

| Tell | Why it reads as generated | Do instead |
|---|---|---|
| Identical cards (icon + heading + two lines) as the page structure | The first container a model reaches for; flattens hierarchy | Group by meaning. Use a list, table, split pane or plain sections with headings. Vary size by importance. |
| Cards inside cards | Boxes as a substitute for hierarchy | One container level. Inner grouping by space or a divider. |
| Hero metric: big number, small label, a few stats, gradient accent | The default dashboard header | Show the number that drives a decision, with its trend or context, next to the action it triggers. |
| **Ban:** eyebrow or kicker label above every heading (small caps, tracked out) | Template chrome found on every generated page | Delete it. The heading carries itself. |
| Numbered section markers (01 / 02 / 03) | Fake structure | Only when the content is a real sequence (steps, a timeline). |
| Centred everything, symmetric hero with two buttons | Landing-page reflex on a working screen | Left-aligned content, actions where the eye ends. |
| A modal for a task that needs no interruption | Reflex | Inline edit, a side panel or a drawer. |
| Bento grid of mismatched tiles with no reason for the sizes | Style without information | Sizes follow importance or data. |

## Surface habits

| Tell | Do instead |
|---|---|
| Purple, blue or pink gradients as decoration; gradient text | Solid brand colour with a job. Emphasis from weight or size. |
| Glass and blur everywhere | Glass only where something real sits behind it (a glass theme can be a deliberate choice; keep it to that theme). |
| Dark mode with a single acid-green or neon accent on near-black | A palette with roles, tinted greys, state colours. |
| Warm cream ground with a serif display and a terracotta accent | Pick colour from the subject's world, not the "editorial" default. |
| The same soft grey shadow and same radius on every element | One elevation system; radii by role (controls smaller, panels larger). |
| **Ban:** a coloured bar down one side of a rounded box (side-stripe border) | A full border, a tint, or a leading icon or label. |
| Hard offset shadows (4px 4px 0) outside a world that chose neo-brutalism | Soft layered shadow or none. |
| Zero-offset coloured glow around buttons or cards | Real elevation, or nothing. |
| Decorative sparklines, progress rings, blobs, grid or stripe backgrounds with no data | Remove, or make them real data. |
| Monospace for labels to look "technical" | Mono only for code, IDs and aligned numbers. |
| Emoji or Unicode glyphs as icons; mixed icon sets | One icon library, one stroke. |
| Sketchy SVG doodles, fake hand-drawn illustration, noise grain | Real illustration, real photos, or none. |
| Every section fading and sliding up on scroll; hover lift on every card | One authored moment; motion only where it explains change. |
| Bounce or elastic easing on UI controls | Quick ease-out. |

## Typography and copy tells

| Tell | Do instead |
|---|---|
| One word in a headline accented in colour, italic or gradient | Let the whole headline work, or restructure it. |
| All-caps labels everywhere | Sentence case; caps only for tiny, rare tags. |
| Meta strings joined with middle dots ("A · B · C") everywhere | Proper fields, columns or a short sentence. |
| "Word - fragment" labels with a spaced dash; em dashes anywhere | Plain words. Regular hyphens only (the owner's rule). |
| An arrow glyph appended to every link and button | Only where it means "goes somewhere else". |
| Default system or overused font (Inter everywhere with no scale) | A deliberate family and a real scale. |
| Filler copy: "Unlock the power of", "Seamless", "Supercharge", "Effortlessly", "AI-powered" | Say what it does for this user, with real nouns. <!-- slop-ok --> |
| Fake numbers and fake proof ("10,000+ teams", "99.9%") | Real data, or label illustrative values honestly. |
| Lorem ipsum or "John Doe" in a mock | Realistic fake content from the product's world (fake names, real-looking job titles). |
| "Welcome back!" banners and happy talk | Lead with what needs the user now. |
| ISO dates (2026-11-23) in human-facing text | Locale dates ("Nov 23"). |

## Product-screen tells (Operate mode)

| Tell | Do instead |
|---|---|
| A grey screen with one accent colour | Colour doing jobs: state, selection, series, the shell. |
| A dashboard of tiles that answers no question | Organise around decisions: what needs me, what is late, what changed. |
| Tables replaced by cards | Tables with sortable headers, aligned numbers, sticky header, row actions. |
| A costume of another tool (terminal prompt, cockpit bezel, ledger paper) | Standard web controls; the theme lends only type, palette, density, one signature move. |
| Placeholder tiles and "Coming soon" in a shipped screen | Real content or remove the slot. |

## Quick self-test

Cover the logo. If it could be any product, or if you can list three of the tells above in the first viewport, it is not done.
