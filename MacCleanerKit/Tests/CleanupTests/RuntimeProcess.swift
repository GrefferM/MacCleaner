import Core
import Foundation
import Synchronization

final class RuntimeProcess: ProcessRunning, CommandLaunching {
    private let records: Mutex<[UUID]>
    private let stuck: Set<UUID>

    init(_ records: [UUID], stuck: Set<UUID> = []) {
        self.records = Mutex(records)
        self.stuck = stuck
    }

    func run(_ command: AllowedCommand) async throws -> CommandOutput {
        guard command == .simulatorRuntimes else { return output(#"{"devices":{}}"#) }

        let rows = records.withLock(\.self).map { id in
            """
            "\(id)":{"identifier":"\(id)","runtimeIdentifier":"iOS-26-4","path":"/a","sizeBytes":1,"deletable":true}
            """
        }

        return output("{\(rows.joined(separator: ","))}")
    }

    func launch(_ executables: [String], _ arguments: [String], timeout: Duration) async throws -> CommandOutput {
        records.withLock { records in
            records.removeAll { arguments.last == $0.uuidString && !stuck.contains($0) }
        }

        return output("")
    }

    private func output(_ text: String) -> CommandOutput {
        CommandOutput(status: 0, stdout: Data(text.utf8), stderr: Data())
    }
}
