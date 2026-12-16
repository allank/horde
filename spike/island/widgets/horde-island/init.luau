-- Island spike: does a hotkey-opened island get keyboard focus?
local rows = { "alpha (blocked)", "bravo (done)", "charlie (working)" }
local MOTION = { response = 0.35, bounce = 0.1 }
local FG = "#f6f6f7"

local function st(ctx)
    local s = ctx.state
    s.sel = s.sel or 1
    s.log = s.log or "no key yet"
    s.opens = s.opens or 0
    return s
end

function trigger(ctx, event)
    local s = st(ctx)
    if event.name == "toggle" then
        s.expanded = not s.expanded
        if s.expanded then s.opens += 1 end
        s.via = "hotkey"
    end
end

local function onKey(next, event)
    local s = st(next)
    local k = event.key
    if k == "up" then s.sel = math.max(1, s.sel - 1)
    elseif k == "down" then s.sel = math.min(#rows, s.sel + 1)
    elseif k == "return" then s.chosen = rows[s.sel]
    elseif k == "escape" then
        s.expanded = false
        local island = next.data.island
        if island and island.drawer == "horde" then omniwm.run("shell toggle horde") end
    end
    s.log = "last key: " .. tostring(k)
end

function render(ctx)
    local island = ctx.data.island
    if not island then return ui.box{ w = 0, h = 0 } end
    local s = st(ctx)
    local W, H = island.size.w, island.size.h

    if island.drawer == "horde" then s.via = "drawer hotkey" end
    if not (s.expanded or island.drawer == "horde") then
        return ui.stack{ w = W, h = H, align = "top",
            ui.stack{ key = "capsule", w = 200, h = math.max(island.menuBar, 28), radius = 14,
                fill = "#08090b", animate = MOTION,
                onClick = function(next) local n = st(next); n.expanded = true; n.via = "click" end,
                ui.text{ text = "Horde · 3 agents", size = 12, color = FG },
            },
        }
    end

    local col = { key = "capsule", w = W, h = H, pad = 16, gap = 6, radius = 24,
        fill = "#08090b", animate = MOTION, align = "top",
        focusable = true, focusRing = false,
        keys = { "up", "down", "return", "escape" },
        onKey = onKey,
        onOutsidePress = function(next)
            st(next).expanded = false
            local i = next.data.island
            if i and i.drawer == "horde" then omniwm.run("shell toggle horde") end
        end,
    }
    table.insert(col, ui.text{ text = "Horde island spike (opened by " .. tostring(s.via) .. ")", size = 12, color = "#a7a9b2" })
    for i, label in ipairs(rows) do
        table.insert(col, ui.stack{ key = "row" .. i, w = W - 32, h = 30, radius = 8,
            fill = (i == s.sel) and "#ffffff26" or nil,
            onClick = function(next) st(next).sel = i end,
            ui.text{ text = label, color = FG },
        })
    end
    table.insert(col, ui.text{ text = s.log .. "   ·   Enter chose: " .. (s.chosen or "-"), size = 12, color = FG })
    return ui.stack{ w = W, h = H, align = "top", ui.column(col) }
end
