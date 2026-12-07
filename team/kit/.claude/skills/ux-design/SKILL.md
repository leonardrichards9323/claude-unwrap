---
name: ux-design
description: Top-tier user experience design and usability review - jobs, flows, information architecture, navigation, forms, feedback, errors, empty states, writing, accessibility, and AI-assistant UX (drafts, review, trust). Use whenever you design, build or review a screen, flow, form, dashboard, settings page, onboarding, approval queue, email or chat flow, or any feature a person must operate, and whenever someone asks is this easy to use, users are confused, audit the UX, usability, or walk through the flow. Also use as the UX half of a design review.
---

# UX design

UX is whether the right person can finish the right job, quickly, without fear, and recover when something goes wrong. A beautiful screen that hides the next step is a failure. Pair this with `ui-design` for how it looks; a design review runs both.

Users scan, they do not read. They take the first reasonable option, not the best one. They muddle through instead of learning how things work (Krug). Design for that person, not for the one in the spec.

## 1. Write the UX contract first

Before designing or changing a flow, write (or infer from code and product context) these lines. Ask only when two important jobs conflict and guessing would waste the build.

```
User and context:      who, where, how often, under what pressure
Primary job:           the one thing they came to do, in their words
Start point:           where they arrive from (email link, bell, home)
Done when:             the visible result that tells them it worked
Decision moments:      what they must judge, and what info that needs
Risks:                 what is hard to undo (sends, deletes, writes to other systems)
Recovery:              undo, edit, back, retry, cancel for each risk
States:                empty, loading, partial, error, success, stale, offline
Access:                keyboard, screen reader, phone, reduced motion
Evidence:              how we will know (walkthrough, test, metric)
```

Name the product's users and its north-star number in the repo's `CLAUDE.md`. Assume people who work in the product all day under time pressure, often on a laptop plus an ultrawide, sometimes on a phone between calls, and judge every flow by whether it moves that number.

## 2. Map the journey, then design the screens

List each role's top jobs (3-5), and for each: entry, steps, decisions, result, exits. A screen is a step in a job, not a page of features. Organise navigation and dashboards around the decisions people make ("what needs me now", "what is late", "who replied"), not around the data model or the code's modules.

Check for the classic breaks: dead ends with no next step, a job split across screens that forces remembering, a required step hidden in a tab, two places that do the same thing differently, two navigation systems in one product, and a notification that does not open the thing it is about.

## 3. The principles to judge by

Nielsen's ten heuristics, applied:

1. **Show system status.** Every action is acknowledged at once ("Sending..." then "Sent at 10:42"). Long work shows progress. Background work (a sync, a draft being written) is visible and has a time.
2. **Speak the user's language.** Their words, not system words: "Submit to client", not "Create submission record". Use the glossary terms consistently.
3. **User control and freedom.** Cancel, back and undo everywhere. Prefer undo to "are you sure?" for reversible actions; confirm only true one-way doors, and name the consequence in the button ("Send to 12 candidates").
4. **Consistency.** One word per concept, one component per job, one place for each kind of action. Follow platform conventions (links look like links, Esc closes, Enter submits).
5. **Prevent errors.** Constrain inputs, good defaults, inline validation, warn before losing unsaved work, make the dangerous action hard to hit by accident.
6. **Recognition over recall.** Show the candidate, job and history next to the decision. Never make someone copy an ID from one screen to another.
7. **Flexibility for experts.** Keyboard shortcuts, a command menu (Ctrl+K), bulk actions, saved filters, for people who live in the tool. Progressive disclosure keeps it simple for newcomers.
8. **Minimal design.** Every element earns its place. One primary action per view. Remove half the words, then half again.
9. **Help recover from errors.** What happened, why, how to fix, in plain words, next to where it happened, with the user's input kept. Name the real cause: "Check your connection" for a server refusal sends people the wrong way. A screen a role cannot open says so; it is not "Page not found".
10. **Help in context.** Inline hints at the point of need, not a manual. If a label needs a tooltip, try a better label first.

The trunk test (Krug): dropped on any screen, can the user say what product this is, what page, what the main sections are, where they are, and what they can do here? If not, orientation is broken.

Cognitive load: at any decision point, more than about four competing options or pieces of information to hold in mind is a problem. Group, sequence or hide the rest.

## 4. Interaction, forms and feedback

Read `references/interaction.md` for the detailed rules. The ones that fail most often:

- Labels above fields, never placeholder-only. Errors inline, next to the field, and focus moves to the first error.
- Never lose input on an error, a timeout, a refresh or navigation away.
- A disabled button says why it is disabled, or it is not disabled.
- The URL reflects state (filters, tabs, the open item), so back works and links can be shared.
- Navigation uses real links; anything that looks clickable is clickable.
- Optimistic updates for small actions, with rollback and a clear message on failure.
- Destructive or outward actions (send, delete, write to another system) are confirmed or undoable, and say exactly what will happen.

## 5. Writing

Words are interface. Name things by what the user understands. Buttons are verb plus object and say what happens. The same action keeps the same word through the flow ("Approve" makes a toast that says "Approved"). Empty states say what this is and how to fill it. Errors never apologise vaguely and never blame. Plain hyphens, never em dashes; short, specific, sentence case.

## 6. AI assistant UX (drafts, replies, write-ups)

Read `references/ai-product-ux.md`. In short: make clear what the assistant did and why; show the source it used; let the person edit before anything goes out; make approve, edit and reject equally easy; never fake certainty; escalate to a human on the cases the product says to (are you a bot, upset tone, legal, immigration, accommodation); and show the assistant's mistakes in a way that teaches it (feedback captured where the correction happens).

## 7. How to run a UX audit

1. Write the contract for each role's top jobs (section 1).
2. Walk each job on the real running screens, not the code, as that role, at laptop, ultrawide and phone size. Use realistic data: zero, one, many, very long names, a failing server.
3. At each step ask the cognitive walkthrough questions: will they know what to do here? Will they see the control? Will they understand the result? Can they recover?
4. Check the gates in `references/ux-gates.md`.
5. Report findings, one per line, with severity, then the three to five fixes that would help most, for the owner's yes.

Finding format (shared with `ui-design` and the design gate):

`P<0-3> | <role> - <job> - <screen> | <what goes wrong for the user, one sentence> | Fix: <smallest change>`

Severity:

- **P0** - the job cannot be done, or data is lost, or a one-way action can happen by accident, or the flow is unusable by keyboard or screen reader.
- **P1** - the job is done with real risk or real friction: dead end, unclear consequence of an outward action, missing feedback after an action, no recovery from a common error, misleading error message, wrong user language on a primary step, broken on phone for a job people do on phones.
- **P2** - slows people down: extra steps, inconsistent wording, weak orientation, missing shortcut on a high-frequency action.
- **P3** - polish: a better label, a nicer empty state.

Weigh frequency, impact and persistence: a small annoyance on the action a user takes 200 times a day can be a P1. P0 and P1 block (the owner, 2026-11-28).

## Done when
- Each role's primary job can be started, done, confirmed and recovered on every required viewport.
- Every outward or destructive action names its consequence and is confirmed or undoable.
- Empty, loading, error, partial and success states exist and tell the user what to do next.
- Keyboard-only and screen-reader walkthroughs of the primary job pass.
- Findings and fixes are written in the format above.

## References
- `references/ux-gates.md` - the twelve gates, with fail signs.
- `references/interaction.md` - forms, feedback, navigation, keyboard, touch, performance feel.
- `references/ai-product-ux.md` - human-AI interaction rules for drafts, replies and assistants.
- `references/sources.md` - sources and credits.
