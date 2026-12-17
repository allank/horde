# 2. Build Horde as an OmniWM app shown from a scratchpad

Date: 2026-12-16
Status: Superseded by ADR 0005 (OmniShell host). The scratchpad and Hyper+A parts still hold.

## Context

The view must open from any app on a hotkey and let the user pick an agent. Options considered:

| Option | Hotkey from anywhere | Selection | Cost |
|---|---|---|---|
| SwiftBar plugin | No reliable global hotkey | Menu click | Low |
| Alfred workflow | Yes | Yes | Low, but Alfred isn't available on the owner's work machine |
| Standalone Swift app | Yes | Yes | Highest: own app, own hotkey, own packaging |
| Rex's own Activity view | Only inside Rex | Sidebar filter; the popup didn't open from the CLI | None, but doesn't meet the need |
| OmniWM app (OmniShell) in a scratchpad | Yes, via OmniWM | Clicks; keys to be confirmed | Low to medium |

The owner already runs OmniWM as window manager and command palette on both machines.

## Decision

An OmniWM app (Luau views plus a shell-script provider), held in a scratchpad slot and toggled by Hyper+A.

## Consequences

- No packaging, signing or login item; OmniWM hosts it.
- Tied to OmniWM; users without it can't use Horde.
- The provider needs OmniWM's trust approval, again after every edit.
- Keyboard selection in app windows is undocumented (design milestone 1). Plan B is a Dynamic Island component, where keyboard focus is documented.
