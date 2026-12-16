# 3. Jump to an agent with Rex's `session.select` client action

Date: 2026-12-16
Status: Accepted

## Context

`rex focus -s <session> <block>` exits successfully but only moves focus on the server; the Rex app keeps showing its current session. `rex do session.select session_id=<s> window_id=<w>` switches the app to that session and tab. Tested on Rex 1.0.1.

`session.select` is a client action, so Rex must have Remote Control turned on. Without it Rex replies "Rex.app is not accepting actions".

## Decision

Jump with `session.select`, passing the agent pane's `window_id`, then bring Rex to the front.

## Consequences

- Remote Control is a requirement, listed in the README.
- If several Rex clients are connected, the action may need `-C <client>`. Not handled until it comes up.
