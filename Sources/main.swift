// Horde: lists Rex agents by state. Shown from OmniWM scratchpad 3 on Hyper+A (ADR 0006).
import AppKit

/// Table that turns Return and Escape into actions; arrows are native.
final class ListView: NSTableView {
    var onChoose: (Int) -> Void = { _ in }
    var onEscape: () -> Void = {}
    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 36, 76: onChoose(selectedRow)   // Return, keypad Enter
        case 53: onEscape()                  // Escape
        default: super.keyDown(with: event)
        }
    }
}

extension AgentState {
    var symbol: (name: String, color: NSColor) {
        switch self {
        case .blocked: ("exclamationmark.circle.fill", .systemOrange)
        case .error: ("xmark.octagon.fill", .systemRed)
        case .done: ("checkmark.circle.fill", .systemGreen)
        case .working: ("circle.dotted.circle", .systemBlue)
        case .idle: ("moon.zzz", .secondaryLabelColor)
        }
    }
}

/// Two lines: glyph, session label, pane title and age; then the message (docs/design.md, View).
final class AgentRowView: NSTableCellView {
    let glyph = NSImageView()
    let session = NSTextField(labelWithString: "")
    let title = NSTextField(labelWithString: "")
    let msg = NSTextField(labelWithString: "")
    let when = NSTextField(labelWithString: "")

    init() {
        super.init(frame: .zero)
        session.font = .systemFont(ofSize: 13, weight: .semibold)
        session.setContentCompressionResistancePriority(.required, for: .horizontal)
        title.font = .systemFont(ofSize: 13)
        title.lineBreakMode = .byTruncatingTail
        title.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        msg.font = .systemFont(ofSize: 12)
        msg.textColor = .secondaryLabelColor
        msg.lineBreakMode = .byTruncatingTail
        msg.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        when.font = .monospacedDigitSystemFont(ofSize: 11, weight: .regular)
        when.textColor = .tertiaryLabelColor
        when.setContentCompressionResistancePriority(.required, for: .horizontal)

        let top = NSStackView(views: [glyph, session, title, NSView(), when])
        top.spacing = 8
        let views = [top, msg]
        views.forEach { $0.translatesAutoresizingMaskIntoConstraints = false; addSubview($0) }
        NSLayoutConstraint.activate([
            glyph.widthAnchor.constraint(equalToConstant: 16),
            top.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 6),
            top.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -6),
            top.topAnchor.constraint(equalTo: topAnchor, constant: 5),
            msg.leadingAnchor.constraint(equalTo: session.leadingAnchor),
            msg.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -6),
            msg.topAnchor.constraint(equalTo: top.bottomAnchor, constant: 2),
        ])
    }
    required init?(coder: NSCoder) { fatalError() }

    func show(_ a: Agent) {
        let (name, color) = a.state.symbol
        glyph.image = NSImage(systemSymbolName: name, accessibilityDescription: a.state.rawValue)
        glyph.contentTintColor = color
        glyph.toolTip = a.state.rawValue
        session.stringValue = a.sessionLabel
        title.stringValue = a.title
        msg.stringValue = a.msg.isEmpty ? a.state.rawValue : a.msg
        when.stringValue = age(a.updatedAt)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSTableViewDataSource, NSTableViewDelegate {
    var window: NSWindow!
    let table = ListView()
    let status = NSTextField(labelWithString: "loading…")
    var agents: [Agent] = []
    var loading = false
    var again = false          // a change arrived during a refresh
    var pending: DispatchWorkItem?
    var events: EventFollower?
    var ticker: Timer?

    func applicationDidFinishLaunching(_ note: Notification) {
        buildMenu()
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 640, height: 380),
                          styleMask: [.titled, .closable, .resizable],
                          backing: .buffered, defer: false)
        window.title = "Horde"
        window.isReleasedWhenClosed = false
        window.center()

        let column = NSTableColumn(identifier: .init("agent"))
        column.resizingMask = .autoresizingMask
        table.addTableColumn(column)
        table.headerView = nil
        table.rowHeight = 46
        table.style = .fullWidth
        table.dataSource = self
        table.delegate = self
        table.target = self
        table.action = #selector(clicked)
        table.onChoose = { [weak self] row in self?.choose(row, via: "Return") }
        table.onEscape = { [weak self] in self?.hide() }

        let scroll = NSScrollView()
        scroll.documentView = table
        scroll.hasVerticalScroller = true
        status.font = .systemFont(ofSize: 11)
        status.textColor = .secondaryLabelColor
        let stack = NSStackView(views: [scroll, status])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.edgeInsets = NSEdgeInsets(top: 12, left: 12, bottom: 10, right: 12)
        scroll.widthAnchor.constraint(equalTo: stack.widthAnchor, constant: -24).isActive = true
        window.contentView = stack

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
            }
        }
    }

    var onScreen: Bool { window.isVisible && window.occlusionState.contains(.visible) }

    func changed() {
        guard onScreen else { return }
        pending?.cancel()
        let work = DispatchWorkItem { [weak self] in MainActor.assumeIsolated { self?.refresh() } }
        pending = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: work)
    }

    // Each time Horde comes forward the list takes keys and re-reads Rex,
    // until live updates (milestone 4) keep it current.
    func applicationDidBecomeActive(_ note: Notification) {
        window.makeFirstResponder(table)
        refresh()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        window.makeKeyAndOrderFront(nil)
        return true
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    @objc func refresh() {
        guard !loading else { again = true; return }
        loading = true
        Task {
            do {
                show(sorted(try await Rex.snapshot()))
            } catch {
                status.stringValue = "Can't read Rex: \(error)"
            }
            loading = false
            if again { again = false; refresh() }
        }
    }

    /// Replaces the rows, keeping the selection on the same pane where possible.
    func show(_ new: [Agent]) {
        let old = table.selectedRow
        let selected = old >= 0 && old < agents.count ? agents[old].block : nil
        agents = new
        table.reloadData()
        // Stay on the same pane; if it's gone, stay at the same position.
        let row = new.firstIndex { $0.block == selected } ?? min(max(old, 0), new.count - 1)
        if !new.isEmpty {
            table.selectRowIndexes([row], byExtendingSelection: false)
            table.scrollRowToVisible(row)
        }
        let blocked = new.filter { $0.state == .blocked }.count
        status.stringValue = new.isEmpty
            ? "No agents are reporting status."
            : "\(new.count) agents, \(blocked) blocked   ·   live"
    }

    func numberOfRows(in tableView: NSTableView) -> Int { agents.count }

    func tableView(_ tableView: NSTableView, viewFor column: NSTableColumn?, row: Int) -> NSView? {
        let id = NSUserInterfaceItemIdentifier("agentRow")
        let view = tableView.makeView(withIdentifier: id, owner: nil) as? AgentRowView ?? {
            let v = AgentRowView(); v.identifier = id; return v
        }()
        view.show(agents[row])
        return view
    }

    @objc func clicked() {
        if table.clickedRow >= 0 { choose(table.clickedRow, via: "click") }
    }

    /// Switches Rex to the chosen agent, hides Horde, and brings Rex forward.
    /// On failure Horde stays up and shows why.
    func choose(_ row: Int, via: String) {
        guard row >= 0, row < agents.count else { return }
        let agent = agents[row]
        status.stringValue = "jumping to \(agent.sessionLabel) · \(agent.title)…"
        Task {
            do {
                try await Rex.jump(to: agent)
                hide { Self.activateRex() }
            } catch {
                status.stringValue = "Can't jump: \(error)"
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

    func buildMenu() {
        let main = NSMenu()
        let appItem = NSMenuItem()
        main.addItem(appItem)
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "Refresh", action: #selector(refresh), keyEquivalent: "r")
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
