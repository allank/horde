# horde

A native macOS app (AppKit, built with `swiftc`) that lists coding agents running in Rex by state (blocked, done, working) and jumps Rex to the one you pick. Design, milestones and open questions: `docs/design.md`. Decisions: `docs/adr/`.

## Layout

- `Sources/`, `Info.plist` and `build.sh` build `Horde.app`. `./test.sh` runs the model tests in `Tests/` against hand-written fixtures in `Tests/fixtures/`.
- `docs/` holds the design and ADRs. `docs/install.md` holds the snippets the owner applies.
- `spike/` holds the dropped OmniShell experiments (ADR 0004, 0005). Don't build on them.

## Rules

- **Check the docs, not memory.** Rex and OmniWM are both new and change often.
  - Rex: `rex --help`, `rex block inspect --json` (methods and event schemas), and https://www.superlogical.com/rex/docs (append `.md` for Markdown).
  - OmniWM: https://omniwm.app, especially *init.luau* (https://omniwm.app/config/init-luau/), *App rules* and *Scratchpads*. Types: `~/.config/omniwm/omniwm-config.d.luau`. The docs track OmniWM's `main`; confirm against the installed version (`omniwmctl version`).
- **Build with `swiftc` only.** No Xcode project and no Swift packages. Call `rex` as `/opt/homebrew/bin/rex`, because an app launched by OmniWM or `open` doesn't get the shell's PATH. Never block the main thread on a child process.
- **The `rex events` follower must never give up.** When it ends, wait, re-snapshot and reconnect.
- **Test against the running apps.** Quit and relaunch Horde after a rebuild. Anything visual or keyboard-driven needs the owner to press keys and say what they see. Ask, then wait.
- **Don't edit the owner's OmniWM or Rex config.** `~/.config/omniwm/settings.luau` and `init.luau` are managed elsewhere (chezmoi). Write the snippets they need (hotkey, app rule, scratchpad label) into `docs/install.md` and the owner applies them.
- `rex block call` needs `-s <session>` for panes outside the caller's own session.
- Commit in small steps. Ask before pushing.
