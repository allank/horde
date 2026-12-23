<p align="center"><img src="docs/brand/horde-lockup.png" alt="Horde: a crimson war shield with gold chevrons" width="380"></p>

# Horde

*Ready for work.*

A hotkey list of every coding agent running in [Rex](https://www.superlogical.com/rex), showing which ones are blocked, done or working. Pick one and Rex jumps to it.

Horde is a small native macOS app, built with `swiftc`. [OmniWM](https://omniwm.app) keeps its window in a scratchpad, so Hyper+A shows it from any app. It lists each agent with its state and the one-line message the agent last reported. Pick a row with the arrow keys and Enter, or click it, and Rex comes to the front on that agent's session and tab.

> **Status:** v0.1. Hyper+A lists your Rex agents live, and Return or a click jumps Rex to the one you pick.

![Horde listing five Rex agents in its dense list, with state filters and quick-jump numbers](docs/screenshot.png)

## How it works

Agents such as Claude Code report what they are doing to the terminal with the [Program Status Protocol](https://www.superlogical.com/rex/docs/build/program-status) (OSC 7501). Rex keeps the latest report for every pane. Horde reads those reports and draws the list:

- Horde asks `rex` for sessions, panes and program status, and follows `rex events` for changes;
- the window lists the agents, blocked first, with any running Claude Code sub-agents indented beneath their agent;
- choosing a row runs `rex do session.select`, which switches the Rex app to that agent.

## Install

```sh
./build.sh install
```

Then add the OmniWM snippets in [`docs/install.md`](docs/install.md): a scratchpad rule, the Hyper+A hotkey, and an `init.luau` block that opens Horde hidden at login.

**Keys:** ↑/↓ or `j`/`k` move, `⌘1–9` (or `1–9` in list mode) quick-jump, `/` (or ⌘F) filters by session, title or message, `Tab` cycles state filters, Return or click jumps, Escape clears the filter first and hides Horde on a second press, ⌘R refreshes.

Run the model tests with `./test.sh`.

## Requirements

- macOS on Apple Silicon
- macOS 14 or later
- Rex 1.0.1 or later, with **Remote Control** turned on (Settings, General), so Horde can switch sessions
- Xcode Command Line Tools (`swiftc`)
- OmniWM 0.9.5 or later with IPC on, to keep the window in a scratchpad and toggle it from a hotkey (optional)
- A Hyper key (OmniWM's Caps Lock trigger, or similar)

## Licence

MIT. See `LICENSE`.
