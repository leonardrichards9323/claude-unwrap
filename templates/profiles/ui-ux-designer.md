# Profile: UI and UX designer

Adds to `generic.md`. Proposed in the Map, confirmed or changed by the person.

## Roles on day one
Planner, a Designer role (Builder with the `house-design` skill and a frontend-design skill, Opus for direction work, Sonnet for variations), Code reviewer with the design section of `REVIEW_STANDARDS.md`, Learner, Chief of staff. Tester and Security reviewer join when designs become code that ships.

## The house design frame
- `house-design` is installed and filled from the interview: the person's aesthetic words, references, never-do guardrails and stack (foundation library, specialists, tokens).
- Every screen brief has four inputs; several directions on one real screen first; three variations of the winner; then build.
- Every screen has empty, loading, error and waiting states; keyboard, contrast, focus, phone width; worst-case data; screenshots before review; one animated moment per page.

## Packs to propose
- Anthropic's frontend-design skill and theme-factory (`anthropics/skills`).
- Emil Kowalski's skills (`emilkowalski/skills`): pick-ui-library, design, animation review, worst-case data, taste capture. Markdown only; vet and pin.
- A design tool MCP (Figma, or the tool the person uses) for reading frames and tokens; vet before install.
- Playwright or a browser pane for screenshot proof across desktop, phone, light and dark.
- Superpowers brainstorming for direction work.
- Discover adds component library docs, accessibility checkers and icon or font tooling found for their goals.

## Standards to confirm
- The design section of `standards/REVIEW_STANDARDS.md`: reuse a block, four-input brief, states, accessibility, screenshots.
- Licence check on every component library; free and open source unless the person decides otherwise.
- A taste file the Learner may update from corrections: `docs/design/taste.md` (what the person said yes and no to, dated).

## Dashboards
Screenshot grids per screen (4 themes times light and dark where themes exist) attached to pull requests; the daily brief with directions waiting for a pick.

## Access
Folder access to the design and front-end repos, the design tool connector or MCP, the browser extension for reference sites and the deployed preview, cookie import only for a signed-in preview environment.

## First real task
One real screen: four-input brief, three directions, their pick, three variations, their pick, one built screen with all states and screenshots, their review, then the first lesson (usually a never-do guardrail or a taste line).
