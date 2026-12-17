# 6. The native window takes keys when OmniWM shows it; Escape toggles the scratchpad

Date: 2026-12-17
Status: Accepted

## Context

Milestone 1 of the native app (ADR 0005): `build/Horde.app` is AppKit, built with `swiftc`, and shows three static rows in an `NSTableView`. The table is the window's first responder, and it's made first responder again in `applicationDidBecomeActive`. OmniWM 0.9.5 holds the window in scratchpad 3 with the app rule `{ bundleId = "com.allank.horde", scratchpad = 3 }`, and Hyper+A is bound to `toggleScratchpad.3`. The owner tested it without touching the mouse.

| Check | Result |
|---|---|
| OmniWM sees the window | App `Horde`, bundle ID `com.allank.horde`, title `Horde`. Floating in slot 3 once the rule is in place |
| Hyper+A, then arrows and Return, no click | Works: the selection moves, and Return chose the selected row |
| Hide and show again with Hyper+A, then keys | Still works with no click |
| Escape as `NSApp.hide` | Hides the app at the macOS level. Hyper+A then shows nothing, because the scratchpad toggle doesn't unhide the app |
| Escape as `omniwmctl command scratchpad toggle 3` | Hides it. Hyper+A brings it back with keys working |
| Launched with `open` | Sometimes shows on screen in slot 3 instead of starting hidden |
| As an accessory app (`LSUIElement`) | Not in the Dock or Cmd-Tab. Still managed in slot 3. Hyper+A, Escape and keys work as above |

## Decision

- Keep the native app. The click-before-keys problem from ADR 0004 is gone.
- Escape runs `/opt/homebrew/bin/omniwmctl command scratchpad toggle 3`, the same action as Hyper+A. It falls back to `NSApp.hide` only when `omniwmctl` fails, for example with IPC off or no OmniWM.
- Starting hidden at login is left to the `init.luau` timer plus `window.open` pattern (milestone 5), as for Numi.

## Consequences

- Escape needs OmniWM's IPC on (`general.ipcEnabled`). Without it, Escape hides the app, and Hyper+A won't bring it back until Horde is reopened.
- Slot 3 is hard-coded in Horde and in the snippets. Change both together.
- Horde is an accessory app (`LSUIElement`, `.accessory` activation policy), so it has no Dock icon or Cmd-Tab entry, at the owner's request. Tested: OmniWM still manages the window in slot 3, and Hyper+A and Escape still work with keys and no click.
- With no Dock icon or menu bar, Horde can only be quit with `osascript -e 'quit app id "com.allank.horde"'`, or by pressing Cmd-Q while it's shown.
