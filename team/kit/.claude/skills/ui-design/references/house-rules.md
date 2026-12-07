# House rules

These beat the general advice in the skill. Fill this file in for your product: it is the one place the look is decided.

## The owner's bar
"Beautiful, fluid and premium, polished in every way so it does not look vibe coded." The owner picks the look: show directions on one real screen, then three variations of the winner, then build. Never build a whole app in a look the owner has not chosen.

## Stack
- Free open-source components only; check each licence; skip anything whose good parts are a paid tier.
- A foundation library plus your own tokens. Specialists, not hand-built: for example Sonner (toasts), Vaul (drawers), cmdk (command menu), NumberFlow (animated numbers).
- Exact package versions, lockfile committed.

## Themes
- A theme is only a token file (every colour `light-dark()`). No screen may contain theme-specific layout or read a theme's private tokens. Hard-coded colours in a component are a P1.
- Every theme works in Light, Dark and System and passes the same contrast test. A theme that fails is fixed, never exempted.

## Screens
- Work screens are Operate mode: dense lists, roomy approval steps.
- One standout animated moment per page. Everything else quick and subtle. Reduced motion respected.

## Standing viewport check (every UI change)
Every UI change is looked at:
- 3440 x 1440 (ultrawide), 1440 x 900 (laptop), 390 x 844 (phone), 844 x 390 (phone sideways), and a live resize from laptop to ultrawide;
- in light and dark, in every theme the change can show.

Name the repo's screenshot command in `stations.md` (`design-capture-command`). Attach the screenshots to the pull request or the reply. A UI change without screenshots has not been checked.

## Text
Plain hyphens, never em dashes. Sentence case. Short, specific, no filler.
