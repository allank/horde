// Horde milestone 1: a native window with three static rows.
// Question: does the list take arrows and Enter with no click when OmniWM shows it?
import AppKit

let rows = ["blocked  ·  alpha  ·  waiting for approval",
            "done     ·  bravo  ·  finished",
            "working  ·  charlie  ·  running tests"]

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

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSTableViewDataSource, NSTableViewDelegate {
    var window: NSWindow!
    let table = ListView()
    let status = NSTextField(labelWithString: "no key yet")

    func applicationDidFinishLaunching(_ note: Notification) {
        buildMenu()
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 520, height: 220),
                          styleMask: [.titled, .closable, .resizable],
                          backing: .buffered, defer: false)
        window.title = "Horde"
        window.isReleasedWhenClosed = false
        window.center()

        let column = NSTableColumn(identifier: .init("row"))
        column.resizingMask = .autoresizingMask
        table.addTableColumn(column)
        table.headerView = nil
        table.rowHeight = 28
        table.style = .fullWidth
        table.dataSource = self
        table.delegate = self
        table.target = self
        table.action = #selector(clicked)
        table.onChoose = { [weak self] row in self?.choose(row, via: "Return") }
        table.onEscape = { [weak self] in self?.escape() }

        let scroll = NSScrollView()
        scroll.documentView = table
        scroll.hasVerticalScroller = true
        status.font = .systemFont(ofSize: 11)
        let stack = NSStackView(views: [scroll, status])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.edgeInsets = NSEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
        scroll.widthAnchor.constraint(equalTo: stack.widthAnchor, constant: -24).isActive = true
        window.contentView = stack

        table.reloadData()
        table.selectRowIndexes([0], byExtendingSelection: false)
        window.initialFirstResponder = table
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(table)
        NSApp.activate()
    }

    // Each time Horde comes forward, the list should hold keyboard focus.
    func applicationDidBecomeActive(_ note: Notification) {
        window.makeFirstResponder(table)
        status.stringValue = "active; focus: \(window.firstResponder === table ? "list" : "elsewhere")"
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        window.makeKeyAndOrderFront(nil)
        return true
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    func numberOfRows(in tableView: NSTableView) -> Int { rows.count }

    func tableView(_ tableView: NSTableView, viewFor column: NSTableColumn?, row: Int) -> NSView? {
        let cell = NSTextField(labelWithString: rows[row])
        cell.font = .monospacedSystemFont(ofSize: 13, weight: .regular)
        return cell
    }

    func tableViewSelectionDidChange(_ note: Notification) {
        status.stringValue = "selected row \(table.selectedRow + 1)"
    }

    @objc func clicked() {
        if table.clickedRow >= 0 { choose(table.clickedRow, via: "click") }
    }

    func choose(_ row: Int, via: String) {
        guard row >= 0 else { return }
        status.stringValue = "chose \(rows[row].split(separator: "·")[1].trimmingCharacters(in: .whitespaces)) via \(via)"
    }

    // Escape does what Hyper+A does: ask OmniWM to toggle Horde's scratchpad.
    // NSApp.hide leaves the window hidden where the scratchpad toggle can't show it
    // (milestone 1), so it is only the fallback when omniwmctl isn't available.
    func escape() {
        let ctl = Process()
        ctl.executableURL = URL(fileURLWithPath: "/opt/homebrew/bin/omniwmctl")
        ctl.arguments = ["command", "scratchpad", "toggle", "3"]
        ctl.terminationHandler = { p in
            if p.terminationStatus != 0 {
                DispatchQueue.main.async { NSApp.hide(nil) }
            }
        }
        do { try ctl.run() } catch { NSApp.hide(nil) }
    }

    func buildMenu() {
        let main = NSMenu()
        let appItem = NSMenuItem()
        main.addItem(appItem)
        let appMenu = NSMenu()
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
