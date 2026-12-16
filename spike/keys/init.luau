-- Milestone 1 keyboard spike: do focusable/keys/onKey work in an app window?
local rows = { "alpha (blocked)", "bravo (done)", "charlie (working)" }

local function st(ctx)
    ctx.state.sel = ctx.state.sel or 1
    ctx.state.log = ctx.state.log or "no key yet"
    return ctx.state
end

return {
    views = {
        window = function(ctx)
            local s = st(ctx)
            local col = {
                w = ctx.view.w, h = ctx.view.h, pad = 20, gap = 8, center = false,
                focusable = true,
                keys = { "up", "down", "return", "escape" },
                onKey = function(next, event)
                    local n = st(next)
                    local k = event.key
                    if k == "up" then n.sel = math.max(1, n.sel - 1)
                    elseif k == "down" then n.sel = math.min(#rows, n.sel + 1)
                    elseif k == "return" then n.chosen = rows[n.sel]
                    elseif k == "escape" then n.escaped = (n.escaped or 0) + 1
                    end
                    n.log = "last key: " .. tostring(k)
                end,
            }
            for i, label in ipairs(rows) do
                table.insert(col, ui.stack{
                    key = "row" .. i, w = ctx.view.w - 40, h = 32, radius = 6,
                    fill = (i == s.sel) and "accent" or nil,
                    onClick = function(next) st(next).sel = i end,
                    ui.text{ text = label, color = "foreground" },
                })
            end
            table.insert(col, ui.text{ text = s.log, color = "foreground" })
            table.insert(col, ui.text{ text = "Enter chose: " .. (s.chosen or "-"), color = "foreground" })
            table.insert(col, ui.text{ text = "Escape count: " .. tostring(s.escaped or 0), color = "foreground" })
            return ui.column(col)
        end,
    },
}
