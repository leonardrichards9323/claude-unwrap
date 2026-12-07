---
id: <YYYY-MM-DD>-<slug>
date: <YYYY-MM-DD>
kind: <check | hook | rule | ticket>
status: proposed
target: <the file it changes, or owner/repo for a ticket>
match: ["<term>", "<term>"]
evidence: ["<owner/repo>#<pull request or ticket>", "<owner/repo>#<n>"]
repo: <owner/repo the evidence came from>
---

# <Lesson title in plain words>

## What kept happening
<2 or 3 sentences for the owner: the pattern, how often, what it cost (fix rounds, must-fix findings). Cite numbers, never customer data, keys or long code.>

## The change
<The exact text or diff to apply to the target. For a ticket: title, problem, acceptance checks, door label.>

## How we will know it worked
<What should fall, measured with the `match` terms: matching findings per merged pull request, before against after. For a check: also that it passes on the default branch.>

Applied: <YYYY-MM-DD, when the change landed>

## Did it work
<One dated line per weekly check: YYYY-MM-DD: worked | no effect | too early (before N per pull request over M pull requests, after N over M).>
