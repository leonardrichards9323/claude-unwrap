# AI product UX

For any screen where an AI drafts, summarises, ranks or replies. Based on Microsoft's Guidelines for Human-AI Interaction (Amershi et al., CHI 2019) and Google's People + AI Guidebook, adapted to a product with guardrails.

## Before
- Make clear what the assistant can do and how well. Say it drafts and the user approves; do not imply it decides.
- Set expectations for time and quality ("Draft ready in about 20 seconds").

## During
- Show the context it used (the job, the candidate's history, the reply it answers) next to the draft.
- Time drafts to the person's workflow: ready when they open the item, not after.
- Match the person's voice and the house tone; never copy their mistakes.
- Never invent facts. If the assistant is unsure, it says so or asks, instead of guessing confidently.

## When it is wrong
- Approve, edit and reject are equally easy and equally visible. Editing in place beats regenerating.
- One click to say why a draft was wrong, captured where the correction happens, and used to improve the next draft.
- Easy to dismiss a suggestion; dismissing it does not hide the original message.
- Escalate, do not answer: "are you a bot?", upset or hostile tone, legal, immigration and accommodation questions pause the thread and ping the user. The screen shows why it paused.

## Over time
- Remember corrections and show that they were learned ("Rule added: never mention salary").
- Let the person see and change the rules the assistant follows (Settings > Rules).
- Notify about changes to the assistant's behaviour.
- Global controls: the person can pause the assistant for a job or a candidate.

## Trust and safety lines (the product's guardrails, never weakened)
The product's `CLAUDE.md` lists them. Typical ones:
- Nothing goes to a customer without a human approval at launch.
- Money terms and protected traits never appear in prompts or drafts.
- A confidential name never shows to someone outside.
A UX change that makes any of these easier to bypass is a P0.
