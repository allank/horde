# Installing Horde

Needs macOS 14 or later, the Xcode Command Line Tools (`swiftc`), Rex 1.0.1 or later, and optionally OmniWM 0.9.5 or later.

## 1. Build

```sh
./build.sh
```

This makes `build/Horde.app` (bundle ID `com.allank.horde`). Open it with `open build/Horde.app`.

## 2. Keep it in a scratchpad on Hyper+A (OmniWM)

In `~/.config/omniwm/settings.luau`:

```luau
-- in appRules
{ bundleId = "com.allank.horde", scratchpad = 3 }, -- Horde, toggled with Hyper+A

-- in hotkeys (Hyper = Control+Option+Command, OmniWM's Caps Lock trigger)
{ id = "toggleScratchpad.3", binding = "Control+Option+Command+A" }, -- Horde
```

Optionally label the slot under `scratchpads.labels`: `["3"] = "horde"`.

Opening Horde at login comes in milestone 5.
