# 0023: Opus builds and Opus judges, for now

Date: 2026-12-07
Status: accepted by the owner in the thread "Upgrade build agent team setup", 2026-12-07. Replaces the earlier rule that a different Claude model judges. ADR 0001 stands.

## Context
The earlier rule had the judge run on a different Claude model than the builder. Asked what happens if Opus does both, the owner, 2026-12-07: "lets stick to Opus for now until fable becomes cheaper. I can't rely on Sonnet because its not as smart."

With Opus as the build model, a different Claude model today means Fable (costs more) or Sonnet (weaker). A weaker judge misses more than a judge that shares the builder's blind spots.

## Decision
1. **The judge runs on the build model or a stronger Claude model, never a weaker one.** Today that is Opus for building and Opus for judging. This holds for the Verifier (ADR 0019), for judges in a bakeoff, for the adversaries in an interrogation and for the judge chosen in `100x-setup` on the PC.
2. **Independence comes from the session, not the model.** The judge is a separate fresh session that never saw the build: for the Verifier also a separate cloud environment and GitHub account (ADR 0019). That part of ADR 0019 is unchanged.
3. **How it is kept:** the build session still ends its hand-off comment with `built-by: <model id>`, the verdict comment still shows `model:` and `built-by:`, and the Verifier stops when its own model is weaker than the build model. A script cannot prove which model wrote a comment, so this is a rule the Verifier follows and the owner can see.
4. **Revisit when Fable costs less.** Then a different, stronger model as judge is back on the table, and this record gets a dated line or a successor.
5. No other vendor's model is added (ADR 0001).

## Alternatives considered
- Keep the earlier rule with Sonnet as judge: cheaper, but the owner does not trust its verdicts, and the verdict is what will let an agent merge.
- Keep the earlier rule with Fable as judge: the most different capable model, at a price the owner does not want to pay on every ticket yet.

## Consequences
- Builder and judge share blind spots. What does not depend on model judgement carries more weight: the red proof (ADR 0018), property checks, the gates, and the Security reviewer reading against a written standard.
- The role files of the Code, Security and Design reviewers still name their own models and are not changed by this record.
