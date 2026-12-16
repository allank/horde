# horde

An OmniWM app that lists coding agents running in Rex by state (blocked, done, working) and jumps Rex to the one you pick. Design, milestones and open questions: `docs/design.md`. Decisions: `docs/adr/`.

## Layout

- `app/` is the OmniWM app folder: `component.manifest.luau`, `init.luau` (views) and `provider` (executable shell script). It is installed by symlinking it to `~/.config/omniwm/apps/horde`.
- `docs/` holds the design and ADRs.

## Rules

- **Check the docs, not memory.** Rex and OmniWM are both new and change often.
  - Rex: `rex --help`, `rex block inspect --json` (methods and event schemas), and https://www.superlogical.com/rex/docs (append `.md` for Markdown).
  - OmniWM: https://omniwm.app, especially the OmniShell pages *Build an app*, *Providers* and *Input and motion*. Types: `~/.config/omniwm/shell/omniwm.d.luau`. The docs track OmniWM's `main`; confirm against the installed version (`omniwmctl version`).
- **Provider is POSIX `sh` plus `jq` and `rex`, with absolute paths** (`/opt/homebrew/bin/jq`, `/opt/homebrew/bin/rex`). OmniWM passes arguments without a shell and does not document PATH.
- **The provider must never exit on its own.** OmniWM doesn't restart a crashed provider. When `rex events` ends, wait and reconnect.
- **Every edit to `app/provider` triggers OmniWM's trust prompt again** (approval is tied to the file's hash). Tell the owner when to expect it; never try to bypass it.
- **Test against the running apps.** OmniWM reloads apps when files change; windows already open keep the old version. Anything visual or keyboard-driven needs the owner to press keys and say what they see. Ask, then wait.
- **Don't edit the owner's OmniWM or Rex config.** `~/.config/omniwm/settings.luau` and `init.luau` are managed elsewhere (chezmoi). Write the snippets they need (hotkey, app rule, scratchpad label) into `docs/install.md` and the owner applies them.
- `rex block call` needs `-s <session>` for panes outside the caller's own session.
- Commit in small steps. Ask before pushing.
