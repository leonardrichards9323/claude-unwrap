# Interaction rules

Severity hints in brackets are defaults for a review.

## Keyboard and focus
- Every action is reachable and operable by keyboard, following WAI-ARIA Authoring Practices for menus, dialogs, tabs, comboboxes. [P0 on a primary job]
- Visible focus that sticky headers never cover. Focus is moved into a dialog, trapped while it is open, and returned when it closes. [P1]
- Esc closes overlays; Enter submits a single-field form; Ctrl or Cmd+Enter submits a text area. [P2]
- Shortcuts for high-frequency actions (approve, next, previous, search), shown in tooltips or menus. [P2]

## Forms
- Visible labels; mark the optional fields, not the required ones. [P1 if labels are missing]
- Accept free text, validate after; never block typing or paste. [P1]
- Errors inline next to the field; on submit, focus the first error. [P1]
- Keep the submit button enabled until the request starts, then show progress and keep the label. [P2]
- Correct `type`, `inputmode` and `autocomplete`; trim spaces. [P2]
- Warn before leaving with unsaved changes. [P1 where work can be lost]

## Navigation and state
- URL reflects filters, tabs, pagination and the open item. Back and forward restore the place and scroll. [P1]
- Links are links (`a` elements), never clickable divs, so new tabs and middle-click work. [P1]
- Every notification, email link and bell item opens the exact thing it is about. [P1]
- No dead ends: every empty or finished state offers the next step. [P1]
- One navigation system across the product. [P1]

## Feedback
- Acknowledge every action within about 100 ms; show progress past about 1 second. [P1 on outward actions]
- Optimistic UI for small reversible changes, with rollback and a clear message on failure. [P2]
- Toasts and inline validation announced politely to screen readers (`aria-live`). [P2]
- Destructive or outward actions: confirm with the consequence named, or allow undo within a window. [P0 if a one-way action can fire by accident]

## Lists, tables and queues
- Sort, filter and search where there are more than about 20 rows; show the active filters and a way to clear them. [P2]
- Bulk select with a clear count and bulk actions for repetitive work. [P2]
- Virtualise very long lists; keep row height stable. [P2]
- After acting on an item in a queue, move to the next item automatically and say so. [P2]

## Touch and phone
- Targets 44 px on touch; no hover-only information or actions; gestures have a tap alternative. [P1]
- Inputs 16 px so iOS does not zoom; never disable zoom. [P2]
- Scrolling tab rows show that they scroll. [P2]

## Performance feel
- No layout shift around primary actions (reserve space for images, skeletons that match). [P2]
- Mutations target under 500 ms; anything longer shows progress. [P2]

## Content
- Locale-aware dates, times and numbers, in the user's time zone. [P2]
- Resilient to very short, typical and very long user content. [P1 if layout breaks]
- Status never by colour alone: an icon or word too. [P1]
