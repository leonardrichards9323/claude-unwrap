# Triage labels

| Canonical role | Label in this tracker | Meaning |
|---|---|---|
| `needs-triage` | `needs-triage` | New, not yet evaluated |
| `needs-info` | `needs-info` | Waiting on the owner for an answer |
| `ready-for-agent` | `ready-for-agent` | Fully specified, an Implementer may take it |
| `ready-for-human` | `ready-for-human` | Only the owner can do it |
| `wontfix` | `wontfix` | Will not be done |

Extra states used by the team: `in-progress` (a run has claimed it), `in-review` (pull request open).

Order: `priority` (set by the owner or at their request) puts a `ready-for-agent` ticket ahead of older ones; the dispatcher takes priority tickets first, lowest number first, then the oldest of the rest.

Held: `parked` (on hold by the owner's decision; the issue or pull request says how to restore it) and `superseded` (replaced by a later decision; never merged or built as written). The dispatcher never takes a ticket with either label.

Danger, exactly one per ticket: `door:two-way`, `door:one-way`.

Type, exactly one per ticket: `spec`, `bug`, `enhancement`, `security`, `chore`.
