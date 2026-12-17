# Installing Horde

Horde needs OmniWM 0.9.0 or later and Rex.

## 1. Link the app

```sh
mkdir -p ~/.config/omniwm/apps
ln -s "$PWD/app" ~/.config/omniwm/apps/horde
```

OmniWM lists it as **Open Horde** in the command palette.

## 2. Float the window

Add this to `appRules` in `~/.config/omniwm/settings.luau`. OmniShell app windows report their app ID as the bundle ID.

```luau
{ bundleId = "horde", layout = "float" },
```

## 3. Bind Hyper+A

Add this to `~/.config/omniwm/init.luau`, which sits next to `settings.luau`. The chord is `Control+Option+Command+A` because Hyperkey.app maps Caps Lock to Control+Option+Command. Change it if your Hyper differs.

Horde only gets keyboard focus in a **new** window (ADR 0004). So Hyper+A never re-shows an old window: it closes Horde if Horde is focused, and otherwise replaces any existing Horde window with a new one.

```luau
-- Horde: Hyper+A opens a fresh window, or closes it if it's focused.
omniwm.keymap.set("Control+Option+Command+A", function(ctx: ConfigContext)
    local focused = false
    for _, window in ctx.windows or {} do
        if window.bundleId == "horde" then
            if window.id == ctx.windowId then focused = true end
            omniwm.dispatch("window", "close", window.id)
        end
    end
    if not focused then
        omniwm.cmd.appNewWindow("horde")
    end
end, { label = "Horde", reads = { "windows" } })
```
