# 1. Read agent state from Rex's Program Status Protocol records

Date: 2026-12-16
Status: Accepted

## Context

Horde needs each agent's state. Options: Claude Code hooks writing state somewhere Horde reads (the approach of earlier tmux-based tools), screen scraping with `rex capture`, or the Program Status Protocol (OSC 7501) records Rex keeps per pane.

Claude Code already emits OSC 7501, and `rex block call program_status` returns the records with state, app, a one-line message and a timestamp.

## Decision

Use `program_status` records as the only source of state. No hooks, no scraping.

## Consequences

- Zero setup in the agents; any program that adopts OSC 7501 shows up.
- Agents that don't emit it (possibly Antigravity) are invisible to Horde.
- Horde depends on Rex; it is not a general terminal tool.
