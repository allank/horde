# Horde

*Ready for work.*

A hotkey list of every coding agent running in [Rex](https://www.superlogical.com/rex), showing which ones are blocked, done or working. Pick one and Rex jumps to it.

Horde is an [OmniWM](https://omniwm.app) app. Press Hyper+A from any app and a small window drops in from a scratchpad. It lists each agent with its state and the one-line message the agent last reported. Choose a row and Rex comes to the front on that agent's session and tab.

> **Status:** design only. Nothing to install yet. See `docs/design.md` for the plan and milestones.

## How it works

Agents such as Claude Code report what they are doing to the terminal with the [Program Status Protocol](https://www.superlogical.com/rex/docs/build/program-status) (OSC 7501). Rex keeps the latest report for every pane. Horde reads those reports and draws the list:

- a **provider** (a shell script) asks Rex for sessions, panes and program status, follows `rex events` for changes, and sends the agent list to the view;
- the **view** (OmniShell Luau) renders the list, blocked first;
- choosing a row asks the provider to run `rex do session.select`, which switches the Rex app to that agent.

## Requirements

- macOS on Apple Silicon
- Rex 1.0.1 or later, with **Remote Control** turned on (Settings, General), so Horde can switch sessions
- OmniWM 0.9.0 or later
- `jq`
- A Hyper key (Caps Lock remapped to Control+Option+Shift+Command, or similar)

## Licence

MIT. See `LICENSE`.
