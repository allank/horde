# Horde UI Layout Alternatives

Four standalone native AppKit prototypes exploring clearly different layouts for Horde. Each compiles with a single `swiftc` command, uses the same six static sample agents across four sessions (`api`, `docs`, `tests`, `infra` — two blocked, two done, two working), applies Horde's crimson (`#8E1B1B`) and gold (`#D4A23A`) brand palette, and works keyboard-first with no initial click.

Every prototype stubs the Rex jump action as a gold status confirmation (`↗ Would jump to …`) so you can test navigation and selection freely. Press **Escape** or **⌘Q** to close any prototype.

| Layout | Shape | Primary motion | Best at |
|---|---|---|---|
| [`dense-list`](dense-list/) | Single-line tabular list + filter pills | Vertical (`↑↓` / `jk`, `1–6`, `Tab`) | High agent counts (10+) and fast linear scanning |
| [`state-cards`](state-cards/) | 3-column Kanban board grouped by state | 2D spatial (`←→↑↓` / `hjkl`, `1–6`) | Instant visual proportion of blocked vs done vs working |
| [`hud-strip`](hud-strip/) | Borderless floating horizontal strip | Horizontal (`←→` / `hl`, `1–6`) | Lowest screen intrusion; Cmd-Tab muscle memory |
| [`split-detail`](split-detail/) | Grouped left index + right inspector | Vertical (`↑↓` / `jk`, `1–6`) | Reading long blocked prompts without truncation |

*(All four accept an optional `--pos <center|top-left|top-right|bottom-left|bottom-right|top-center>` flag if you want to tile them side by side.)*

---

## 1. Dense List (`dense-list/`)

### What it is
A compact, Raycast/fzf-style command palette with one 34 pt row per agent. Aligned columns show the quick-jump keycap (`1–6`), state glyph, monospaced session label, pane title, truncated message, and right-aligned age. Blocked rows carry a crimson (`#8E1B1B`) left stripe and subtle wash; the active selection uses a gold (`#D4A23A`) bar and highlight. Header pills let you filter by state (`All`, `Blocked`, `Done`, `Working`) with `Tab` or a click, and the footer shows the full untruncated message for the selected row.

### Build and run
```sh
swiftc -O -framework AppKit -o /tmp/horde-dense-list spike/layouts/dense-list/main.swift && /tmp/horde-dense-list
```

### Trade-offs for a keyboard-first, glance-at-it tool
- **Strengths:** Highest information density — 12–15 agents fit without scrolling. Single-axis (`↑↓`) navigation and `1–6` instant jump require zero spatial thought. Tabular column alignment lets your eyes scan down just the session names or just the states in milliseconds. Closest to the shipping `NSTableView` architecture, so migration cost is lowest.
- **Weaknesses:** Long blocked messages truncate inline until you arrow onto the row and read the footer. When only 2–4 agents are running, the dense table feels utilitarian rather than immediately distinguishing "how many things need me right now" at peripheral glance.

---

## 2. State Cards (`state-cards/`)

### What it is
A wide, three-column spatial dashboard grouping agents into **BLOCKED** (crimson `#8E1B1B` header accent), **DONE** (emerald), and **WORKING** (blue) columns. Each agent is a tactile card displaying its keycap, session, age, pane title, and up to two lines of wrapping message text. Selection moves in 2D (`←→↑↓` / `hjkl`, or `Tab` sequentially across cards), highlighting the focused card with a gold (`#D4A23A`) border and chevron.

### Build and run
```sh
swiftc -O -framework AppKit -o /tmp/horde-state-cards spike/layouts/state-cards/main.swift && /tmp/horde-state-cards
```

### Trade-offs for a keyboard-first, glance-at-it tool
- **Strengths:** Fastest triage at a glance — column fullness immediately communicates workload balance ("left column has crimson cards → act now; left column is empty → keep coding"). Two-line cards keep permission prompts readable without moving the cursor.
- **Weaknesses:** Takes a wide window (~860 px) in the OmniWM scratchpad. 2D arrow navigation adds a tiny mental step compared to a 1D list (though `1–6` shortcuts and `Tab` mitigate it). Scales less gracefully if one column grows to 8+ agents while the others sit empty.

---

## 3. Compact HUD Strip (`hud-strip/`)

### What it is
A sleek, borderless floating horizontal bar (`920 × 136`) anchored near top-center by default, modelled on `Cmd-Tab` or a macOS HUD overlay. A crimson-and-gold Horde crest tile on the left reports the blocked count; beside it sit compact horizontal agent chips sorted blocked-first, each showing its shortcut number, state icon, age, session, and pane title. Directly below the chips, a slim ticker bar prints the selected agent's full latest message.

### Build and run
```sh
swiftc -O -framework AppKit -o /tmp/horde-hud-strip spike/layouts/hud-strip/main.swift && /tmp/horde-hud-strip
```

### Trade-offs for a keyboard-first, glance-at-it tool
- **Strengths:** Barely interrupts what you are looking at — leaves almost your entire editor or browser visible underneath. Feels instantaneous for 2–6 agents: tap Hyper+A, glance at the top strip, press `1` or `→` + `Return`, and you're back in Rex.
- **Weaknesses:** Horizontal real estate runs out fast past ~7 agents (chips would have to shrink or scroll horizontally). You only see one agent's full message at a time (in the ticker for whichever chip is highlighted), so comparing two blocked messages requires stepping between them. Also needs testing with OmniWM scratchpad rules to confirm a borderless `.floating` window keeps focus and position cleanly on toggle.

---

## 4. Two-Pane Split Detail (`split-detail/`)

### What it is
A master-detail window combining a calm, grouped left sidebar (`BLOCKED`, `DONE`, `WORKING` headers with uncluttered two-line identity rows: keycap, glyph, session, age, pane title) and a rich right-hand inspector. Highlighting an agent immediately fills the right pane with a full-width state banner (solid crimson `#8E1B1B` when blocked), large pane title, an untruncated multi-line status message card, Rex metadata (`Session`, `Pane`, `Agent`, `Directory`), and a gold (`#D4A23A`) primary jump action.

### Build and run
```sh
swiftc -O -framework AppKit -o /tmp/horde-split-detail spike/layouts/split-detail/main.swift && /tmp/horde-split-detail
```

### Trade-offs for a keyboard-first, glance-at-it tool
- **Strengths:** The only layout where long, multi-sentence blocked prompts (like Terraform diffs or schema migration warnings) are comfortable to read in full before deciding whether to jump. Separating identity (left) from detail (right) keeps the scannable list remarkably calm and uncluttered, while retaining simple 1D vertical keyboard navigation (`↑↓` / `jk`, skipping group headers automatically).
- **Weaknesses:** Largest overall footprint (~780 × 420) and slightly heavier feel for a quick-switcher whose job is to disappear in under a second. Like the HUD strip, you read one full message at a time rather than seeing all blocked prompts simultaneously as in State Cards.
