# Horde design

## Goal

From any app, one key shows every coding agent running in Rex with its state, and one more action puts you in front of the agent you picked.

**Done when:** for a full working day, checking on agents happens through Hyper+A rather than by clicking through Rex sessions.

## Non-goals

- Starting, stopping or messaging agents. Horde reads and jumps; Rex does the rest.
- Notifications. Rex already sends system notifications for program status.
- Anything remote. Horde talks to the local Rex server only.

## What Rex provides (verified on Rex 1.0.1)

| Need | Rex interface | Notes |
|---|---|---|
| Sessions | `rex ls --json` | `session_id`, `label` |
| Panes and their tabs | `rex block ls -s <session> --json` | `block_id`, `window_id` |
| Agent state | `rex block call -s <session> -b <block> program_status` | `records[]`, each with `state`, `app`, `msg`, `updated_at`, optional `id` for sub-records (e.g. an agent's background task). Empty for plain shells |
| Changes | `rex events` | Block API lists `program_status_changed` and `program_status_removed`. **Not yet tested:** whether these stream server-wide, and their payload |
| Jump | `rex do session.select session_id=<s> window_id=<w>` | Switches the Rex app. Needs Remote Control. `rex focus` alone moves server focus but not the app's view |
| Bring Rex forward | `rex do client.visibility.toggle`, or `open -a Rex` | Toggle hides Rex if it's already in front; prefer `open -a Rex` |

Claude Code emits OSC 7501 itself, so no agent hooks are needed. Other agents show only if they emit it.

## Components

```
app/
  component.manifest.luau   window size, views, provider declaration
  init.luau                 views: the list; receive() for provider events
  provider                  sh: snapshot, follow rex events, handle "jump"
```

### Provider protocol (OmniShell JSON Lines)

- Out: `["state", "agents", [ {session, session_label, window, block, state, app, msg, updated_at}, ... ]]` after the first snapshot and every change. Keep each frame under 64 KiB; trim `msg` if needed.
- In: `["action", "<id>", "jump", {session, window}]` → run `session.select`, bring Rex forward → `["result", "<id>", true, null]` or `false, "<error>"`.
- In: `["action", "<id>", "refresh", {}]` → re-snapshot.

### View

- Sort: blocked, then failed, then done, then working; newest first within each.
- Row: state glyph, session label, `msg`, age.
- Keys (if milestone 1 passes): up/down to move, Enter to jump, Escape to hide. Click always works.

### Hotkey and scratchpad

An empty scratchpad slot ignores its toggle, and membership is lost when OmniWM restarts. So Hyper+A is an `init.luau` function: if no Horde window exists, `app-open horde`; otherwise `scratchpad toggle N`. An app rule (or a one-off `window assign-to-scratchpad`) puts the window in slot N. See milestone 2.

## Milestones

Stop and report to the owner after each one.

1. **Keyboard spike.** A throwaway app with three static rows: do `focusable`, `keys` and `onKey` work in an app window (arrows, Enter, Escape)? The OmniShell docs only describe them for islands. Record the answer in an ADR. If no: decide between click-only and a Dynamic Island component (plan B).
2. **Window and hotkey.** Find the Horde window's identity in `omniwmctl query windows`; confirm an app rule or `assign-to-scratchpad` holds it; write the `init.luau` open-or-toggle function into `docs/install.md`. Owner binds Hyper+A and confirms.
3. **Provider snapshot.** Provider lists agents once and on `refresh`. View renders them. No events yet.
4. **Jump.** Choosing a row switches Rex to that agent.
5. **Live updates.** Provider follows `rex events`, reconnects when it drops, and debounces bursts.
6. **Release.** Install docs, screenshot, tag v0.1.

## Open questions

- `rex events` payloads (milestone 5).
- Does Antigravity (`agy`) emit OSC 7501? If not, its panes stay unlisted.
- Rex plans a "unified priority inbox". If it ships with a global hotkey, Horde may be redundant; check Rex release notes before milestone 5.
