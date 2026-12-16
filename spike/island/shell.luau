-- Milestone 1 island spike profile. Throwaway; see docs/adr/0004.
-- Extends `default`; only the island root changes.
return {
    island = {
        root = "horde-island",
        displays = "all",
        width = 620,
        height = 220,
        fullscreen = "hide",
    },
    -- Drawer shown inside the island, so it gets a "Toggle horde" shortcut.
    drawer = {
        horde = { edge = "top", present = "island", close = "leave" },
    },
}
