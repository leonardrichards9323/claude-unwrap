# Claude Code mods

Mods approved by <person>, installed from the `unwrap` marketplace (the claude-unwrap kit folder) or vendored here as pinned, reviewed copies. Mods run only in Claude Code (terminal or the desktop app's Code tab), not in claude.ai chats.

## Installed (<date>)

| Mod | From | Options | Review |
|---|---|---|---|
<installed-mods>

## Rules
- A mod from elsewhere goes through `vet-before-install` first; its review lives in `docs/reviews/`.
- Plugin options are per user, per machine. cache-tax: Auto keepwarm OFF. session-ledger: this repo's folder.
- To vendor a mod here, copy its folder to `mods/vendor/<name>/` with its licence, add it to `.claude-plugin/marketplace.json`, and register this repo as a local marketplace.
- A mod that calls a model on every prompt must state its cost per prompt in this table.
