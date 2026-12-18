// Horde Layout Prototype 2: State Cards (3-column spatial board grouped by state)
// Build & run:
//   swiftc -O -framework AppKit -o /tmp/horde-state-cards spike/layouts/state-cards/main.swift && /tmp/horde-state-cards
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
    static let crimsonCardBg = NSColor.hex(0x231616)
    static let gold          = NSColor.hex(0xD4A23A)
    static let goldCardBg    = NSColor.hex(0x2A2317)
    static let bg            = NSColor.hex(0x131111)
    static let columnBg      = NSColor.hex(0x191616)
    static let cardBg        = NSColor.hex(0x211E1D)
    static let border        = NSColor.hex(0x322C29)
    static let textPrimary   = NSColor.hex(0xF3EFEA)
    static let textSecondary = NSColor.hex(0xADA69E)
    static let textMuted     = NSColor.hex(0x706962)
    static let doneGreen     = NSColor.hex(0x4CC36B)
    static let workingBlue   = NSColor.hex(0x5CA4FF)
}

// MARK: - Sample Data

enum AgentState: String, CaseIterable {
    case blocked, done, working

    var title: String { rawValue.uppercased() }

    var accent: NSColor {
        switch self {
        case .blocked: Brand.crimson
        case .done:    Brand.doneGreen
        case .working: Brand.workingBlue
        }
    }

    var badgeText: NSColor {
        switch self {
        case .blocked: Brand.crimsonBright
        case .done:    Brand.doneGreen
        case .working: Brand.workingBlue
        }
    }

    var symbolName: String {
        switch self {
        case .blocked: "exclamationmark.circle.fill"
        case .done:    "checkmark.circle.fill"
        case .working: "circle.dotted.circle"
        }
    }
}

struct Agent {
    let number: Int
    let session: String
    let title: String
    let state: AgentState
    let message: String
    let age: String
}

let sampleAgents: [Agent] = [
    Agent(number: 1, session: "api",   title: "Auth token refresh",      state: .blocked, message: "Approve schema migration on users_tokens table?",          age: "2m"),
    Agent(number: 2, session: "infra", title: "Terraform prod plan",     state: .blocked, message: "Confirm 3 destructive changes in eu-west-1?",              age: "6m"),
    Agent(number: 3, session: "tests", title: "Flaky checkout suite",    state: .done,    message: "All 142 specs green; fixed clock race in CartSpec",        age: "4m"),
    Agent(number: 4, session: "docs",  title: "v2 API changelog",        state: .done,    message: "Drafted migration guide and updated OpenAPI examples",     age: "14m"),
    Agent(number: 5, session: "api",   title: "Rate limiter middleware", state: .working, message: "Running cargo test --workspace (38/52 passing)…",          age: "now"),
    Agent(number: 6, session: "infra", title: "Zero-downtime deploy",    state: .working, message: "Building arm64 container image for staging",               age: "1m"),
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

        Brand.gold.setStroke()
        for dx: CGFloat in [0.0, 3.6] {
            let chev = NSBezierPath()
            chev.move(to: NSPoint(x: w * 0.30 + dx, y: h * 0.68))
            chev.line(to: NSPoint(x: w * 0.48 + dx, y: h * 0.50))
            chev.line(to: NSPoint(x: w * 0.30 + dx, y: h * 0.32))
            chev.lineWidth = 1.5
            chev.lineCapStyle = .round
            chev.stroke()
        }
    }
}

// MARK: - Agent Card View

final class CardView: NSView {
    let agent: Agent
    var onClick: () -> Void = {}

    private let stripe = NSView()
    private let keycap = NSTextField(labelWithString: "")
    private let sessionLabel = NSTextField(labelWithString: "")
    private let ageLabel = NSTextField(labelWithString: "")
    private let titleLabel = NSTextField(labelWithString: "")
    private let msgLabel = NSTextField(wrappingLabelWithString: "")
    private let chevron = NSTextField(labelWithString: "›")

    init(agent: Agent) {
        self.agent = agent
        super.init(frame: .zero)
        wantsLayer = true
        layer?.cornerRadius = 9
        layer?.masksToBounds = true

        stripe.wantsLayer = true
        stripe.layer?.backgroundColor = agent.state.accent.cgColor

        keycap.stringValue = "\(agent.number)"
        keycap.font = .monospacedSystemFont(ofSize: 10, weight: .bold)
        keycap.alignment = .center
        keycap.wantsLayer = true
        keycap.layer?.cornerRadius = 4

        sessionLabel.stringValue = agent.session
        sessionLabel.font = .monospacedSystemFont(ofSize: 11.5, weight: .bold)
        sessionLabel.textColor = Brand.textSecondary

        ageLabel.stringValue = agent.age
        ageLabel.font = .monospacedDigitSystemFont(ofSize: 11, weight: .medium)
        ageLabel.textColor = Brand.textMuted

        titleLabel.stringValue = agent.title
        titleLabel.font = .systemFont(ofSize: 13.5, weight: .semibold)
        titleLabel.textColor = Brand.textPrimary
        titleLabel.lineBreakMode = .byTruncatingTail

        msgLabel.stringValue = agent.message
        msgLabel.font = .systemFont(ofSize: 12, weight: .regular)
        msgLabel.textColor = Brand.textSecondary
        msgLabel.maximumNumberOfLines = 2
        msgLabel.cell?.truncatesLastVisibleLine = true

        chevron.font = .systemFont(ofSize: 16, weight: .bold)
        chevron.textColor = Brand.gold

        let all: [NSView] = [stripe, keycap, sessionLabel, ageLabel, titleLabel, msgLabel, chevron]
        all.forEach { $0.translatesAutoresizingMaskIntoConstraints = false; addSubview($0) }

        NSLayoutConstraint.activate([
            heightAnchor.constraint(equalToConstant: 106),

            stripe.leadingAnchor.constraint(equalTo: leadingAnchor),
            stripe.topAnchor.constraint(equalTo: topAnchor),
            stripe.bottomAnchor.constraint(equalTo: bottomAnchor),
            stripe.widthAnchor.constraint(equalToConstant: 4),

            keycap.leadingAnchor.constraint(equalTo: stripe.trailingAnchor, constant: 10),
            keycap.topAnchor.constraint(equalTo: topAnchor, constant: 10),
            keycap.widthAnchor.constraint(equalToConstant: 18),
            keycap.heightAnchor.constraint(equalToConstant: 17),

            sessionLabel.leadingAnchor.constraint(equalTo: keycap.trailingAnchor, constant: 7),
            sessionLabel.centerYAnchor.constraint(equalTo: keycap.centerYAnchor),

            ageLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10),
            ageLabel.centerYAnchor.constraint(equalTo: keycap.centerYAnchor),

            titleLabel.leadingAnchor.constraint(equalTo: keycap.leadingAnchor),
            titleLabel.trailingAnchor.constraint(equalTo: chevron.leadingAnchor, constant: -4),
            titleLabel.topAnchor.constraint(equalTo: keycap.bottomAnchor, constant: 7),

            chevron.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10),
            chevron.centerYAnchor.constraint(equalTo: titleLabel.centerYAnchor, constant: -1),

            msgLabel.leadingAnchor.constraint(equalTo: keycap.leadingAnchor),
            msgLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10),
            msgLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 5),
            msgLabel.bottomAnchor.constraint(lessThanOrEqualTo: bottomAnchor, constant: -8),
        ])

        setSelected(false)
    }

    required init?(coder: NSCoder) { fatalError() }

    func setSelected(_ selected: Bool) {
        if selected {
            layer?.backgroundColor = Brand.goldCardBg.cgColor
            layer?.borderColor = Brand.gold.cgColor
            layer?.borderWidth = 2
            keycap.layer?.backgroundColor = Brand.gold.cgColor
            keycap.textColor = Brand.bg
            sessionLabel.textColor = Brand.gold
            chevron.isHidden = false
        } else {
            layer?.backgroundColor = (agent.state == .blocked ? Brand.crimsonCardBg : Brand.cardBg).cgColor
            layer?.borderColor = (agent.state == .blocked ? Brand.crimson.withAlphaComponent(0.7) : Brand.border).cgColor
            layer?.borderWidth = 1
            keycap.layer?.backgroundColor = Brand.columnBg.cgColor
            keycap.textColor = agent.state == .blocked ? Brand.gold : Brand.textMuted
            sessionLabel.textColor = Brand.textSecondary
            chevron.isHidden = true
        }
    }

    override func mouseDown(with event: NSEvent) {
        onClick()
    }
}

// MARK: - Keyboard-Driven Board View

final class BoardView: NSView {
    var onMove: (Int, Int) -> Void = { _, _ in }  // (dCol, dRow)
    var onTab: (Bool) -> Void = { _ in }
    var onNumber: (Int) -> Void = { _ in }
    var onChoose: () -> Void = {}
    var onEscape: () -> Void = {}

    override var acceptsFirstResponder: Bool { true }

    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 123: onMove(-1, 0); return   // Left
        case 124: onMove(1, 0); return    // Right
        case 126: onMove(0, -1); return   // Up
        case 125: onMove(0, 1); return    // Down
        case 48:  onTab(event.modifierFlags.contains(.shift)); return
        case 36, 76: onChoose(); return
        case 53:  onEscape(); return
        default: break
        }
        if let ch = event.charactersIgnoringModifiers {
            switch ch {
            case "h": onMove(-1, 0); return
            case "l": onMove(1, 0); return
            case "k": onMove(0, -1); return
            case "j": onMove(0, 1); return
            case "1"..."9":
                if let n = Int(ch) { onNumber(n); return }
            default: break
            }
        }
        super.keyDown(with: event)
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
final class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!
    let board = BoardView()
    let footerStatus = NSTextField(labelWithString: "")

    var columns: [[CardView]] = []
    var selCol = 0
    var selRow = 0

    func applicationDidFinishLaunching(_ note: Notification) {
        buildMenu()
        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 860, height: 392),
            styleMask: [.titled, .closable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.appearance = NSAppearance(named: .darkAqua)
        window.title = "Horde — State Cards"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.backgroundColor = Brand.bg
        window.isMovableByWindowBackground = true

        board.wantsLayer = true
        board.layer?.backgroundColor = Brand.bg.cgColor
        window.contentView = board

        // Top bar
        let header = NSView()
        header.wantsLayer = true
        header.layer?.backgroundColor = Brand.columnBg.cgColor
        header.translatesAutoresizingMaskIntoConstraints = false
        board.addSubview(header)

        let shield = ShieldView()
        shield.translatesAutoresizingMaskIntoConstraints = false
        let wordmark = NSTextField(labelWithString: "HORDE")
        wordmark.font = .systemFont(ofSize: 13, weight: .heavy)
        wordmark.textColor = Brand.gold
        wordmark.translatesAutoresizingMaskIntoConstraints = false
        let subtitle = NSTextField(labelWithString: "STATE CARDS")
        subtitle.font = .monospacedSystemFont(ofSize: 10, weight: .medium)
        subtitle.textColor = Brand.textMuted
        subtitle.translatesAutoresizingMaskIntoConstraints = false

        let summary = NSTextField(labelWithString: "2 blocked  ·  2 done  ·  2 working")
        summary.font = .systemFont(ofSize: 11.5, weight: .medium)
        summary.textColor = Brand.textSecondary
        summary.translatesAutoresizingMaskIntoConstraints = false

        let headerSep = NSView()
        headerSep.wantsLayer = true
        headerSep.layer?.backgroundColor = Brand.border.cgColor
        headerSep.translatesAutoresizingMaskIntoConstraints = false

        [shield, wordmark, subtitle, summary, headerSep].forEach { header.addSubview($0) }

        // Columns container
        let colStack = NSStackView()
        colStack.orientation = .horizontal
        colStack.distribution = .fillEqually
        colStack.alignment = .top
        colStack.spacing = 12
        colStack.translatesAutoresizingMaskIntoConstraints = false
        board.addSubview(colStack)

        for (cIdx, state) in AgentState.allCases.enumerated() {
            let agentsInState = sampleAgents.filter { $0.state == state }
            let colBox = NSView()
            colBox.wantsLayer = true
            colBox.layer?.backgroundColor = Brand.columnBg.cgColor
            colBox.layer?.cornerRadius = 10
            colBox.layer?.masksToBounds = true
            colBox.layer?.borderWidth = 1
            colBox.layer?.borderColor = (state == .blocked ? Brand.crimson.withAlphaComponent(0.65) : Brand.border).cgColor
            colBox.translatesAutoresizingMaskIntoConstraints = false

            // Column top accent bar
            let bar = NSView()
            bar.wantsLayer = true
            bar.layer?.backgroundColor = state.accent.cgColor
            bar.translatesAutoresizingMaskIntoConstraints = false

            let icon = NSImageView()
            let cfg = NSImage.SymbolConfiguration(pointSize: 12, weight: .bold)
            icon.image = NSImage(systemSymbolName: state.symbolName, accessibilityDescription: state.rawValue)?
                .withSymbolConfiguration(cfg)
            icon.contentTintColor = state.badgeText
            icon.translatesAutoresizingMaskIntoConstraints = false

            let colTitle = NSTextField(labelWithString: state.title)
            colTitle.font = .systemFont(ofSize: 11, weight: .heavy)
            colTitle.textColor = state.badgeText
            colTitle.translatesAutoresizingMaskIntoConstraints = false

            let countPill = NSTextField(labelWithString: "\(agentsInState.count)")
            countPill.font = .monospacedDigitSystemFont(ofSize: 10.5, weight: .bold)
            countPill.textColor = state == .blocked ? Brand.textPrimary : state.badgeText
            countPill.alignment = .center
            countPill.wantsLayer = true
            countPill.layer?.backgroundColor = (state == .blocked ? Brand.crimson : state.accent.withAlphaComponent(0.18)).cgColor
            countPill.layer?.cornerRadius = 8
            countPill.translatesAutoresizingMaskIntoConstraints = false

            let cardsStack = NSStackView()
            cardsStack.orientation = .vertical
            cardsStack.alignment = .leading
            cardsStack.spacing = 10
            cardsStack.translatesAutoresizingMaskIntoConstraints = false

            var colCards: [CardView] = []
            for (rIdx, a) in agentsInState.enumerated() {
                let card = CardView(agent: a)
                card.translatesAutoresizingMaskIntoConstraints = false
                card.onClick = { [weak self] in
                    self?.select(col: cIdx, row: rIdx)
                    self?.chooseSelected()
                }
                cardsStack.addArrangedSubview(card)
                card.widthAnchor.constraint(equalTo: cardsStack.widthAnchor).isActive = true
                colCards.append(card)
            }
            columns.append(colCards)

            [bar, icon, colTitle, countPill, cardsStack].forEach { colBox.addSubview($0) }
            NSLayoutConstraint.activate([
                bar.topAnchor.constraint(equalTo: colBox.topAnchor),
                bar.leadingAnchor.constraint(equalTo: colBox.leadingAnchor),
                bar.trailingAnchor.constraint(equalTo: colBox.trailingAnchor),
                bar.heightAnchor.constraint(equalToConstant: 3),

                icon.leadingAnchor.constraint(equalTo: colBox.leadingAnchor, constant: 12),
                icon.topAnchor.constraint(equalTo: bar.bottomAnchor, constant: 11),
                icon.widthAnchor.constraint(equalToConstant: 14),
                icon.heightAnchor.constraint(equalToConstant: 14),

                colTitle.leadingAnchor.constraint(equalTo: icon.trailingAnchor, constant: 6),
                colTitle.centerYAnchor.constraint(equalTo: icon.centerYAnchor),

                countPill.trailingAnchor.constraint(equalTo: colBox.trailingAnchor, constant: -10),
                countPill.centerYAnchor.constraint(equalTo: icon.centerYAnchor),
                countPill.widthAnchor.constraint(equalToConstant: 22),
                countPill.heightAnchor.constraint(equalToConstant: 16),

                cardsStack.topAnchor.constraint(equalTo: icon.bottomAnchor, constant: 12),
                cardsStack.leadingAnchor.constraint(equalTo: colBox.leadingAnchor, constant: 10),
                cardsStack.trailingAnchor.constraint(equalTo: colBox.trailingAnchor, constant: -10),
                cardsStack.bottomAnchor.constraint(lessThanOrEqualTo: colBox.bottomAnchor, constant: -12),
            ])

            colStack.addArrangedSubview(colBox)
            colBox.heightAnchor.constraint(equalTo: colStack.heightAnchor).isActive = true
        }

        // Footer
        let footer = NSView()
        footer.wantsLayer = true
        footer.layer?.backgroundColor = Brand.columnBg.cgColor
        footer.translatesAutoresizingMaskIntoConstraints = false
        board.addSubview(footer)

        let footerSep = NSView()
        footerSep.wantsLayer = true
        footerSep.layer?.backgroundColor = Brand.border.cgColor
        footerSep.translatesAutoresizingMaskIntoConstraints = false

        footerStatus.font = .systemFont(ofSize: 11.5, weight: .medium)
        footerStatus.textColor = Brand.textSecondary
        footerStatus.translatesAutoresizingMaskIntoConstraints = false

        let hints = NSTextField(labelWithString: "←→↑↓ / hjkl move · 1-6 jump · Tab next · ⏎ select · Esc quit")
        hints.font = .monospacedSystemFont(ofSize: 10.5, weight: .regular)
        hints.textColor = Brand.textMuted
        hints.translatesAutoresizingMaskIntoConstraints = false

        [footerSep, footerStatus, hints].forEach { footer.addSubview($0) }

        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: board.topAnchor),
            header.leadingAnchor.constraint(equalTo: board.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: board.trailingAnchor),
            header.heightAnchor.constraint(equalToConstant: 46),

            shield.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 76),
            shield.centerYAnchor.constraint(equalTo: header.centerYAnchor, constant: 1),
            wordmark.leadingAnchor.constraint(equalTo: shield.trailingAnchor, constant: 7),
            wordmark.centerYAnchor.constraint(equalTo: header.centerYAnchor, constant: 1),
            subtitle.leadingAnchor.constraint(equalTo: wordmark.trailingAnchor, constant: 8),
            subtitle.centerYAnchor.constraint(equalTo: header.centerYAnchor, constant: 1.5),
            summary.trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -16),
            summary.centerYAnchor.constraint(equalTo: header.centerYAnchor, constant: 1),

            headerSep.leadingAnchor.constraint(equalTo: header.leadingAnchor),
            headerSep.trailingAnchor.constraint(equalTo: header.trailingAnchor),
            headerSep.bottomAnchor.constraint(equalTo: header.bottomAnchor),
            headerSep.heightAnchor.constraint(equalToConstant: 1),

            colStack.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 12),
            colStack.leadingAnchor.constraint(equalTo: board.leadingAnchor, constant: 14),
            colStack.trailingAnchor.constraint(equalTo: board.trailingAnchor, constant: -14),
            colStack.bottomAnchor.constraint(equalTo: footer.topAnchor, constant: -12),

            footer.leadingAnchor.constraint(equalTo: board.leadingAnchor),
            footer.trailingAnchor.constraint(equalTo: board.trailingAnchor),
            footer.bottomAnchor.constraint(equalTo: board.bottomAnchor),
            footer.heightAnchor.constraint(equalToConstant: 34),

            footerSep.topAnchor.constraint(equalTo: footer.topAnchor),
            footerSep.leadingAnchor.constraint(equalTo: footer.leadingAnchor),
            footerSep.trailingAnchor.constraint(equalTo: footer.trailingAnchor),
            footerSep.heightAnchor.constraint(equalToConstant: 1),

            footerStatus.leadingAnchor.constraint(equalTo: footer.leadingAnchor, constant: 14),
            footerStatus.centerYAnchor.constraint(equalTo: footer.centerYAnchor),
            hints.trailingAnchor.constraint(equalTo: footer.trailingAnchor, constant: -14),
            hints.centerYAnchor.constraint(equalTo: footer.centerYAnchor),
        ])

        board.onMove = { [weak self] dc, dr in self?.move(dCol: dc, dRow: dr) }
        board.onTab = { [weak self] reverse in self?.stepFlat(delta: reverse ? -1 : 1) }
        board.onNumber = { [weak self] num in self?.jumpToNumber(num) }
        board.onChoose = { [weak self] in self?.chooseSelected() }
        board.onEscape = { NSApp.terminate(nil) }

        select(col: 0, row: 0)
        positionWindow(window, defaultPos: "center")
        window.initialFirstResponder = board
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(board)
        NSApp.activate(ignoringOtherApps: true)
    }

    func select(col: Int, row: Int) {
        guard !columns.isEmpty else { return }
        let c = min(max(col, 0), columns.count - 1)
        guard !columns[c].isEmpty else { return }
        let r = min(max(row, 0), columns[c].count - 1)
        selCol = c
        selRow = r
        for (ci, cards) in columns.enumerated() {
            for (ri, card) in cards.enumerated() {
                card.setSelected(ci == selCol && ri == selRow)
            }
        }
        let a = columns[selCol][selRow].agent
        footerStatus.textColor = Brand.textSecondary
        footerStatus.stringValue = "Selected: \(a.session) · \(a.title) (\(a.state.rawValue))"
    }

    func move(dCol: Int, dRow: Int) {
        select(col: selCol + dCol, row: selRow + dRow)
    }

    func stepFlat(delta: Int) {
        let flat = columns.enumerated().flatMap { ci, cards in cards.indices.map { (ci, $0) } }
        guard let idx = flat.firstIndex(where: { $0.0 == selCol && $0.1 == selRow }) else { return }
        let next = (idx + delta + flat.count) % flat.count
        select(col: flat[next].0, row: flat[next].1)
    }

    func jumpToNumber(_ num: Int) {
        for (ci, cards) in columns.enumerated() {
            for (ri, card) in cards.enumerated() where card.agent.number == num {
                select(col: ci, row: ri)
                chooseSelected()
                return
            }
        }
    }

    func chooseSelected() {
        let a = columns[selCol][selRow].agent
        footerStatus.textColor = Brand.gold
        footerStatus.stringValue = "↗ Would jump to \(a.session) · \(a.title)  [\(a.state.rawValue)]"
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
