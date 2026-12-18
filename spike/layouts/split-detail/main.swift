// Horde Layout Prototype 4: Two-Pane Split Detail (compact grouped index + full inspector)
// Build & run:
//   swiftc -O -framework AppKit -o /tmp/horde-split-detail spike/layouts/split-detail/main.swift && /tmp/horde-split-detail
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
    static let crimsonWash   = NSColor.hex(0x8E1B1B, alpha: 0.20)
    static let gold          = NSColor.hex(0xD4A23A)
    static let goldWash      = NSColor.hex(0xD4A23A, alpha: 0.16)
    static let bg            = NSColor.hex(0x131111)
    static let sidebarBg     = NSColor.hex(0x181515)
    static let surface       = NSColor.hex(0x1F1C1B)
    static let border        = NSColor.hex(0x322C29)
    static let textPrimary   = NSColor.hex(0xF3EFEA)
    static let textSecondary = NSColor.hex(0xB0A9A0)
    static let textMuted     = NSColor.hex(0x706962)
    static let doneGreen     = NSColor.hex(0x4CC36B)
    static let workingBlue   = NSColor.hex(0x5CA4FF)
}

// MARK: - Sample Data

enum AgentState: String, CaseIterable {
    case blocked, done, working

    var headline: String {
        switch self {
        case .blocked: "BLOCKED — Waiting for your decision"
        case .done:    "DONE — Ready for review"
        case .working: "WORKING — Running in background"
        }
    }

    var sectionTitle: String { rawValue.uppercased() }

    var color: NSColor {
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
    let app: String
    let directory: String
    let paneId: String
}

let sampleAgents: [Agent] = [
    Agent(number: 1, session: "api",   title: "Auth token refresh",      state: .blocked,
          message: "Approve schema migration on users_tokens table? Adding non-null refresh_family_id column requires a brief lock on staging.",
          age: "2m",  app: "claude-code", directory: "~/dev/api",   paneId: "block:a1f8…02c1"),
    Agent(number: 2, session: "infra", title: "Terraform prod plan",     state: .blocked,
          message: "Confirm 3 destructive changes in eu-west-1? Plan wants to replace nat_gateway.primary and two route table associations.",
          age: "6m",  app: "claude-code", directory: "~/dev/infra", paneId: "block:b7e2…94d0"),
    Agent(number: 3, session: "tests", title: "Flaky checkout suite",    state: .done,
          message: "All 142 specs green; fixed clock race in CartSpec by injecting a deterministic monotonic clock into DiscountTimer.",
          age: "4m",  app: "claude-code", directory: "~/dev/tests", paneId: "block:c309…11a4"),
    Agent(number: 4, session: "docs",  title: "v2 API changelog",        state: .done,
          message: "Drafted migration guide and updated OpenAPI examples for cursor pagination and webhook signature headers.",
          age: "14m", app: "claude-code", directory: "~/dev/docs",  paneId: "block:d81a…55e7"),
    Agent(number: 5, session: "api",   title: "Rate limiter middleware", state: .working,
          message: "Running cargo test --workspace (38/52 passing)… verifying sliding-window burst behaviour under concurrent load.",
          age: "now", app: "claude-code", directory: "~/dev/api",   paneId: "block:e442…88b9"),
    Agent(number: 6, session: "infra", title: "Zero-downtime deploy",    state: .working,
          message: "Building arm64 container image for staging and running health-check smoke tests against green target group.",
          age: "1m",  app: "claude-code", directory: "~/dev/infra", paneId: "block:f910…37c3"),
]

enum ListItem {
    case header(AgentState, Int)
    case agent(Agent)
}

func buildListItems(_ agents: [Agent]) -> [ListItem] {
    var out: [ListItem] = []
    for state in AgentState.allCases {
        let group = agents.filter { $0.state == state }
        if !group.isEmpty {
            out.append(.header(state, group.count))
            out.append(contentsOf: group.map { .agent($0) })
        }
    }
    return out
}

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

// MARK: - Sidebar Table & Rows

final class SidebarRowView: NSTableRowView {
    var isBlocked = false
    var isHeader = false
    override var isEmphasized: Bool { get { false } set {} }

    override func drawBackground(in dirtyRect: NSRect) {
        if isHeader {
            Brand.sidebarBg.setFill()
            bounds.fill()
            return
        }
        if isBlocked && !isSelected {
            Brand.crimsonWash.setFill()
            bounds.fill()
            Brand.crimson.setFill()
            NSRect(x: 0, y: 0, width: 3, height: bounds.height).fill()
        } else {
            Brand.sidebarBg.setFill()
            bounds.fill()
        }
    }

    override func drawSelection(in dirtyRect: NSRect) {
        guard !isHeader else { return }
        Brand.goldWash.setFill()
        bounds.fill()
        Brand.gold.setFill()
        NSRect(x: 0, y: 0, width: 3.5, height: bounds.height).fill()
    }
}

final class SectionHeaderCell: NSTableCellView {
    let label = NSTextField(labelWithString: "")

    init() {
        super.init(frame: .zero)
        label.font = .systemFont(ofSize: 10, weight: .heavy)
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            label.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -3),
        ])
    }
    required init?(coder: NSCoder) { fatalError() }

    func configure(state: AgentState, count: Int) {
        label.stringValue = "\(state.sectionTitle)  ·  \(count)"
        label.textColor = state == .blocked ? Brand.crimsonBright : Brand.textMuted
    }
}

final class IndexAgentCell: NSTableCellView {
    let keycap = NSTextField(labelWithString: "")
    let glyph = NSImageView()
    let session = NSTextField(labelWithString: "")
    let age = NSTextField(labelWithString: "")
    let title = NSTextField(labelWithString: "")

    init() {
        super.init(frame: .zero)
        keycap.font = .monospacedSystemFont(ofSize: 9.5, weight: .bold)
        keycap.alignment = .center
        keycap.wantsLayer = true
        keycap.layer?.cornerRadius = 3

        session.font = .monospacedSystemFont(ofSize: 12, weight: .bold)
        age.font = .monospacedDigitSystemFont(ofSize: 10.5, weight: .medium)
        age.textColor = Brand.textMuted
        age.alignment = .right

        title.font = .systemFont(ofSize: 12, weight: .regular)
        title.textColor = Brand.textSecondary
        title.lineBreakMode = .byTruncatingTail

        let views: [NSView] = [keycap, glyph, session, age, title]
        views.forEach { $0.translatesAutoresizingMaskIntoConstraints = false; addSubview($0) }

        NSLayoutConstraint.activate([
            keycap.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            keycap.topAnchor.constraint(equalTo: topAnchor, constant: 7),
            keycap.widthAnchor.constraint(equalToConstant: 16),
            keycap.heightAnchor.constraint(equalToConstant: 15),

            glyph.leadingAnchor.constraint(equalTo: keycap.trailingAnchor, constant: 7),
            glyph.centerYAnchor.constraint(equalTo: keycap.centerYAnchor),
            glyph.widthAnchor.constraint(equalToConstant: 13),
            glyph.heightAnchor.constraint(equalToConstant: 13),

            session.leadingAnchor.constraint(equalTo: glyph.trailingAnchor, constant: 6),
            session.centerYAnchor.constraint(equalTo: keycap.centerYAnchor),

            age.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
            age.centerYAnchor.constraint(equalTo: keycap.centerYAnchor),

            title.leadingAnchor.constraint(equalTo: glyph.leadingAnchor),
            title.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
            title.topAnchor.constraint(equalTo: keycap.bottomAnchor, constant: 3),
        ])
    }
    required init?(coder: NSCoder) { fatalError() }

    func configure(agent: Agent, selected: Bool) {
        keycap.stringValue = "\(agent.number)"
        keycap.layer?.backgroundColor = selected ? Brand.gold.cgColor : Brand.surface.cgColor
        keycap.textColor = selected ? Brand.bg : (agent.state == .blocked ? Brand.gold : Brand.textMuted)

        let cfg = NSImage.SymbolConfiguration(pointSize: 11, weight: .bold)
        glyph.image = NSImage(systemSymbolName: agent.state.symbolName, accessibilityDescription: agent.state.rawValue)?
            .withSymbolConfiguration(cfg)
        glyph.contentTintColor = agent.state.color

        session.stringValue = agent.session
        session.textColor = selected ? Brand.gold : Brand.textPrimary
        age.stringValue = agent.age
        title.stringValue = agent.title
        title.textColor = selected ? Brand.textPrimary : Brand.textSecondary
    }
}

final class IndexTableView: NSTableView {
    var onMove: (Int) -> Void = { _ in }
    var onNumber: (Int) -> Void = { _ in }
    var onChoose: () -> Void = {}
    var onEscape: () -> Void = {}

    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 126: onMove(-1); return  // Up
        case 125: onMove(1); return   // Down
        case 36, 76: onChoose(); return
        case 53: onEscape(); return
        default: break
        }
        if let ch = event.charactersIgnoringModifiers {
            switch ch {
            case "k": onMove(-1); return
            case "j": onMove(1); return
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
final class AppDelegate: NSObject, NSApplicationDelegate, NSTableViewDataSource, NSTableViewDelegate {
    var window: NSWindow!
    let table = IndexTableView()
    let items: [ListItem] = buildListItems(sampleAgents)

    // Inspector widgets
    let stateBanner = NSView()
    let bannerIcon = NSImageView()
    let bannerHeadline = NSTextField(labelWithString: "")
    let bannerAge = NSTextField(labelWithString: "")
    let detailTitle = NSTextField(labelWithString: "")
    let detailSessionPill = NSTextField(labelWithString: "")
    let messageBody = NSTextField(wrappingLabelWithString: "")
    let metaSession = NSTextField(labelWithString: "")
    let metaPane = NSTextField(labelWithString: "")
    let metaApp = NSTextField(labelWithString: "")
    let metaDir = NSTextField(labelWithString: "")
    let jumpButton = NSButton(title: "⏎  Jump to Rex session", target: nil, action: nil)
    let actionFeedback = NSTextField(labelWithString: "")

    func applicationDidFinishLaunching(_ note: Notification) {
        buildMenu()
        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 780, height: 420),
            styleMask: [.titled, .closable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.appearance = NSAppearance(named: .darkAqua)
        window.title = "Horde — Split Detail"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.backgroundColor = Brand.bg
        window.isMovableByWindowBackground = true

        let root = NSView()
        root.wantsLayer = true
        root.layer?.backgroundColor = Brand.bg.cgColor
        window.contentView = root

        // Top bar
        let header = NSView()
        header.wantsLayer = true
        header.layer?.backgroundColor = Brand.sidebarBg.cgColor
        header.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(header)

        let shield = ShieldView()
        shield.translatesAutoresizingMaskIntoConstraints = false
        let wordmark = NSTextField(labelWithString: "HORDE")
        wordmark.font = .systemFont(ofSize: 13, weight: .heavy)
        wordmark.textColor = Brand.gold
        wordmark.translatesAutoresizingMaskIntoConstraints = false
        let subtitle = NSTextField(labelWithString: "SPLIT DETAIL")
        subtitle.font = .monospacedSystemFont(ofSize: 10, weight: .medium)
        subtitle.textColor = Brand.textMuted
        subtitle.translatesAutoresizingMaskIntoConstraints = false

        let blockedPill = NSTextField(labelWithString: "  2 blocked  ")
        blockedPill.font = .systemFont(ofSize: 11, weight: .bold)
        blockedPill.textColor = Brand.textPrimary
        blockedPill.wantsLayer = true
        blockedPill.layer?.backgroundColor = Brand.crimson.cgColor
        blockedPill.layer?.cornerRadius = 5
        blockedPill.translatesAutoresizingMaskIntoConstraints = false

        let totalLabel = NSTextField(labelWithString: "6 agents")
        totalLabel.font = .systemFont(ofSize: 11.5, weight: .medium)
        totalLabel.textColor = Brand.textSecondary
        totalLabel.translatesAutoresizingMaskIntoConstraints = false

        let headerSep = NSView()
        headerSep.wantsLayer = true
        headerSep.layer?.backgroundColor = Brand.border.cgColor
        headerSep.translatesAutoresizingMaskIntoConstraints = false

        [shield, wordmark, subtitle, blockedPill, totalLabel, headerSep].forEach { header.addSubview($0) }

        // Left sidebar
        let col = NSTableColumn(identifier: .init("index"))
        col.resizingMask = .autoresizingMask
        table.addTableColumn(col)
        table.headerView = nil
        table.intercellSpacing = .zero
        table.backgroundColor = Brand.sidebarBg
        table.style = .plain
        table.focusRingType = .none
        table.dataSource = self
        table.delegate = self
        table.target = self
        table.doubleAction = #selector(rowDoubleClicked)
        table.onMove = { [weak self] delta in self?.moveAgentSelection(by: delta) }
        table.onNumber = { [weak self] n in self?.jumpToNumber(n) }
        table.onChoose = { [weak self] in self?.chooseSelected() }
        table.onEscape = { NSApp.terminate(nil) }

        let scroll = NSScrollView()
        scroll.documentView = table
        scroll.hasVerticalScroller = true
        scroll.drawsBackground = true
        scroll.backgroundColor = Brand.sidebarBg
        scroll.borderType = .noBorder
        scroll.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(scroll)

        let vSep = NSView()
        vSep.wantsLayer = true
        vSep.layer?.backgroundColor = Brand.border.cgColor
        vSep.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(vSep)

        // Right inspector pane
        let detail = NSView()
        detail.wantsLayer = true
        detail.layer?.backgroundColor = Brand.bg.cgColor
        detail.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(detail)

        stateBanner.wantsLayer = true
        stateBanner.layer?.cornerRadius = 8
        stateBanner.translatesAutoresizingMaskIntoConstraints = false

        bannerIcon.translatesAutoresizingMaskIntoConstraints = false
        bannerHeadline.font = .systemFont(ofSize: 11.5, weight: .heavy)
        bannerHeadline.translatesAutoresizingMaskIntoConstraints = false
        bannerAge.font = .monospacedDigitSystemFont(ofSize: 11, weight: .medium)
        bannerAge.translatesAutoresizingMaskIntoConstraints = false
        [bannerIcon, bannerHeadline, bannerAge].forEach { stateBanner.addSubview($0) }

        detailTitle.font = .systemFont(ofSize: 19, weight: .bold)
        detailTitle.textColor = Brand.textPrimary
        detailTitle.lineBreakMode = .byTruncatingTail
        detailTitle.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        detailTitle.translatesAutoresizingMaskIntoConstraints = false

        detailSessionPill.font = .monospacedSystemFont(ofSize: 11.5, weight: .bold)
        detailSessionPill.textColor = Brand.gold
        detailSessionPill.alignment = .center
        detailSessionPill.setContentCompressionResistancePriority(.required, for: .horizontal)
        detailSessionPill.wantsLayer = true
        detailSessionPill.layer?.backgroundColor = Brand.goldWash.cgColor
        detailSessionPill.layer?.cornerRadius = 4
        detailSessionPill.layer?.borderWidth = 1
        detailSessionPill.layer?.borderColor = Brand.gold.withAlphaComponent(0.5).cgColor
        detailSessionPill.translatesAutoresizingMaskIntoConstraints = false

        let msgCard = NSView()
        msgCard.wantsLayer = true
        msgCard.layer?.backgroundColor = Brand.surface.cgColor
        msgCard.layer?.cornerRadius = 9
        msgCard.layer?.borderWidth = 1
        msgCard.layer?.borderColor = Brand.border.cgColor
        msgCard.translatesAutoresizingMaskIntoConstraints = false

        let msgHeader = NSTextField(labelWithString: "LATEST STATUS MESSAGE")
        msgHeader.font = .systemFont(ofSize: 10, weight: .bold)
        msgHeader.textColor = Brand.textMuted
        msgHeader.translatesAutoresizingMaskIntoConstraints = false

        messageBody.font = .systemFont(ofSize: 13.5, weight: .regular)
        messageBody.textColor = Brand.textPrimary
        messageBody.maximumNumberOfLines = 4
        messageBody.translatesAutoresizingMaskIntoConstraints = false
        [msgHeader, messageBody].forEach { msgCard.addSubview($0) }

        // Metadata grid
        let metaGrid = NSGridView(views: [
            [metaKey("Session"), metaSession, metaKey("Agent"), metaApp],
            [metaKey("Pane"),    metaPane,    metaKey("Directory"), metaDir],
        ])
        metaGrid.rowSpacing = 8
        metaGrid.columnSpacing = 12
        metaGrid.translatesAutoresizingMaskIntoConstraints = false
        [metaSession, metaPane, metaApp, metaDir].forEach {
            $0.font = .monospacedSystemFont(ofSize: 11.5, weight: .medium)
            $0.textColor = Brand.textSecondary
        }

        // Action row
        jumpButton.target = self
        jumpButton.action = #selector(jumpClicked)
        jumpButton.isBordered = false
        jumpButton.wantsLayer = true
        jumpButton.layer?.backgroundColor = Brand.gold.cgColor
        jumpButton.layer?.cornerRadius = 7
        jumpButton.attributedTitle = NSAttributedString(string: "⏎  Jump to Rex session", attributes: [
            .font: NSFont.systemFont(ofSize: 12.5, weight: .bold),
            .foregroundColor: Brand.bg,
        ])
        jumpButton.translatesAutoresizingMaskIntoConstraints = false

        actionFeedback.font = .systemFont(ofSize: 11.5, weight: .medium)
        actionFeedback.textColor = Brand.textMuted
        actionFeedback.lineBreakMode = .byTruncatingTail
        actionFeedback.translatesAutoresizingMaskIntoConstraints = false

        let keyHints = NSTextField(labelWithString: "↑↓/jk browse · 1-6 jump · ⏎ open · Esc quit")
        keyHints.font = .monospacedSystemFont(ofSize: 10, weight: .regular)
        keyHints.textColor = Brand.textMuted
        keyHints.translatesAutoresizingMaskIntoConstraints = false

        [stateBanner, detailTitle, detailSessionPill, msgCard, metaGrid, jumpButton, actionFeedback, keyHints]
            .forEach { detail.addSubview($0) }

        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: root.topAnchor),
            header.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            header.heightAnchor.constraint(equalToConstant: 46),

            shield.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 76),
            shield.centerYAnchor.constraint(equalTo: header.centerYAnchor, constant: 1),
            wordmark.leadingAnchor.constraint(equalTo: shield.trailingAnchor, constant: 7),
            wordmark.centerYAnchor.constraint(equalTo: header.centerYAnchor, constant: 1),
            subtitle.leadingAnchor.constraint(equalTo: wordmark.trailingAnchor, constant: 8),
            subtitle.centerYAnchor.constraint(equalTo: header.centerYAnchor, constant: 1.5),

            blockedPill.trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -14),
            blockedPill.centerYAnchor.constraint(equalTo: header.centerYAnchor, constant: 1),
            blockedPill.heightAnchor.constraint(equalToConstant: 20),
            totalLabel.trailingAnchor.constraint(equalTo: blockedPill.leadingAnchor, constant: -10),
            totalLabel.centerYAnchor.constraint(equalTo: header.centerYAnchor, constant: 1),

            headerSep.leadingAnchor.constraint(equalTo: header.leadingAnchor),
            headerSep.trailingAnchor.constraint(equalTo: header.trailingAnchor),
            headerSep.bottomAnchor.constraint(equalTo: header.bottomAnchor),
            headerSep.heightAnchor.constraint(equalToConstant: 1),

            scroll.topAnchor.constraint(equalTo: header.bottomAnchor),
            scroll.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            scroll.bottomAnchor.constraint(equalTo: root.bottomAnchor),
            scroll.widthAnchor.constraint(equalToConstant: 276),

            vSep.topAnchor.constraint(equalTo: header.bottomAnchor),
            vSep.leadingAnchor.constraint(equalTo: scroll.trailingAnchor),
            vSep.bottomAnchor.constraint(equalTo: root.bottomAnchor),
            vSep.widthAnchor.constraint(equalToConstant: 1),

            detail.topAnchor.constraint(equalTo: header.bottomAnchor),
            detail.leadingAnchor.constraint(equalTo: vSep.trailingAnchor),
            detail.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            detail.bottomAnchor.constraint(equalTo: root.bottomAnchor),

            stateBanner.topAnchor.constraint(equalTo: detail.topAnchor, constant: 16),
            stateBanner.leadingAnchor.constraint(equalTo: detail.leadingAnchor, constant: 18),
            stateBanner.trailingAnchor.constraint(equalTo: detail.trailingAnchor, constant: -18),
            stateBanner.heightAnchor.constraint(equalToConstant: 36),

            bannerIcon.leadingAnchor.constraint(equalTo: stateBanner.leadingAnchor, constant: 12),
            bannerIcon.centerYAnchor.constraint(equalTo: stateBanner.centerYAnchor),
            bannerIcon.widthAnchor.constraint(equalToConstant: 14),
            bannerIcon.heightAnchor.constraint(equalToConstant: 14),
            bannerHeadline.leadingAnchor.constraint(equalTo: bannerIcon.trailingAnchor, constant: 8),
            bannerHeadline.centerYAnchor.constraint(equalTo: stateBanner.centerYAnchor),
            bannerAge.trailingAnchor.constraint(equalTo: stateBanner.trailingAnchor, constant: -12),
            bannerAge.centerYAnchor.constraint(equalTo: stateBanner.centerYAnchor),

            detailTitle.topAnchor.constraint(equalTo: stateBanner.bottomAnchor, constant: 16),
            detailTitle.leadingAnchor.constraint(equalTo: detail.leadingAnchor, constant: 18),
            detailTitle.trailingAnchor.constraint(lessThanOrEqualTo: detailSessionPill.leadingAnchor, constant: -10),

            detailSessionPill.trailingAnchor.constraint(equalTo: detail.trailingAnchor, constant: -18),
            detailSessionPill.centerYAnchor.constraint(equalTo: detailTitle.centerYAnchor),
            detailSessionPill.heightAnchor.constraint(equalToConstant: 22),

            msgCard.topAnchor.constraint(equalTo: detailTitle.bottomAnchor, constant: 14),
            msgCard.leadingAnchor.constraint(equalTo: detail.leadingAnchor, constant: 18),
            msgCard.trailingAnchor.constraint(equalTo: detail.trailingAnchor, constant: -18),

            msgHeader.topAnchor.constraint(equalTo: msgCard.topAnchor, constant: 10),
            msgHeader.leadingAnchor.constraint(equalTo: msgCard.leadingAnchor, constant: 12),
            messageBody.topAnchor.constraint(equalTo: msgHeader.bottomAnchor, constant: 6),
            messageBody.leadingAnchor.constraint(equalTo: msgCard.leadingAnchor, constant: 12),
            messageBody.trailingAnchor.constraint(equalTo: msgCard.trailingAnchor, constant: -12),
            messageBody.bottomAnchor.constraint(equalTo: msgCard.bottomAnchor, constant: -12),

            metaGrid.topAnchor.constraint(equalTo: msgCard.bottomAnchor, constant: 16),
            metaGrid.leadingAnchor.constraint(equalTo: detail.leadingAnchor, constant: 20),
            metaGrid.trailingAnchor.constraint(lessThanOrEqualTo: detail.trailingAnchor, constant: -18),

            jumpButton.leadingAnchor.constraint(equalTo: detail.leadingAnchor, constant: 18),
            jumpButton.bottomAnchor.constraint(equalTo: keyHints.topAnchor, constant: -10),
            jumpButton.widthAnchor.constraint(equalToConstant: 182),
            jumpButton.heightAnchor.constraint(equalToConstant: 32),

            actionFeedback.leadingAnchor.constraint(equalTo: jumpButton.trailingAnchor, constant: 12),
            actionFeedback.trailingAnchor.constraint(equalTo: detail.trailingAnchor, constant: -18),
            actionFeedback.centerYAnchor.constraint(equalTo: jumpButton.centerYAnchor),

            keyHints.leadingAnchor.constraint(equalTo: detail.leadingAnchor, constant: 18),
            keyHints.bottomAnchor.constraint(equalTo: detail.bottomAnchor, constant: -12),
        ])

        table.reloadData()
        if let first = items.firstIndex(where: { if case .agent = $0 { return true }; return false }) {
            table.selectRowIndexes([first], byExtendingSelection: false)
            updateInspector()
        }

        positionWindow(window, defaultPos: "center")
        window.initialFirstResponder = table
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(table)
        NSApp.activate(ignoringOtherApps: true)
    }

    func metaKey(_ text: String) -> NSTextField {
        let f = NSTextField(labelWithString: text)
        f.font = .systemFont(ofSize: 11, weight: .semibold)
        f.textColor = Brand.textMuted
        return f
    }

    func numberOfRows(in tableView: NSTableView) -> Int { items.count }

    func tableView(_ tableView: NSTableView, heightOfRow row: Int) -> CGFloat {
        switch items[row] {
        case .header: 26
        case .agent:  48
        }
    }

    func tableView(_ tableView: NSTableView, shouldSelectRow row: Int) -> Bool {
        if case .agent = items[row] { return true }
        return false
    }

    func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? {
        let rv = SidebarRowView()
        switch items[row] {
        case .header: rv.isHeader = true
        case .agent(let a): rv.isBlocked = a.state == .blocked
        }
        return rv
    }

    func tableView(_ tableView: NSTableView, viewFor column: NSTableColumn?, row: Int) -> NSView? {
        switch items[row] {
        case .header(let state, let count):
            let id = NSUserInterfaceItemIdentifier("secHdr")
            let v = tableView.makeView(withIdentifier: id, owner: nil) as? SectionHeaderCell ?? {
                let c = SectionHeaderCell(); c.identifier = id; return c
            }()
            v.configure(state: state, count: count)
            return v
        case .agent(let agent):
            let id = NSUserInterfaceItemIdentifier("idxCell")
            let v = tableView.makeView(withIdentifier: id, owner: nil) as? IndexAgentCell ?? {
                let c = IndexAgentCell(); c.identifier = id; return c
            }()
            v.configure(agent: agent, selected: row == tableView.selectedRow)
            return v
        }
    }

    func tableViewSelectionDidChange(_ notification: Notification) {
        updateInspector()
    }

    var selectedAgent: Agent? {
        let r = table.selectedRow
        guard r >= 0 && r < items.count else { return nil }
        if case .agent(let a) = items[r] { return a }
        return nil
    }

    func moveAgentSelection(by delta: Int) {
        let agentRows = items.indices.filter { if case .agent = items[$0] { return true }; return false }
        guard !agentRows.isEmpty else { return }
        let curPos = agentRows.firstIndex(of: table.selectedRow) ?? 0
        let nextPos = min(max(curPos + delta, 0), agentRows.count - 1)
        let targetRow = agentRows[nextPos]
        table.selectRowIndexes([targetRow], byExtendingSelection: false)
        table.scrollRowToVisible(targetRow)
    }

    func jumpToNumber(_ num: Int) {
        for (idx, item) in items.enumerated() {
            if case .agent(let a) = item, a.number == num {
                table.selectRowIndexes([idx], byExtendingSelection: false)
                table.scrollRowToVisible(idx)
                chooseSelected()
                return
            }
        }
    }

    func updateInspector() {
        for (row, item) in items.enumerated() {
            if case .agent(let a) = item,
               let cell = table.view(atColumn: 0, row: row, makeIfNecessary: false) as? IndexAgentCell {
                cell.configure(agent: a, selected: row == table.selectedRow)
            }
        }
        guard let a = selectedAgent else { return }
        let cfg = NSImage.SymbolConfiguration(pointSize: 13, weight: .bold)
        bannerIcon.image = NSImage(systemSymbolName: a.state.symbolName, accessibilityDescription: a.state.rawValue)?
            .withSymbolConfiguration(cfg)
        if a.state == .blocked {
            stateBanner.layer?.backgroundColor = Brand.crimson.cgColor
            bannerIcon.contentTintColor = Brand.gold
            bannerHeadline.textColor = Brand.textPrimary
            bannerAge.textColor = Brand.textPrimary.withAlphaComponent(0.85)
        } else {
            stateBanner.layer?.backgroundColor = a.state.color.withAlphaComponent(0.16).cgColor
            bannerIcon.contentTintColor = a.state.color
            bannerHeadline.textColor = a.state.color
            bannerAge.textColor = Brand.textSecondary
        }
        bannerHeadline.stringValue = a.state.headline
        bannerAge.stringValue = "Updated \(a.age)"

        detailTitle.stringValue = a.title
        detailSessionPill.stringValue = "  \(a.session)  "
        messageBody.stringValue = a.message
        metaSession.stringValue = a.session
        metaPane.stringValue = a.paneId
        metaApp.stringValue = a.app
        metaDir.stringValue = a.directory
        actionFeedback.textColor = Brand.textMuted
        actionFeedback.stringValue = "Press Return or double-click"
    }

    @objc func rowDoubleClicked() { chooseSelected() }
    @objc func jumpClicked() {
        chooseSelected()
        window.makeFirstResponder(table)
    }

    func chooseSelected() {
        guard let a = selectedAgent else { return }
        actionFeedback.textColor = Brand.gold
        actionFeedback.stringValue = "↗ Would jump to \(a.session) · \(a.title)"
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
