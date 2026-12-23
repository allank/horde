// Agent rows built from Rex program-status records (ADR 0001).
import Foundation

/// Program Status Protocol states, in the order Horde lists them.
enum AgentState: String, CaseIterable, Sendable {
    case blocked, error, done, working, idle

    var rank: Int { AgentState.allCases.firstIndex(of: self)! }
}

/// One record from `rex block call … program_status`. A record with an `id` is a
/// sub-record: Claude Code adds one per running sub-agent, with `title` in place
/// of `msg`. The pane's own record has no `id` (event payloads show it as "").
struct StatusRecord: Decodable, Sendable {
    let id: String?
    let state: String
    let app: String?
    let msg: String?
    let title: String?
    let updated_at: String?

    var isSubRecord: Bool { !(id ?? "").isEmpty }
}

/// Decodes a `program_status` reply; nil if it isn't one.
func decodeStatus(_ data: Data) -> [StatusRecord]? {
    struct Reply: Decodable { let records: [StatusRecord] }
    return (try? JSONDecoder().decode(Reply.self, from: data))?.records
}

/// A sub-agent reported by a sub-record. It lives only as long as its id is in
/// the pane's latest snapshot: Rex sends no removal event when it finishes.
struct SubAgent: Sendable, Equatable {
    let id: String
    /// Empty when the record had no title.
    let title: String
    let state: AgentState
    let updatedAt: Date?
}

/// What a pane's records say: its own state, plus one child per sub-record.
struct PaneStatus: Sendable {
    let state: AgentState
    let app: String
    let msg: String
    let updatedAt: Date?
    let subAgents: [SubAgent]

    /// Nil when no record has a known state (e.g. a plain shell).
    /// The pane's own state comes from its records without an id (most urgent
    /// first); sub-agents don't roll up into it. Only a pane with sub-records
    /// alone borrows the most urgent of those, so it still gets a row.
    init?(records: [StatusRecord]) {
        let known = records.compactMap { r in AgentState(rawValue: r.state).map { (r, $0) } }
        let own = known.filter { !$0.0.isSubRecord }
        guard let (r, state) = (own.isEmpty ? known : own).min(by: { $0.1.rank < $1.1.rank }) else { return nil }
        self.state = state
        app = r.app ?? ""
        msg = r.isSubRecord ? "" : (r.msg ?? "")
        updatedAt = parseDate(r.updated_at)
        var seen = Set<String>()
        subAgents = sortedSubAgents(known.compactMap { r, s in
            guard let id = r.id, !id.isEmpty, seen.insert(id).inserted else { return nil }
            let title = (r.title ?? r.msg ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            return SubAgent(id: id, title: title, state: s, updatedAt: parseDate(r.updated_at))
        })
    }
}

/// One pane with an agent in it.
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
    let subAgents: [SubAgent]

    init(session: String, sessionLabel: String, window: String, block: String,
         title: String, status: PaneStatus) {
        self.session = session
        self.sessionLabel = sessionLabel
        self.window = window
        self.block = block
        self.title = title
        state = status.state
        app = status.app
        msg = status.msg
        updatedAt = status.updatedAt
        subAgents = status.subAgents
    }
}

/// Blocked first, then error, done, working, idle; newest first within a state.
func sorted(_ agents: [Agent]) -> [Agent] {
    agents.sorted { before($0.state, $0.updatedAt, $1.state, $1.updatedAt) }
}

func sortedSubAgents(_ subs: [SubAgent]) -> [SubAgent] {
    subs.sorted {
        if $0.state == $1.state && $0.updatedAt == $1.updatedAt { return $0.id < $1.id }
        return before($0.state, $0.updatedAt, $1.state, $1.updatedAt)
    }
}

private func before(_ s0: AgentState, _ d0: Date?, _ s1: AgentState, _ d1: Date?) -> Bool {
    if s0 != s1 { return s0.rank < s1.rank }
    return (d0 ?? .distantPast) > (d1 ?? .distantPast)
}

/// Case-insensitive match across session label, pane title, and status message.
/// Every whitespace-separated word in `query` must appear in at least one field.
func matches(_ agent: Agent, query: String) -> Bool {
    matches("\(agent.sessionLabel) \(agent.title) \(agent.msg)", query: query)
}

/// A sub-agent matches on its own title plus its parent's session label and pane title.
func matches(_ sub: SubAgent, of parent: Agent, query: String) -> Bool {
    matches("\(parent.sessionLabel) \(parent.title) \(sub.title)", query: query)
}

private func matches(_ text: String, query: String) -> Bool {
    let tokens = query.split(whereSeparator: \.isWhitespace)
    if tokens.isEmpty { return true }
    let haystack = text.lowercased()
    return tokens.allSatisfy { haystack.contains($0.lowercased()) }
}

/// A line in the list: an agent, or one of its sub-agents indented beneath it.
enum Row: Sendable {
    /// `context` is true when the agent is shown only because a sub-agent matched.
    case agent(Agent, context: Bool)
    case sub(SubAgent, parent: Agent)

    /// The pane a row jumps to: a sub-agent row jumps to its parent's pane.
    var agent: Agent {
        switch self {
        case .agent(let a, _): a
        case .sub(_, let p): p
        }
    }

    var state: AgentState {
        switch self {
        case .agent(let a, _): a.state
        case .sub(let s, _): s.state
        }
    }

    var updatedAt: Date? {
        switch self {
        case .agent(let a, _): a.updatedAt
        case .sub(let s, _): s.updatedAt
        }
    }

    var isSub: Bool { if case .sub = self { true } else { false } }

    var key: RowKey {
        switch self {
        case .agent(let a, _): RowKey(block: a.block, sub: nil)
        case .sub(let s, let p): RowKey(block: p.block, sub: s.id)
        }
    }

    /// Sub-agents have no message, so the row and footer show the state instead.
    var displayTitle: String {
        switch self {
        case .agent(let a, _): a.title
        case .sub(let s, _): s.title.isEmpty ? "sub-agent" : s.title
        }
    }

    var displayMessage: String {
        switch self {
        case .agent(let a, _): a.msg.isEmpty ? a.state.rawValue : a.msg
        case .sub(let s, _): "sub-agent · \(s.state.rawValue)"
        }
    }
}

/// Identifies a row across snapshots, to keep the selection on it.
struct RowKey: Hashable, Sendable {
    let block: String
    let sub: String?
}

/// Flattens agents (already sorted) into rows. An agent shows when it matches both
/// the state filter and the query, or when one of its sub-agents does; sub-agents
/// show beneath it only when they match themselves.
func rows(for agents: [Agent], state: (AgentState) -> Bool, query: String) -> [Row] {
    var out: [Row] = []
    for a in agents {
        let subs = a.subAgents.filter { state($0.state) && matches($0, of: a, query: query) }
        let own = state(a.state) && matches(a, query: query)
        guard own || !subs.isEmpty else { continue }
        out.append(.agent(a, context: !own))
        out += subs.map { .sub($0, parent: a) }
    }
    return out
}

/// The row to select after the rows change: the same row, else its parent agent
/// (a sub-agent that finished), else `fallback` clamped to the list.
func rowToSelect(_ key: RowKey?, in rows: [Row], fallback: Int) -> Int? {
    guard !rows.isEmpty else { return nil }
    if let key {
        if let i = rows.firstIndex(where: { $0.key == key }) { return i }
        let parent = RowKey(block: key.block, sub: nil)
        if let i = rows.firstIndex(where: { $0.key == parent }) { return i }
    }
    return min(max(fallback, 0), rows.count - 1)
}

/// Rows that take the quick-jump numbers 1–9: agent rows only, since a sub-agent
/// has no pane of its own.
func slotRows(_ rows: [Row]) -> [Int] {
    Array(rows.indices.filter { !rows[$0].isSub }.prefix(9))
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
