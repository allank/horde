# Installing Horde

Needs macOS 14 or later, the Xcode Command Line Tools (`swiftc`), and Rex 1.0.1 or later with **Remote Control** on (Rex Settings, General). OmniWM 0.9.5 or later is optional; it gives Horde its hotkey and scratchpad.

## 1. Build and install

```sh
./build.sh install
```

This builds `build/Horde.app` (bundle ID `com.allank.horde`) and copies it to `~/Applications/Horde.app`. Run it again after every change. Horde has no Dock icon; quit it with ⌘Q while it's shown, or `osascript -e 'quit app id "com.allank.horde"'`.

## 2. Scratchpad and Hyper+A (OmniWM)

In `~/.config/omniwm/settings.luau`:

```luau
-- in general: Escape in Horde hides it through omniwmctl
ipcEnabled = true,

-- in scratchpads.labels
["3"] = "horde",

-- in hotkeys (Hyper = Control+Option+Command, OmniWM's Caps Lock trigger)
{ id = "toggleScratchpad.3", binding = "Control+Option+Command+A" }, -- Horde

-- in appRules
{ bundleId = "com.allank.horde", scratchpad = 3 }, -- Horde, toggled with Hyper+A
```

Horde hard-codes slot 3 for Escape. If you use another slot, change `Sources/main.swift` too.

## 3. Open it hidden at login (OmniWM)

A scratchpad only shows a window that exists. Add this to `~/.config/omniwm/init.luau`. It's the same pattern as Numi: open Horde a few seconds after OmniWM loads, unless it's already running, then park that first window in its slot.

```luau
-- Horde lives in scratchpad 3 (Hyper+A, app rule in settings.luau). Open it once,
-- a few seconds after OmniWM loads this file, unless its window is already there.
local HORDE = "com.allank.horde"
local hideNextHordeWindow = false

omniwm.timer({ afterSeconds = 3 }, function(ctx)
    for _, window in ctx.windows or {} do
        if window.bundleId == HORDE then
            return
        end
    end
    hideNextHordeWindow = true
    omniwm.openApp(HORDE)
end, { reads = { "windows" } })

-- Park the window that launch opens, so Horde starts hidden in its scratchpad.
omniwm.on("window.open", function()
    if hideNextHordeWindow then
        hideNextHordeWindow = false
        omniwm.dispatch(omniwm.cmd.scratchpad("toggle", 3))
    end
end, { filter = { bundleId = HORDE } })
```

## Using it

- **Hyper+A** shows or hides Horde. The list takes keys straight away.
- **↑/↓** move, **Return** or a click jumps Rex to that agent, **Escape** hides Horde.
- The list is live while Horde is shown. **⌘R** re-reads Rex by hand.
