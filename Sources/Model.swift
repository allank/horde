// Agent rows built from Rex program-status records (ADR 0001).
import Foundation

/// Program Status Protocol states, in the order Horde lists them.
enum AgentState: String, CaseIterable, Sendable {
    case blocked, error, done, working, idle

    var rank: Int { AgentState.allCases.firstIndex(of: self)! }
}

/// One pane with an agent in it: its most urgent status record.
struct Agent: Sendable {
    let session: String
    let sessionLabel: String
    let window: String
    let block: String
    /// Names the agent within its session: the terminal title (Claude Code sets it
    /// to the conversation name), else the working directory's folder name.
    let title: String
    let state: AgentState
    let app: String
    let msg: String
    let updatedAt: Date?
}

/// Blocked first, then error, done, working, idle; newest first within a state.
func sorted(_ agents: [Agent]) -> [Agent] {
    agents.sorted {
        if $0.state != $1.state { return $0.state.rank < $1.state.rank }
        return ($0.updatedAt ?? .distantPast) > ($1.updatedAt ?? .distantPast)
    }
}

/// Case-insensitive match across session label, pane title, and status message.
/// Every whitespace-separated word in `query` must appear in at least one field.
func matches(_ agent: Agent, query: String) -> Bool {
    let tokens = query.split(whereSeparator: \.isWhitespace)
    if tokens.isEmpty { return true }
    let haystack = "\(agent.sessionLabel) \(agent.title) \(agent.msg)".lowercased()
    return tokens.allSatisfy { haystack.contains($0.lowercased()) }
}

/// "now", "5m", "3h", "2d".
func age(_ date: Date?, now: Date = Date()) -> String {
    guard let date else { return "" }
    let s = max(0, Int(now.timeIntervalSince(date)))
    if s < 60 { return "now" }
    if s < 3600 { return "\(s / 60)m" }
    if s < 86400 { return "\(s / 3600)h" }
    return "\(s / 86400)d"
}

func parseDate(_ text: String?) -> Date? {
    guard let text else { return nil }
    let f = ISO8601DateFormatter()
    f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    if let d = f.date(from: text) { return d }
    f.formatOptions = [.withInternetDateTime]
    return f.date(from: text)
}
