# Horde design

## Goal

From any app, one key shows every coding agent running in Rex with its state, and one more action puts you in front of the agent you picked.

**Done when:** for a full working day, checking on agents happens through Hyper+A rather than by clicking through Rex sessions.

## Non-goals

- Starting, stopping or messaging agents. Horde reads and jumps; Rex does the rest.
- Notifications. Rex already sends system notifications for program status.
- Anything remote. Horde talks to the local Rex server only.
- Packaging for others: no Xcode project, notarisation or App Store. Build from source with `swiftc`.

## Shape (ADR 0005)

A small native AppKit app, `Horde.app`, built by a script with `swiftc`. It runs on the local machine, lists Rex agents with their status, and keeps the list current from `rex events`. Choosing a row (click, or Enter on the selected row) switches Rex to that agent. OmniWM only hosts it: the window lives in scratchpad slot 3 and Hyper+A toggles it.

## What Rex provides (verified on Rex 1.0.1)

| Need | Rex interface | Notes |
|---|---|---|
| Sessions | `rex ls --json` | `session_id`, `label` |
| Panes and their tabs | `rex block ls -s <session> --json` | `block_id`, `window_id` |
| Agent state | `rex block call -s <session> -b <block> program_status` | `records[]`, each with `state`, `app`, `msg`, `updated_at`, optional `id` for sub-records (e.g. an agent's background task). Empty for plain shells |
| Changes | `rex events --all --json` | One JSON object per line. Block events arrive as `session_event` → `block_event` with `name` (`program_status_changed` carries `{id, record, reason}`) only with `--all`; the plain stream has session-level events only. Also noisy: `title_changed`, `pwd_changed`, `process_changed`, `size_changed`, client joins |
| Jump | `rex do session.select session_id=<s> window_id=<w>` | Switches the Rex app. Needs Remote Control. `rex focus` alone moves server focus but not the app's view |
| Bring Rex forward | `open -a Rex`, or `NSRunningApplication.activate` | `client.visibility.toggle` hides Rex if it's already in front |

Claude Code emits OSC 7501 itself, so no agent hooks are needed. Other agents show only if they emit it.

## Components

```
Sources/
  main.swift        app delegate, dense-list window, filter bar, key handling
  Rex.swift         runs /opt/homebrew/bin/rex: snapshot, events, jump
  Model.swift       status records, agent and sub-agent rows, sort order, filter matching
  Events.swift      long-running rex events follower
Info.plist          bundle ID (com.allank.horde), name, CFBundleIconFile, LSMinimumSystemVersion
docs/brand/Horde.icns  macOS app and title-bar icon (all iconset sizes)
build.sh            swiftc → Horde.app/Contents/MacOS/Horde, copy Info.plist + Horde.icns, codesign -s -
test.sh             swiftc Model.swift + Tests/main.swift, run against Tests/fixtures
```

The file split is a starting point. Milestone 1 needs only `main.swift`.

- **Process calls:** `rex` runs through `Process` with an absolute path, off the main thread. Results go back to the main thread to update the table.
- **Events:** one long-running `rex events --all --json` child (`Events.swift`). Status, title, and session/tab/pane changes trigger a re-snapshot, debounced by 0.5 s, and only while Horde is on screen; showing it refreshes anyway. When the stream ends, Horde waits 3 s, re-snapshots and starts it again.

### View (ADR 0007)

- Dark `NSWindow` (transparent unified titlebar, floating in scratchpad 3) with the Horde robot head icon, `HORDE` wordmark, live state filter pills (`All`, `Blocked`, `Done`, `Working`), a collapsible `/` filter bar, a dense `NSTableView`, and a footer showing the full selected message.
- Sort: blocked, then error, then done, then working, then idle; newest first within each.
- Dense single-line rows (34 pt): `1–9` keycap, state glyph, monospaced **session label**, pane title, truncated inline `msg`, and age. Blocked/error rows carry a crimson (`#8E1B1B`) left bar and wash; selection uses gold (`#D4A23A`). A session can hold several agents, so the pane title names each one (Claude Code sets the title to its conversation name; without a title, the row shows the working directory's folder name). Idle agents stay in the list.
- Filter: pressing `/` (or `⌘F`) opens a live filter field matching session, pane title and message. Arrows (`↑`/`↓`), `⌘1–9`, `Tab` and `Return` keep working while filtering. First `Escape` clears and closes the filter; a second `Escape` hides Horde.
- Keys: `↑`/`↓` or `j`/`k` move, `⌘1–9` (or `1–9` in list mode) quick-jump, `Tab` cycles state pills, `/` filters, `Return` or click jumps, `Escape` clears filter then hides (`omniwmctl command scratchpad toggle 3`; ADR 0006), `⌘R` refreshes.
- **Sub-agents.** A `program_status` record with a non-empty `id` is a sub-record; Claude Code adds one while a sub-agent (the Agent tool) or a background task runs, with `title` in place of `msg`. Horde shows each as a child row (26 pt) indented under its agent: no keycap or session, a `└` connector, the state glyph, the title (`sub-agent` if missing), `sub-agent · <state>`, and age. A child is gone when its id is missing from the next snapshot; Rex sends no removal event, but the `program_status_changed` that adds or updates it already triggers re-snapshots.
  - No roll-up: the agent row takes its state from its own records (those without an `id`), and each child shows its own state, so a blocked child gets its own crimson row. Only a pane whose records all have ids borrows its most urgent child's state, so it still gets a row.
  - Children sort like agents (blocked first, newest first) within their parent. They are not jump targets: they take no `1–9` number, and Return or a click on one jumps to the parent's pane.
  - Filters: a child shows when it matches the state pill and the query (its title, plus its parent's session label and pane title). Its parent stays above it for context, dimmed when the parent itself doesn't match. Pill counts and the footer's blocked count include children.
  - Not yet seen on a live run: a sub-agent waiting on a permission prompt, nested sub-agents, errored or cancelled ones, and sub-records from apps other than Claude Code. Horde shows whatever `state` the record carries.
- After a jump, Horde clears any active filter, hides (scratchpad toggle), and then activates Rex (`com.superlogical.rex`). If the jump fails, Horde stays up and shows the error in the footer.

### Hosting in OmniWM (owner applies; snippets go in `docs/install.md`)

- App rule in `settings.luau`: `{ bundleId = "<Horde bundle ID>", scratchpad = 3 }`.
- Hotkey: `toggleScratchpad.3` on `Control+Option+Command+A` (Hyper+A; Hyperkey.app maps Caps Lock to Control+Option+Command).
- At login, in `init.luau`: the Numi pattern. A one-shot `omniwm.timer` opens Horde unless its window already exists, and a `window.open` handler parks that first window with `omniwm.cmd.scratchpad("toggle", 3)`.

## Milestones

Stop and report to the owner after each one.

1. **Window and keys.** *Done (ADR 0006): keys work with no click; Escape toggles scratchpad 3 through `omniwmctl`.* `build.sh` makes `Horde.app` with three static rows in an `NSTableView`. The owner adds the app rule and the `toggleScratchpad.3` hotkey, opens Horde once, and tests the following:
   - Does Hyper+A show it with the list ready for arrows and Enter, **with no click**? This is the reason for ADR 0005.
   - Does it keep that focus after it has been hidden and shown again?
   - What should Escape do: call `NSApp.hide`, use `orderOut`, or ask OmniWM to toggle the scratchpad? And does OmniWM handle that cleanly?
   - Should the app stay out of the Dock and the Cmd-Tab list (`LSUIElement`), and does OmniWM still manage the window if it does?

   Record the results in ADR 0006. If keys still need a click, stop and report.
2. **Snapshot.** *Done: Horde reads Rex at launch, on ⌘R and every time it's shown, with the snapshot calls run in parallel.* Horde lists the real agents from `rex ls`, `block ls` and `program_status` at launch and on a refresh key (Cmd-R). Rows sort by state.
3. **Jump.** *Done: `rex focus` on the pane, then `session.select`. Horde hides through the scratchpad toggle and then activates Rex.* Enter or a click runs `session.select` for that row, brings Rex forward, and hides Horde.
4. **Live updates.** *Done: events from `rex events --all --json`, debounced re-snapshot while shown, reconnect tested by killing the stream.* Horde follows `rex events`, reconnects when it drops, and debounces bursts. First, record the event payloads (open question below).
5. **Start at login and release.** *Done: `./build.sh install` copies to `~/Applications`, and `docs/install.md` has the `init.luau` login block. Tagged v0.1.* Add the `init.luau` timer and `window.open` snippet to `docs/install.md`. Then the README, a screenshot, and tag v0.1.

## Open questions

- Does Antigravity (`agy`) emit OSC 7501? If not, its panes stay unlisted.
- Rex plans a "unified priority inbox". If it ships with a global hotkey, Horde may be redundant; check Rex release notes before release.
- Rex's orange "unseen" dot. Rex marks some `done` agents with a dot and not others, although their `program_status` records look the same. Milestone 4's recording showed no event when the owner looked at a dotted agent, and the record stayed `done`. So it's client-side state that Rex doesn't expose. Horde can't recreate it faithfully; ask Rex to expose it.
