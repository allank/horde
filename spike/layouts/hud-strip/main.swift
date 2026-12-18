// Horde Layout Prototype 3: Compact HUD Strip (borderless horizontal Cmd-Tab style switcher)
// Build & run:
//   swiftc -O -framework AppKit -o /tmp/horde-hud-strip spike/layouts/hud-strip/main.swift && /tmp/horde-hud-strip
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
    static let crimsonChipBg = NSColor.hex(0x271515)
    static let gold          = NSColor.hex(0xD4A23A)
    static let goldChipBg    = NSColor.hex(0x2C2416)
    static let panelBg       = NSColor.hex(0x141212, alpha: 0.96)
    static let tickerBg      = NSColor.hex(0x1C1918)
    static let chipBg        = NSColor.hex(0x201D1C)
    static let border        = NSColor.hex(0x362F2B)
    static let textPrimary   = NSColor.hex(0xF5F1EC)
    static let textSecondary = NSColor.hex(0xB1AAA2)
    static let textMuted     = NSColor.hex(0x706962)
    static let doneGreen     = NSColor.hex(0x4CC36B)
    static let workingBlue   = NSColor.hex(0x5CA4FF)
}

// MARK: - Sample Data

enum AgentState: String {
    case blocked, done, working

    var accent: NSColor {
        switch self {
        case .blocked: Brand.crimson
        case .done:    Brand.doneGreen
        case .working: Brand.workingBlue
        }
    }

    var textColor: NSColor {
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

// MARK: - Borderless Key Window

final class HUDWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

// MARK: - Heraldic Mini Shield

final class ShieldView: NSView {
    override var intrinsicContentSize: NSSize { NSSize(width: 24, height: 26) }
    override func draw(_ dirtyRect: NSRect) {
        let w = bounds.width, h = bounds.height
        let shield = NSBezierPath()
        shield.move(to: NSPoint(x: w * 0.5, y: 1.5))
        shield.curve(to: NSPoint(x: 2, y: h * 0.55),
                     controlPoint1: NSPoint(x: w * 0.14, y: h * 0.2),
                     controlPoint2: NSPoint(x: 2, y: h * 0.36))
        shield.line(to: NSPoint(x: 2, y: h * 0.86))
        shield.line(to: NSPoint(x: w * 0.5, y: h - 1.5))
        shield.line(to: NSPoint(x: w - 2, y: h * 0.86))
        shield.line(to: NSPoint(x: w - 2, y: h * 0.55))
        shield.curve(to: NSPoint(x: w * 0.5, y: 1.5),
                     controlPoint1: NSPoint(x: w - 2, y: h * 0.36),
                     controlPoint2: NSPoint(x: w * 0.86, y: h * 0.2))
        shield.close()

        Brand.crimson.setFill()
        shield.fill()
        Brand.gold.setStroke()
        shield.lineWidth = 1.8
        shield.stroke()

        Brand.gold.setStroke()
        for dx: CGFloat in [0.0, 4.8] {
            let chev = NSBezierPath()
            chev.move(to: NSPoint(x: w * 0.29 + dx, y: h * 0.68))
            chev.line(to: NSPoint(x: w * 0.48 + dx, y: h * 0.50))
            chev.line(to: NSPoint(x: w * 0.29 + dx, y: h * 0.32))
            chev.lineWidth = 1.8
            chev.lineCapStyle = .round
            chev.stroke()
        }
    }
}

// MARK: - Horizontal Agent Tile

final class ChipView: NSView {
    let agent: Agent
    let index: Int
    var onClick: () -> Void = {}

    private let topBar = NSView()
    private let keycap = NSTextField(labelWithString: "")
    private let icon = NSImageView()
    private let ageLabel = NSTextField(labelWithString: "")
    private let sessionLabel = NSTextField(labelWithString: "")
    private let titleLabel = NSTextField(labelWithString: "")

    init(agent: Agent, index: Int) {
        self.agent = agent
        self.index = index
        super.init(frame: .zero)
        wantsLayer = true
        layer?.cornerRadius = 9
        layer?.masksToBounds = true

        topBar.wantsLayer = true
        topBar.layer?.backgroundColor = agent.state.accent.cgColor

        keycap.stringValue = "\(index + 1)"
        keycap.font = .monospacedSystemFont(ofSize: 10, weight: .bold)
        keycap.alignment = .center
        keycap.wantsLayer = true
        keycap.layer?.cornerRadius = 3.5

        let cfg = NSImage.SymbolConfiguration(pointSize: 11, weight: .bold)
        icon.image = NSImage(systemSymbolName: agent.state.symbolName, accessibilityDescription: agent.state.rawValue)?
            .withSymbolConfiguration(cfg)
        icon.contentTintColor = agent.state.textColor

        ageLabel.stringValue = agent.age
        ageLabel.font = .monospacedDigitSystemFont(ofSize: 10.5, weight: .medium)
        ageLabel.textColor = Brand.textMuted

        sessionLabel.stringValue = agent.session
        sessionLabel.font = .monospacedSystemFont(ofSize: 13, weight: .bold)
        sessionLabel.textColor = Brand.textPrimary

        titleLabel.stringValue = agent.title
        titleLabel.font = .systemFont(ofSize: 11, weight: .regular)
        titleLabel.textColor = Brand.textSecondary
        titleLabel.lineBreakMode = .byTruncatingTail

        let views: [NSView] = [topBar, keycap, icon, ageLabel, sessionLabel, titleLabel]
        views.forEach { $0.translatesAutoresizingMaskIntoConstraints = false; addSubview($0) }

        NSLayoutConstraint.activate([
            heightAnchor.constraint(equalToConstant: 74),

            topBar.topAnchor.constraint(equalTo: topAnchor),
            topBar.leadingAnchor.constraint(equalTo: leadingAnchor),
            topBar.trailingAnchor.constraint(equalTo: trailingAnchor),
            topBar.heightAnchor.constraint(equalToConstant: 3),

            keycap.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            keycap.topAnchor.constraint(equalTo: topBar.bottomAnchor, constant: 8),
            keycap.widthAnchor.constraint(equalToConstant: 16),
            keycap.heightAnchor.constraint(equalToConstant: 15),

            icon.leadingAnchor.constraint(equalTo: keycap.trailingAnchor, constant: 6),
            icon.centerYAnchor.constraint(equalTo: keycap.centerYAnchor),
            icon.widthAnchor.constraint(equalToConstant: 13),
            icon.heightAnchor.constraint(equalToConstant: 13),

            ageLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            ageLabel.centerYAnchor.constraint(equalTo: keycap.centerYAnchor),

            sessionLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 9),
            sessionLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            sessionLabel.topAnchor.constraint(equalTo: keycap.bottomAnchor, constant: 6),

            titleLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 9),
            titleLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            titleLabel.topAnchor.constraint(equalTo: sessionLabel.bottomAnchor, constant: 2),
        ])

        setSelected(false)
    }

    required init?(coder: NSCoder) { fatalError() }

    func setSelected(_ selected: Bool) {
        if selected {
            layer?.backgroundColor = Brand.goldChipBg.cgColor
            layer?.borderColor = Brand.gold.cgColor
            layer?.borderWidth = 2
            keycap.layer?.backgroundColor = Brand.gold.cgColor
            keycap.textColor = Brand.panelBg
            sessionLabel.textColor = Brand.gold
            titleLabel.textColor = Brand.textPrimary
        } else {
            layer?.backgroundColor = (agent.state == .blocked ? Brand.crimsonChipBg : Brand.chipBg).cgColor
            layer?.borderColor = (agent.state == .blocked ? Brand.crimson.withAlphaComponent(0.75) : Brand.border).cgColor
            layer?.borderWidth = 1
            keycap.layer?.backgroundColor = Brand.tickerBg.cgColor
            keycap.textColor = agent.state == .blocked ? Brand.gold : Brand.textMuted
            sessionLabel.textColor = Brand.textPrimary
            titleLabel.textColor = Brand.textSecondary
        }
    }

    override func mouseDown(with event: NSEvent) { onClick() }
}

// MARK: - Strip Root View

final class StripView: NSView {
    var onMove: (Int) -> Void = { _ in }
    var onNumber: (Int) -> Void = { _ in }
    var onChoose: () -> Void = {}
    var onEscape: () -> Void = {}

    override var acceptsFirstResponder: Bool { true }

    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 123, 126: onMove(-1); return  // Left / Up
        case 124, 125: onMove(1); return   // Right / Down
        case 48: onMove(event.modifierFlags.contains(.shift) ? -1 : 1); return
        case 36, 76: onChoose(); return
        case 53: onEscape(); return
        default: break
        }
        if let ch = event.charactersIgnoringModifiers {
            switch ch {
            case "h", "k": onMove(-1); return
            case "l", "j": onMove(1); return
            case "1"..."9":
                if let n = Int(ch) { onNumber(n); return }
            default: break
            }
        }
        super.keyDown(with: event)
    }
}

// MARK: - Window Positioning Helper

func positionWindow(_ window: NSWindow, defaultPos: String = "top-center") {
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
    case "bottom-center":
        window.setFrameOrigin(NSPoint(x: screen.midX - f.width / 2, y: screen.minY + pad + 12))
    case "top-center":
        window.setFrameOrigin(NSPoint(x: screen.midX - f.width / 2, y: screen.maxY - f.height - pad))
    default:
        window.center()
    }
}

// MARK: - App Delegate

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    var window: HUDWindow!
    let strip = StripView()
    var chips: [ChipView] = []
    var selectedIndex = 0

    let statePill = NSTextField(labelWithString: "")
    let tickerText = NSTextField(labelWithString: "")

    func applicationDidFinishLaunching(_ note: Notification) {
        buildMenu()
        window = HUDWindow(
            contentRect: NSRect(x: 0, y: 0, width: 920, height: 136),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        window.appearance = NSAppearance(named: .darkAqua)
        window.title = "Horde — HUD Strip"
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        window.level = .floating
        window.isMovableByWindowBackground = true

        strip.wantsLayer = true
        strip.layer?.backgroundColor = Brand.panelBg.cgColor
        strip.layer?.cornerRadius = 14
        strip.layer?.borderWidth = 1.25
        strip.layer?.borderColor = Brand.gold.withAlphaComponent(0.45).cgColor
        strip.layer?.masksToBounds = true
        window.contentView = strip

        // Left brand anchor
        let brandBox = NSView()
        brandBox.wantsLayer = true
        brandBox.layer?.backgroundColor = Brand.crimson.withAlphaComponent(0.24).cgColor
        brandBox.layer?.cornerRadius = 9
        brandBox.layer?.borderWidth = 1
        brandBox.layer?.borderColor = Brand.crimson.cgColor
        brandBox.translatesAutoresizingMaskIntoConstraints = false
        strip.addSubview(brandBox)

        let shield = ShieldView()
        shield.translatesAutoresizingMaskIntoConstraints = false
        let blockedCount = sampleAgents.filter { $0.state == .blocked }.count
        let alertBadge = NSTextField(labelWithString: "\(blockedCount) blocked")
        alertBadge.font = .systemFont(ofSize: 9.5, weight: .heavy)
        alertBadge.textColor = Brand.gold
        alertBadge.alignment = .center
        alertBadge.translatesAutoresizingMaskIntoConstraints = false

        let hudTag = NSTextField(labelWithString: "HUD STRIP")
        hudTag.font = .monospacedSystemFont(ofSize: 8.5, weight: .semibold)
        hudTag.textColor = Brand.textMuted
        hudTag.alignment = .center
        hudTag.translatesAutoresizingMaskIntoConstraints = false

        [shield, alertBadge, hudTag].forEach { brandBox.addSubview($0) }

        // Chips row
        let chipsStack = NSStackView()
        chipsStack.orientation = .horizontal
        chipsStack.distribution = .fillEqually
        chipsStack.spacing = 8
        chipsStack.translatesAutoresizingMaskIntoConstraints = false
        strip.addSubview(chipsStack)

        for (i, a) in sampleAgents.enumerated() {
            let chip = ChipView(agent: a, index: i)
            chip.translatesAutoresizingMaskIntoConstraints = false
            chip.onClick = { [weak self] in
                self?.select(i)
                self?.chooseSelected()
            }
            chipsStack.addArrangedSubview(chip)
            chips.append(chip)
        }

        // Bottom ticker
        let ticker = NSView()
        ticker.wantsLayer = true
        ticker.layer?.backgroundColor = Brand.tickerBg.cgColor
        ticker.translatesAutoresizingMaskIntoConstraints = false
        strip.addSubview(ticker)

        let tickerSep = NSView()
        tickerSep.wantsLayer = true
        tickerSep.layer?.backgroundColor = Brand.border.cgColor
        tickerSep.translatesAutoresizingMaskIntoConstraints = false

        statePill.font = .monospacedSystemFont(ofSize: 9.5, weight: .bold)
        statePill.alignment = .center
        statePill.wantsLayer = true
        statePill.layer?.cornerRadius = 4
        statePill.translatesAutoresizingMaskIntoConstraints = false

        tickerText.font = .systemFont(ofSize: 12, weight: .medium)
        tickerText.textColor = Brand.textPrimary
        tickerText.lineBreakMode = .byTruncatingTail
        tickerText.translatesAutoresizingMaskIntoConstraints = false

        let hints = NSTextField(labelWithString: "←→/hl move · 1-6 jump · ⏎ select · Esc quit")
        hints.font = .monospacedSystemFont(ofSize: 10, weight: .regular)
        hints.textColor = Brand.textMuted
        hints.setContentCompressionResistancePriority(.required, for: .horizontal)
        hints.translatesAutoresizingMaskIntoConstraints = false

        [tickerSep, statePill, tickerText, hints].forEach { ticker.addSubview($0) }

        NSLayoutConstraint.activate([
            brandBox.leadingAnchor.constraint(equalTo: strip.leadingAnchor, constant: 12),
            brandBox.topAnchor.constraint(equalTo: strip.topAnchor, constant: 12),
            brandBox.widthAnchor.constraint(equalToConstant: 72),
            brandBox.heightAnchor.constraint(equalToConstant: 74),

            shield.centerXAnchor.constraint(equalTo: brandBox.centerXAnchor),
            shield.topAnchor.constraint(equalTo: brandBox.topAnchor, constant: 10),
            alertBadge.centerXAnchor.constraint(equalTo: brandBox.centerXAnchor),
            alertBadge.topAnchor.constraint(equalTo: shield.bottomAnchor, constant: 6),
            hudTag.centerXAnchor.constraint(equalTo: brandBox.centerXAnchor),
            hudTag.topAnchor.constraint(equalTo: alertBadge.bottomAnchor, constant: 2),

            chipsStack.leadingAnchor.constraint(equalTo: brandBox.trailingAnchor, constant: 10),
            chipsStack.trailingAnchor.constraint(equalTo: strip.trailingAnchor, constant: -12),
            chipsStack.topAnchor.constraint(equalTo: strip.topAnchor, constant: 12),

            ticker.leadingAnchor.constraint(equalTo: strip.leadingAnchor),
            ticker.trailingAnchor.constraint(equalTo: strip.trailingAnchor),
            ticker.bottomAnchor.constraint(equalTo: strip.bottomAnchor),
            ticker.heightAnchor.constraint(equalToConstant: 38),

            tickerSep.topAnchor.constraint(equalTo: ticker.topAnchor),
            tickerSep.leadingAnchor.constraint(equalTo: ticker.leadingAnchor),
            tickerSep.trailingAnchor.constraint(equalTo: ticker.trailingAnchor),
            tickerSep.heightAnchor.constraint(equalToConstant: 1),

            statePill.leadingAnchor.constraint(equalTo: ticker.leadingAnchor, constant: 14),
            statePill.centerYAnchor.constraint(equalTo: ticker.centerYAnchor),
            statePill.widthAnchor.constraint(equalToConstant: 66),
            statePill.heightAnchor.constraint(equalToConstant: 18),

            tickerText.leadingAnchor.constraint(equalTo: statePill.trailingAnchor, constant: 10),
            tickerText.centerYAnchor.constraint(equalTo: ticker.centerYAnchor),
            tickerText.trailingAnchor.constraint(lessThanOrEqualTo: hints.leadingAnchor, constant: -12),

            hints.trailingAnchor.constraint(equalTo: ticker.trailingAnchor, constant: -14),
            hints.centerYAnchor.constraint(equalTo: ticker.centerYAnchor),
        ])

        strip.onMove = { [weak self] d in self?.move(by: d) }
        strip.onNumber = { [weak self] n in
            guard let self, n >= 1, n <= self.chips.count else { return }
            self.select(n - 1)
            self.chooseSelected()
        }
        strip.onChoose = { [weak self] in self?.chooseSelected() }
        strip.onEscape = { NSApp.terminate(nil) }

        select(0)
        positionWindow(window, defaultPos: "top-center")
        window.initialFirstResponder = strip
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(strip)
        NSApp.activate(ignoringOtherApps: true)
    }

    func move(by delta: Int) {
        guard !chips.isEmpty else { return }
        let next = (selectedIndex + delta + chips.count) % chips.count
        select(next)
    }

    func select(_ idx: Int) {
        selectedIndex = idx
        for (i, chip) in chips.enumerated() { chip.setSelected(i == idx) }
        let a = sampleAgents[idx]
        statePill.stringValue = a.state.rawValue.uppercased()
        statePill.layer?.backgroundColor = (a.state == .blocked ? Brand.crimson : a.state.accent.withAlphaComponent(0.22)).cgColor
        statePill.textColor = a.state == .blocked ? Brand.textPrimary : a.state.textColor
        tickerText.textColor = Brand.textPrimary
        tickerText.stringValue = "\(a.session) · \(a.title) — \(a.message)"
    }

    func chooseSelected() {
        let a = sampleAgents[selectedIndex]
        tickerText.textColor = Brand.gold
        tickerText.stringValue = "↗ Would jump to \(a.session) · \(a.title)  [\(a.state.rawValue)]"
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
