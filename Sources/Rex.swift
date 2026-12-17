// Talks to the local Rex server through the rex CLI (absolute path: apps get no shell PATH).
import Foundation

enum Rex {
    static let path = "/opt/homebrew/bin/rex"

    struct Failure: Error, CustomStringConvertible {
        let description: String
    }

    /// Runs rex with args off the main thread and returns stdout.
    static func run(_ args: [String]) async throws -> Data {
        try await withCheckedThrowingContinuation { cont in
            let p = Process()
            p.executableURL = URL(fileURLWithPath: path)
            p.arguments = args
            let out = Pipe(), err = Pipe()
            p.standardOutput = out
            p.standardError = err
            p.terminationHandler = { p in
                let data = out.fileHandleForReading.readDataToEndOfFile()
                if p.terminationStatus == 0 {
                    cont.resume(returning: data)
                } else {
                    let msg = String(decoding: err.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
                    cont.resume(throwing: Failure(description: "rex \(args.prefix(2).joined(separator: " ")): \(msg.trimmingCharacters(in: .whitespacesAndNewlines))"))
                }
            }
            do { try p.run() } catch {
                cont.resume(throwing: Failure(description: "can't run \(path): \(error.localizedDescription)"))
            }
        }
    }

    private struct Sessions: Decodable {
        struct S: Decodable { let session_id: String; let label: String? }
        let sessions: [S]
    }
    private struct Blocks: Decodable {
        struct B: Decodable { let block_id: String; let window_id: String? }
        let blocks: [B]
    }
    private struct Title: Decodable { let title: String? }
    private struct Pwd: Decodable { let pwd: String? }
    private struct Status: Decodable {
        struct R: Decodable { let state: String; let app: String?; let msg: String?; let updated_at: String? }
        let records: [R]
    }

    /// Every pane that has a program-status record, as one Agent per pane.
    static func snapshot() async throws -> [Agent] {
        let sessions = try JSONDecoder().decode(Sessions.self, from: await run(["ls", "--json"])).sessions
        return try await withThrowingTaskGroup(of: [Agent].self) { group in
            for s in sessions {
                group.addTask { try await agents(in: s.session_id, label: s.label ?? s.session_id) }
            }
            var all: [Agent] = []
            for try await part in group { all += part }
            return all
        }
    }

    private static func agents(in session: String, label: String) async throws -> [Agent] {
        let blocks = try JSONDecoder().decode(Blocks.self, from: await run(["block", "ls", "-s", session, "--json"])).blocks
        return await withTaskGroup(of: Agent?.self) { group in
            for b in blocks {
                group.addTask {
                    // A pane that can't answer (e.g. not a terminal) just isn't an agent.
                    guard let data = try? await run(["block", "call", "-s", session, "-b", b.block_id, "program_status"]),
                          let status = try? JSONDecoder().decode(Status.self, from: data) else { return nil }
                    let records = status.records.compactMap { r in AgentState(rawValue: r.state).map { (r, $0) } }
                    // Most urgent record wins, e.g. a blocked sub-task under an idle agent.
                    guard let (r, state) = records.min(by: { $0.1.rank < $1.1.rank }) else { return nil }
                    let title = await paneTitle(session: session, block: b.block_id)
                    return Agent(session: session, sessionLabel: label, window: b.window_id ?? "",
                                 block: b.block_id, title: title, state: state, app: r.app ?? "",
                                 msg: r.msg ?? "", updatedAt: parseDate(r.updated_at))
                }
            }
            var found: [Agent] = []
            for await a in group { if let a { found.append(a) } }
            return found
        }
    }

    /// The pane's terminal title, else the last folder of its working directory.
    private static func paneTitle(session: String, block: String) async -> String {
        if let data = try? await run(["block", "call", "-s", session, "-b", block, "title"]),
           let t = try? JSONDecoder().decode(Title.self, from: data).title,
           !t.trimmingCharacters(in: .whitespaces).isEmpty {
            return t
        }
        if let data = try? await run(["block", "call", "-s", session, "-b", block, "pwd"]),
           let p = try? JSONDecoder().decode(Pwd.self, from: data).pwd,
           let url = URL(string: p) {
            return url.lastPathComponent
        }
        return ""
    }

    /// Switches the Rex app to the agent's pane (ADR 0003): server focus to the pane
    /// within its tab, then session.select so the app shows that session and tab.
    /// session.select needs Rex's Remote Control setting.
    static func jump(to agent: Agent) async throws {
        _ = try await run(["focus", "-s", agent.session, agent.block])
        _ = try await run(["do", "session.select", "session_id=\(agent.session)", "window_id=\(agent.window)"])
    }
}
