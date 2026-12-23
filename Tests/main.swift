// Checks status parsing and row building against hand-written fixtures.
// Run with ./test.sh.
import Foundation

var failures = 0
func check(_ ok: Bool, _ what: String, line: Int = #line) {
    if !ok { failures += 1; print("FAIL line \(line): \(what)") }
}

let dir = URL(fileURLWithPath: CommandLine.arguments[1])
func status(_ name: String) -> PaneStatus? {
    let data = try! Data(contentsOf: dir.appendingPathComponent("\(name).json"))
    return decodeStatus(data).flatMap { PaneStatus(records: $0) }
}
func agent(_ name: String, block: String = "b1", title: String = "parser") -> Agent {
    Agent(session: "s1", sessionLabel: "work", window: "w1", block: block, title: title, status: status(name)!)
}
let all: (AgentState) -> Bool = { _ in true }
func keys(_ rows: [Row]) -> [String] { rows.map { $0.key.sub.map { "  \($0)" } ?? $0.key.block } }

// A plain shell has no rows.
check(status("shell") == nil, "empty records give no pane")

// No children.
let none = agent("no-children")
check(none.subAgents.isEmpty && none.state == .working && none.msg == "Editing the parser", "no-children parent")
check(keys(rows(for: [none], state: all, query: "")) == ["b1"], "no-children rows")

// One child, beneath its parent.
let one = agent("one-child")
check(one.state == .working && one.msg == "Editing the parser", "parent keeps its own record")
check(keys(rows(for: [one], state: all, query: "")) == ["b1", "  sub-a"], "one-child rows")
check(rows(for: [one], state: all, query: "")[1].displayTitle == "Search the docs", "child title")
check(rows(for: [one], state: all, query: "")[1].agent.block == "b1", "child jumps to parent pane")

// Two children: no roll-up, blocked child sorts first, keeps its state.
let two = agent("two-children")
check(two.state == .working, "blocked child does not roll up into parent")
check(two.subAgents.map(\.id) == ["sub-b", "sub-a"], "children sorted blocked first")
let twoRows = rows(for: [two], state: all, query: "")
check(keys(twoRows) == ["b1", "  sub-b", "  sub-a"], "two-children rows")
check(slotRows(twoRows) == [0], "only agent rows take quick-jump numbers")

// State filter: Blocked shows the working parent as context plus the blocked child.
let blocked = rows(for: [two], state: { $0 == .blocked }, query: "")
check(keys(blocked) == ["b1", "  sub-b"], "blocked filter keeps parent for context")
if case .agent(_, let context) = blocked[0] { check(context, "parent marked as context") }
if case .agent(_, let context) = twoRows[0] { check(!context, "matching parent not context") }

// Text filter matches a child title; parent session label matches the children too.
check(keys(rows(for: [two], state: all, query: "build")) == ["b1", "  sub-b"], "query on child title")
check(keys(rows(for: [two], state: all, query: "work")).count == 3, "query on session label keeps children")
check(rows(for: [two], state: all, query: "nothing-here").isEmpty, "query with no match")

// A child that disappears between snapshots; selection falls back to its parent.
let before = rows(for: [two, agent("no-children", block: "b2")], state: all, query: "")
let selected = before[1].key  // sub-b
let after = rows(for: [agent("one-child"), agent("no-children", block: "b2")], state: all, query: "")
check(keys(after) == ["b1", "  sub-a", "b2"], "finished child is gone")
check(rowToSelect(selected, in: after, fallback: 1) == 0, "selection moves to parent")
check(rowToSelect(RowKey(block: "b2", sub: nil), in: after, fallback: 0) == 2, "selection follows its row")
check(rowToSelect(RowKey(block: "gone", sub: nil), in: after, fallback: 9) == 2, "fallback clamps")
check(rowToSelect(nil, in: [], fallback: 0) == nil, "nothing to select")

// No title: the child still shows, other apps count, an empty id is the pane's own record.
let untitled = agent("no-title")
check(untitled.subAgents.map(\.id) == ["sub-c"], "empty id is not a child")
check(untitled.state == .done, "own records pick the most urgent")
let untitledRows = rows(for: [untitled], state: all, query: "")
check(untitledRows[1].displayTitle == "sub-agent", "missing title gets a placeholder")
check(untitledRows[1].displayMessage == "sub-agent · working", "child message shows its state")

// A pane with only sub-records still gets a row; unknown states are skipped.
let orphan = agent("only-children")
check(orphan.state == .working && orphan.msg == "", "only-children parent borrows a state")
check(orphan.subAgents.map(\.id) == ["sub-d"], "unknown state dropped")

// Quick-jump numbers skip child rows across several agents.
let many = rows(for: [two, one, none], state: all, query: "")
check(slotRows(many) == [0, 3, 5], "slots point at agent rows")

print(failures == 0 ? "ok" : "\(failures) failed")
exit(failures == 0 ? 0 : 1)
