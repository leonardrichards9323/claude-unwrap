# 0001: Anthropic models only

Date: 2026-11
Status: accepted

## Decision
Every model in the setup and in the products it builds is an Anthropic model. Cost is managed by tiering (Haiku for routing and extraction, Sonnet for routine runs, Opus for design, building and hard reasoning) and by medium effort, not by switching providers.

## Context
Mixing providers could save cost. It also doubles the adapters, the prompts to tune and the places a guardrail can differ.

## Consequences
The agent runtime has one model adapter family. A tool that sends work to another vendor's models is not installed.
