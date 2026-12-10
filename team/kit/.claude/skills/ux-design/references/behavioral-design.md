# Behavioural design: how people actually decide

People do not weigh every option. They take the default, keep going when they feel close to done, value what they made, notice losses more than gains, and judge a number against the one they saw before it. A screen that ignores this makes people work harder than they need to; a screen that abuses it is a dark pattern. Use each principle to help the person finish their own job, never to make them do something they would not choose with full information.

Sources: uxpeak, "The UX Psychology Behind Apps People Can't Stop Using" (YouTube, 2026, the six principles below), checked against the research it cites and the research that has tested it since (see `sources.md`). Evidence strength is given for each, because several popular numbers do not hold up as stated.

## The seven principles

### 1. Smart defaults (decision fatigue, choice overload)
Every empty field is a decision. Pre-fill each one with the most likely value: the most common choice, what this person chose last time, what the system already knows (the job's location, the AM who sent it, today's date, the user's own time zone). The person's job changes from "fill this in" to "check and adjust".
- Defaults are read as a recommendation, so a default must be the best choice for the user, not for us. A default that commits the person to something outward (a send, a spend, sharing data) is a dark pattern.
- Show what the defaults lead to on the action itself ("Search - 12 results", "Write up 3 jobs").
- Keep the visible choices at a decision point to about four; sequence or hide the rest (Hick's law, cognitive load).
- Evidence: defaults are among the most reliable effects in behavioural science (meta-analysis of 58 studies, d = 0.68, Jachimowicz et al. 2019), strongest when the default reads as an endorsement or as the status quo. Choice overload is real but context-dependent: the famous jam study (Iyengar and Lepper 2000, 30% vs 3%) has replicated poorly and a meta-analysis found an average effect near zero with wide spread (Scheibehenne et al. 2010). It bites when options are hard to compare, the person has no clear preference, or the decision feels costly. Do not quote "70 to 90% never change defaults" or "3% vs 30%" as laws.

### 2. Goal gradient and endowed progress
People speed up as they near a goal, and a task that has visibly begun gets finished more often than one that has not (car wash cards: 34% of people with 2 of 10 stamps pre-filled finished, vs 19% with 0 of 8, Nunes and Dreze 2006).
- Count real work already done: an account that exists, data imported, a job already written up. Show "Step 2 of 5" with step 1 checked, never "0%".
- Progress must be true. Never show progress the person did not make and the system did not do. The research found the head start needs a reason; a fake one is a lie the person will spot.
- Show what is left in concrete terms ("2 fields left"), and put the finish line in view.
- Unfinished work pulls people back (Zeigarnik): a visible "3 drafts waiting" or "setup 4 of 5" is a fair reminder. Its evidence is mixed, so do not lean on it.

### 3. Value first (reciprocity)
Give before you ask. Show a real result, a useful preview or a working sample before asking for sign-up, setup, data, money or effort. Blurring a result the person already waited for behind a gate ("create an account to see your report") holds their work hostage and loses them.
- Order flows as: result, then the ask to keep or extend it ("Save this report", "Turn this on for every job").
- For internal tools the "ask" is effort: settings, connections, training data. Show the payoff of each setting next to it.
- Evidence: reciprocity is one of Cialdini's core influence principles; the "free samples raise sales 2,000%" figure in the video is anecdotal, not a measured average.

### 4. Investment before commitment (IKEA effect, endowment)
People value what they helped make, and what feels like theirs. Let people shape something real (their voice sample, their first rule, their first job, their lead list) before the step that asks them to commit. The commit button then says "Continue" or "Save my setup", because leaving would mean losing their work.
- The effect only holds when the thing is finished and works: building something that then breaks or is thrown away lowers its value (Norton, Mochon and Ariely 2012). Never let a person's investment be lost (autosave, keep drafts on error).
- Personalisation must change something the person can see; fake choices that change nothing are a trick.

### 5. Honest loss framing (loss aversion, status quo bias)
People react more to what they stand to lose than to the same amount gained. When a screen asks someone to act, name the concrete cost of not acting, with real names and dates: "3 candidates replied over 2 days ago and have not heard back", not "Improve your response time".
- It must be true, specific and the person's own interest. Invented deadlines, fake countdowns and fake scarcity are illegal dark patterns in many places (FTC "Bringing Dark Patterns to Light" 2022; EU Digital Services Act Article 25).
- The way out must be neutral and as easy as the way in. Wording that shames the person for declining ("No thanks, I'll risk it", "No, I like losing candidates") is confirmshaming: forbidden. "Not now" or "Remind me tomorrow" is the bar.
- Evidence: loss aversion is robust for large stakes but smaller than first claimed, and weak or absent for small everyday ones (Gal and Rucker 2018; Zeif and Yechiam 2022). Use it for consequences that matter, not for trivia.

### 6. Context and contrast (anchoring)
People judge every number against the one they saw just before it. Never show a cost, a count or a score alone: show the reference that makes it meaningful (this month's budget, last week, the team median, the job's target).
- Choose the reference that is true and most useful to the decision, not the one that flatters us. Anchoring with a fake "was" price or a decoy plan nobody should buy is deceptive.
- Put the reference next to the number, in the same units ("$42 of $300 this month", "Reply in 4 h, team median 6 h").

### 7. Peak and end
People remember an experience by its most intense moment and its end. Make the end of every job clear and satisfying (a specific done state: "Job written up - tracker row 214, ATS job, doc shared with 3 editors"), and remove the worst moment in a flow before polishing the rest. Evidence: well established for remembered experiences (Kahneman); use it to rank which fix to do first.

## The respect line (never cross)

A screen fails this gate (P0 if it could cost the person money, data or a send they did not mean; P1 otherwise) when it:
- shames or guilts the person for declining (confirmshaming);
- invents urgency, scarcity, countdowns or social proof;
- shows progress that was not made;
- pre-selects an option that sends, spends, shares data or signs up, against the person's interest;
- makes cancel, opt out, undo or "not now" harder to find or slower than the way in (roach motel, asymmetric buttons);
- asks again after a clear "no" in the same session (nagging);
- hides a result the person already produced behind a gate;
- uses a misleading reference number to make a price or a result look better.

Internal tools are not exempt: a user tricked by their own tool stops trusting its drafts.

## How to use this in a review
For every decision point on the screen, ask:
1. Is every field that has a likely value pre-filled? (1)
2. Does the person see real progress and how close the end is? (2)
3. Do they get value before we ask for effort, data or money? (3)
4. Have they made something that is theirs before we ask them to commit, and is it safe from loss? (4)
5. Is the cost of not acting stated truthfully and specifically, with a neutral way out? (5)
6. Does every number have an honest reference next to it? (6)
7. Is the end of the job clear and is the worst moment fixed? (7)
8. Does anything cross the respect line?

A missing opportunity (1 to 7) on a primary job is usually P2, or P1 when it costs real time on a high-frequency action (an empty form a user fills 30 times a day). Anything over the respect line is P0 or P1 as above.
