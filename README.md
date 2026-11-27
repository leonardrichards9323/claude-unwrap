<div align="center">

# claude-unwrap

**Hand Claude one link. Unwrap a team of agents with a learning loop, built around your goals, with your consent at every step.**

[![checks](https://img.shields.io/badge/checks-no%20em%20dashes%2C%20pinned%20sources-2ea44f)](docs/CATALOG.md)
[![licence](https://img.shields.io/badge/licence-MIT-blue)](LICENSE)
[![surface](https://img.shields.io/badge/Claude%20Code-desktop%20%7C%20terminal%20%7C%20cloud-6f42c1)](docs/GUIDE.md)
[![also](https://img.shields.io/badge/claude.ai-single--file%20skills-orange)](exports/)

[Guide](docs/GUIDE.md) · [Architecture](docs/ARCHITECTURE.md) · [Catalog](docs/CATALOG.md) · [Lessons](docs/LESSONS.md) · [Share it](docs/SHARING.md) · [FAQ](docs/FAQ.md) · [Landing page](docs/index.html)

</div>

---

## The one line

Open Claude Code in an empty folder and paste:

```
Clone https://github.com/leonardrichards9323/claude-unwrap into this folder, read UNWRAP.md there, and follow it.
```

Claude audits what you already have, asks what you want until it is clear, draws the setup it proposes, searches the web and GitHub for skills that fit your goals, and installs only what you say yes to. About an hour. It never sees a password; it walks you through the few things only you can do.

## What unfolds

```mermaid
flowchart LR
    A([You paste one line]) --> B[Consent]
    B --> C[Audit<br/>what you have]
    C --> D[Goals<br/>grilled in rounds]
    D --> E[Map<br/>see it before building]
    E --> F[Discover<br/>web, GitHub, directories]
    F --> G[Access<br/>browser, folders, keys]
    G --> H[Install<br/>Home Repo, packs, mods]
    H --> I[Team<br/>roles, routing, brakes]
    I --> J[Verify]
    J --> K[First real run]
    K --> L([Hand-off report + first lesson])
    style A fill:#1f6feb,color:#fff,stroke:none
    style L fill:#2ea44f,color:#fff,stroke:none
    style E fill:#f0b429,color:#000,stroke:none
```

Nothing installs before the Map is approved. Every name, path, voice rule and default comes out of the interview, not out of this repo.

## The team you end up with

```mermaid
flowchart TB
    subgraph PLAN[Plan]
        P[Planner<br/>Opus · grills you, spec, tickets]
    end
    subgraph BUILD[Build and Test in parallel]
        B[Builder<br/>Sonnet · test-first on a branch]
        T[Tester<br/>Sonnet · tests from the ticket alone]
    end
    subgraph MERGE[Merge]
        M[Merge station script<br/>tests + gates, 3 fix rounds max]
    end
    subgraph REVIEW[Review in parallel, fresh contexts]
        CR[Code reviewer<br/>Opus · Read, Grep, Glob only]
        SR[Security reviewer<br/>Opus · Read, Grep, Glob only]
    end
    subgraph SHIP[Ship]
        MG[Merger<br/>checks, hands you the PR]
        YOU((You merge))
    end
    subgraph LEARN[Learn, daily]
        LR[Learner<br/>signals to lessons]
    end
    P --> B
    P --> T
    B --> M
    T --> M
    M -- red --> B
    M -- green --> CR
    M -- green --> SR
    CR -- must-fix --> B
    SR -- blocker --> B
    CR --> MG
    SR --> MG
    MG --> YOU
    YOU --> LR
    LR -. checks, hooks, rules, tickets .-> P
    style YOU fill:#f0b429,color:#000,stroke:none
```

**The agent that writes is never the agent that checks.** The Tester never sees the Builder's work. Reviewers cannot run anything. Agent-written code waits for a human; only declarative check rules land on their own ([why](docs/adr-why-a-human-merges.md)).

## The learning loop

```mermaid
flowchart LR
    C1[Your correction in chat] -->|prompt hook, no model call| Q[(corrections queue)]
    C2[Review findings] --> S
    C3[Failed gates, fix rounds] --> S
    C4[Cost, real-world results] --> S
    Q --> S[Daily signals script<br/>quiet day = nothing runs]
    S --> L[Learner<br/>cluster by cause, evidence bar]
    L --> K[check<br/>rule file or script]
    L --> H[hook<br/>blocks an action]
    L --> R[rule<br/>one testable sentence]
    L --> TK[ticket<br/>cause is in the product]
    K -. passes on current code .-> AUTO[merges on its own]
    H --> PR[pull request you merge]
    R --> PR
    TK --> Q2[ticket queue]
    PR --> W[weekly: did it work?]
    AUTO --> W
    style C1 fill:#1f6feb,color:#fff,stroke:none
    style W fill:#2ea44f,color:#fff,stroke:none
```

One correction from you is enough evidence for a lesson. Every lesson carries the terms to measure it by; a rule that does nothing twice is proposed for removal.

## What is installed, layer by layer

```mermaid
flowchart TB
    subgraph HOME[Your private Home Repo, the single source of truth]
        A1[AGENTS.md · pointers only]
        A2[GLOSSARY.md · your words]
        A3[docs/decisions · who decided what]
        A4[standards · checks, review rules, security]
        A5[lessons · the ledger]
        A6[team/kit · roles, skills, scripts, routines]
        A7[wiki/log.md · dated history]
    end
    subgraph CODE[Each code repo]
        B1[kit synced in]
        B2[stations.md · what each step means here]
        B3[gates on every PR]
    end
    subgraph CC[Claude Code]
        C1[unwrap plugin · skills + role agents + hook]
        C2[mods · context meter, agent graph, blast radius,<br/>subagent panel, cache warning, replay, correction band, ledger]
        C3[vetted packs · Superpowers, Matt Pocock, Anthropic, yours]
    end
    subgraph CHAT[claude.ai]
        D1[single-file skills]
        D2[Project pointing at the Home Repo]
    end
    HOME -- sync-kit.sh --> CODE
    CC -- reads --> HOME
    CHAT -- GitHub connector --> HOME
```

| Layer | What you get |
|---|---|
| Routing | Medium effort by default. Cheapest model for mechanical work, Sonnet for routine runs, Opus for grilling, design and review. High effort only for verification, research and hard debugging. Inside your plan, no paid extra usage. |
| Dashboards | Context meter, live subagent panel with model and cost, agent graph pane, holds on risky deletes and force pushes, cold-cache cost warning, edit replay, correction band, session ledger, daily brief. |
| Discovery | Searches the web, GitHub topics and the known skill directories for packs, mods, workflows, MCP servers and optimizations that fit your goals. Each is read before it is proposed: commit, licence, cost, verdict. |
| Access | Browser extension and per-site cookie import, folder access, connectors, MCP servers and keys, each explained, done by you, checked by Claude. |
| Profiles | Starting points for app developers, UI/UX designers and marketing agencies, shown as proposals in the Map, never applied silently. |

## Why it looks like this

Built from one operator's setup after a month of running products, media work and a Home Repo with an agent engineering team. Everything personal was removed; the shape, the questions, the standards and the traps stayed. The traps are in [LESSONS.md](docs/LESSONS.md), with dates. The components are in [CATALOG.md](docs/CATALOG.md), with sources, licences and pinned commits. The design record is [DESIGN.md](docs/DESIGN.md).

## Repo map

```
UNWRAP.md                 the bootstrap Claude reads first
plugins/unwrap/           the plugin: skills (unwrap, setup-audit, goal-grill, discover, build-flow,
                          delegate, learn, house-design, vet-before-install, ...), role agents, a prompt hook
templates/home-repo/      the Home Repo template, placeholders filled by the interview
templates/profiles/       starting points per kind of work
templates/code-repo/      what every code repo gets
mods/                     reviewed, pinned mods this repo serves as a marketplace
exports/                  single-file copies of the skills for claude.ai
docs/                     guide, architecture, catalog, lessons, sharing, human-only list, FAQ, design, landing page
scripts/                  audit, install, new home repo, export, bundle, checks
```

## Share it

Three routes, in [SHARING.md](docs/SHARING.md): the one line (recommended), a zip from `scripts/make-bundle.sh`, or single-file skills for claude.ai chat. Fork it, keep it free of personal values, run `bash scripts/check-text.sh`, tag a release. Turn on GitHub Pages from the `docs/` folder to publish the landing page.

## Licence

MIT for the kit. Each vendored mod and referenced pack keeps its own licence: see [CATALOG.md](docs/CATALOG.md) and the `LICENSE` files beside each mod.
