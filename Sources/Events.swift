// Follows `rex events --all --json` and says when the agent list may have changed.
// The plain stream carries no block events; --all includes program_status_changed
// for every pane (milestone 4 recording). The follower never gives up: when the
// stream ends it waits and starts again (AGENTS.md).
import Foundation

final class EventFollower: @unchecked Sendable {
    private let onChange: @Sendable () -> Void
    private let queue = DispatchQueue(label: "horde.events")
    private var buffer = Data()

    /// `onChange` runs on a background queue, once per relevant event.
    init(onChange: @escaping @Sendable () -> Void) {
        self.onChange = onChange
    }

    func start() { queue.async { self.launch() } }

    private func launch() {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: Rex.path)
        p.arguments = ["events", "--all", "--json"]
        let out = Pipe()
        p.standardOutput = out
        p.standardError = FileHandle.nullDevice
        out.fileHandleForReading.readabilityHandler = { [weak self] h in
            let data = h.availableData
            self?.queue.async { self?.consume(data) }
        }
        p.terminationHandler = { [weak self] _ in
            out.fileHandleForReading.readabilityHandler = nil
            // Reconnected: whatever happened meanwhile needs a fresh snapshot.
            self?.queue.asyncAfter(deadline: .now() + 3) {
                self?.buffer.removeAll()
                self?.onChange()
                self?.launch()
            }
        }
        do { try p.run() } catch {
            queue.asyncAfter(deadline: .now() + 10) { self.launch() }
        }
    }

    private func consume(_ data: Data) {
        buffer.append(data)
        while let nl = buffer.firstIndex(of: UInt8(ascii: "\n")) {
            let line = buffer[buffer.startIndex..<nl]
            buffer.removeSubrange(buffer.startIndex...nl)
            if EventFollower.matters(Data(line)) { onChange() }
        }
    }

    private static let ignoredTop: Set<String> = ["client_joined", "client_left", "client_changed"]
    private static let ignoredSession: Set<String> = [
        "client_connected", "client_disconnected", "active_window_changed", "session_view_changed",
    ]
    private static let wantedBlock: Set<String> = [
        "program_status_changed", "program_status_removed", "title_changed",
    ]

    /// True for events that can change the rows: status and title changes, and
    /// sessions, tabs or panes coming and going. Unknown kinds count, to be safe.
    static func matters(_ line: Data) -> Bool {
        guard let obj = try? JSONSerialization.jsonObject(with: line) as? [String: Any],
              let type = obj["type"] as? String else { return false }
        if ignoredTop.contains(type) { return false }
        guard type == "session_event" else { return true }
        guard let event = (obj["payload"] as? [String: Any])?["event"] as? [String: Any],
              let inner = event["type"] as? String else { return false }
        if ignoredSession.contains(inner) { return false }
        if inner == "block_event" {
            let name = (event["payload"] as? [String: Any])?["name"] as? String ?? ""
            return wantedBlock.contains(name)
        }
        return true
    }
}
