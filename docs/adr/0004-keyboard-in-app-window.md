# 4. Keyboard selection works in the app window, after a click

Date: 2026-12-16
Status: Superseded by ADR 0005. Kept as the record of the OmniShell keyboard tests.

## Context

The OmniShell docs describe `focusable`, `keys` and `onKey` only for expanded islands. Design milestone 1 asked whether they also work in an app window. Plan B was a Dynamic Island component.

Spike: `spike/keys/` is an app window with three static rows. Its root `ui.column` sets `focusable = true`, `keys = { "up", "down", "return", "escape" }` and an `onKey` that changes `ctx.state`. Tested on OmniWM 0.9.0 by the owner, opened from the command palette.

| Check | Result |
|---|---|
| Keys right after opening, before any click | Nothing. The window has no keyboard focus |
| Keys after clicking a row | Up and Down move the highlight; Return fires |
| `onKey` changes `ctx.state` | View re-renders |
| Escape | `onKey` receives it once, then the element loses keyboard focus (same as the documented island behaviour). Window stays open; further keys do nothing until another click |

Key names are lowercase, and Enter is `return`.

Plan B was tested too: `spike/island/` is a shell profile whose island root holds the same three rows, plus a drawer (`drawer.horde`, `present = "island"`) so it gets a "Toggle horde" shortcut. An island root alone gets no shortcut in Settings, despite the Input and motion page.

| Check | Result |
|---|---|
| Hotkey (Hyper+A on "Toggle horde") | Expands and collapses the island from any app |
| Keys after hotkey open, no click | Nothing |
| Keys after clicking the capsule to expand | Nothing; a second click on the expanded panel is needed |
| Escape | Collapses the island, but only once it has been clicked into focus |

The docs name clicking as the only way to focus an island element, and the tests agree.

## Decision

Keep the app window (ADR 0002). Use keyboard selection, with click as the fallback that always works. Plan B (Dynamic Island) is dropped: it has the same click-before-keys limit and costs a shell profile, the island turned on, and a drawer.

- Up/Down move, Return jumps.
- Escape hides Horde. `onKey` gets Escape once before focus is released, which is enough to run the hide action (for example `omniwm.run("scratchpad toggle N")`).

## Consequences

- The window opens without keyboard focus, so pressing Hyper+A and then an arrow key does nothing until the user clicks. This is the main friction left. Milestone 2 checks whether a scratchpad toggle gives the element focus. If it doesn't, try a `ui.textInput` with `focus = true` (the only documented way to request focus). Failing that, accept click-to-start.
- The `focusable` element must be the root container, so a click anywhere in the window gives it focus.
- `spike/keys/` and `spike/island/` are throwaway. Delete it once the real view has keyboard support.
