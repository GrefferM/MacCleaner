import Core
import Foundation

struct SystemFindings: Sendable {
    private enum Verdict {
        case loads
        case mismatch
        case normal
    }

    private static let assets = URL(filePath: "/System/Library/AssetsV2")
    private static let modelMarkers = ["UAF_FM_", "UAF_IF_"]
    private static let busyCPU = 5.0
    private static let busyMemory: Int64 = 500_000_000
    private static let awakeCPU = 0.1
    private static let awakeMemory: Int64 = 50_000_000

    let files: any FileReading

    func collect(_ snapshot: SystemSnapshot) async throws -> [Finding] {
        let models = files.children(of: Self.assets).filter { folder in
            Self.modelMarkers.contains { folder.lastPathComponent.contains($0) }
        }
        let modelSize = try await files.sizes(of: models, skippingUnreadable: true).values.reduce(0, +)
        var unclaimed = snapshot.processes

        return SystemSetting.allCases.map { setting in
            let owned = unclaimed.filter { setting.owns($0.name) }

            unclaimed.removeAll { setting.owns($0.name) }

            return finding(setting, processes: owned, snapshot: snapshot, modelSize: modelSize)
        }
    }

    private func state(
        of setting: SystemSetting,
        _ snapshot: SystemSnapshot,
        processes: [RunningProcess],
        modelSize: Int64
    ) -> SettingState {
        switch setting {
        case .siri:
            return snapshot.isOn("Library/Preferences/com.apple.assistant.support.plist", "Assistant Enabled")
                .map { $0 ? .enabled : .off } ?? .unknown
        case .intelligence:
            if modelSize > 0 {
                return .modelsOnDisk
            }

            let path = "Library/Preferences/com.apple.gms.availability.plist"

            return snapshot.isOn(path, "com.apple.gms.availability.wasAvailable") == true ? .available : .off
        case .spotlight:
            if snapshot.spotlight.contains("enabled") {
                return .indexing
            }

            return snapshot.spotlight.contains("disabled") ? .off : .unknown
        case .analytics:
            let path = "/Library/Application Support/CrashReporter/DiagnosticMessagesHistory.plist"
            let values = ["AutoSubmit", "ThirdPartyDataSubmit"].compactMap { snapshot.isOn(path, $0) }

            return values.isEmpty ? .unknown : values.contains(true) ? .sending : .notSending
        case .mediaAnalysis, .suggestions:
            return processes.isEmpty ? .idle : .background
        case .updates:
            let path = "/Library/Preferences/com.apple.SoftwareUpdate.plist"
            let keys = ["AutomaticDownload", "AutomaticallyInstallMacOSUpdates"]
            let values = keys.compactMap { snapshot.isOn(path, $0) }

            return values.isEmpty ? .unknown : values.contains(true) ? .automatic : .manual
        }
    }

    private func verdict(_ state: SettingState, load: Load) -> Verdict {
        let cpu = load.cpuPercent ?? 0
        let memory = load.memoryBytes ?? 0

        switch state {
        case .enabled, .indexing, .modelsOnDisk, .sending:
            return .loads
        case .off:
            return cpu >= Self.awakeCPU || memory >= Self.awakeMemory ? .mismatch : .normal
        case .background:
            return cpu >= Self.busyCPU || memory >= Self.busyMemory ? .loads : .normal
        case .available, .notSending, .idle, .automatic, .manual, .unknown:
            return .normal
        }
    }

    private func finding(
        _ setting: SystemSetting,
        processes: [RunningProcess],
        snapshot: SystemSnapshot,
        modelSize: Int64
    ) -> Finding {
        let state = state(of: setting, snapshot, processes: processes, modelSize: modelSize)
        let load = Load(
            cpuPercent: processes.map(\.cpu).reduce(0, +),
            memoryBytes: processes.map(\.memory).reduce(0, +)
        )
        let verdict = verdict(state, load: load)
        let names = Array(Set(processes.map(\.name))).sorted()
        let memory = (load.memoryBytes ?? 0).formatted(.byteCount(style: .memory))
        let cpu = ((load.cpuPercent ?? 0) / 100).formatted(.percent.precision(.fractionLength(1)))
        let size = setting == .intelligence && modelSize > 0 ? modelSize : nil

        return Finding(
            id: "system.\(setting.id)",
            scanner: .system,
            group: String(localized: verdict == .normal ? .systemGroupNormal : .systemGroupLoads),
            title: String(localized: setting.title),
            summary: String(localized: setting.summary),
            size: size,
            load: processes.isEmpty ? nil : load,
            status: String(localized: state.title),
            facts: [
                FactSection(
                    .systemFactsState,
                    [Fact(.systemFactState, String(localized: state.title))]
                        + (size.map { [Fact(.systemFactModels, $0.formatted(.byteCount(style: .file)))] } ?? [])
                ),
                FactSection(
                    .systemFactsLoad,
                    [
                        Fact(.systemFactProcesses, names.isEmpty ? "—" : names.formatted(.list(type: .and))),
                        Fact(.systemFactCpu, cpu),
                        Fact(.systemFactMemory, memory),
                    ]
                ),
            ],
            evidence: verdict == .mismatch
                ? [String(localized: .systemEvidenceMismatch(count: names.count, cpu: cpu, memory: memory))]
                : [],
            flags: verdict == .mismatch ? [.runningDespiteDisabled] : [],
            owner: .macOS,
            proposal: verdict == .normal
                ? SafetyProposal(.safe, because: .systemNormalSafety)
                : SafetyProposal(.review, because: verdict == .mismatch ? .systemMismatchSafety : .systemLoadsSafety)
        )
    }
}
