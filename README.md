# Horde

*Ready for work.*

A hotkey list of every coding agent running in [Rex](https://www.superlogical.com/rex), showing which ones are blocked, done or working. Pick one and Rex jumps to it.

Horde is a small native macOS app, built with `swiftc`. [OmniWM](https://omniwm.app) keeps its window in a scratchpad, so Hyper+A shows it from any app. It lists each agent with its state and the one-line message the agent last reported. Pick a row with the arrow keys and Enter, or click it, and Rex comes to the front on that agent's session and tab.

> **Status:** milestone 1 done. The native window shows from scratchpad 3 on Hyper+A and takes arrows and Return with no click (ADR 0006). It lists three static rows for now. The next milestone reads real agents from Rex. See `docs/design.md` and `docs/install.md`.

## How it works

Agents such as Claude Code report what they are doing to the terminal with the [Program Status Protocol](https://www.superlogical.com/rex/docs/build/program-status) (OSC 7501). Rex keeps the latest report for every pane. Horde reads those reports and draws the list:

- Horde asks `rex` for sessions, panes and program status, and follows `rex events` for changes;
- the window lists the agents, blocked first;
- choosing a row runs `rex do session.select`, which switches the Rex app to that agent.

## Requirements

- macOS on Apple Silicon
- Rex 1.0.1 or later, with **Remote Control** turned on (Settings, General), so Horde can switch sessions
- Xcode Command Line Tools (`swiftc`)
- OmniWM 0.9.5 or later, to keep the window in a scratchpad and toggle it from a hotkey (optional)
- A Hyper key (e.g. Caps Lock remapped with Hyperkey.app)

## Licence

MIT. See `LICENSE`.
