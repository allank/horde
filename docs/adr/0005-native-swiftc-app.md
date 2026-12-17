# 5. Build Horde as a native macOS app compiled with swiftc

Date: 2026-12-17
Status: Accepted. Supersedes the OmniShell parts of ADR 0002 and ADR 0004.

## Context

ADR 0002 made Horde an OmniShell app: Luau views plus a shell-script provider, inside OmniWM's process. ADR 0004 found that keys in an OmniShell window need a click first. The milestone 2 tests (2026-12-16, OmniWM 0.9.0) didn't remove that limit:

| Check | Result |
|---|---|
| Window identity in `omniwmctl query windows` | App name and bundle ID are the app ID (`horde`), title `Horde`. Opens tiled |
| Re-show from a scratchpad (`scratchpad toggle 2`) | The OmniWM window gets focus (border shows). The focusable element inside doesn't; keys do nothing |
| `ui.input{ focus = true }` in a **new** window | Gets focus without a click; typing and Return (`onCommit`) work. Arrows declared on the field never reach `onKey` |
| Same field when re-shown from a scratchpad | No focus |
| Escape in the field | First press clears the field. Second reaches `onCancel`, but `omniwm.run("close-focused-window")` from the handler does nothing, although the same command closes Horde from `omniwmctl` |

So an OmniShell Horde could take keys only by opening a new window on every Hyper+A, with arrows still needing a click. Every provider edit also brings back OmniWM's trust prompt.

Meanwhile OmniWM 0.9.5's `init.luau` can host an ordinary app in a scratchpad. A one-shot `omniwm.timer` opens the app after OmniWM loads, unless its window already exists. A `window.open` handler then parks the window with `omniwm.cmd.scratchpad("toggle", N)`. An app rule `{ bundleId = ..., scratchpad = N }` keeps it in the slot. The owner's dotfiles do this for Numi on Hyper+C (allank/dotfiles 21b373c, f452691).

## Decision

Horde is a small native macOS app:

- AppKit, written in Swift and compiled with `swiftc` from a script. No Xcode project, no packages.
- Wrapped in a minimal `Horde.app` bundle (an `Info.plist` with its own bundle ID, ad-hoc signed). OmniWM's app rules, `omniwm.openApp` and the `window.open` filter all match on bundle ID, which a bare binary doesn't have.
- It calls `rex` (absolute path) as a child process, for the snapshot, `rex events` and `session.select`. There is no separate provider and no `jq`.
- OmniWM only hosts it: scratchpad slot 3 on Hyper+A, opened at login by the Numi pattern in `init.luau`.

Kept from earlier ADRs: program-status records as the only state source (0001), and jumping with `session.select` (0003).

## Consequences

- The reason for the change still has to be proved. A native window, shown and focused by OmniWM's scratchpad toggle, should give keyboard focus to its list without a click. Milestone 1 tests this before any Rex code is written.
- No trust prompt. Rebuilding changes the binary, though, so macOS may ask again for any permission Horde needs (none are expected).
- Horde must handle `rex events` itself: reconnect when it ends, and don't block the main thread.
- Horde no longer depends on OmniWM to run. Without OmniWM it's just a window you open yourself.
- The OmniShell spikes in `spike/` stay as the record behind this ADR. The uncommitted milestone 2 OmniShell app was moved to `spike/omnishell-app/`.
