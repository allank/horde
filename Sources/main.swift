// Horde: lists Rex agents by state in a dense keyboard-first list.
// Shown from OmniWM scratchpad 3 on Hyper+A (ADR 0006, ADR 0007).
import AppKit

// MARK: - Brand & Theme

extension NSColor {
    static func hex(_ v: UInt32, alpha: CGFloat = 1) -> NSColor {
        NSColor(
            srgbRed: CGFloat((v >> 16) & 0xFF) / 255,
            green: CGFloat((v >> 8) & 0xFF) / 255,
            blue: CGFloat(v & 0xFF) / 255,
            alpha: alpha
        )
    }
}

enum Brand {
    static let crimson       = NSColor.hex(0x8E1B1B)
    static let crimsonBright = NSColor.hex(0xE04F4F)
    static let crimsonWash   = NSColor.hex(0x8E1B1B, alpha: 0.22)
    static let gold          = NSColor.hex(0xD4A23A)
    static let goldWash      = NSColor.hex(0xD4A23A, alpha: 0.16)
    static let bg            = NSColor.hex(0x151313)
    static let surface       = NSColor.hex(0x1D1A19)
    static let filterBg      = NSColor.hex(0x1A1716)
    static let border        = NSColor.hex(0x312B28)
    static let textPrimary   = NSColor.hex(0xF3EFEA)
    static let textSecondary = NSColor.hex(0xA69F98)
    static let textMuted     = NSColor.hex(0x6E6760)
    static let doneGreen     = NSColor.hex(0x4CC36B)
    static let workingBlue   = NSColor.hex(0x5CA4FF)
}

extension AgentState {
    var symbol: (name: String, color: NSColor) {
        switch self {
        case .blocked: ("exclamationmark.circle.fill", Brand.crimsonBright)
        case .error:   ("xmark.octagon.fill",          Brand.crimsonBright)
        case .done:    ("checkmark.circle.fill",       Brand.doneGreen)
        case .working: ("circle.dotted.circle",        Brand.workingBlue)
        case .idle:    ("moon.zzz",                    Brand.textMuted)
        }
    }

    var isUrgent: Bool { self == .blocked || self == .error }
}

// MARK: - Table & Row Views

/// Table that turns Return, Escape, Tab, /, j/k, and 1–9 into actions; arrows are native.
final class ListView: NSTableView {
    var onChoose: (Int) -> Void = { _ in }
    var onEscape: () -> Void = {}
    var onCycleFilter: () -> Void = {}
    var onOpenFilter: () -> Void = {}
    var onSlot: (Int) -> Void = { _ in }

    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 36, 76: onChoose(selectedRow); return       // Return, keypad Enter
        case 53:     onEscape(); return                  // Escape
        case 48:     onCycleFilter(); return             // Tab
        default: break
        }
        let mods = event.modifierFlags.intersection([.command, .control, .option])
        if mods.isEmpty, let chars = event.charactersIgnoringModifiers {
            switch chars {
            case "/":
                onOpenFilter(); return
            case "j":
                moveSelection(by: 1); return
            case "k":
                moveSelection(by: -1); return
            case "1"..."9":
                if let n = Int(chars) { onSlot(n - 1); return }
            default: break
            }
        }
        super.keyDown(with: event)
    }

    func moveSelection(by delta: Int) {
        guard numberOfRows > 0 else { return }
        let base = selectedRow >= 0 ? selectedRow : 0
        let next = min(max(base + delta, 0), numberOfRows - 1)
        selectRowIndexes([next], byExtendingSelection: false)
        scrollRowToVisible(next)
    }
}

final class DenseRowView: NSTableRowView {
    var isUrgent = false
    override var isEmphasized: Bool { get { false } set {} }

    override func drawBackground(in dirtyRect: NSRect) {
        if isUrgent && !isSelected {
            Brand.crimsonWash.setFill()
            bounds.fill()
            Brand.crimson.setFill()
            NSRect(x: 0, y: 0, width: 3, height: bounds.height).fill()
        } else {
            Brand.bg.setFill()
            bounds.fill()
        }
        Brand.border.withAlphaComponent(0.55).setFill()
        NSRect(x: 12, y: bounds.height - 1, width: bounds.width - 24, height: 1).fill()
    }

    override func drawSelection(in dirtyRect: NSRect) {
        Brand.goldWash.setFill()
        bounds.fill()
        Brand.gold.setFill()
        NSRect(x: 0, y: 0, width: 3.5, height: bounds.height).fill()
    }
}

/// Single-line dense row: keycap (1–9), state glyph, session label, pane title, message, age.
/// A sub-agent row drops the keycap and session, and indents its glyph under the session column.
final class DenseCellView: NSTableCellView {
    static let glyphInset: CGFloat = 8
    static let subGlyphInset: CGFloat = 8 + 30 + 14
    let keycap = NSTextField(labelWithString: "")
    let glyph = NSImageView()
    let session = NSTextField(labelWithString: "")
    let title = NSTextField(labelWithString: "")
    let message = NSTextField(labelWithString: "")
    let when = NSTextField(labelWithString: "")
    var glyphLeading: NSLayoutConstraint!

    init() {
        super.init(frame: .zero)

        keycap.font = .monospacedSystemFont(ofSize: 10, weight: .semibold)
        keycap.alignment = .center
        keycap.wantsLayer = true
        keycap.layer?.cornerRadius = 3
        keycap.layer?.borderWidth = 1

        session.font = .monospacedSystemFont(ofSize: 12, weight: .bold)
        session.textColor = Brand.textPrimary
        session.lineBreakMode = .byTruncatingTail

        title.font = .systemFont(ofSize: 12.5, weight: .medium)
        title.textColor = Brand.textPrimary
        title.lineBreakMode = .byTruncatingTail

        message.font = .systemFont(ofSize: 12, weight: .regular)
        message.textColor = Brand.textSecondary
        message.lineBreakMode = .byTruncatingTail
        message.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        when.font = .monospacedDigitSystemFont(ofSize: 11, weight: .medium)
        when.textColor = Brand.textMuted
        when.alignment = .right

        let views: [NSView] = [keycap, glyph, session, title, message, when]
        views.forEach { $0.translatesAutoresizingMaskIntoConstraints = false; addSubview($0) }
        glyphLeading = glyph.leadingAnchor.constraint(equalTo: keycap.trailingAnchor, constant: Self.glyphInset)

        NSLayoutConstraint.activate([
            keycap.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            keycap.centerYAnchor.constraint(equalTo: centerYAnchor),
            keycap.widthAnchor.constraint(equalToConstant: 18),
            keycap.heightAnchor.constraint(equalToConstant: 16),

            glyphLeading,
            glyph.centerYAnchor.constraint(equalTo: centerYAnchor),
            glyph.widthAnchor.constraint(equalToConstant: 14),
            glyph.heightAnchor.constraint(equalToConstant: 14),

            session.leadingAnchor.constraint(equalTo: keycap.trailingAnchor, constant: 30),
            session.centerYAnchor.constraint(equalTo: centerYAnchor),
            session.widthAnchor.constraint(equalToConstant: 104),

            title.leadingAnchor.constraint(equalTo: session.trailingAnchor, constant: 8),
            title.centerYAnchor.constraint(equalTo: centerYAnchor),
            title.widthAnchor.constraint(equalToConstant: 175),

            message.leadingAnchor.constraint(equalTo: title.trailingAnchor, constant: 10),
            message.centerYAnchor.constraint(equalTo: centerYAnchor),
            message.trailingAnchor.constraint(equalTo: when.leadingAnchor, constant: -10),

            when.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14),
            when.centerYAnchor.constraint(equalTo: centerYAnchor),
            when.widthAnchor.constraint(equalToConstant: 34),
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    /// `slot` is the quick-jump number (0-based) when the row has one.
    func show(_ row: Row, slot: Int?, selected: Bool) {
        let state = row.state
        if let slot {
            keycap.isHidden = false
            keycap.stringValue = "\(slot + 1)"
            keycap.textColor = selected ? Brand.bg : (state.isUrgent ? Brand.gold : Brand.textMuted)
            keycap.layer?.backgroundColor = selected ? Brand.gold.cgColor : Brand.surface.cgColor
            keycap.layer?.borderColor = (selected ? Brand.gold : Brand.border).cgColor
        } else {
            keycap.isHidden = true
        }

        let (name, color) = state.symbol
        let cfg = NSImage.SymbolConfiguration(pointSize: row.isSub ? 11 : 12, weight: .semibold)
        glyph.image = NSImage(systemSymbolName: name, accessibilityDescription: state.rawValue)?
            .withSymbolConfiguration(cfg)
        glyph.contentTintColor = color
        glyph.toolTip = state.rawValue
        glyphLeading.constant = row.isSub ? Self.subGlyphInset : Self.glyphInset

        // A parent shown only because a sub-agent matched the filters is dimmed.
        var dim: CGFloat = 1
        switch row {
        case .agent(let a, let context):
            if context { dim = 0.55 }
            session.stringValue = a.sessionLabel
            session.textColor = (selected ? Brand.gold : Brand.textPrimary).withAlphaComponent(dim)
            title.font = .systemFont(ofSize: 12.5, weight: .medium)
        case .sub:
            session.stringValue = "  └"
            session.textColor = Brand.textMuted
            title.font = .systemFont(ofSize: 12, weight: .regular)
        }
        title.stringValue = row.displayTitle
        title.textColor = (row.isSub ? Brand.textSecondary : Brand.textPrimary).withAlphaComponent(dim)
        message.stringValue = row.displayMessage
        message.textColor = (state.isUrgent ? Brand.textPrimary.withAlphaComponent(0.92) :
            (row.isSub ? Brand.textMuted : Brand.textSecondary)).withAlphaComponent(dim)
        when.stringValue = age(row.updatedAt)
    }
}

// MARK: - App Delegate

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSTableViewDataSource, NSTableViewDelegate, NSTextFieldDelegate {
    enum StateFilter: Int, CaseIterable {
        case all, blocked, done, working

        var title: String {
            switch self {
            case .all:     "All"
            case .blocked: "Blocked"
            case .done:    "Done"
            case .working: "Working"
            }
        }

        func matches(_ s: AgentState) -> Bool {
            switch self {
            case .all:     true
            case .blocked: s == .blocked
            case .done:    s == .done
            case .working: s == .working
            }
        }
    }

    var window: NSWindow!
    let table = ListView()
    let emptyLabel = NSTextField(labelWithString: "loading…")
    let footerMsg = NSTextField(labelWithString: "loading…")
    let footerRight = NSTextField(labelWithString: "")

    let filterBar = NSView()
    let filterField = NSTextField()
    let filterCount = NSTextField(labelWithString: "")
    var filterBarHeight: NSLayoutConstraint!
    var isFilterOpen = false
    var filterText = ""

    var filterButtons: [StateFilter: NSButton] = [:]
    var activeFilter: StateFilter = .all

    var allAgents: [Agent] = []
    /// Agent rows with their sub-agent rows beneath, after the state and text filters.
    var visibleRows: [Row] = []
    /// Indices into visibleRows that take the quick-jump numbers 1–9.
    var slots: [Int] = []
    var hasLoadedOnce = false
    var statusOverride: (text: String, color: NSColor)?
    var loading = false
    var again = false          // a change arrived during a refresh
    var pending: DispatchWorkItem?
    var events: EventFollower?
    var ticker: Timer?

    func applicationDidFinishLaunching(_ note: Notification) {
        buildMenu()

        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 780, height: 360),
            styleMask: [.titled, .closable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.appearance = NSAppearance(named: .darkAqua)
        window.title = "Horde"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.backgroundColor = Brand.bg
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        window.minSize = NSSize(width: 560, height: 220)
        window.center()

        let root = NSView()
        root.wantsLayer = true
        root.layer?.backgroundColor = Brand.bg.cgColor
        window.contentView = root

        // Header bar
        let header = NSView()
        header.wantsLayer = true
        header.layer?.backgroundColor = Brand.surface.cgColor
        header.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(header)

        let iconView = NSImageView()
        iconView.image = loadAppIcon()
        iconView.imageScaling = .scaleProportionallyUpOrDown
        iconView.translatesAutoresizingMaskIntoConstraints = false

        let wordmark = NSTextField(labelWithString: "HORDE")
        wordmark.font = .systemFont(ofSize: 13.5, weight: .heavy)
        wordmark.textColor = Brand.gold
        wordmark.translatesAutoresizingMaskIntoConstraints = false

        let filterStack = NSStackView()
        filterStack.orientation = .horizontal
        filterStack.spacing = 6
        filterStack.translatesAutoresizingMaskIntoConstraints = false
        for f in StateFilter.allCases {
            let btn = NSButton(title: "\(f.title) 0", target: self, action: #selector(stateFilterClicked(_:)))
            btn.tag = f.rawValue
            btn.isBordered = false
            btn.wantsLayer = true
            btn.layer?.cornerRadius = 5
            btn.translatesAutoresizingMaskIntoConstraints = false
            btn.heightAnchor.constraint(equalToConstant: 22).isActive = true
            btn.widthAnchor.constraint(greaterThanOrEqualToConstant: 64).isActive = true
            filterButtons[f] = btn
            filterStack.addArrangedSubview(btn)
        }

        let headerSep = NSView()
        headerSep.wantsLayer = true
        headerSep.layer?.backgroundColor = Brand.border.cgColor
        headerSep.translatesAutoresizingMaskIntoConstraints = false

        [iconView, wordmark, filterStack, headerSep].forEach { header.addSubview($0) }

        // Collapsible `/` filter bar
        filterBar.wantsLayer = true
        filterBar.layer?.backgroundColor = Brand.filterBg.cgColor
        filterBar.layer?.masksToBounds = true
        filterBar.isHidden = true
        filterBar.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(filterBar)

        let slashBadge = NSTextField(labelWithString: "/")
        slashBadge.font = .monospacedSystemFont(ofSize: 12, weight: .bold)
        slashBadge.textColor = Brand.gold
        slashBadge.alignment = .center
        slashBadge.wantsLayer = true
        slashBadge.layer?.backgroundColor = Brand.goldWash.cgColor
        slashBadge.layer?.cornerRadius = 4
        slashBadge.layer?.borderWidth = 1
        slashBadge.layer?.borderColor = Brand.gold.withAlphaComponent(0.55).cgColor
        slashBadge.translatesAutoresizingMaskIntoConstraints = false

        filterField.isBordered = false
        filterField.drawsBackground = false
        filterField.focusRingType = .none
        filterField.font = .systemFont(ofSize: 12.5, weight: .regular)
        filterField.textColor = Brand.textPrimary
        filterField.placeholderAttributedString = NSAttributedString(
            string: "Filter by session, pane title, or message…",
            attributes: [.foregroundColor: Brand.textMuted, .font: NSFont.systemFont(ofSize: 12.5)]
        )
        filterField.delegate = self
        filterField.translatesAutoresizingMaskIntoConstraints = false

        filterCount.font = .monospacedDigitSystemFont(ofSize: 11, weight: .medium)
        filterCount.textColor = Brand.textMuted
        filterCount.alignment = .right
        filterCount.setContentCompressionResistancePriority(.required, for: .horizontal)
        filterCount.translatesAutoresizingMaskIntoConstraints = false

        let filterSep = NSView()
        filterSep.wantsLayer = true
        filterSep.layer?.backgroundColor = Brand.border.cgColor
        filterSep.translatesAutoresizingMaskIntoConstraints = false

        [slashBadge, filterField, filterCount, filterSep].forEach { filterBar.addSubview($0) }

        // Table
        let column = NSTableColumn(identifier: .init("agent"))
        column.resizingMask = .autoresizingMask
        table.addTableColumn(column)
        table.headerView = nil
        table.rowHeight = 34
        table.intercellSpacing = .zero
        table.backgroundColor = Brand.bg
        table.style = .plain
        table.focusRingType = .none
        table.dataSource = self
        table.delegate = self
        table.target = self
        table.action = #selector(clicked)
        table.onChoose = { [weak self] row in self?.choose(row, via: "Return") }
        table.onEscape = { [weak self] in self?.handleEscape() }
        table.onCycleFilter = { [weak self] in self?.cycleStateFilter() }
        table.onOpenFilter = { [weak self] in self?.openFilter() }
        table.onSlot = { [weak self] n in self?.jump(slot: n) }

        let scroll = NSScrollView()
        scroll.documentView = table
        scroll.hasVerticalScroller = true
        scroll.drawsBackground = true
        scroll.backgroundColor = Brand.bg
        scroll.borderType = .noBorder
        scroll.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(scroll)

        emptyLabel.font = .systemFont(ofSize: 12.5, weight: .medium)
        emptyLabel.textColor = Brand.textMuted
        emptyLabel.alignment = .center
        emptyLabel.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(emptyLabel)

        // Footer bar
        let footer = NSView()
        footer.wantsLayer = true
        footer.layer?.backgroundColor = Brand.surface.cgColor
        footer.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(footer)

        let footerSep = NSView()
        footerSep.wantsLayer = true
        footerSep.layer?.backgroundColor = Brand.border.cgColor
        footerSep.translatesAutoresizingMaskIntoConstraints = false

        footerMsg.font = .systemFont(ofSize: 11.5, weight: .medium)
        footerMsg.textColor = Brand.textSecondary
        footerMsg.lineBreakMode = .byTruncatingTail
        footerMsg.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        footerMsg.translatesAutoresizingMaskIntoConstraints = false

        footerRight.font = .monospacedSystemFont(ofSize: 10.5, weight: .regular)
        footerRight.textColor = Brand.textMuted
        footerRight.setContentCompressionResistancePriority(.required, for: .horizontal)
        footerRight.translatesAutoresizingMaskIntoConstraints = false

        [footerSep, footerMsg, footerRight].forEach { footer.addSubview($0) }

        filterBarHeight = filterBar.heightAnchor.constraint(equalToConstant: 0)

        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: root.topAnchor),
            header.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            header.heightAnchor.constraint(equalToConstant: 46),

            iconView.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 74),
            iconView.centerYAnchor.constraint(equalTo: header.centerYAnchor, constant: 0.5),
            iconView.widthAnchor.constraint(equalToConstant: 26),
            iconView.heightAnchor.constraint(equalToConstant: 26),

            wordmark.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 7),
            wordmark.centerYAnchor.constraint(equalTo: header.centerYAnchor, constant: 0.5),

            filterStack.trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -14),
            filterStack.centerYAnchor.constraint(equalTo: header.centerYAnchor, constant: 0.5),

            headerSep.leadingAnchor.constraint(equalTo: header.leadingAnchor),
            headerSep.trailingAnchor.constraint(equalTo: header.trailingAnchor),
            headerSep.bottomAnchor.constraint(equalTo: header.bottomAnchor),
            headerSep.heightAnchor.constraint(equalToConstant: 1),

            filterBar.topAnchor.constraint(equalTo: header.bottomAnchor),
            filterBar.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            filterBar.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            filterBarHeight,

            slashBadge.leadingAnchor.constraint(equalTo: filterBar.leadingAnchor, constant: 12),
            slashBadge.centerYAnchor.constraint(equalTo: filterBar.centerYAnchor),
            slashBadge.widthAnchor.constraint(equalToConstant: 20),
            slashBadge.heightAnchor.constraint(equalToConstant: 19),

            filterField.leadingAnchor.constraint(equalTo: slashBadge.trailingAnchor, constant: 9),
            filterField.centerYAnchor.constraint(equalTo: filterBar.centerYAnchor),
            filterField.trailingAnchor.constraint(equalTo: filterCount.leadingAnchor, constant: -10),

            filterCount.trailingAnchor.constraint(equalTo: filterBar.trailingAnchor, constant: -14),
            filterCount.centerYAnchor.constraint(equalTo: filterBar.centerYAnchor),

            filterSep.leadingAnchor.constraint(equalTo: filterBar.leadingAnchor),
            filterSep.trailingAnchor.constraint(equalTo: filterBar.trailingAnchor),
            filterSep.bottomAnchor.constraint(equalTo: filterBar.bottomAnchor),
            filterSep.heightAnchor.constraint(equalToConstant: 1),

            scroll.topAnchor.constraint(equalTo: filterBar.bottomAnchor),
            scroll.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: footer.topAnchor),

            emptyLabel.centerXAnchor.constraint(equalTo: scroll.centerXAnchor),
            emptyLabel.centerYAnchor.constraint(equalTo: scroll.centerYAnchor),

            footer.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            footer.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            footer.bottomAnchor.constraint(equalTo: root.bottomAnchor),
            footer.heightAnchor.constraint(equalToConstant: 34),

            footerSep.topAnchor.constraint(equalTo: footer.topAnchor),
            footerSep.leadingAnchor.constraint(equalTo: footer.leadingAnchor),
            footerSep.trailingAnchor.constraint(equalTo: footer.trailingAnchor),
            footerSep.heightAnchor.constraint(equalToConstant: 1),

            footerMsg.leadingAnchor.constraint(equalTo: footer.leadingAnchor, constant: 14),
            footerMsg.centerYAnchor.constraint(equalTo: footer.centerYAnchor),
            footerMsg.trailingAnchor.constraint(lessThanOrEqualTo: footerRight.leadingAnchor, constant: -12),

            footerRight.trailingAnchor.constraint(equalTo: footer.trailingAnchor, constant: -14),
            footerRight.centerYAnchor.constraint(equalTo: footer.centerYAnchor),
        ])

        updateFilterPillStyles()
        updateFooter()

        window.initialFirstResponder = table
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(table)
        NSApp.activate()
        refresh()

        // Live updates: debounce bursts, and only re-read Rex while Horde is on
        // screen. When hidden, showing it refreshes anyway.
        events = EventFollower { [weak self] in
            DispatchQueue.main.async { MainActor.assumeIsolated { self?.changed() } }
        }
        events?.start()
        // Keep the ages current while Horde is shown.
        ticker = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.onScreen else { return }
                self.table.reloadData()
                self.refreshVisibleRowVisuals()
            }
        }
    }

    func loadAppIcon() -> NSImage? {
        if let url = Bundle.main.url(forResource: "Horde", withExtension: "icns"),
           let img = NSImage(contentsOf: url) {
            return img
        }
        return NSApp.applicationIconImage
    }

    var onScreen: Bool { window.isVisible && window.occlusionState.contains(.visible) }

    func changed() {
        guard onScreen else { return }
        pending?.cancel()
        let work = DispatchWorkItem { [weak self] in MainActor.assumeIsolated { self?.refresh() } }
        pending = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: work)
    }

    func applicationDidBecomeActive(_ note: Notification) {
        if isFilterOpen {
            window.makeFirstResponder(filterField)
        } else {
            window.makeFirstResponder(table)
        }
        refresh()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        window.makeKeyAndOrderFront(nil)
        return true
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    // MARK: - Data Refresh & Filtering

    @objc func refresh() {
        guard !loading else { again = true; return }
        loading = true
        Task {
            do {
                let fresh = sorted(try await Rex.snapshot())
                statusOverride = nil
                hasLoadedOnce = true
                allAgents = fresh
                applyFilters(preservingSelection: true)
            } catch {
                hasLoadedOnce = true
                statusOverride = ("Can't read Rex: \(error)", Brand.crimsonBright)
                updateFooter()
            }
            loading = false
            if again { again = false; refresh() }
        }
    }

    func applyFilters(preservingSelection: Bool) {
        let oldRow = table.selectedRow
        let selectedKey = (preservingSelection && oldRow >= 0 && oldRow < visibleRows.count)
            ? visibleRows[oldRow].key
            : nil

        let stateMatched = rows(for: allAgents, state: activeFilter.matches, query: "")
        visibleRows = rows(for: allAgents, state: activeFilter.matches, query: filterText)
        slots = slotRows(visibleRows)

        updateFilterPillStyles()
        table.reloadData()

        if let row = rowToSelect(selectedKey, in: visibleRows, fallback: oldRow) {
            table.selectRowIndexes([row], byExtendingSelection: false)
            table.scrollRowToVisible(row)
        }

        if isFilterOpen {
            filterCount.stringValue = "\(visibleRows.count) of \(stateMatched.count)  ·  Esc clear"
        }

        if visibleRows.isEmpty {
            emptyLabel.isHidden = false
            if !hasLoadedOnce {
                emptyLabel.stringValue = "loading…"
            } else if allAgents.isEmpty {
                emptyLabel.stringValue = "No agents are reporting status."
            } else if !filterText.trimmingCharacters(in: .whitespaces).isEmpty {
                emptyLabel.stringValue = "No agents match \"\(filterText)\""
            } else {
                emptyLabel.stringValue = "No \(activeFilter.title.lowercased()) agents."
            }
        } else {
            emptyLabel.isHidden = true
        }

        refreshVisibleRowVisuals()
        updateFooter()
    }

    func updateFilterPillStyles() {
        for (f, btn) in filterButtons {
            // Counts sub-agents too, so a blocked sub-agent shows on the Blocked pill.
            let count = allAgents.reduce(0) { n, a in
                n + (f.matches(a.state) ? 1 : 0) + a.subAgents.filter { f.matches($0.state) }.count
            }
            let label = "\(f.title) \(count)"
            btn.title = label
            let active = (f == activeFilter)
            let fg: NSColor
            if f == .blocked {
                btn.layer?.backgroundColor = active ? Brand.crimson.cgColor : (count > 0 ? Brand.crimsonWash.cgColor : NSColor.clear.cgColor)
                fg = active ? Brand.textPrimary : (count > 0 ? Brand.crimsonBright : Brand.textMuted)
                btn.layer?.borderWidth = active ? 1 : 0
                btn.layer?.borderColor = Brand.gold.cgColor
            } else {
                btn.layer?.backgroundColor = active ? Brand.goldWash.cgColor : NSColor.clear.cgColor
                fg = active ? Brand.gold : Brand.textSecondary
                btn.layer?.borderWidth = active ? 1 : 0
                btn.layer?.borderColor = Brand.gold.withAlphaComponent(0.7).cgColor
            }
            btn.attributedTitle = NSAttributedString(string: label, attributes: [
                .font: NSFont.systemFont(ofSize: 11, weight: .semibold),
                .foregroundColor: fg,
            ])
        }
    }

    @objc func stateFilterClicked(_ sender: NSButton) {
        if let f = StateFilter(rawValue: sender.tag) {
            activeFilter = f
            applyFilters(preservingSelection: true)
            window.makeFirstResponder(isFilterOpen ? filterField : table)
        }
    }

    func cycleStateFilter() {
        let all = StateFilter.allCases
        activeFilter = all[(activeFilter.rawValue + 1) % all.count]
        applyFilters(preservingSelection: true)
    }

    @objc func openFilter() {
        if !isFilterOpen {
            isFilterOpen = true
            filterBar.isHidden = false
            filterBarHeight.constant = 36
            window.contentView?.layoutSubtreeIfNeeded()
        }
        filterField.stringValue = filterText
        window.makeFirstResponder(filterField)
        filterField.currentEditor()?.selectAll(nil)
        applyFilters(preservingSelection: true)
    }

    func closeAndClearFilter() {
        isFilterOpen = false
        filterText = ""
        filterField.stringValue = ""
        filterBarHeight.constant = 0
        filterBar.isHidden = true
        window.contentView?.layoutSubtreeIfNeeded()
        window.makeFirstResponder(table)
        applyFilters(preservingSelection: true)
    }

    func handleEscape() {
        if isFilterOpen || !filterText.isEmpty {
            closeAndClearFilter()
        } else {
            hide()
        }
    }

    // MARK: - NSTextFieldDelegate (live filter field)

    func controlTextDidChange(_ obj: Notification) {
        guard obj.object as? NSTextField === filterField else { return }
        filterText = filterField.stringValue
        statusOverride = nil
        applyFilters(preservingSelection: true)
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        guard control === filterField else { return false }
        switch commandSelector {
        case #selector(NSResponder.moveUp(_:)):
            table.moveSelection(by: -1)
            return true
        case #selector(NSResponder.moveDown(_:)):
            table.moveSelection(by: 1)
            return true
        case #selector(NSResponder.insertNewline(_:)):
            choose(table.selectedRow, via: "Return")
            return true
        case #selector(NSResponder.insertTab(_:)):
            cycleStateFilter()
            return true
        case #selector(NSResponder.cancelOperation(_:)):
            closeAndClearFilter()
            return true
        default:
            return false
        }
    }

    // MARK: - Table Data Source & Delegate

    func numberOfRows(in tableView: NSTableView) -> Int { visibleRows.count }

    func tableView(_ tableView: NSTableView, heightOfRow row: Int) -> CGFloat {
        row < visibleRows.count && visibleRows[row].isSub ? 26 : 34
    }

    func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? {
        let rv = DenseRowView()
        rv.isUrgent = visibleRows[row].state.isUrgent
        return rv
    }

    func tableView(_ tableView: NSTableView, viewFor column: NSTableColumn?, row: Int) -> NSView? {
        let id = NSUserInterfaceItemIdentifier("denseCell")
        let view = tableView.makeView(withIdentifier: id, owner: nil) as? DenseCellView ?? {
            let v = DenseCellView(); v.identifier = id; return v
        }()
        view.show(visibleRows[row], slot: slots.firstIndex(of: row), selected: row == tableView.selectedRow)
        return view
    }

    func tableViewSelectionDidChange(_ notification: Notification) {
        statusOverride = nil
        refreshVisibleRowVisuals()
        updateFooter()
    }

    func refreshVisibleRowVisuals() {
        for r in 0..<visibleRows.count {
            if let cell = table.view(atColumn: 0, row: r, makeIfNecessary: false) as? DenseCellView {
                cell.show(visibleRows[r], slot: slots.firstIndex(of: r), selected: r == table.selectedRow)
            }
        }
    }

    func updateFooter() {
        if let override = statusOverride {
            footerMsg.textColor = override.color
            footerMsg.stringValue = override.text
        } else {
            let row = table.selectedRow
            if row >= 0 && row < visibleRows.count {
                let r = visibleRows[row]
                let a = r.agent
                let name = r.isSub ? "\(a.title) › \(r.displayTitle)" : a.title
                footerMsg.textColor = Brand.textSecondary
                footerMsg.stringValue = "\(a.sessionLabel) · \(name) — \(r.displayMessage)"
            } else if !hasLoadedOnce {
                footerMsg.textColor = Brand.textSecondary
                footerMsg.stringValue = "loading…"
            } else {
                let subs = allAgents.flatMap(\.subAgents)
                let blocked = allAgents.filter { $0.state == .blocked }.count
                    + subs.filter { $0.state == .blocked }.count
                let subText = subs.isEmpty ? "" : ", \(subs.count) sub-agents"
                footerMsg.textColor = Brand.textSecondary
                footerMsg.stringValue = allAgents.isEmpty
                    ? "No agents are reporting status."
                    : "\(allAgents.count) agents\(subText), \(blocked) blocked"
            }
        }

        if isFilterOpen {
            footerRight.stringValue = "↑↓ · ⌘1-9 · ⏎ open · Tab state · Esc clear"
        } else {
            footerRight.stringValue = "/ filter · ↑↓/jk · ⌘1-9 · Tab · ⏎ · Esc"
        }
    }

    // MARK: - Actions & Jump

    @objc func clicked() {
        if table.clickedRow >= 0 { choose(table.clickedRow, via: "click") }
    }

    /// Switches Rex to the chosen agent, hides Horde, and brings Rex forward.
    /// A sub-agent row jumps to its parent's pane. On failure Horde stays up and shows why.
    func choose(_ row: Int, via: String) {
        guard row >= 0, row < visibleRows.count else { return }
        let agent = visibleRows[row].agent
        statusOverride = ("jumping to \(agent.sessionLabel) · \(agent.title)…", Brand.gold)
        updateFooter()
        Task {
            do {
                try await Rex.jump(to: agent)
                if isFilterOpen || !filterText.isEmpty { closeAndClearFilter() }
                statusOverride = nil
                hide { Self.activateRex() }
            } catch {
                statusOverride = ("Can't jump: \(error)", Brand.crimsonBright)
                updateFooter()
            }
        }
    }

    static func activateRex() {
        if let rex = NSRunningApplication.runningApplications(withBundleIdentifier: "com.superlogical.rex").first {
            rex.activate()
        } else if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.superlogical.rex") {
            NSWorkspace.shared.openApplication(at: url, configuration: .init())
        }
    }

    // Escape does what Hyper+A does: ask OmniWM to toggle Horde's scratchpad.
    // NSApp.hide leaves the window hidden where the scratchpad toggle can't show it
    // (ADR 0006), so it is only the fallback when omniwmctl isn't available.
    // `then` runs on the main thread once Horde is hidden.
    func hide(then: @escaping @MainActor () -> Void = {}) {
        let ctl = Process()
        ctl.executableURL = URL(fileURLWithPath: "/opt/homebrew/bin/omniwmctl")
        ctl.arguments = ["command", "scratchpad", "toggle", "3"]
        ctl.terminationHandler = { p in
            let ok = p.terminationStatus == 0
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    if !ok { NSApp.hide(nil) }
                    then()
                }
            }
        }
        do { try ctl.run() } catch { NSApp.hide(nil); then() }
    }

    @objc func jumpToSlot(_ sender: NSMenuItem) { jump(slot: sender.tag) }

    /// Quick-jump `n` (0-based) goes to the nth agent row; sub-agent rows have no number.
    func jump(slot n: Int) {
        guard n >= 0, n < slots.count else { return }
        let row = slots[n]
        table.selectRowIndexes([row], byExtendingSelection: false)
        table.scrollRowToVisible(row)
        choose(row, via: "⌘\(n + 1)")
    }

    func buildMenu() {
        let main = NSMenu()
        let appItem = NSMenuItem()
        main.addItem(appItem)
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "Filter", action: #selector(openFilter), keyEquivalent: "f")
        appMenu.addItem(withTitle: "Refresh", action: #selector(refresh), keyEquivalent: "r")
        appMenu.addItem(.separator())
        for n in 1...9 {
            let item = NSMenuItem(title: "Jump to Agent \(n)", action: #selector(jumpToSlot(_:)), keyEquivalent: "\(n)")
            item.target = self
            item.tag = n - 1
            appMenu.addItem(item)
        }
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Quit Horde", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        NSApp.mainMenu = main
    }
}

MainActor.assumeIsolated {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.accessory)  // no Dock icon or Cmd-Tab entry (LSUIElement)
    app.run()
}
