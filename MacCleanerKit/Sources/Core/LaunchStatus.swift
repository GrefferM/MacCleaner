import Foundation

public struct LaunchStatus: Sendable {
    public let running: [String: Int]
    public let loaded: Set<String>
    public let disabled: Set<String>
    public let enabled: Set<String>
    public private(set) var processes: [String: RunningProcess] = [:]

    public func state(of label: String, program: String? = nil) -> RunState {
        if let pid = running[label] ?? program.flatMap({ processes[$0]?.pid }) {
            return .running(pid: pid)
        }

        if disabled.contains(label) {
            return .disabled
        }

        if loaded.contains(label) {
            return .loaded
        }

        return enabled.contains(label) ? .enabled : .notLoaded
    }

    public func load(of state: RunState, program: String?) -> Load? {
        guard case let .running(pid) = state else { return nil }

        let process = program.flatMap { processes[$0] } ?? processes.values.first { $0.pid == pid }

        return process.map { Load(cpuPercent: $0.cpu, memoryBytes: $0.memory) }
    }

    public func isRegistered(_ label: String) -> Bool {
        loaded.contains(label) || disabled.contains(label) || enabled.contains(label)
    }

    public static func parse(list: String, disabled: String, processes: String = "") -> LaunchStatus {
        var running: [String: Int] = [:]
        var loaded: Set<String> = []

        for line in list.split(separator: "\n").dropFirst() {
            let columns = line.split(separator: "\t", omittingEmptySubsequences: false)

            guard columns.count == 3 else { continue }

            let label = String(columns[2])

            loaded.insert(label)

            if let pid = Int(columns[0]) {
                running[label] = pid
            }
        }

        var turnedOff: Set<String> = []
        var turnedOn: Set<String> = []

        for line in disabled.split(separator: "\n") {
            guard let match = line.firstMatch(of: /"(.+)" => (enabled|disabled)/) else { continue }

            if match.2 == "disabled" {
                turnedOff.insert(String(match.1))
            } else {
                turnedOn.insert(String(match.1))
            }
        }

        var status = LaunchStatus(running: running, loaded: loaded, disabled: turnedOff, enabled: turnedOn)
        status.processes = Dictionary(RunningProcess.parse(processes).map { ($0.path, $0) }) { _, newer in newer }

        return status
    }
}
