# 7. Dense single-line list with live `/` filter and Horde brand styling

Date: 2026-12-18
Status: Accepted.

## Context

Horde v0.1 rendered each agent as a two-line row in a default macOS `NSTableView` (46 pt rows, system blue selection). That proved keyboard focus and Rex integration (ADR 0006), but had two limits as daily agent counts grew:

- At 46 pt per row, a small scratchpad window holds only ~6–7 agents before scrolling, and there was no way to narrow a long list from the keyboard.
- Default macOS chrome gave urgent (`blocked`) rows the same visual weight as `done` or `working` rows.

Four standalone AppKit layout prototypes were built and compared on screen (`spike/layouts/`):

| Spike | Shape | Trade-off |
|---|---|---|
| `dense-list` | Single-line tabular rows (34 pt), state filter pills, footer with full selected message | Highest density, fastest 1D keyboard scan, scales cleanly to 15+ agents |
| `state-cards` | 3-column Kanban grouped by state | Clear workload balance at a glance, but wide window and 2D navigation |
| `hud-strip` | Borderless floating horizontal strip | Minimal screen footprint, but runs out of width past ~6–7 agents |
| `split-detail` | Grouped sidebar + full inspector pane | Best for reading long prompts, but largest footprint for a sub-second switcher |

The owner picked `dense-list` for the shipping app and asked for a keyboard-first `/` filter for long lists plus the Horde robot head app/title-bar icon.

## Decision

- Replace the two-line default table view with the **dense single-line layout** (`34 pt` rows): quick-jump keycap (`1–9`), state glyph, fixed-width monospaced session column, pane title, truncated inline message, and right-aligned age.
- Use Horde's dark surface palette with crimson (`#8E1B1B`) left accent bars/wash on urgent (`blocked` / `error`) rows and gold (`#D4A23A`) for focus selection and the `HORDE` wordmark.
- Keep state filter pills (`All`, `Blocked`, `Done`, `Working`) in the header, cycled with `Tab` or click.
- Add a collapsible **`/` filter bar** (`⌘F` alias):
  - Typing narrows rows live, matching every whitespace-separated token case-insensitively across session label, pane title, and message.
  - `↑`/`↓`, `⌘1–9`, and `Return` keep working directly inside the filter field (`↑`/`↓`/`Return`/`Tab`/`Escape` via `NSTextFieldDelegate.control(_:textView:doCommandBy:)`; `⌘1–9` via `NSApp.mainMenu` key equivalents).
  - First `Escape` clears and closes the filter bar and restores focus to the table; a second `Escape` hides Horde via OmniWM scratchpad toggle 3 (ADR 0006).
  - Single-key shortcuts (`j`/`k`, `1–9`, `/`) only fire when the table has focus, so they never clash with typing in the filter field.
- Bundle `docs/brand/Horde.icns` (built from Allan's 2048 px transparent robot head PNG) into `Horde.app/Contents/Resources/Horde.icns`, reference it from `Info.plist`, and render a small version in the custom title bar.

## Consequences

- Roughly 10+ agents fit comfortably without scrolling, and long lists narrow in a few keystrokes without touching the mouse.
- Single-line rows truncate long messages inline; the footer always displays the full untruncated message for the highlighted agent.
- `j`/`k` and `1–9` remain zero-modifier accelerators in normal mode without blocking text entry when filtering.
- The layout prototypes remain in `spike/layouts/` as the design record behind this ADR.
