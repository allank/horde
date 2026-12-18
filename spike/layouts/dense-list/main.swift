// Horde Layout Prototype 1: Dense List (single-line tabular command palette)
// Build & run:
//   swiftc -O -framework AppKit -o /tmp/horde-dense-list spike/layouts/dense-list/main.swift && /tmp/horde-dense-list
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
    static let crimson      = NSColor.hex(0x8E1B1B)
    static let crimsonBright = NSColor.hex(0xE04F4F)
    static let crimsonWash  = NSColor.hex(0x8E1B1B, alpha: 0.22)
    static let gold         = NSColor.hex(0xD4A23A)
    static let goldWash     = NSColor.hex(0xD4A23A, alpha: 0.16)
    static let bg           = NSColor.hex(0x151313)
    static let surface      = NSColor.hex(0x1D1A19)
    static let border       = NSColor.hex(0x312B28)
    static let textPrimary  = NSColor.hex(0xF3EFEA)
    static let textSecondary = NSColor.hex(0xA69F98)
    static let textMuted    = NSColor.hex(0x6E6760)
    static let doneGreen    = NSColor.hex(0x4CC36B)
    static let workingBlue  = NSColor.hex(0x5CA4FF)
}

// MARK: - Sample Data

enum AgentState: String, CaseIterable {
    case blocked, done, working

    var label: String { rawValue.uppercased() }

    var symbolName: String {
        switch self {
        case .blocked: "exclamationmark.circle.fill"
        case .done:    "checkmark.circle.fill"
        case .working: "circle.dotted.circle"
        }
    }

    var color: NSColor {
        switch self {
        case .blocked: Brand.crimsonBright
        case .done:    Brand.doneGreen
        case .working: Brand.workingBlue
        }
    }
}

struct Agent {
    let session: String
    let title: String
    let state: AgentState
    let message: String
    let age: String
}

let sampleAgents: [Agent] = [
    Agent(session: "api",   title: "Auth token refresh",      state: .blocked, message: "Approve schema migration on users_tokens table?",          age: "2m"),
    Agent(session: "infra", title: "Terraform prod plan",     state: .blocked, message: "Confirm 3 destructive changes in eu-west-1?",              age: "6m"),
    Agent(session: "tests", title: "Flaky checkout suite",    state: .done,    message: "All 142 specs green; fixed clock race in CartSpec",        age: "4m"),
    Agent(session: "docs",  title: "v2 API changelog",        state: .done,    message: "Drafted migration guide and updated OpenAPI examples",     age: "14m"),
    Agent(session: "api",   title: "Rate limiter middleware", state: .working, message: "Running cargo test --workspace (38/52 passing)…",          age: "now"),
    Agent(session: "infra", title: "Zero-downtime deploy",    state: .working, message: "Building arm64 container image for staging",               age: "1m"),
]

// MARK: - Heraldic Mini Shield

final class ShieldView: NSView {
    override var intrinsicContentSize: NSSize { NSSize(width: 18, height: 20) }
    override func draw(_ dirtyRect: NSRect) {
        let w = bounds.width, h = bounds.height
        let shield = NSBezierPath()
        shield.move(to: NSPoint(x: w * 0.5, y: 1))
        shield.curve(to: NSPoint(x: 1.5, y: h * 0.55),
                     controlPoint1: NSPoint(x: w * 0.14, y: h * 0.2),
                     controlPoint2: NSPoint(x: 1.5, y: h * 0.36))
        shield.line(to: NSPoint(x: 1.5, y: h * 0.86))
        shield.line(to: NSPoint(x: w * 0.5, y: h - 1))
        shield.line(to: NSPoint(x: w - 1.5, y: h * 0.86))
        shield.line(to: NSPoint(x: w - 1.5, y: h * 0.55))
        shield.curve(to: NSPoint(x: w * 0.5, y: 1),
                     controlPoint1: NSPoint(x: w - 1.5, y: h * 0.36),
                     controlPoint2: NSPoint(x: w * 0.86, y: h * 0.2))
        shield.close()

        Brand.crimson.setFill()
        shield.fill()
        Brand.gold.setStroke()
        shield.lineWidth = 1.6
        shield.stroke()

        // Two gold chevrons inside shield
        Brand.gold.setStroke()
        for dx: CGFloat in [0.0, 3.6] {
            let chev = NSBezierPath()
            chev.move(to: NSPoint(x: w * 0.30 + dx, y: h * 0.68))
            chev.line(to: NSPoint(x: w * 0.48 + dx, y: h * 0.50))
            chev.line(to: NSPoint(x: w * 0.30 + dx, y: h * 0.32))
            chev.lineWidth = 1.5
            chev.lineCapStyle = .round
            chev.lineJoinStyle = .miter
            chev.stroke()
        }
    }
}

// MARK: - Table & Row Views

final class DenseRowView: NSTableRowView {
    var isBlocked = false
    override var isEmphasized: Bool { get { false } set {} }

    override func drawBackground(in dirtyRect: NSRect) {
        if isBlocked && !isSelected {
            Brand.crimsonWash.setFill()
            bounds.fill()
            Brand.crimson.setFill()
            NSRect(x: 0, y: 0, width: 3, height: bounds.height).fill()
        } else {
            Brand.bg.setFill()
            bounds.fill()
        }
        // Subtle hairline divider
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

final class DenseCellView: NSTableCellView {
    let keycap = NSTextField(labelWithString: "")
    let glyph = NSImageView()
    let session = NSTextField(labelWithString: "")
    let title = NSTextField(labelWithString: "")
    let message = NSTextField(labelWithString: "")
    let age = NSTextField(labelWithString: "")

    init() {
        super.init(frame: .zero)

        keycap.font = .monospacedSystemFont(ofSize: 10, weight: .semibold)
        keycap.alignment = .center
        keycap.wantsLayer = true
        keycap.layer?.cornerRadius = 3
        keycap.layer?.borderWidth = 1

        session.font = .monospacedSystemFont(ofSize: 12, weight: .bold)
        session.textColor = Brand.textPrimary

        title.font = .systemFont(ofSize: 12.5, weight: .medium)
        title.textColor = Brand.textPrimary
        title.lineBreakMode = .byTruncatingTail

        message.font = .systemFont(ofSize: 12, weight: .regular)
        message.textColor = Brand.textSecondary
        message.lineBreakMode = .byTruncatingTail
        message.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        age.font = .monospacedDigitSystemFont(ofSize: 11, weight: .medium)
        age.textColor = Brand.textMuted
        age.alignment = .right

        let views: [NSView] = [keycap, glyph, session, title, message, age]
        views.forEach { $0.translatesAutoresizingMaskIntoConstraints = false; addSubview($0) }

        NSLayoutConstraint.activate([
            keycap.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            keycap.centerYAnchor.constraint(equalTo: centerYAnchor),
            keycap.widthAnchor.constraint(equalToConstant: 18),
            keycap.heightAnchor.constraint(equalToConstant: 16),

            glyph.leadingAnchor.constraint(equalTo: keycap.trailingAnchor, constant: 8),
            glyph.centerYAnchor.constraint(equalTo: centerYAnchor),
            glyph.widthAnchor.constraint(equalToConstant: 14),
            glyph.heightAnchor.constraint(equalToConstant: 14),

            session.leadingAnchor.constraint(equalTo: glyph.trailingAnchor, constant: 8),
            session.centerYAnchor.constraint(equalTo: centerYAnchor),
            session.widthAnchor.constraint(equalToConstant: 48),

            title.leadingAnchor.constraint(equalTo: session.trailingAnchor, constant: 8),
            title.centerYAnchor.constraint(equalTo: centerYAnchor),
            title.widthAnchor.constraint(equalToConstant: 165),

            message.leadingAnchor.constraint(equalTo: title.trailingAnchor, constant: 10),
            message.centerYAnchor.constraint(equalTo: centerYAnchor),
            message.trailingAnchor.constraint(equalTo: age.leadingAnchor, constant: -10),

            age.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14),
            age.centerYAnchor.constraint(equalTo: centerYAnchor),
            age.widthAnchor.constraint(equalToConstant: 32),
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    func configure(agent: Agent, index: Int, selected: Bool) {
        keycap.stringValue = "\(index + 1)"
        keycap.textColor = selected ? Brand.bg : (agent.state == .blocked ? Brand.gold : Brand.textMuted)
        keycap.layer?.backgroundColor = selected ? Brand.gold.cgColor : Brand.surface.cgColor
        keycap.layer?.borderColor = (selected ? Brand.gold : Brand.border).cgColor

        let cfg = NSImage.SymbolConfiguration(pointSize: 12, weight: .semibold)
        glyph.image = NSImage(systemSymbolName: agent.state.symbolName, accessibilityDescription: agent.state.rawValue)?
            .withSymbolConfiguration(cfg)
        glyph.contentTintColor = agent.state.color

        session.stringValue = agent.session
        session.textColor = selected ? Brand.gold : Brand.textPrimary
        title.stringValue = agent.title
        message.stringValue = agent.message
        message.textColor = agent.state == .blocked ? Brand.textPrimary.withAlphaComponent(0.9) : Brand.textSecondary
        age.stringValue = agent.age
    }
}

final class KeyTableView: NSTableView {
    var onChoose: (Int) -> Void = { _ in }
    var onCycleFilter: () -> Void = {}
    var onEscape: () -> Void = {}

    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 36, 76: onChoose(selectedRow); return       // Return / Enter
        case 53:     onEscape(); return                  // Escape
        case 48:     onCycleFilter(); return             // Tab
        default: break
        }
        if let chars = event.charactersIgnoringModifiers {
            switch chars {
            case "j": moveSelection(by: 1); return
            case "k": moveSelection(by: -1); return
            case "1"..."9":
                if let n = Int(chars), n - 1 < numberOfRows {
                    selectRowIndexes([n - 1], byExtendingSelection: false)
                    onChoose(n - 1)
                    return
                }
            default: break
            }
        }
        super.keyDown(with: event)
    }

    private func moveSelection(by delta: Int) {
        guard numberOfRows > 0 else { return }
        let next = min(max(selectedRow + delta, 0), numberOfRows - 1)
        selectRowIndexes([next], byExtendingSelection: false)
        scrollRowToVisible(next)
    }
}

// MARK: - Window Positioning Helper

func positionWindow(_ window: NSWindow, defaultPos: String = "center") {
    let args = CommandLine.arguments
    let pos: String = {
        if let i = args.firstIndex(of: "--pos"), i + 1 < args.count { return args[i + 1] }
        return defaultPos
    }()
    guard let screen = NSScreen.main?.visibleFrame else { window.center(); return }
    let f = window.frame
    let pad: CGFloat = 24
    switch pos {
    case "top-left":
        window.setFrameOrigin(NSPoint(x: screen.minX + pad, y: screen.maxY - f.height - pad))
    case "top-right":
        window.setFrameOrigin(NSPoint(x: screen.maxX - f.width - pad, y: screen.maxY - f.height - pad))
    case "bottom-left":
        window.setFrameOrigin(NSPoint(x: screen.minX + pad, y: screen.minY + pad))
    case "bottom-right":
        window.setFrameOrigin(NSPoint(x: screen.maxX - f.width - pad, y: screen.minY + pad))
    case "top-center":
        window.setFrameOrigin(NSPoint(x: screen.midX - f.width / 2, y: screen.maxY - f.height - pad))
    default:
        window.center()
    }
}

// MARK: - App Delegate

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSTableViewDataSource, NSTableViewDelegate {
    enum Filter: Int, CaseIterable {
        case all, blocked, done, working
        var title: String {
            switch self {
            case .all: "All"
            case .blocked: "Blocked"
            case .done: "Done"
            case .working: "Working"
            }
        }
        func matches(_ a: Agent) -> Bool {
            switch self {
            case .all: true
            case .blocked: a.state == .blocked
            case .done: a.state == .done
            case .working: a.state == .working
            }
        }
    }

    var window: NSWindow!
    let table = KeyTableView()
    let footerMsg = NSTextField(labelWithString: "")
    var filterButtons: [Filter: NSButton] = [:]
    var activeFilter: Filter = .all
    var visibleAgents: [Agent] = sampleAgents

    func applicationDidFinishLaunching(_ note: Notification) {
        buildMenu()
        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 780, height: 312),
            styleMask: [.titled, .closable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.appearance = NSAppearance(named: .darkAqua)
        window.title = "Horde — Dense List"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.backgroundColor = Brand.bg
        window.isMovableByWindowBackground = true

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

        let shield = ShieldView()
        shield.translatesAutoresizingMaskIntoConstraints = false
        let wordmark = NSTextField(labelWithString: "HORDE")
        wordmark.font = .systemFont(ofSize: 13, weight: .heavy)
        wordmark.textColor = Brand.gold
        wordmark.translatesAutoresizingMaskIntoConstraints = false

        let tag = NSTextField(labelWithString: "DENSE LIST")
        tag.font = .monospacedSystemFont(ofSize: 10, weight: .medium)
        tag.textColor = Brand.textMuted
        tag.translatesAutoresizingMaskIntoConstraints = false

        let filterStack = NSStackView()
        filterStack.orientation = .horizontal
        filterStack.spacing = 6
        filterStack.translatesAutoresizingMaskIntoConstraints = false
        for f in Filter.allCases {
            let count = sampleAgents.filter { f.matches($0) }.count
            let btn = NSButton(title: "\(f.title) \(count)", target: self, action: #selector(filterClicked(_:)))
            btn.tag = f.rawValue
            btn.isBordered = false
            btn.wantsLayer = true
            btn.layer?.cornerRadius = 5
            btn.font = .systemFont(ofSize: 11, weight: .semibold)
            btn.contentTintColor = Brand.textSecondary
            btn.translatesAutoresizingMaskIntoConstraints = false
            btn.heightAnchor.constraint(equalToConstant: 22).isActive = true
            btn.widthAnchor.constraint(greaterThanOrEqualToConstant: 62).isActive = true
            filterButtons[f] = btn
            filterStack.addArrangedSubview(btn)
        }

        let headerSep = NSView()
        headerSep.wantsLayer = true
        headerSep.layer?.backgroundColor = Brand.border.cgColor
        headerSep.translatesAutoresizingMaskIntoConstraints = false

        [shield, wordmark, tag, filterStack, headerSep].forEach { header.addSubview($0) }

        // Table
        let col = NSTableColumn(identifier: .init("agent"))
        col.resizingMask = .autoresizingMask
        table.addTableColumn(col)
        table.headerView = nil
        table.rowHeight = 34
        table.intercellSpacing = .zero
        table.backgroundColor = Brand.bg
        table.style = .plain
        table.focusRingType = .none
        table.dataSource = self
        table.delegate = self
        table.target = self
        table.action = #selector(rowClicked)
        table.onChoose = { [weak self] row in self?.choose(row) }
        table.onCycleFilter = { [weak self] in self?.cycleFilter() }
        table.onEscape = { NSApp.terminate(nil) }

        let scroll = NSScrollView()
        scroll.documentView = table
        scroll.hasVerticalScroller = true
        scroll.drawsBackground = true
        scroll.backgroundColor = Brand.bg
        scroll.borderType = .noBorder
        scroll.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(scroll)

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
        footerMsg.translatesAutoresizingMaskIntoConstraints = false

        let hints = NSTextField(labelWithString: "↑↓/jk move · 1-6 jump · Tab filter · ⏎ select · Esc quit")
        hints.font = .monospacedSystemFont(ofSize: 10.5, weight: .regular)
        hints.textColor = Brand.textMuted
        hints.setContentCompressionResistancePriority(.required, for: .horizontal)
        hints.translatesAutoresizingMaskIntoConstraints = false

        [footerSep, footerMsg, hints].forEach { footer.addSubview($0) }

        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: root.topAnchor),
            header.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            header.heightAnchor.constraint(equalToConstant: 46),

            shield.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 76),
            shield.centerYAnchor.constraint(equalTo: header.centerYAnchor, constant: 1),
            wordmark.leadingAnchor.constraint(equalTo: shield.trailingAnchor, constant: 7),
            wordmark.centerYAnchor.constraint(equalTo: header.centerYAnchor, constant: 1),
            tag.leadingAnchor.constraint(equalTo: wordmark.trailingAnchor, constant: 8),
            tag.centerYAnchor.constraint(equalTo: header.centerYAnchor, constant: 1.5),

            filterStack.trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -14),
            filterStack.centerYAnchor.constraint(equalTo: header.centerYAnchor, constant: 1),

            headerSep.leadingAnchor.constraint(equalTo: header.leadingAnchor),
            headerSep.trailingAnchor.constraint(equalTo: header.trailingAnchor),
            headerSep.bottomAnchor.constraint(equalTo: header.bottomAnchor),
            headerSep.heightAnchor.constraint(equalToConstant: 1),

            scroll.topAnchor.constraint(equalTo: header.bottomAnchor),
            scroll.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: footer.topAnchor),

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
            footerMsg.trailingAnchor.constraint(lessThanOrEqualTo: hints.leadingAnchor, constant: -12),

            hints.trailingAnchor.constraint(equalTo: footer.trailingAnchor, constant: -14),
            hints.centerYAnchor.constraint(equalTo: footer.centerYAnchor),
        ])

        applyFilter(.all)
        positionWindow(window, defaultPos: "center")
        window.initialFirstResponder = table
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(table)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applyFilter(_ filter: Filter) {
        activeFilter = filter
        visibleAgents = sampleAgents.filter { filter.matches($0) }
        for (f, btn) in filterButtons {
            let active = (f == filter)
            if f == .blocked {
                btn.layer?.backgroundColor = active ? Brand.crimson.cgColor : Brand.crimsonWash.cgColor
                let fg = active ? Brand.textPrimary : Brand.crimsonBright
                btn.attributedTitle = NSAttributedString(string: btn.title, attributes: [
                    .font: NSFont.systemFont(ofSize: 11, weight: .semibold),
                    .foregroundColor: fg,
                ])
                btn.layer?.borderWidth = active ? 1 : 0
                btn.layer?.borderColor = Brand.gold.cgColor
            } else {
                btn.layer?.backgroundColor = active ? Brand.goldWash.cgColor : NSColor.clear.cgColor
                let fg = active ? Brand.gold : Brand.textSecondary
                btn.attributedTitle = NSAttributedString(string: btn.title, attributes: [
                    .font: NSFont.systemFont(ofSize: 11, weight: .semibold),
                    .foregroundColor: fg,
                ])
                btn.layer?.borderWidth = active ? 1 : 0
                btn.layer?.borderColor = Brand.gold.withAlphaComponent(0.7).cgColor
            }
        }
        table.reloadData()
        if !visibleAgents.isEmpty {
            table.selectRowIndexes([0], byExtendingSelection: false)
        }
        refreshSelectionVisuals()
    }

    @objc func filterClicked(_ sender: NSButton) {
        if let f = Filter(rawValue: sender.tag) {
            applyFilter(f)
            window.makeFirstResponder(table)
        }
    }

    func cycleFilter() {
        let all = Filter.allCases
        let next = all[(activeFilter.rawValue + 1) % all.count]
        applyFilter(next)
    }

    func numberOfRows(in tableView: NSTableView) -> Int { visibleAgents.count }

    func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? {
        let rv = DenseRowView()
        rv.isBlocked = visibleAgents[row].state == .blocked
        return rv
    }

    func tableView(_ tableView: NSTableView, viewFor column: NSTableColumn?, row: Int) -> NSView? {
        let id = NSUserInterfaceItemIdentifier("denseCell")
        let cell = tableView.makeView(withIdentifier: id, owner: nil) as? DenseCellView ?? {
            let v = DenseCellView(); v.identifier = id; return v
        }()
        cell.configure(agent: visibleAgents[row], index: row, selected: row == tableView.selectedRow)
        return cell
    }

    func tableViewSelectionDidChange(_ notification: Notification) {
        refreshSelectionVisuals()
    }

    func refreshSelectionVisuals() {
        for r in 0..<visibleAgents.count {
            if let cell = table.view(atColumn: 0, row: r, makeIfNecessary: false) as? DenseCellView {
                cell.configure(agent: visibleAgents[r], index: r, selected: r == table.selectedRow)
            }
        }
        let r = table.selectedRow
        if r >= 0 && r < visibleAgents.count {
            let a = visibleAgents[r]
            footerMsg.textColor = Brand.textSecondary
            footerMsg.stringValue = "\(a.session) · \(a.title) — \(a.message)"
        }
    }

    @objc func rowClicked() {
        if table.clickedRow >= 0 { choose(table.clickedRow) }
    }

    func choose(_ row: Int) {
        guard row >= 0 && row < visibleAgents.count else { return }
        let a = visibleAgents[row]
        footerMsg.textColor = Brand.gold
        footerMsg.stringValue = "↗ Would jump to \(a.session) · \(a.title)  [\(a.state.rawValue)]"
    }

    func buildMenu() {
        let main = NSMenu()
        let appItem = NSMenuItem()
        main.addItem(appItem)
        let menu = NSMenu()
        menu.addItem(withTitle: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = menu
        NSApp.mainMenu = main
    }
}

MainActor.assumeIsolated {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.regular)
    app.run()
}
