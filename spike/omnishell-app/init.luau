-- Horde view. Rows are static until the provider lands (milestone 3).
-- Keys need the window clicked once (ADR 0004).
local rows = {
    { state = "blocked", label = "alpha", msg = "waiting for approval" },
    { state = "done", label = "bravo", msg = "finished" },
    { state = "working", label = "charlie", msg = "running tests" },
}

local function st(ctx)
    ctx.state.sel = ctx.state.sel or 1
    ctx.state.log = ctx.state.log or "no key yet"
    return ctx.state
end

local function hide()
    omniwm.log("horde: hide called")
    -- A fresh window focuses the filter field; a re-shown one doesn't (ADR 0004).
    omniwm.run("close-focused-window")
end

local function onKey(next, event)
    local s = st(next)
    local k = event.key
    if k == "up" then s.sel = math.max(1, s.sel - 1)
    elseif k == "down" then s.sel = math.min(#rows, s.sel + 1)
    elseif k == "return" then s.chosen = rows[s.sel].label
    elseif k == "escape" then hide()
    end
    s.log = "last key: " .. tostring(k)
end

return {
    views = {
        window = function(ctx)
            local s = st(ctx)
            local col = {
                w = ctx.view.w, h = ctx.view.h, pad = 16, gap = 6, center = false,
                focusable = true, focusRing = false,
                keys = { "up", "down", "return", "escape" },
                onKey = onKey,
            }
            -- Focus test (milestone 2): a text field that asks for focus,
            -- with arrows declared on it so they move the selection.
            table.insert(col, ui.input{
                key = "filter", w = ctx.view.w - 32, focus = true,
                placeholder = "type to filter (not wired yet)",
                onKey = function(next, e) omniwm.log("horde: field onKey " .. tostring(e.key)); onKey(next, e) end,
                onCommit = function(next) onKey(next, { key = "return" }) end,
                keys = { "up", "down", "escape" },
                onCancel = function(next) omniwm.log("horde: onCancel"); onKey(next, { key = "escape" }) end,
                onFocus = function(next) st(next).focused = (st(next).focused or 0) + 1 end,
            })
            for i, r in ipairs(rows) do
                table.insert(col, ui.stack{
                    key = "row" .. i, w = ctx.view.w - 32, h = 32, radius = 6,
                    fill = (i == s.sel) and "accent" or nil,
                    onClick = function(next) local n = st(next); n.sel = i; n.chosen = r.label end,
                    ui.text{ text = r.state .. "  ·  " .. r.label .. "  ·  " .. r.msg, color = "foreground" },
                })
            end
            table.insert(col, ui.text{ text = s.log .. "   ·   chose: " .. (s.chosen or "-") .. "   ·   field focused: " .. tostring(s.focused or 0), size = 11, color = "foreground" })
            return ui.column(col)
        end,
    },
}
