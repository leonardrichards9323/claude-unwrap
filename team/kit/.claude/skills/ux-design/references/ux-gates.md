# UX gates

A gate fails when a normal user in the stated context could reasonably be confused, blocked, misled, excluded or forced to redo work. Each failure becomes a finding with a severity from the skill.

1. **User need.** The screen serves a named user and job. Fail: organised around features or data tables; the user's object or decision is not visible in the first viewport.
2. **Orientation.** Page title, active navigation item, the object in view (which job, which candidate), and a way back. Fail: the trunk test cannot be answered.
3. **Task completion.** The primary job has a start, an action path, a done state and a visible result. Fail: vague buttons, modal dead ends, actions with no visible outcome, success messages that do not match a real change.
4. **Information architecture.** Grouping, labels and order match the user's mental model. Fail: equal-weight controls competing, settings mixed with actions, tabs hiding required sequential work, filters with no visible active state.
5. **Decision clarity.** The facts a decision needs sit next to it: status, owner, dates, source, consequence. Fail: deciding requires opening another screen or remembering something.
6. **Cognitive load.** Fail: more than about four competing choices at a decision point, long generic explanations, repeated data entry, hidden prerequisites, frequent mode switches.
7. **Inputs and forms.** Labelled, constrained, validated near the field, preserved on error. Fail: placeholder-only labels, lost input, disabled submit with no reason, server-only validation that could be local.
8. **Feedback.** Quick, specific acknowledgement of every action; progress for long work; empty, partial, stale and offline states. Fail: silent actions, fake spinners, success before the write is committed.
9. **Error recovery.** Says what failed, whether data survived, and how to continue (retry, edit, back). Undo or confirmation for risky actions. Fail: raw error codes, lost context, no way back.
10. **Accessibility and operability.** Keyboard, screen reader, low vision, motor, reduced motion. Fail: invisible focus, clickable divs, unlabelled icon buttons, colour-only status, keyboard traps, custom widgets without the right roles.
11. **Responsive and phone.** The job still works at 390 px. Fail: clipped controls, sideways scroll, primary action pushed below unrelated content, hover-only information.
12. **Performance feel.** Fail: layout shift around primary actions, input lag, mutations over about half a second with no feedback, heavy effects on critical interactions.
13. **Behavioural design.** Defaults, progress, value first, investment, honest loss framing and context for numbers help the person finish (`behavioral-design.md`). Fail: empty fields the system could fill on a high-frequency form, progress that starts at zero or is untrue, an ask for effort or data before any value, a number with no reference, a vague or missing done state. Anything over the respect line (confirmshaming, invented urgency, fake progress, harmful pre-selection, hard-to-find opt-out, nagging, misleading anchor) fails at P0 or P1.
