---
name: claude-code-mods
description: Build or debug a mod for the Claude desktop app: a theme, pane, widget, band, command or hook. Use when the owner says "make a mod", "a widget for Claude", "a theme", "the band is not showing" or "my mod will not load".
---

# Claude Code mods

A mod changes how Claude Code looks or works (glossary: Mod). It runs only in Claude Code (terminal or the Code tab of the desktop app), never in claude.ai chat. API reference: the built-in `plugin-authoring` skill (and its `scan_secrets` tool). Read it first; this skill holds the traps found on the owner's machine, checked against their mods in `<mods-folder>` (example: `C:\Users\you\.claude\my-mods`: `daily-themes`, `studio-widgets`, `agent-graph`) on 2026-11-26.

## Steps
1. Read `plugin-authoring`, then one existing mod's `hooks/register.tsx` as the pattern.
2. Make `<mod>/.claude-plugin/plugin.json` and `hooks/hooks.json` (`{ "modules": ["./register.tsx"] }`).
3. Write `export const register: Register = on => { ... }`.
4. Add the mod to `<mods-folder>/.claude-plugin/marketplace.json`.
5. Install through the local marketplace: `claude plugin install <name>@my-mods`, then `/reload-plugins`. An environment variable for plugin directories did NOT load mods in the desktop app (2026-11-26). Details in `setup-from-zero`.
6. Test it in a real session and look at it. For a custom mod in the Home Repo, also run `claude plugin test mods/custom/<name>`.

## Traps (each seen in their mods)
- **Functions that take `$` must be top-level** (see `guard`, `refreshStatus`, `startPomo` in studio-widgets), not defined inside `register`. Pass `$` in as an argument.
- **Atom `plugin` and `key` must be literals** (`atom({ plugin: 'studio-widgets', key: 'stats' } as const, ...)`). A variable or template string does not work. Atoms that hold structured data take a `{ shape: '<name>-1' }` third argument.
- **Built-in command names are refused** (seen on 2026-11-26: registering `/theme`, `/focus` and `/goal` was refused by the app). Register each command inside try/catch and toast the skip, as studio-widgets does. Use your own names (`/look`, `/pomodoro`).
- **`ui.open` may fail with "no surface"**. This is benign: catch it and open the pane again on `session.attach` (agent-graph does; studio-widgets opens its panes in both `session.start` and `session.attach`).
- **The status line is not drawn in the desktop app.** Call `$.ui.status(line)` and also mirror the text into an atom, and show it in a band: `on('ui.render', { component: 'AbovePrompt' }, ...)`.
- **The CLI validator may not know desktop-only components** (`ToolUse`, `AbovePrompt`, `Pane`, `ContextMenu`, `Backdrop`). Seen on 2026-11-26: the validator warned "no component is named Backdrop" and the same for ContextMenu, while the desktop app drew the other three. Give a fallback by calling `next(e)` when the surface is wrong, as daily-themes does for `Backdrop`.
- **Contrast failures block a theme from painting.** daily-themes checks contrast in `make-colors.js` and toasts "Desktop won't paint ..." when it fails. Check ratios, then read `result.isDrawn` and `result.reason` after `$.theme.set`.
- Timers started in `session.start` have no cancel handle in studio-widgets, so repeated starts can stack. Store the handle.
- Hooks must deny safely: a guard hook denies if `next` was never called.

## Rules
- No secrets in a mod. Run `scan_secrets` before committing.
- No model calls in a hook unless the cost is stated.
- A mod from elsewhere goes through `vet-before-install` first.

## Done when
- The mod shows in `/plugin` and works after a restart.
- Each command and pane survived a `session.attach`.
- Light and dark, or the contrast check, pass.
- The fallback path works on a surface without the desktop components.
- `scan_secrets` finds nothing.
