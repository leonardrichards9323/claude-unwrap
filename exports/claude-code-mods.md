---
name: claude-code-mods
description: Build or debug a mod for Claude Code (a theme, pane, widget, band, command or hook). Use when the person says "make a mod", "a widget for Claude", "a dashboard pane", "a theme", "the band is not showing" or "my mod will not load".
---

# Claude Code mods

A mod changes how Claude Code looks or works. It runs only in Claude Code (terminal or the desktop app's Code tab), never in claude.ai chat. API reference: the built-in `plugin-authoring` skill and its secret scanner. Read it first; this skill holds the traps seen in practice (checked 2026-11-26).

## Steps
1. Read `plugin-authoring`, then one existing mod's `hooks/register.tsx` as the pattern (the kit's `mods/agent-graph` is a small one).
2. Make `<mod>/.claude-plugin/plugin.json` and `hooks/hooks.json` (`{ "modules": ["./register.tsx"] }`).
3. Write `export const register: Register = on => { ... }`.
4. Add the mod to a local marketplace file (`<folder>/.claude-plugin/marketplace.json`) and register that folder under `extraKnownMarketplaces` in `~/.claude/settings.json` as a `directory` source.
5. Install through the marketplace: `claude plugin install <name>@<marketplace>`, then `/reload-plugins`. An environment variable for plugin directories did not load mods in the desktop app (2026-11-26); the local marketplace route does.
6. Test it in a real session and look at it. Run `claude plugin test <mod folder>` where the mod has tests.

## Traps
- Functions that take `$` must be top-level, not defined inside `register`. Pass `$` in as an argument.
- Atom `plugin` and `key` must be literals (`atom({ plugin: 'my-mod', key: 'stats' } as const, ...)`). Structured atoms take a `{ shape: '<name>-1' }` third argument.
- Built-in command names are refused (`/theme`, `/focus`, `/goal` were refused on 2026-11-26). Register each command inside try/catch and toast the skip. Use your own names.
- `ui.open` may fail with "no surface". Catch it and open the pane again on `session.attach`.
- The status line is not drawn in the desktop app. Call `$.ui.status(line)` and also mirror the text into an atom shown in a band (`on('ui.render', { component: 'AbovePrompt' }, ...)`).
- The CLI validator may not know desktop-only components (`ToolUse`, `AbovePrompt`, `Pane`, `ContextMenu`, `Backdrop`). Give a fallback by calling `next(e)` when the surface is wrong.
- Contrast failures block a theme from painting. Check ratios, then read `result.isDrawn` and `result.reason` after `$.theme.set`.
- Store timer handles started in `session.start`, or repeated starts stack.
- A guard hook must deny safely: deny if `next` was never called.

## Rules
- No secrets in a mod. Run the secret scanner before committing.
- No model calls in a hook unless the cost per prompt is stated and the person accepted it.
- A mod from elsewhere goes through `vet-before-install` first.

## Done when
- The mod shows in `/plugin` and works after a restart.
- Each command and pane survived a `session.attach`.
- Light and dark, or the contrast check, pass.
- The fallback path works on a surface without the desktop components.
- The secret scanner finds nothing.


---

Exported from claude-unwrap on 2026-11-27. Paths in this file point at the kit or a Home Repo folder; in claude.ai chat, ask for the part you need.
