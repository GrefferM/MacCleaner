import Core
import Foundation

nonisolated struct ReportRow: Identifiable, Sendable {
    let finding: Finding
    let scannerOrder: Int
    let scannerTitle: String
    let title: String
    let origin: String
    let amount: Int64
    let amountText: String
    let safetyOrder: Int

    var id: String { finding.id }
    var isAssessed: Bool { finding.reclaimable != nil }

    @MainActor init(_ finding: Finding) {
        let bytes = finding.reclaimable ?? finding.size
        let memory = finding.load?.memoryBytes

        self.finding = finding
        scannerOrder = ScannerID.allCases.firstIndex(of: finding.scanner) ?? 0
        scannerTitle = String(localized: Screen(finding.scanner).title)
        title = finding.title
        origin = Self.origin(of: finding)
        amount = bytes ?? memory ?? -1
        safetyOrder = Safety.allCases.firstIndex(of: finding.safety) ?? 0

        if let bytes {
            amountText = bytes.fileSize
        } else if let memory {
            amountText = String(localized: .reportMemory(size: memory.memorySize))
        } else {
            amountText = finding.status ?? "—"
        }
    }

    @MainActor func matches(_ query: String) -> Bool {
        guard !query.isEmpty else { return true }

        let fields = [title, origin, finding.subtitle ?? "", finding.group] + finding.paths.map(\.displayPath)

        return fields.contains { $0.localizedStandardContains(query) }
    }

    @MainActor private static func origin(of finding: Finding) -> String {
        if finding.source != .unknown {
            return String(localized: finding.source.title)
        }

        switch finding.owner {
        case let .apps(apps): return apps.map(\.name).joined(separator: ", ")
        case let .tool(name): return name
        case .missingApp: return String(localized: .reportMissingApp)
        case .macOS: return "macOS"
        case .unknown, nil: return "—"
        }
    }
}
